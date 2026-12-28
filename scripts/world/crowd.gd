extends Node3D
## Life in the streets: people who walk, wait at the lights, chat and run from a break; cars that keep their distance.
## Only those near a break take notice: the rest of the city lives on.
## Everyone is one of two MultiMeshes, so the whole crowd costs two draws.
const Form = preload("res://scripts/world/form.gd")
const P := 46.0
const SIDE := 14.6 # people keep to the pavement, this far from the middle of a block
const ROADS := [-3, -2, 1, 2] # the roads with moving traffic
const HALF := 253.0
const LANE := 2.1
const CYCLE := 26.0 # traffic lights: first the cars along z go, then those along x
const COATS := [Color(0.55, 0.10, 0.10), Color(0.10, 0.20, 0.42), Color(0.70, 0.66, 0.58), Color(0.10, 0.10, 0.12), Color(0.16, 0.36, 0.30), Color(0.78, 0.50, 0.12), Color(0.45, 0.24, 0.48), Color(0.34, 0.42, 0.52), Color(0.72, 0.36, 0.40)]
const FLEE := 56.0 # who is nearer to a break than this runs
const SAFE := 74.0 # and is out of danger here
const CLOSED := 44.0 # cars stop before this and leave from inside
var alarms: Array = [] # where a break stands open now
var most := 48
var people: Array = [] # [place, corner, block, -, mode, speed, wait, own, coat, hidden]
var lanes: Array = [] # [along z?, road, direction, [[u, v], ...]]
var pm := MultiMesh.new()
var cm := MultiMesh.new()
var who := MultiMeshInstance3D.new()
var rng := RandomNumberGenerator.new()
var here := Vector3.ZERO
var _t := 0.0
var _back := 0.0

var pf := MultiMesh.new() # the same people and cars from afar: a third of the points
var cf := MultiMesh.new()
var bl := MultiMesh.new() # the dark under feet and wheels
var _dots := 0
var hues: Array = []
const NEAR := 34.0

## The dark on the ground under something. k = how dark, box = under a car.
func _dot(at: Vector3, yaw: float, size: Vector2, k: float, box := false) -> void:
	if _dots >= bl.instance_count:
		return
	bl.set_instance_transform(_dots, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(size.x, 1, size.y)), Vector3(at.x, at.y + 0.022, at.z)))
	bl.set_instance_custom_data(_dots, Color(k, 1.0 if box else 0.0, 0, 0))
	_dots += 1

func start(car: Mesh, paint: Material, car_far: Mesh, lack: Material) -> void:
	rng.seed = 77
	pm.transform_format = MultiMesh.TRANSFORM_3D
	pm.use_custom_data = true
	pm.mesh = _body()
	pm.instance_count = 56
	who.multimesh = pm
	pf.transform_format = MultiMesh.TRANSFORM_3D
	pf.use_custom_data = true
	pf.mesh = _body(false)
	pf.instance_count = 56
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/person.gdshader")
	var close := ShaderMaterial.new() # with a face and seams: only for those who are near
	close.shader = preload("res://scripts/world/map_base.gd").variant("person", ["REAL"])
	who.material_override = close
	who.custom_aabb = AABB(Vector3(-300, -1, -300), Vector3(600, 30, 600))
	who.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(who)
	var wf := who.duplicate()
	wf.multimesh = pf
	wf.material_override = m
	bl.transform_format = MultiMesh.TRANSFORM_3D
	bl.use_custom_data = true
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE
	bl.mesh = pl
	bl.instance_count = 56 + 90
	var wb := who.duplicate()
	wb.multimesh = bl
	wb.material_override = ShaderMaterial.new()
	wb.material_override.shader = load("res://shaders/world/blob.gdshader")
	add_child(wb)
	add_child(wf)
	for i in 56:
		var q := [Vector3.ZERO, Vector2i.ONE, Vector2i.ZERO, Vector2i(1, 0), 1, rng.randf_range(1.2, 1.8), 0.0, rng.randf_range(0.01, 0.98), COATS[rng.randi() % COATS.size()], false]
		people.append(q)
		_settle(q, 8.0, 95.0)
	cm.transform_format = MultiMesh.TRANSFORM_3D
	cm.use_custom_data = true
	cm.mesh = car
	for along in [true, false]:
		for r in ROADS:
			for d in [1.0, -1.0]:
				var l := []
				for i in 5:
					l.append([-HALF + i * HALF * 0.4 + rng.randf_range(0, 60), 8.0])
				lanes.append([along, (r + 0.5) * P, d, l])
	cm.instance_count = lanes.size() * 5
	var tint := [Color(0.75, 0.76, 0.80), Color(0.06, 0.07, 0.09), Color(0.50, 0.06, 0.05), Color(0.08, 0.18, 0.42), Color(0.90, 0.66, 0.10), Color(0.90, 0.66, 0.10), Color(0.32, 0.34, 0.38)]
	for i in cm.instance_count:
		hues.append(tint[rng.randi() % tint.size()])
	cf.transform_format = MultiMesh.TRANSFORM_3D
	cf.use_custom_data = true
	cf.mesh = car_far
	cf.instance_count = cm.instance_count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = cm
	mi.material_override = lack
	mi.custom_aabb = AABB(Vector3(-300, -1, -300), Vector3(600, 6, 600))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mf := mi.duplicate()
	mf.multimesh = cf
	mf.material_override = paint
	add_child(mf)

