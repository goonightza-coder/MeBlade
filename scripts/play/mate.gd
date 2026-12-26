extends RefCounted
## Those who come along: their legs, and what goes on in their heads. The one the player steers has a walker instead of legs.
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

## What a companion does in this moment. b: the battle, h: whose head it is, n: which place beside the leader is his
func think(b, h, n: int, dt: float) -> void:
	var lead: Vector3 = b.body.position
	var world: Node3D = b.world
	if not h.alive():
		vel = Vector3.ZERO
		return
	var spot: Vector3 = lead + Vector3([1.9, -1.9, 3.1][n % 3], 0, [0.5, 0.5, -0.3][n % 3]).rotated(Vector3.UP, b.body.yaw)
	var away := Vector2(position.x - lead.x, position.z - lead.z).length()
	if away > 24.0 or absf(position.y - lead.y) > 4.0 or not position.is_finite(): # got lost: there again in a wink
		spot = world.push(spot, 0.35)
		var y: float = world.floor_at(spot.x, lead.y + 0.8, spot.z)
		if absf(y - lead.y) > 1.5 or world.hurts(Vector3(spot.x, y, spot.z)):
			spot = lead
			y = lead.y
		put(Vector3(spot.x, y, spot.z), b.body.yaw)
		b.happened.emit("blink", {"by": h, "at": position})
		return
	wait -= dt
	if prey and (not prey.alive() or prey.locked or away > 17.0 or absf(prey.pos.y - position.y) > 3.0):
		prey = null
	if wait <= 0.0:
		wait = b.rng.randf_range(0.25, 0.5)
		side = -side if b.rng.randf() < 0.2 else side
		var best := 1e9
		var got = null
		for f in b.foes:
			if not f.alive() or f.locked or f.pos.distance_to(lead) > 15.0 or absf(f.pos.y - position.y) > 3.0:
				continue
			if not f.still and f.st in [b.IDLE, b.HOME] and f.hp >= f.hp_max: # lets sleeping dogs lie
				continue
			if f.still and (f.hp >= f.hp_max):
				continue
			var s: float = f.pos.distance_to(position) + (0.0 if f == prey else 2.0)
			if s < best:
				best = s
				got = f
		prey = got
	# out of the way of a blow that is meant for him
	for f in b.foes:
		if f.st == b.WIND and f.tgt == h and f.t > f.mv.wind * 0.72 and not f.has_meta("saw%d" % h.id) and f.pos.distance_to(position) < f.k.reach + 2.5:
			f.set_meta("saw%d" % h.id, true)
			if b.rng.randf() < 0.5:
				h.aim = (position - f.pos).normalized().rotated(Vector3.UP, 0.8 * side)
				h.aim.y = 0
				b.dodge(h)
				h.aim = Vector3.ZERO
			break
		elif f.st != b.WIND and f.has_meta("saw%d" % h.id):
			f.remove_meta("saw%d" % h.id)
	if h.busy > 0.0 or leaping() or dashing():
		step(Vector3.ZERO, dt, world)
		return
	if prey == null:
		var d := spot - position
		d.y = 0
		var far := d.length()
		var go := Vector3.ZERO
		if far > (0.8 if vel.length() > 0.5 else 2.0):
			go = d.normalized() * clampf(far * 1.6, 1.6, 6.8)
		step(go + _aside(b, lead), dt, world)
		return
	var d: Vector3 = prey.pos - position
	d.y = 0
	var gap: float = d.length() - prey.k.rad
	var reach: float = h.k.reach * (0.8 if h.cls != "mage" else 0.40)
	if h.slow_t <= 0.0 and wait > 0.0 and b.rng.randf() < dt * 0.9 and gap < 7.5: # a skill now and then
		var L: Array = h.hand().filter(func(id): return b.ready_skill(id, h))
		if not L.is_empty():
			var id: String = L[b.rng.randi() % L.size()]
			if not (id == "heal" and h.hp > h.hp_max * 0.7 and b.me.hp > b.me.hp_max * 0.7):
				if b.skill(id, h, prey): return
	if h.arm_cd <= 0.0 and h.entry_cd <= 0.0 and h.god_t <= 0.0 and b.rng.randf() < dt * 0.5 and not h.hand().any(func(id): return b.ready_skill(id, h)): # nothing left to do with this weapon
		b.happened.emit("other_arm", {"by": h})
	if gap <= reach + 0.2 and h.cool <= 0.0:
		b.attack(h, prey)
		h.cool *= 1.5
	var go := Vector3.ZERO
	if gap > reach:
		go = d.normalized() * 6.0
	elif h.cls == "mage" and gap < 3.0:
		go = -d.normalized() * 3.0
	elif h.slow_t <= 0.0:
		go = Vector3(d.z, 0, -d.x).normalized() * side * 1.1
	step(go + _aside(b, lead), dt, world)
	if h.slow_t <= 0.0 and gap < reach + 1.5:
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 9.0))
