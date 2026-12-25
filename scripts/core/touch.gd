extends RefCounted
## Fingers: the left part of the screen is the stick, the rest turns the camera. Each finger keeps its job until it is lifted.
const REACH := 80.0 # how far the stick goes, in screen units
var stick := Vector2.ZERO # x to the right, y down, 0..1 long
var stick_at := Vector2.ZERO
var stick_on := false
var _look := Vector2.ZERO
var _job := {} # finger -> "stick" or "look"

func clear() -> void:
	_job.clear()
	stick = Vector2.ZERO
	stick_on = false
	_look = Vector2.ZERO

func take_look() -> Vector2:
	var v := _look
	_look = Vector2.ZERO
	return v

func feed(e: InputEvent, size: Vector2, home: Vector2) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			if e.position.x < size.x * 0.42 and not stick_on:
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
			_job.erase(e.index)
	elif e is InputEventScreenDrag:
		match _job.get(e.index, ""):
			"stick": _pull(e.position)
			"look": _look += e.relative

func _pull(p: Vector2) -> void:
	var v := (p - stick_at) / REACH
	stick = Vector2.ZERO if v.length() < 0.12 else v.limit_length(1.0)