## A person of ordinary build, 1.76 m: coat, trousers, shoes, hands and a head with hair. -Z is ahead.
## uv = [which colour, which limb], see person.gdshader.
static func _body(fine := true) -> Mesh:
	var m := Form.lists()
	var part := func(rings: Array, seg: int, c: Color, paint: float, limb: float, at := Vector3.ZERO, tip := false) -> void:
		var from: int = m[0].size()
		if not fine:
			if limb == 0.0 and seg < 7: # shirt and nose
				return
			seg = 4 if seg < 8 else 5
			if rings.size() > 3:
				rings = range(rings.size()).filter(func(i): return i % 2 == 0 or i == rings.size() - 1).map(func(i): return rings[i])
		Form.loft(m, Transform3D(Basis.IDENTITY, at), rings, seg, c, 0.0, tip)
		for k in range(from, m[0].size()):
			m[3][k] = Vector2(paint, limb)
	var skin := Color(0.60, 0.41, 0.31)
	for q: float in [-1.0, 1.0]:
		var n := 1.0 if q < 0.0 else 2.0
		part.call([[0.07, 0.050, 0.062], [0.28, 0.058, 0.066], [0.46, 0.056, 0.064, 2.0, 0.0, 0.0, -0.012], [0.66, 0.080, 0.088], [0.90, 0.088, 0.104]], 7, Color.WHITE, 2.0, n, Vector3(0.092 * q, 0, 0.01))
		part.call([[0.0, 0.046, 0.128, 2.6, 0.0, 0.0, -0.045], [0.045, 0.048, 0.126, 2.6, 0.0, 0.0, -0.045], [0.10, 0.038, 0.066, 2.2, 0.0, 0.0, 0.0]], 7, Color(0.035, 0.030, 0.028), 0.0, n, Vector3(0.094 * q, 0, 0))
		part.call([[0.86, 0.036, 0.040, 2.0, 0.0, 0.050 * q, -0.045], [1.10, 0.046, 0.052, 2.0, 0.0, 0.034 * q, -0.008], [1.32, 0.054, 0.062, 2.0, 0.0, 0.006 * q, 0.0], [1.43, 0.050, 0.060, 2.0, 0.0, -0.022 * q, 0.0], [1.47, 0.012, 0.020, 2.0, 0.0, -0.045 * q, 0.0]], 6, Color(0.92, 0.92, 0.92), 1.0, n + 2.0, Vector3(0.212 * q, 0, 0))
		part.call([[0.745, 0.012, 0.020, 2.0, 0.0, 0.050 * q, -0.062], [0.79, 0.022, 0.040, 2.0, 0.0, 0.050 * q, -0.056], [0.865, 0.024, 0.032, 2.0, 0.0, 0.050 * q, -0.046]], 5, skin, 4.0, n + 2.0, Vector3(0.212 * q, 0, 0))
	# the coat ends below the hips
	part.call([[0.80, 0.188, 0.140, 2.4], [0.98, 0.174, 0.128, 2.4], [1.10, 0.160, 0.112, 2.4], [1.28, 0.192, 0.122, 2.4], [1.40, 0.196, 0.108, 2.4], [1.465, 0.120, 0.080, 2.2], [1.50, 0.066, 0.066]], 10, Color.WHITE, 1.0, 0.0)
	part.call([[0.795, 0.186, 0.138, 2.4], [0.80, 0.02, 0.02]], 8, Color(0.05, 0.05, 0.05), 0.0, 0.0)
	part.call([[1.16, 0.010, 0.012, 2.0, 0.0, 0.0, -0.108], [1.34, 0.030, 0.012, 2.0, 0.0, 0.0, -0.113], [1.455, 0.040, 0.022, 2.0, 0.0, 0.0, -0.075]], 5, Color(0.62, 0.61, 0.58), 0.0, 0.0) # the shirt between the lapels
	part.call([[1.45, 0.050, 0.052, 2.0, 0.0, 0.0, 0.008], [1.55, 0.046, 0.050, 2.0, 0.0, 0.0, 0.0]], 7, skin * 0.92, 4.0, 0.0)
	part.call([[1.515, 0.026, 0.032, 2.0, 0.0, 0.0, -0.046], [1.545, 0.052, 0.066, 2.2, 0.0, 0.0, -0.020], [1.61, 0.068, 0.088, 2.2, 0.0, 0.0, -0.006], [1.68, 0.072, 0.092, 2.2], [1.74, 0.058, 0.074]], 12 if fine else 8, skin, 5.0 if fine else 4.0, 0.0)
	part.call([[1.595, 0.004, 0.006, 2.0, 0.0, 0.0, -0.100], [1.605, 0.013, 0.016, 2.0, 0.0, 0.0, -0.096], [1.655, 0.006, 0.006, 2.0, 0.0, 0.0, -0.092]], 4, skin, 4.0, 0.0) # nose
	for q: float in [-1.0, 1.0]:
		part.call([[1.590, 0.004, 0.010, 2.0, 0.0, 0.072 * q, 0.004], [1.615, 0.010, 0.017, 2.0, 0.0, 0.076 * q, 0.006], [1.645, 0.006, 0.014, 2.0, 0.0, 0.077 * q, 0.008]], 4, skin * 0.95, 4.0, 0.0) # ears
	part.call([[1.560, 0.060, 0.040, 2.2, 0.0, 0.0, 0.066], [1.63, 0.080, 0.070, 2.2, 0.0, 0.0, 0.042], [1.685, 0.083, 0.090, 2.2, 0.0, 0.0, 0.020], [1.745, 0.076, 0.096, 2.2, 0.0, 0.0, 0.0], [1.785, 0.046, 0.062], [1.80, 0.004, 0.004]], 8, Color.WHITE, 3.0, 0.0)
	return Form.mesh(m)

