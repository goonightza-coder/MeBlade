extends Node3D
## Life in the streets: people who walk, wait at the lights, chat and run from a break; cars that keep their distance.
## Only those near a break take notice: the rest of the city lives on.
## Everyone is one of two MultiMeshes, so the whole crowd costs two draws.
const Base = preload("res://scripts/world/map_base.gd")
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

func start(car: Mesh, paint: Material) -> void:
	rng.seed = 77
	pm.transform_format = MultiMesh.TRANSFORM_3D
	pm.use_custom_data = true
	pm.mesh = _body()
	pm.instance_count = 56
	who.multimesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/person.gdshader")
	who.material_override = m
	who.custom_aabb = AABB(Vector3(-300, -1, -300), Vector3(600, 30, 600))
	who.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(who)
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
		cm.set_instance_custom_data(i, tint[rng.randi() % tint.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = cm
	mi.material_override = paint
	mi.custom_aabb = AABB(Vector3(-300, -1, -300), Vector3(600, 6, 600))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

static func _body() -> Mesh:
	var st := Base._start()
	var limb := func(at: Vector3, s: Vector3, c: Color, paint: float, part: float) -> void:
		var me := CylinderMesh.new()
		me.radial_segments = 5
		me.rings = 0
		me.top_radius = 0.5
		me.bottom_radius = 0.38
		me.height = 1.0
		_add(st, me, Transform3D(Basis.from_scale(s), at), c, Vector2(paint, part))
	for q in [-1.0, 1.0]:
		var n := 1.0 if q < 0.0 else 2.0
		limb.call(Vector3(0.10 * q, 0.48, 0), Vector3(0.19, 0.84, 0.21), Color.WHITE, 2.0, n)
		limb.call(Vector3(0.10 * q, 0.05, -0.04), Vector3(0.15, 0.10, 0.30), Color(0.05, 0.04, 0.04), 0.0, n)
		limb.call(Vector3(0.255 * q, 1.14, 0), Vector3(0.13, 0.54, 0.15), Color(0.9, 0.9, 0.9), 1.0, n + 2.0)
		limb.call(Vector3(0.255 * q, 0.83, -0.01), Vector3(0.09, 0.12, 0.10), Color(0.62, 0.42, 0.32), 0.0, n + 2.0)
	limb.call(Vector3(0, 1.17, 0), Vector3(0.47, 0.60, 0.28), Color.WHITE, 1.0, 0.0)
	limb.call(Vector3(0, 0.86, 0), Vector3(0.40, 0.16, 0.27), Color(0.8, 0.8, 0.8), 1.0, 0.0)
	var s := SphereMesh.new()
	s.radial_segments = 7
	s.rings = 4
	_add(st, s, Transform3D(Basis.from_scale(Vector3(0.23, 0.29, 0.25)), Vector3(0, 1.64, -0.01)), Color(0.68, 0.47, 0.36), Vector2.ZERO)
	_add(st, s, Transform3D(Basis.from_scale(Vector3(0.27, 0.27, 0.28)), Vector3(0, 1.70, 0.025)), Color.WHITE, Vector2(3, 0))
	return Base._end(st)

static func _add(st: SurfaceTool, me: PrimitiveMesh, xf: Transform3D, c: Color, uv: Vector2) -> void:
	var a := me.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_color(c)
		st.set_uv(uv)
		st.set_normal((xf.basis.inverse().transposed() * a[Mesh.ARRAY_NORMAL][i]).normalized())
		st.add_vertex(xf * a[Mesh.ARRAY_VERTEX][i])

# ---------------------------------------------------------------- people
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
				pm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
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
		pm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * (0.92 + 0.14 * fposmod(q[7] * 7.0, 1.0))), q[0]))
		var c: Color = q[8]
		pm.set_instance_custom_data(i, Color(c.r, c.g, c.b, q[4] + q[7]))

# ---------------------------------------------------------------- cars
func _cars(dt: float) -> void:
	var t := fposmod(_t, CYCLE)
	var id := 0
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
			cm.set_instance_transform(id, Transform3D(Basis(Vector3.UP, yaw), at))
			id += 1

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
	_people(dt)
	_cars(dt)

func set_quality(level: int) -> void:
	most = [22, 38, 56][level]
