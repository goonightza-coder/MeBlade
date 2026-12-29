extends Node3D
## Fights leave their mark on the city: houses get holes and fall, pieces fly, dust rises, the road cracks. Later all is built up again.
## A house is a few points in the large meshes of the city. When it falls these points are taken away and its ruin stands in its place.
signal fell(at: Vector3, stage: int) # 1 a hole, 2 the front has come down
const Ruin = preload("res://scripts/world/ruin.gd")
const Form = preload("res://scripts/world/form.gd")
const Base = preload("res://scripts/world/map_base.gd")
const DUST := 20
const BITS := 56
const SCARS := 32
const G := 19.0
var solids
var skin: ShaderMaterial # what houses are made of
var car: Mesh
var paint: Material
var houses: Array = [] # {p x z n seg h col tower solid own: [[lists kind, key, from, to, points]], firm, stage, power, ...}
var meshes := {} # [kind, key] -> ArrayMesh
var most := 6
var people: Array = [] # where somebody stands
var level := 2
var rng := RandomNumberGenerator.new()
var smoke: ShaderMaterial
var dust: MultiMesh
var bits: MultiMesh
var scars: MultiMesh
var _dust: Array = [] # [place, way, size, age, life, seed]
var _bits: Array = [] # [place, way, turn axis, turn speed, angle, size, age]
var _slabs: Array = [] # [node, [[xf, way, axis, speed, angle, rest]], age]
var _scar := 0
var _t := 0.0

func start(noise: Texture2D) -> void:
	rng.seed = 11
	var q := QuadMesh.new()
	smoke = _mat("dust", noise)
	dust = _swarm(q, DUST, smoke, 260.0)
	var m := Form.lists()
	var r := RandomNumberGenerator.new()
	r.seed = 2
	Ruin.chunk(m, r, Vector3.ZERO, Vector3(1, 0.7, 0.8), Ruin.CONC)
	bits = _swarm(Form.mesh(m), BITS, skin, 140.0)
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE
	scars = _swarm(pl, SCARS, _mat("scar", noise), 90.0)

func _mat(n: String, noise: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/%s.gdshader" % n)
	m.set_shader_parameter("noise", noise)
	return m

func _swarm(me: Mesh, n: int, mat: Material, far: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = me
	mm.instance_count = n
	mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3(-300, -2, -300), Vector3(600, 80, 600))
	add_child(o)
	return mm

# ---------------------------------------------------------------- blows
## A blow at p. power 1 opens a house, 2 brings its front down. Returns what the house beside it has come to (0 = nothing there).
func hit(p: Vector3, power: float, reach := 6.0) -> int:
	var h = _beside(p, reach)
	if h == null:
		return 0
	h.power = minf(h.power + power, 2.0)
	if h.stage == 0 and h.at == Vector3.INF:
		h.at = p
	return maxi(h.stage, floori(h.power + 0.01))

func _beside(p: Vector3, reach := 6.0):
	var best = null
	var near := reach
	for h in houses:
		if h.firm or p.y > h.h + 2.0:
			continue
		var d := Vector2(maxf(0.0, absf(p.x - h.p.x) - h.x), maxf(0.0, absf(p.z - h.p.z) - h.z)).length()
		if d < near:
			near = d
			best = h
	return best

## A mark on the road. kind: 0 cracks, 1 burnt, 2 a long cut along yaw. The oldest makes room.
func scar(p: Vector3, size: float, kind := 0, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(size * (0.30 if kind == 2 else 1.0), 1.0, size))
	scars.set_instance_transform(_scar % SCARS, Transform3D(b, p + Vector3(0, 0.035 + 0.0008 * (_scar % SCARS), 0)))
	scars.set_instance_custom_data(_scar % SCARS, Color(kind / 2.0, rng.randf(), 0, 1))
	_scar += 1
	scars.visible_instance_count = mini(_scar, SCARS)

func puff(p: Vector3, wide: float, n: int, way := Vector3.ZERO) -> void:
	for i in (n if level > 0 else n / 2):
		if _dust.size() >= DUST:
			_dust.pop_front()
		var a := rng.randf() * TAU
		var o := Vector3(sin(a), 0, cos(a)) * rng.randf_range(0.2, 1.0) * wide
		_dust.append([p + o + Vector3(0, rng.randf_range(0.5, 1.5), 0), o * 0.45 + way * rng.randf_range(0.4, 1.0) + Vector3(0, rng.randf_range(0.5, 1.6), 0), rng.randf_range(3.2, 5.6), -rng.randf() * 0.25, rng.randf_range(2.6, 4.4), rng.randf()])

func burst(p: Vector3, way: Vector3, n: int, hard := 6.0) -> void:
	for i in n:
		if _bits.size() >= BITS:
			_bits.pop_front()
		var v := way * rng.randf_range(0.2, 1.0) * hard + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1.0), rng.randf_range(-1, 1)) * hard * 0.6
		_bits.append([p + Vector3(rng.randf_range(-2, 2), rng.randf_range(0, 3), rng.randf_range(-2, 2)), v, Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf_range(3, 11), 0.0, rng.randf_range(0.14, 0.55), 0.0])