static func corner(b: Vector2i, c: Vector2i) -> Vector3:
	return Vector3(b.x * P + c.x * SIDE, 0, b.y * P + c.y * SIDE)

static func walkable(b: Vector2i) -> bool:
	return absi(b.x) <= 5 and absi(b.y) <= 5 and b != Vector2i(0, -1)

## Puts someone somewhere on the pavements between two distances from the player.
func _settle(q: Array, near: float, far: float) -> void:
	for k in 12:
		var a := rng.randf() * TAU
		var r := rng.randf_range(near, far)
		var b := Vector2i(roundi((here.x + sin(a) * r) / P), roundi((here.z + cos(a) * r) / P))
		if not walkable(b) or (b == Vector2i.ZERO and rng.randf() < 0.5):
			continue
		var c := Vector2i(1 if rng.randf() < 0.5 else -1, 1 if rng.randf() < 0.5 else -1)
		q[1] = c
		q[2] = b
		q[0] = corner(b, c)
		_turn(q)
		if q[2] == b: # somewhere along the house, never in the middle of a road
			q[0] = q[0].lerp(corner(b, q[1]), rng.randf())
		q[9] = false
		if _danger(q[0]) < SAFE:
			continue
		if Vector2(q[0].x - here.x, q[0].z - here.z).length() >= near * 0.8:
			return
	q[9] = near > 30.0 or _danger(q[0]) < SAFE

