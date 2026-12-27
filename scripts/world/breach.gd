extends Node3D
## A break: the air over a street has cracked and monsters come out of it. Nothing of a door: no arch and no picture
## of another land, only a jagged red wound, plates of the broken air that hang round it, and cracks in the road.
## Nobody can go in. It lights and changes nothing but the few metres round it.
const Form = preload("res://scripts/world/form.gd")
const TALL := 9.4
const T_OPEN := 1.8
const PLATE := 0.0 # what a piece of the mesh is, kept in the alpha of its colour
const DEPTH := 0.5
const GLOW := 1.0
static var body: Mesh # one shape for all of them
static var skin: ShaderMaterial
static var road: ShaderMaterial
static var spark: Mesh
var open := false
var k := 0.0 # 0 closed .. 1 open
var _t := 0.0
var _mesh := MeshInstance3D.new()
var _road := MeshInstance3D.new()
var _lamp := OmniLight3D.new()
var _embers := GPUParticles3D.new()

func _init() -> void:
	visible = false

## The pieces are made when the first one opens; before that a break costs nothing.
func _make() -> void:
	if body == null:
		_forge()
	_mesh.mesh = body
	_mesh.material_override = skin
	_mesh.custom_aabb = AABB(Vector3(-9, -1, -8), Vector3(18, 13, 16))
	_road.mesh = PlaneMesh.new()
	_road.mesh.size = Vector2(17, 17)
	_road.material_override = road
	_road.position.y = 0.05
	for q in [_mesh, _road]:
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visibility_range_end = 330.0 if q == _mesh else 120.0
		add_child(q)
	_lamp.light_color = Color(1.0, 0.16, 0.10)
	_lamp.omni_range = 13.0
	_lamp.position = Vector3(0, 3.2, 1.6)
	_lamp.shadow_enabled = false
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 70.0
	_lamp.distance_fade_length = 20.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_embers.amount = 26
	_embers.lifetime = 3.2
	_embers.visibility_aabb = AABB(Vector3(-8, -1, -6), Vector3(16, 16, 12))
	_embers.visibility_range_end = 90.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.6, 3.0, 0.6)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, 0.5, 0)
	pm.scale_min = 0.4
	_embers.process_material = pm
	_embers.draw_pass_1 = spark
	_embers.position.y = 3.6
	add_child(_embers)

func set_open(on: bool) -> void:
	if on and _mesh.mesh == null:
		_make()
	open = on
	if on:
		visible = true
	_embers.emitting = on

func tick(dt: float) -> void:
	if not visible:
		return
	_t += dt
	k = move_toward(k, 1.0 if open else 0.0, dt / T_OPEN)
	_mesh.set_instance_shader_parameter("grow", k)
	_road.scale = Vector3.ONE * maxf(0.01, 1.0 - pow(1.0 - k, 3.0))
	_lamp.light_energy = 3.2 * k * (0.86 + 0.14 * sin(_t * 9.0) * sin(_t * 5.3))
	if k <= 0.0:
		visible = false

# ---------------------------------------------------------------- the shape
static func _forge() -> void:
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	skin = ShaderMaterial.new()
	skin.shader = load("res://shaders/world/breach.gdshader")
	skin.set_shader_parameter("noise", noise)
	road = ShaderMaterial.new()
	road.shader = load("res://shaders/world/crack.gdshader")
	road.set_shader_parameter("noise", noise)
	road.set_shader_parameter("hot", Vector3(1.5, 0.10, 0.07))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.2
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_texture = load("res://assets/world/glow.png")
	sm.albedo_color = Color(1.0, 0.34, 0.22)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = sm
	spark = q
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var m := Form.lists()
	# the wound: two torn sides that never run alike. [height, left, right]; long edges between short steps, as glass breaks
	var left := []
	var right := []
	for e in [[-0.3, -1.05, 0.85], [0.9, -1.30, 1.25], [1.5, -0.95, 1.10], [2.9, -1.75, 1.95], [3.4, -1.30, 1.45], [4.9, -1.55, 1.70], [5.3, -1.95, 1.05], [6.5, -0.95, 1.30], [7.0, -1.15, 0.80], [8.3, -0.35, 0.95], [8.8, -0.45, 0.62], [TALL + 0.6, 0.42, 0.46]]:
		var last: bool = e[0] > TALL
		left.append(Vector3(e[1], e[0] + (0.0 if last else r.randf_range(-0.25, 0.25)), r.randf_range(-0.2, 0.2)))
		right.append(Vector3(e[2], e[0] + (0.0 if last else r.randf_range(-0.45, 0.45)), r.randf_range(-0.2, 0.2)))
	var n := left.size()
	for i in n - 1:
		var a: Vector3 = (left[i] + right[i]) * 0.5
		var b: Vector3 = (left[i + 1] + right[i + 1]) * 0.5
		_deep(m, left[i], left[i + 1], a, b)
		_deep(m, right[i], right[i + 1], a, b)
	for side in [left, right]:
		_vein(m, side, 0.17, 0.07, 0.0, 0.0)
	# cracks that run out of it through the air
	for i in 11:
		var from: Vector3 = (left if i % 2 == 0 else right)[1 + (i * 5) % (n - 2)]
		var way := Vector3(-1.0 if i % 2 == 0 else 1.0, r.randf_range(-0.35, 0.75), r.randf_range(-0.30, 0.30)).normalized()
		_crack(m, r, from, way, r.randf_range(2.0, 4.6), 0.17, i % 3 == 0)
	# plates of the broken air, larger ones near the wound
	for i in 24:
		var q_ := -1.0 if i % 2 == 0 else 1.0
		var u := fposmod(i * 0.618, 1.0)
		var out := 1.9 + 3.6 * fposmod(i * 0.377, 1.0)
		var at := Vector3(q_ * out * (0.6 + 0.5 * sin(PI * minf(1.0, u + 0.2))), 1.3 + u * (TALL - 1.4), r.randf_range(-1.1, 1.1))
		_plate(m, r, at, lerpf(1.0, 0.26, pow((out - 1.9) / 3.6, 0.6)) * r.randf_range(0.6, 1.3), i)
	# and cracks in the road, longest where the monsters come out
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		_crack(m, r, Vector3(sin(a) * 0.8, 0.045, cos(a) * 0.4), Vector3(sin(a), 0, cos(a)), 4.5 + 3.2 * maxf(0.0, cos(a)) + r.randf(), 0.42, i % 2 == 0, true)
	body = Form.mesh(m)

