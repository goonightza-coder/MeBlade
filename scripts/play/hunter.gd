extends "res://scripts/play/legs.gd"
## A hunter of the city: strolls about, runs to where a gate has burst and fights there with his own head. Nobody gives him orders and he follows nobody.
const S = preload("res://scripts/play/skills.gd")
const ROAD := 46.0 # the streets of the city lie so far apart, the first ones half as far from the middle
## name, face, sex is in the face, weapon, tier of weapon and coat (or a set), cut of the coat, shield, hair, eyes, skin, tall, wide, what he is called
const ALL := [
	["ธาม", "shin", "great", "l", "l", "great", "", 6, 2, 2, 0.6, 0.4, "ดาบหนักแห่งเขตเหนือ"],
	["พิมพ์ดาว", "aria", "mage", "l", "r", "mage", "", 3, 4, 1, -0.2, -0.2, "ผู้อ่านดวงดาว"],
	["กวิน", "rio", "swift", "r", "l", "swift", "", 1, 1, 2, 0.1, -0.3, "เงาบนหลังคา"],
	["รุ้งลดา", "mira", "tank", "l", "r", "tank", "l", 4, 5, 3, 0.2, 0.0, "โล่ประจำสะพาน"],
	["ศิลา", "dorn", "tank", "r", "l", "great", "r", 0, 2, 5, 0.9, 0.9, "กำแพงเดินได้"],
	["เมฆา", "kael", "mage", "r", "n", "swift", "", 5, 6, 1, 0.3, -0.1, "ลมหายใจน้ำแข็ง"],
	["อัญญา", "rin", "great", "r", "r", "tank", "", 2, 3, 0, -0.1, 0.0, "ผู้ผ่าฝูง"],
	["ตะวัน", "leon", "tank", "l", "l", "swift", "", 2, 2, 2, 0.4, 0.1, "ดาบเช้า"],
	["นารา", "lyra", "swift", "l", "n", "mage", "", 7, 0, 0, -0.4, -0.4, "มีดเงียบ"],
	["ภูผา", "leon", "great", "l", "r", "great", "", 0, 6, 4, 1.0, 0.7, "ค้อนภูเขา"],
	["ขวัญข้าว", "neera", "mage", "l", "l", "tank", "r", 4, 5, 2, -0.5, 0.1, "ไฟในมือซ้าย"],
	["อคิน", "shin", "swift", "l", "r", "great", "", 3, 1, 3, 0.2, 0.2, "ลมหมุน"]]
var who := 0 # which of them
var way: Array = [] # points still to be walked to
var pace := 1.9
var post := Vector3.INF # the gate he fights at
var rest := 0.0
var gone := false # to be taken away
var stuck := 0.0
var tag := -9 # the foes that are his business

## What people.gd needs to build him.
static func look(i: int) -> Dictionary:
	var q: Array = ALL[i]
	return {"who": q[1], "cls": q[2], "arm": q[3], "coat": q[4], "me": {"cut": q[5], "shield": q[6], "hc": q[7], "iris": q[8], "skin": q[9], "tall": q[10], "wide": q[11]}}

## Along the streets to a place.
static func route(from: Vector3, to: Vector3) -> Array:
	if maxf(absf(from.x), absf(from.z)) < 29.0 and maxf(absf(to.x), absf(to.z)) < 29.0 or from.distance_to(to) < 16.0: return [to]
	var b := _corner(to)
	var a := _corner(from) if maxf(absf(from.x), absf(from.z)) > 29.0 else Vector3(23.0 if to.x > 0.0 else -23.0, 0, 23.0 if to.z > 0.0 else -23.0) # out of the square on the right side
	var o := [a]
	if absf(a.x - b.x) > 1.0 and absf(a.z - b.z) > 1.0: o.append(Vector3(b.x, 0, a.z))
	o.append(b)
	o.append(to)
	var way_ := []
	for p in o: if way_.is_empty() or way_[-1].distance_to(p) > 2.0: way_.append(p)
	return way_
static func _corner(p: Vector3) -> Vector3:
	return Vector3((floorf(p.x / ROAD) + 0.5) * ROAD, 0, (floorf(p.z / ROAD) + 0.5) * ROAD)

func go(to: Vector3, speed: float) -> void:
	way = route(position, to)
	rest = 0.0
	pace = speed
	stuck = 0.0

