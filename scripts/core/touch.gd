extends RefCounted
## Fingers: the left part of the screen is the stick, keys are keys, the rest turns the camera. Each finger keeps its job until it is lifted.
signal pressed(key: String)
signal lifted(key: String)
signal slashed(way: Vector2) # one finger flicks over the middle of the screen
signal darted(way: Vector2) # two fingers
var left := false # the stick lies on the right for those who play with the left hand
var flicks := false # quick strokes are blows, slow ones still turn the camera
var _go := {} # finger -> [where the stroke began, when, travel that is held back]
const REACH := 80.0 # how far the stick goes, in screen units
var stick := Vector2.ZERO # x to the right, y down, 0..1 long
var stick_at := Vector2.ZERO
var stick_on := false
var _look := Vector2.ZERO
var _job := {} # finger -> "stick", "look" or the name of a key

func holds(key: String) -> bool:
	return _job.values().has(key)

func clear() -> void:
	for k in _job.values():
		if not k in ["stick", "look", "two", "cut", "done"]:
			lifted.emit(k)
	_job.clear()
	stick = Vector2.ZERO
	stick_on = false
	_look = Vector2.ZERO
	_go.clear()

func take_look() -> Vector2:
	var v := _look
	_look = Vector2.ZERO
	return v

## key: tells which key lies under a point, "" for none
func feed(e: InputEvent, size: Vector2, home: Vector2, key := Callable()) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			var k: String = key.call(e.position) if key.is_valid() else ""
			if k != "":
				_job[e.index] = k
				pressed.emit(k)
			elif (e.position.x < size.x * 0.42) != left and (not left or e.position.x > size.x * 0.58) and not stick_on:
				_job[e.index] = "stick"
				stick_on = true
				# near its home the stick stays there, elsewhere it comes to the finger
				stick_at = home if e.position.distance_to(home) < REACH * 1.3 else e.position
				_pull(e.position)
			else:
				_job[e.index] = "look"
				_go[e.index] = [e.position, Time.get_ticks_msec(), Vector2.ZERO]
				if flicks and _job.values().count("look") >= 2: # two fingers at once
					for j in _job:
						if _job[j] == "look": _job[j] = "two"
		else:
			if _job.get(e.index, "") == "stick":
				stick_on = false
				stick = Vector2.ZERO
			elif not _job.get(e.index, "look") in ["look", "two", "cut", "done"]:
				lifted.emit(_job[e.index])
			_job.erase(e.index)
	elif e is InputEventScreenDrag:
		match _job.get(e.index, ""):
			"stick": _pull(e.position)
			"attack": _look += e.relative # the thumb on the attack key may turn the camera as well
			"two":
				var q: Array = _go[e.index]
				if e.position.distance_to(q[0]) > 60.0:
					darted.emit((e.position - q[0]).normalized())
					for k in _job:
						if _job[k] == "two": _job[k] = "done"
			"cut": # every further stroke is another blow
				var q: Array = _go[e.index]
				if e.position.distance_to(q[0]) > 95.0:
					slashed.emit((e.position - q[0]).normalized())
					_go[e.index] = [e.position, 0, Vector2.ZERO]
			"look":
				var q: Array = _go.get(e.index, [e.position, 0, Vector2.ZERO])
				if not flicks:
					_look += e.relative
				elif Time.get_ticks_msec() - q[1] < 130: # not yet clear what it will be
					q[2] += e.relative
					if e.position.distance_to(q[0]) > 70.0:
						slashed.emit((e.position - q[0]).normalized())
						_job[e.index] = "cut"
						_go[e.index] = [e.position, 0, Vector2.ZERO]
				else:
					_look += e.relative + q[2]
					q[2] = Vector2.ZERO

func _pull(p: Vector2) -> void:
	var v := (p - stick_at) / REACH
	stick = Vector2.ZERO if v.length() < 0.12 else v.limit_length(1.0)
