extends "res://scripts/play/mate.gd"
## The legs and the head of a servant: it keeps to its master, goes for whatever he fights, uses its two skills by itself, and carries him when he sits on it.
var mouth := Vector3.ZERO # where its breath and its shots begin
var carrier # the walker that sits on it, null while it runs free
var _far_t := 0.0

func leap(to: Vector3, secs: float, high := 0.0) -> void:
	if carrier == null:
		super(to, secs, high)
		return
	var d := to - position
	d.y = 0
	carrier.dash(d if d.length() > 0.1 else Vector3(-sin(yaw), 0, -cos(yaw)), secs)
	carrier._dash = d / maxf(secs, 0.1)
func leaping() -> bool: return carrier == null and super()
func dashing() -> bool: return carrier == null and super()

## With somebody on its back: it is where he is. What it does to the ground happens below it.
func carry(b, h, _dt: float) -> void:
	var w = b.body
	carrier = w
	var p: Vector3 = w.position
	var y: float = b.world.floor_at(p.x, p.y + 0.5, p.z)
	position = Vector3(p.x, y if p.y - y < 45.0 else p.y, p.z)
	vel = w.vel
	if h.busy <= 0.0 and h.slow_t <= 0.0: yaw = w.yaw
	mouth = p + Vector3(0, 1.5, 0) + Vector3(-sin(w.yaw), 0, -cos(w.yaw)) * 1.7

func _there(b, spot: Vector3) -> void: # at its master's side in a wink
	var lead: Vector3 = b.body.position
	spot = b.world.push(spot, 0.6)
	var y: float = b.world.floor_at(spot.x, lead.y + 0.8, spot.z)
	if absf(y - lead.y) > 1.5 or b.world.hurts(Vector3(spot.x, y, spot.z)) or b.world.ray(lead + Vector3(0, 1, 0), spot + Vector3(0, 1, 0)) < 0.97:
		spot = lead - Vector3(-sin(b.body.yaw), 0, -cos(b.body.yaw)) * 1.0
		y = lead.y
	put(Vector3(spot.x, y, spot.z), b.body.yaw)

func think(b, h, _n: int, dt: float) -> void:
	carrier = null
	var lead: Vector3 = b.body.position
	var world: Node3D = b.world
	mouth = position + Vector3(0, 1.15, 0) + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.0
	var spot: Vector3 = lead + Vector3(-1.7, 0, 1.9).rotated(Vector3.UP, b.body.yaw)
	var away := Vector2(position.x - lead.x, position.z - lead.z).length()
	_far_t = _far_t + dt if away > 9.0 and prey == null else 0.0 # does not find the way
	if away > 26.0 or absf(position.y - lead.y) > 4.5 or _far_t > 3.0 or not position.is_finite():
		_far_t = 0.0
		_there(b, spot)
		b.happened.emit("blink", {"by": h, "at": position})
		return
	wait -= dt
	if prey and (not prey.alive() or prey.locked or away > 19.0 or absf(prey.pos.y - position.y) > 3.0): prey = null
	if wait <= 0.0:
		wait = b.rng.randf_range(0.2, 0.4)
		if b.rng.randf() < 0.2: side = -side
		var best := 1e9
		var got = null
		for f in b.foes:
			if not f.alive() or f.locked or f.pos.distance_to(lead) > 17.0 or absf(f.pos.y - position.y) > 3.0: continue
			if (f.still or f.st in [b.IDLE, b.HOME]) and f.hp >= f.hp_max: continue # begins nothing on its own
			var s: float = f.pos.distance_to(lead) * 0.6 + f.pos.distance_to(position) * 0.4 + (0.0 if f == prey else 2.0) - (3.0 if f.boss else 0.0)
			if s < best:
				best = s
				got = f
		prey = got
	if h.busy > 0.0 or leaping() or dashing():
		step(Vector3.ZERO, dt, world)
		return
	var fast: float = b.Pets.PET[h.beast].run
	if prey == null:
		var d := spot - position
		d.y = 0
		var far := d.length()
		var go := Vector3.ZERO
		if far > (0.9 if vel.length() > 0.5 else 2.4): go = d.normalized() * clampf(far * 2.0, 1.6, fast)
		step(go + _aside(b, lead) * 1.2, dt, world)
		return
	var d: Vector3 = prey.pos - position
	d.y = 0
	var gap: float = d.length() - prey.k.rad
	if b.rng.randf() < dt * 2.0 and gap < 9.0:
		for id in h.kit:
			if not b.ready_skill(id, h): continue
			if id == "sv_qilin1" and not b.heroes.any(func(q): return q.alive() and q.hp < q.hp_max * 0.7): continue
			if b.skill(id, h, prey): return
	var reach: float = h.k.reach
	if gap <= reach + 0.2 and h.cool <= 0.0:
		b.attack(h, prey)
		h.cool *= 1.25
	var go := Vector3.ZERO
	if gap > reach * (0.85 if not h.k.far else 0.7): go = d.normalized() * minf(fast, 3.0 + gap * 1.6)
	elif h.k.far and gap < 4.0: go = -d.normalized() * 4.0
	elif h.slow_t <= 0.0: go = Vector3(d.z, 0, -d.x).normalized() * side * (1.3 if not h.k.far else 2.2)
	step(go + _aside(b, lead), dt, world)
	if h.slow_t <= 0.0 and gap < reach + 2.0: yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 9.0))