func think(b, h, dt: float) -> void:
	var world: Node3D = b.world
	if not h.alive():
		vel = Vector3.ZERO
		return
	if h.busy > 0.0 or leaping() or dashing():
		step(Vector3.ZERO, dt, world)
		return
	wait -= dt
	if post != Vector3.INF and (position.distance_to(post) < 34.0 or prey != null):
		_fight(b, h, dt)
		return
	prey = null
	rest -= dt
	if way.is_empty():
		step(Vector3.ZERO, dt, world)
		return
	if rest > 0.0:
		step(Vector3.ZERO, dt, world)
		return
	var d: Vector3 = way[0] - position
	d.y = 0
	if d.length() < (1.2 if way.size() == 1 else 3.0):
		way.pop_front()
		return
	var was := position
	step(_round(b, d.normalized()) * pace, dt, world)
	stuck = stuck + dt if position.distance_to(was) < pace * dt * 0.3 else maxf(0.0, stuck - dt)
	if stuck > 1.0: # something stands there: past it, and after a while on to the next corner
		step(Vector3(d.z, 0, -d.x).normalized() * side * pace, dt, world)
		if stuck > 3.0:
			stuck = 0.0
			side = -side
			if way.size() > 1: way.pop_front()

## Not through the player and not through one another.
func _round(b, go_: Vector3) -> Vector3:
	var o := go_
	for q in [b.me] + b.folk:
		if q.body == self: continue
		var a: Vector3 = position - q.body.position
		a.y = 0
		if a.length() < 1.6 and a.length() > 0.01: o += a.normalized() * (1.6 - a.length()) * 0.9
	return o.limit_length(1.0)

func _fight(b, h, dt: float) -> void:
	var world: Node3D = b.world
	if prey and (not prey.alive() or prey.locked or prey.pos.distance_to(post) > 75.0): prey = null
	if wait <= 0.0:
		wait = b.rng.randf_range(0.3, 0.6)
		if b.rng.randf() < 0.2: side = -side
		var best := 1e9
		var got = null
		for f in b.foes:
			if not f.alive() or f.locked or f.tag != tag or f.pos.distance_to(post) > 75.0: continue
			var s: float = f.pos.distance_to(position) + (0.0 if f == prey else 2.0) + (4.0 if b.folk.any(func(q): return q != h and q.body.prey == f) else 0.0) # they share the foes out
			if s < best:
				best = s
				got = f
		prey = got
	for f in b.foes: # out of the way of a blow that is meant for him, now and then
		if f.st == b.WIND and f.tgt == h and f.t > f.mv.wind * 0.72 and not f.has_meta("saw%d" % h.id) and f.pos.distance_to(position) < f.k.reach + 2.5:
			f.set_meta("saw%d" % h.id, true)
			if b.rng.randf() < 0.55:
				h.aim = (position - f.pos).normalized().rotated(Vector3.UP, 0.8 * side)
				h.aim.y = 0
				b.dodge(h)
				h.aim = Vector3.ZERO
			break
		elif f.st != b.WIND and f.has_meta("saw%d" % h.id): f.remove_meta("saw%d" % h.id)
	if prey == null: # waits in front of the gate with the weapon ready
		var home: Vector3 = post + Vector3(3.2 * ((h.id % 3) - 1), 0, 0).rotated(Vector3.UP, yaw_of)
		var e := home - position
		e.y = 0
		step(_round(b, e.normalized() * clampf(e.length() * 0.4, 0.0, 1.0)) * 5.0 if e.length() > 1.4 else Vector3.ZERO, dt, world)
		if e.length() <= 1.4: yaw = lerp_angle(yaw, yaw_of, 1.0 - exp(-dt * 5.0))
		h.calm = minf(h.calm, 3.0)
		return
	var d: Vector3 = prey.pos - position
	d.y = 0
	var gap: float = d.length() - prey.k.rad
	var reach: float = h.k.reach * (0.8 if h.cls != "mage" else 0.55)
	if h.slow_t <= 0.0 and gap < 7.5 and b.rng.randf() < dt * 0.6:
		var L: Array = h.hand().filter(func(id): return b.ready_skill(id, h))
		if not L.is_empty():
			var id: String = L[b.rng.randi() % L.size()]
			if (id != "heal" or h.hp < h.hp_max * 0.6) and b.skill(id, h, prey): return
	if gap <= reach + 0.2 and h.cool <= 0.0:
		b.attack(h, prey)
		h.cool *= 1.6
	var go_ := Vector3.ZERO
	if gap > reach: go_ = _round(b, d.normalized()) * 6.0
	elif h.cls == "mage" and gap < 3.5: go_ = _round(b, -d.normalized()) * 3.0
	elif h.slow_t <= 0.0: go_ = _round(b, Vector3(d.z, 0, -d.x).normalized() * side) * 1.1
	step(go_, dt, world)
	if h.slow_t <= 0.0 and gap < reach + 1.5: yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 9.0))
var yaw_of := 0.0 # which way he looks while he waits at the gate
