extends RefCounted
## The legs of one that walks by itself. The one the player steers has a walker instead.
var position := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var riding := false
var on_floor := true
var _way := [] # [from, to, seconds, height, time gone]
var _dash := Vector3.ZERO
var _dash_t := 0.0
# the head
var wait := 0.4 # until the next decision
var prey # the foe one goes for
var side := 1.0

func dash(dir: Vector3, secs := 0.24) -> void:
	_dash = dir.normalized() * 14.0
	_dash_t = secs
	yaw = atan2(-dir.x, -dir.z)
func dashing() -> bool: return _dash_t > 0.0
func leap(to: Vector3, secs: float, high := 0.0) -> void:
	_way = [position, to, secs, high, 0.0]
	var d := to - position
	if Vector2(d.x, d.z).length() > 0.1:
		yaw = atan2(-d.x, -d.z)
func leaping() -> bool: return not _way.is_empty()
func dismount() -> void: pass
func put(at: Vector3, turn: float) -> void:
	position = at
	yaw = turn
	vel = Vector3.ZERO
	_way = []
	_dash_t = 0.0

## Which way leads out of the picture's middle, when one stands between the camera and the leader.
func _aside(b, lead: Vector3) -> Vector3:
	if b.lens == Vector3.INF: return Vector3.ZERO
	var v := Vector3(lead.x - b.lens.x, 0, lead.z - b.lens.z)
	var d := Vector3(position.x - b.lens.x, 0, position.z - b.lens.z)
	var n := v.normalized()
	var on := d.dot(n)
	var off := d - n * on
	if on > v.length() - 0.7 or off.length() > 1.5: return Vector3.ZERO
	return (off.normalized() if off.length() > 0.05 else n.cross(Vector3.UP)) * 5.0 + n * 1.5

func step(go: Vector3, dt: float, world: Node3D) -> void:
	var p := position
	if not _way.is_empty():
		_way[4] += dt
		var u := minf(_way[4] / _way[2], 1.0)
		var q: Vector3 = _way[0].lerp(_way[1], u)
		q = world.push(Vector3(q.x, p.y, q.z), 0.35)
		vel = Vector3(q.x - p.x, 0, q.z - p.z) / maxf(dt, 0.001)
		p = Vector3(q.x, world.floor_at(q.x, p.y + 0.6, q.z), q.z)
		if u >= 1.0:
			_way = []
			vel = Vector3.ZERO
		if absf(p.y - position.y) < 1.6: position = p
		return
	if _dash_t > 0.0:
		_dash_t -= dt
		vel = _dash
	else:
		vel = vel.lerp(go, 1.0 - exp(-dt * 10.0))
	p = world.push(p + vel * dt, 0.35)
	var y: float = world.floor_at(p.x, p.y + 0.6, p.z)
	if absf(y - position.y) < 1.4 and not world.hurts(Vector3(p.x, y, p.z)):
		position = Vector3(p.x, y, p.z)
	if go.length() > 0.3 and _dash_t <= 0.0:
		yaw = lerp_angle(yaw, atan2(-go.x, -go.z), 1.0 - exp(-dt * 10.0))
