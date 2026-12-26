extends RefCounted
## Fingers: the left part of the screen is the stick, keys are keys, the rest turns the camera. Each finger keeps its job until it is lifted.
signal pressed(key: String)
signal lifted(key: String)
var left := false # the stick lies on the right for those who play with the left hand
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
		if not k in ["stick", "look"]:
			lifted.emit(k)
	_job.clear()
	stick = Vector2.ZERO
	stick_on = false
	_look = Vector2.ZERO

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
		else:
			if _job.get(e.index, "") == "stick":
				stick_on = false
				stick = Vector2.ZERO
			elif _job.get(e.index, "look") != "look":
				lifted.emit(_job[e.index])
			_job.erase(e.index)
	elif e is InputEventScreenDrag:
		match _job.get(e.index, ""):
			"stick": _pull(e.position)
			"look", "attack": _look += e.relative # the thumb on the attack key may turn the camera as well

func _pull(p: Vector2) -> void:
	var v := (p - stick_at) / REACH
	stick = Vector2.ZERO if v.length() < 0.12 else v.limit_length(1.0)