## Does somebody stand where the house will be again?
func _peopled(h: Dictionary) -> bool:
	return people.any(func(p): return absf(p.x - h.p.x) < h.x + 0.6 and absf(p.z - h.p.z) < h.z + 0.6 and p.y < h.h - 0.5)

# ---------------------------------------------------------------- a house comes down
func _begin(h: Dictionary, stage: int) -> void:
	var rel: Vector3 = h.at - h.p
	if h.stage == 0: # which side was hit
		h.yaw = (0.0 if rel.z > 0.0 else PI) if absf(rel.z) - h.z > absf(rel.x) - h.x else (PI / 2 if rel.x > 0.0 else -PI / 2)
	var u := (Basis(Vector3.UP, -float(h.yaw)) * rel).x
	var s := {"x": h.x, "z": h.z, "n": h.n, "seg": h.seg, "h": h.h, "col": h.col, "yaw": h.yaw, "at": u, "stage": stage, "tower": h.tower, "seed": int(absf(h.p.x) * 7.0 + absf(h.p.z) * 13.0) + 1}
	h.going = stage
	h.out = {}
	var o: Dictionary = h.out
	h.job = WorkerThreadPool.add_task(func(): o.merge(Ruin.build(s)), false, "a house falls")
	var front := _front(h, u)
	puff(front, 1.5, 2)
	burst(front + Vector3(0, 2.0, 0), _way(h), 8)

func _way(h: Dictionary) -> Vector3:
	return Basis(Vector3.UP, h.yaw) * Vector3(0, 0, 1)

func _front(h: Dictionary, u: float) -> Vector3:
	return h.p + Basis(Vector3.UP, h.yaw) * Vector3(u, 0, (h.x if absf(sin(h.yaw)) > 0.5 else h.z) + 0.5)

func _done(h: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(h.job)
	h.job = -1
	var o: Dictionary = h.out
	h.out = {}
	var first: bool = h.stage == 0
	h.stage = h.going
	_clear(h)
	if first:
		_points(h, false)
	var n := Node3D.new()
	add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, h.yaw), h.p)
	h.node = n
	for q in ["shell", "heap"]:
		var i := MeshInstance3D.new()
		i.mesh = Form.mesh(o[q], skin)
		if q == "heap":
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.scale.y = 0.05
			i.visibility_range_end = 240.0
			h.heap = i
			h.rise = 0.0
		n.add_child(i)
	var front := _front(h, o.at)
	var way := _way(h)
	var b := Basis(Vector3.UP, h.yaw)
	if h.stage == 2:
		_walls(h, o)
		puff(front, 4.5, 11, way * 2.6)
		puff(front + Vector3(0, minf(h.h * 0.5, 9.0), 0), 3.0, 4, way * 1.2)
		burst(front + Vector3(0, minf(h.h * 0.6, 8.0), 0), way, 34, 7.0)
		scar(front + way * 4.0, 13.0)
		_rain(h, o.panels)
		if car: # one that stood too near
			var one := MultiMesh.new()
			one.transform_format = MultiMesh.TRANSFORM_3D
			one.use_custom_data = true
			one.mesh = car
			one.instance_count = 1
			one.set_instance_custom_data(0, [Color(0.50, 0.06, 0.05), Color(0.75, 0.76, 0.80), Color(0.85, 0.52, 0.08), Color(0.08, 0.18, 0.42)][rng.randi() % 4])
			one.set_instance_transform(0, Transform3D.IDENTITY)
			var c := MultiMeshInstance3D.new()
			c.multimesh = one
			c.material_override = paint
			c.transform = Transform3D(Basis.from_euler(Vector3(0.10, 1.2, 2.72)), Vector3(o.at + (4.6 if rng.randf() < 0.5 else -4.6), 1.32, o.D + 4.6))
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(c)
	else:
		puff(front + Vector3(0, 2.5, 0), 2.6, 6, way * 2.0)
		burst(front + Vector3(0, 3.0, 0), way, 20)
		scar(front + way * 2.0, 7.0)
	fell.emit(front, h.stage)