static func _add(m: Array, p: Vector3, kind: float, uv: Vector2, home: Vector2) -> void:
	m[0].append(p)
	m[1].append(Vector3(0, 0, 1))
	m[2].append(Color(1, 1, 1, kind))
	m[3].append(uv)
	m[4].append(home)

## uv: x = how far along, y = 0 in the middle and 1 at the edge. home = the point it grows from.
static func _deep(m: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var at: int = m[0].size()
	for q in [[a, 1.0], [b, 1.0], [d, 0.0], [c, 0.0]]:
		_add(m, q[0], DEPTH, Vector2(0.0, q[1]), Vector2(0.0, q[0].y))
	m[5].append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))

## A line of light with four sides, so that it is seen from everywhere.
static func _vein(m: Array, pts: Array, thick: float, thin: float, u0: float, u1: float, flat := false) -> void:
	var at: int = m[0].size()
	var n := pts.size()
	for i in n:
		var u := float(i) / (n - 1)
		var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := (t.cross(Vector3.UP if flat else Vector3(0, 0, 1))).normalized()
		var y := x.cross(t).normalized() * (0.15 if flat else 1.0)
		var w := lerpf(thick, thin, u) * 0.5
		for e in [x, y, -x, -y]:
			_add(m, pts[i] + e * w, GLOW, Vector2(lerpf(u0, u1, u), 0.0), Vector2(0.0, pts[i].y * 0.8) if not flat else Vector2.ZERO)
	for i in n - 1:
		for j in 4:
			var a := at + i * 4 + j
			var b := at + i * 4 + (j + 1) % 4
			m[5].append_array(PackedInt32Array([a, a + 4, b, b, a + 4, b + 4]))

static func _crack(m: Array, r: RandomNumberGenerator, from: Vector3, way: Vector3, length: float, thick: float, fork: bool, flat := false) -> void:
	var pts := [from]
	var p := from
	var steps := 5
	for i in steps:
		var side := way.cross(Vector3.UP if flat else Vector3(0, 0, 1)).normalized()
		p += (way + side * r.randf_range(-0.75, 0.75)).normalized() * length / steps
		if not flat:
			p.y = maxf(p.y, 0.4)
		pts.append(p)
	_vein(m, pts, thick, 0.015, 0.15, 1.0, flat)
	if fork:
		var side := way.cross(Vector3.UP if flat else Vector3(0, 0, 1)).normalized() * (1.0 if r.randf() < 0.5 else -1.0)
		var a: Vector3 = pts[2]
		var b: Vector3 = a + (way * 0.7 + side).normalized() * length * 0.24
		_vein(m, [a, b, b + (way + side * 0.3).normalized() * length * 0.20], thick * 0.6, 0.015, 0.5, 1.0, flat)

static func _plate(m: Array, r: RandomNumberGenerator, at: Vector3, size: float, i: int) -> void:
	var n := 4 + i % 3
	var b := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf_range(-0.7, 0.7), r.randf() * TAU))
	var k0: int = m[0].size()
	var phase := fposmod(i * 0.271, 1.0)
	_add(m, at, PLATE, Vector2(phase, 0.0), Vector2(at.x, at.y))
	for j in n:
		var a := TAU * (j + r.randf_range(-0.28, 0.28)) / n
		_add(m, at + b * (Vector3(cos(a), sin(a), 0) * size * r.randf_range(0.62, 1.25)), PLATE, Vector2(phase, 1.0), Vector2(at.x, at.y))
	for j in n:
		m[5].append_array(PackedInt32Array([k0, k0 + 1 + j, k0 + 1 + (j + 1) % n]))