## Chooses the next corner: round the block, or over the road. q[1] is always the corner one walks to.
func _turn(q: Array) -> void:
	var c: Vector2i = q[1]
	var b: Vector2i = q[2]
	q[6] = 0.0
	var ways := []
	for d in [Vector2i(c.x, 0), Vector2i(0, c.y)]: # straight on over the road
		if walkable(b + d):
			ways.append([b + d, Vector2i(-c.x, c.y) if d.x != 0 else Vector2i(c.x, -c.y), true])
	ways.append([b, Vector2i(-c.x, c.y), false])
	ways.append([b, Vector2i(c.x, -c.y), false])
	var w: Array = ways[rng.randi() % ways.size()]
	var run := _runs(q)
	if run:
		var best := -1.0
		for x in ways:
			var d := _danger(corner(x[0], x[1]))
			if d > best:
				best = d
				w = x
	elif rng.randf() < 0.12:
		q[4] = 0
		q[6] = rng.randf_range(3.0, 12.0)
		return
	if w[2] and not run and not _may_cross(w[0] - b, b):
		q[4] = 0
		q[6] = 0.5
		return
	q[2] = w[0]
	q[1] = w[1]
	q[4] = 2 if run else 1

func _may_cross(d: Vector2i, b: Vector2i) -> bool:
	var road := (mini(b.x, b.x + d.x) if d.x != 0 else mini(b.y, b.y + d.y))
	if not ROADS.has(road):
		return true
	var t := fposmod(_t, CYCLE)
	return (t > 13.4 and t < 16.0) if d.x != 0 else (t > 0.4 and t < 3.0)

## How far the nearest open break is.
func _danger(p: Vector3) -> float:
	var d := INF
	for a in alarms:
		d = minf(d, Vector2(p.x - a.x, p.z - a.z).length())
	return d

func _runs(q: Array) -> bool:
	return not alarms.is_empty() and _danger(q[0]) < (SAFE if q[4] == 2 else FLEE)

func set_alarms(at: Array) -> void:
	alarms = at

func _people(dt: float) -> void:
	_back -= dt
	var near := 0
	var away := 0
	for i in 56:
		var q: Array = people[i]
		if i >= most:
			q[9] = true
		if q[9]:
			if _back <= 0.0 and i < most:
				_back = 0.35
				_settle(q, 45.0, 95.0)
				q[4] = 1
			else:
				continue
		if q[4] != 2 and _runs(q):
			q[6] = rng.randf_range(0.0, 0.9) if q[4] == 0 else 0.0 # a start, then away
			q[4] = 2
			if q[6] <= 0.0:
				_turn(q)
		if q[6] > 0.0: # waits or chats
			q[6] -= dt
			if q[6] <= 0.0:
				_turn(q)
		else:
			var to := corner(q[2], q[1])
			var d: Vector3 = to - q[0]
			var n := d.length()
			var s: float = q[5] * (3.4 if q[4] == 2 else 1.0) * dt
			if q[4] == 1 and q[0].distance_squared_to(here) < 1.0: # makes room for the player
				q[4] = 0
				q[6] = 1.0
			elif n <= s:
				q[0] = to
				if q[4] == 2 and _danger(to) > SAFE: # safe in a house
					q[9] = true
				else:
					_turn(q)
			else:
				q[0] += d / n * s
			var far := Vector2(q[0].x - here.x, q[0].z - here.z).length()
			if far > 115.0 and q[4] != 2:
				_settle(q, 60.0, 100.0)
		var dir := corner(q[2], q[1]) - (q[0] as Vector3)
		var yaw := atan2(-dir.x, -dir.z) if dir.length_squared() > 0.01 and q[4] > 0 else float(q[7]) * TAU
		var close := Vector2(q[0].x - here.x, q[0].z - here.z).length() < NEAR
		var mm := pm if close else pf
		var k := near if close else away
		near += 1 if close else 0
		away += 0 if close else 1
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * (0.92 + 0.14 * fposmod(q[7] * 7.0, 1.0))), q[0]))
		var c: Color = q[8]
		mm.set_instance_custom_data(k, Color(c.r, c.g, c.b, q[4] + q[7]))
		if close or (q[0] - here).length_squared() < 3600.0:
			_dot(q[0], yaw, Vector2(0.95, 0.95), 0.62)
	pm.visible_instance_count = near
	pf.visible_instance_count = away