## What one bumps into now: the back of the house, what is left of its front, the floors, and a heap one can climb.
func _walls(h: Dictionary, o: Dictionary) -> void:
	if not h.gone:
		h.span = [solids.b[h.solid + 6], solids.b[h.solid + 7]]
	solids.remove(h.solid)
	h.gone = true
	var b := Basis(Vector3.UP, h.yaw)
	var l := []
	var rest: float = o.D * 2.0 - o.deep - 0.6
	l.append([Vector3(0, h.h * 0.5 + 0.12, -o.D + rest * 0.5), Vector3(o.W * 2.0, h.h + 0.25, rest)])
	for e: float in [-1.0, 1.0]:
		var from: float = o.at * e + 4.4
		if o.W - from > 0.5:
			l.append([Vector3((from + o.W) * 0.5 * e, h.h * 0.5, o.D - (o.deep + 0.6) * 0.5), Vector3(o.W - from, h.h, o.deep + 0.6)])
	for q in o.floors:
		var long: float = o.deep + 0.6 - q[3]
		if long > 0.6:
			l.append([Vector3((q[1] + q[2]) * 0.5, q[0] - 0.17, o.D - o.deep - 0.6 + long * 0.5), Vector3(q[2] - q[1], 0.34, long)])
	h.ids = []
	for q in l:
		h.ids.append(solids.add(h.p + b * q[0], q[1], h.yaw))
	var k := 0
	while (k + 1) * 0.55 < o.peak * 0.8:
		h.ids.append(solids.post(h.p + b * Vector3(o.at, 0, o.D + 0.3), lerpf(4.4, 1.2, k * 0.55 / o.peak), (k + 1) * 0.55))
		k += 1

## Pieces of the front come down in one sheet, the upper ones last and furthest.
func _rain(h: Dictionary, l: Array) -> void:
	if l.is_empty() or level == 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Form.mesh(Ruin.panel(h.col))
	mm.instance_count = l.size()
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = skin
	o.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 40, 50))
	h.node.add_child(o)
	var all := []
	for i in l.size():
		mm.set_instance_transform(i, l[i])
		var y: float = l[i].origin.y
		all.append([l[i].origin, Vector3(rng.randf_range(-0.8, 0.8), 0.0, rng.randf_range(1.0, 1.6) + y * 0.13), Vector3(1, rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)).normalized(), rng.randf_range(0.9, 2.2), 0.0, -y * 0.008])
	_slabs.append([o, all, 0.0])

func _clear(h: Dictionary) -> void:
	if h.node:
		h.node.queue_free()
		h.node = null
		h.heap = null
	for i in h.ids:
		solids.remove(i)
	h.ids = []

## Takes the points of a house out of the city, or puts them back.
func _points(h: Dictionary, back: bool) -> void:
	for q in h.own:
		var me: ArrayMesh = meshes.get([q[0], q[1]])
		if me == null:
			continue
		var v: PackedVector3Array = q[4]
		if not back:
			v = PackedVector3Array()
			v.resize(q[4].size())
			v.fill(Vector3(h.p.x, -40.0, h.p.z))
		me.surface_update_vertex_region(0, q[2] * 12, v.to_byte_array())
	for i in h.also:
		if back:
			solids.put_back(i[0], i[1], i[2])
		else:
			solids.remove(i[0])

func mend(i: Dictionary) -> void:
	i.power = 0.0
	i.at = Vector3.INF
	if i.stage > 0 and i.mend < 0.0:
		i.mend = 0.0
		puff(_front(i, 0.0), 5.0, 7)

func mend_near(p: Vector3) -> void:
	for h in houses:
		if h.stage > 0 and _front(h, 0.0).distance_to(p) < 14.0:
			mend(h)

func mend_all() -> void:
	for h in houses:
		if h.stage > 0 or h.power > 0.0:
			mend(h)
	_scar = 0
	if scars:
		scars.visible_instance_count = 0

func ruins() -> Array:
	return houses.filter(func(h): return h.stage > 0 and h.mend < 0.0).map(func(h): return {"pos": _front(h, 0.0), "stage": h.stage})

# ---------------------------------------------------------------- time
func tick(dt: float) -> void:
	_t += dt
	var up := 0
	for h in houses:
		if h.stage > 0 or h.job >= 0:
			up += 1
	for h in houses:
		if h.job >= 0:
			if WorkerThreadPool.is_task_completed(h.job):
				_done(h)
				h.wait = 0.7
			continue
		h.wait = maxf(0.0, h.wait - dt)
		if h.rise < 1.0 and h.heap:
			h.rise = minf(1.0, h.rise + dt * 1.7)
			h.heap.scale.y = maxf(0.05, h.rise * h.rise * (3.0 - 2.0 * h.rise))
		if h.mend >= 0.0:
			h.mend += dt
			if h.mend > 0.7 and _peopled(h): # it waits until nobody stands in it
				h.mend = 0.6
			elif h.mend > 0.7: # behind the dust
				_clear(h)
				_points(h, true)
				if h.gone:
					solids.put_back(h.solid, h.span[0], h.span[1])
				h.gone = false
				h.stage = 0
				h.mend = -1.0
		elif h.wait <= 0.0 and h.power >= h.stage + 0.99 and h.stage < 2 and (h.stage > 0 or up < most):
			up += 1
			_begin(h, h.stage + 1)
	_fly(dt)

func _fly(dt: float) -> void:
	if dust == null or (_dust.is_empty() and _bits.is_empty() and _slabs.is_empty() and dust.visible_instance_count == 0 and bits.visible_instance_count == 0):
		return
	_dust = _dust.filter(func(q): return q[3] < q[4])
	for i in _dust.size():
		var q: Array = _dust[i]
		q[3] += dt
		var k := clampf(q[3] / q[4], 0.0, 1.0)
		q[0] += q[1] * dt * (1.0 - k)
		dust.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * q[2] * (0.45 + 1.15 * sqrt(k))), q[0]))
		dust.set_instance_custom_data(i, Color(k, q[5], 0, 1))
	dust.visible_instance_count = _dust.size()
	_bits = _bits.filter(func(q): return q[6] < 2.6)
	for i in _bits.size():
		var q: Array = _bits[i]
		q[6] += dt
		q[1].y -= G * dt
		q[0] += q[1] * dt
		q[4] += q[3] * dt
		if q[0].y < q[5] * 0.3 and q[1].y < 0.0:
			q[0].y = q[5] * 0.3
			q[1] = Vector3(q[1].x * 0.5, -q[1].y * 0.28, q[1].z * 0.5)
			q[3] *= 0.45
		bits.set_instance_transform(i, Transform3D(Basis(q[2], q[4]).scaled(Vector3.ONE * q[5] * clampf((2.6 - q[6]) * 3.0, 0.01, 1.0)), q[0]))
	bits.visible_instance_count = _bits.size()
	for s in _slabs:
		s[2] += dt
		if not is_instance_valid(s[0]) or s[0].is_queued_for_deletion():
			s[2] = 99.0
			continue
		for i in s[1].size():
			var q: Array = s[1][i]
			q[5] += dt
			if q[5] < 0.0:
				continue
			if q[0].y > 0.7:
				q[1].y -= G * dt
				q[0] += q[1] * dt
				q[4] += q[3] * dt
				if q[0].y <= 0.7: # it breaks
					var g: Transform3D = s[0].global_transform
					puff(g * q[0], 1.0, 1)
			s[0].multimesh.set_instance_transform(i, Transform3D(Basis(q[2], q[4]).scaled(Vector3.ONE * clampf((3.0 - s[2]) * 2.0, 0.01, 1.0)), q[0]))
		if s[2] > 3.0:
			s[0].queue_free()
	_slabs = _slabs.filter(func(s): return s[2] <= 3.0)

## Dust is as bright as the hour. n = 1 at night.
func daylight(n: float) -> void:
	if smoke:
		smoke.set_shader_parameter("lit", Vector3(0.74, 0.68, 0.58).lerp(Vector3(0.80, 0.56, 0.42), smoothstep(0.1, 0.8, n)).lerp(Vector3(0.17, 0.18, 0.26), smoothstep(0.92, 1.0, n)))

func set_quality(l: int) -> void:
	level = l
	most = [3, 5, 6][l]

func _exit_tree() -> void:
	for h in houses:
		if h.job >= 0:
			WorkerThreadPool.wait_for_task_completion(h.job)
			h.job = -1