# ---------------------------------------------------------------- cars
func _cars(dt: float) -> void:
	var t := fposmod(_t, CYCLE)
	var id := 0
	var near := 0
	var away := 0
	for l in lanes:
		var go: bool = t < 10.0 if l[0] else (t >= 13.0 and t < 23.0)
		var side: float = l[1] + LANE * (l[2] if l[0] else -l[2]) # everyone drives on the left
		var mine := (here.z if l[0] else here.x) * l[2] as float
		var beside := absf((here.x if l[0] else here.z) - side) < 1.9 and here.y < 2.0
		for i in 5:
			var c: Array = l[3][i]
			var u: float = c[0]
			var space := 60.0
			var first: Array = l[3][(i + 1) % 5]
			space = fposmod(first[0] - u, HALF * 2.0) - 7.0
			var hurry := false
			for a in alarms:
				var off := absf((a.x if l[0] else a.z) - side)
				if off < CLOSED:
					var half := sqrt(CLOSED * CLOSED - off * off)
					var d: float = fposmod((a.z if l[0] else a.x) * l[2] - half - u, HALF * 2.0) # to the edge of the closed part
					if d > HALF * 2.0 - half * 2.0:
						hurry = true
					else:
						space = minf(space, d)
			if not go and not hurry:
				var stop := fposmod(P * 0.5 - 15.8 - u, P) # the line before the next crossing
				if stop < 30.0:
					space = minf(space, stop)
			if beside:
				var d := mine - u
				if d > -1.0 and d < 26.0:
					space = minf(space, d - 4.6)
			var want := minf(17.0 if hurry else 11.0, sqrt(maxf(space, 0.0) * 9.0))
			c[1] = move_toward(c[1], want, dt * (4.0 if want > c[1] else 16.0))
			if space <= 0.05:
				c[1] = 0.0
			u += c[1] * dt
			if u > HALF:
				u -= HALF * 2.0
			c[0] = u
			var x: float = u * l[2]
			var at := Vector3(side, 0.0, x) if l[0] else Vector3(x, 0.0, side)
			var yaw := (PI if l[2] > 0.0 else 0.0) if l[0] else (-PI / 2 if l[2] > 0.0 else PI / 2)
			var far := maxf(absf(at.x - here.x), absf(at.z - here.z))
			if far < 200.0:
				var mm := cm if far < NEAR + 6.0 else cf
				var k := near if mm == cm else away
				mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, yaw), at))
				mm.set_instance_custom_data(k, hues[id])
				if far < 90.0:
					_dot(at, yaw, Vector2(2.5, 5.2), 0.80, true)
				if mm == cm:
					near += 1
				else:
					away += 1
			id += 1
	cm.visible_instance_count = near
	cf.visible_instance_count = away

## Moving cars push people aside instead of running through them.
func push(p: Vector3, r: float) -> Vector3:
	if p.y > 1.4:
		return p
	for l in lanes:
		var side: float = l[1] + LANE * (l[2] if l[0] else -l[2])
		var a := (p.x if l[0] else p.z) - side
		if absf(a) > 0.95 + r:
			continue
		for c in l[3]:
			var b: float = (p.z if l[0] else p.x) - c[0] * l[2]
			if absf(b) > 2.2 + r:
				continue
			if 2.2 + r - absf(b) < 0.95 + r - absf(a):
				b = (2.2 + r) * signf(b) - b
				p += Vector3(0, 0, b) if l[0] else Vector3(b, 0, 0)
			else:
				a = (0.95 + r) * (1.0 if a >= 0.0 else -1.0) - a
				p += Vector3(a, 0, 0) if l[0] else Vector3(0, 0, a)
	return p

func tick(dt: float) -> void:
	if people.is_empty():
		return
	dt = minf(dt, 0.1)
	_t += dt
	_dots = 0
	_people(dt)
	_cars(dt)
	bl.visible_instance_count = _dots

func set_quality(level: int) -> void:
	most = [22, 38, 56][level]
