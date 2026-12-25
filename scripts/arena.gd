extends Node3D
## The cloud temple: carved round floor, broken columns, gate, braziers, statues and the sunset sky.
const Kit = preload("res://scripts/kit.gd")
const Armor = preload("res://scripts/armor.gd")
var env: Environment
var sun: DirectionalLight3D
var fires: Array[OmniLight3D] = []
var rune: StandardMaterial3D
var tall := [] # [node, place, radius]: turned to shadow only when they block the camera
var fill := DirectionalLight3D.new()
var _t := 0.0
var amb := 0.62
var place := -1
var skies := {}
var tints := [] # [material, colour in the temple]
var deco := {} # place -> what stands there and nowhere else
var flames := [] # [particles, coals]
var dust: GPUParticles3D
var wisp_c := []
## sky, sun, fill, fog, stone and fire of the temple, the hall of ice and the forge
const THEME := [
	{"name": "วิหารเหนือเมฆ", "sun": [Color(1.0, 0.72, 0.45), 2.6], "fill": [Color(0.62, 0.72, 1.0), 1.7], "fog": [Color(0.95, 0.58, 0.42), 0.0035], "amb": 0.62, "stone": Color.WHITE, "floor": Color.WHITE, "rune": [Color(0.25, 0.6, 1.0), 0.0], "fire": Color(1.0, 0.45, 0.12), "wisp": Color(1.0, 0.72, 0.58, 0.20), "dust": Color(1.0, 0.7, 0.4, 0.55)},
	{"name": "โถงน้ำแข็งนิรันดร์", "sun": [Color(0.72, 0.86, 1.0), 2.3], "fill": [Color(0.86, 0.93, 1.0), 2.3], "fog": [Color(0.20, 0.38, 0.55), 0.008], "amb": 1.15, "stone": Color(0.62, 0.80, 1.0), "floor": Color(0.66, 0.84, 1.08), "rune": [Color(0.25, 0.75, 1.0), 1.1], "fire": Color(0.25, 0.65, 1.0), "wisp": Color(0.70, 0.88, 1.0, 0.22), "dust": Color(0.85, 0.95, 1.0, 0.7)},
	{"name": "เตาหลอมลาวา", "sun": [Color(1.0, 0.60, 0.34), 3.0], "fill": [Color(1.0, 0.88, 0.80), 2.9], "fog": [Color(0.34, 0.12, 0.06), 0.009], "amb": 0.85, "stone": Color(0.42, 0.37, 0.37), "floor": Color(0.56, 0.49, 0.47), "rune": [Color(1.0, 0.30, 0.05), 2.2], "fire": Color(1.0, 0.36, 0.06), "wisp": Color(0.16, 0.07, 0.06, 0.34), "dust": Color(1.0, 0.38, 0.10, 0.9)},
]

## The same round floor in another part of the world.
func theme(n: int) -> void:
	if place == n:
		return
	place = n
	var t: Dictionary = THEME[n]
	if not skies.has(n):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sky_grade.gdshader")
		m.set_shader_parameter("pan", load("res://assets/tex/sky.hdr"))
		for q in ([["deep", Color(0.020, 0.075, 0.19)], ["cloud", Color(0.16, 0.30, 0.48)], ["sun", Color(0.55, 0.80, 1.0)], ["low", Color(0.28, 0.48, 0.70)], ["veil", Color(0.13, 0.33, 0.46)], ["aurora", 1.7]] if n == 1 else [["deep", Color(0.075, 0.030, 0.034)], ["cloud", Color(0.33, 0.145, 0.095)], ["sun", Color(1.0, 0.42, 0.14)], ["low", Color(1.0, 0.20, 0.020)], ["veil", Color(0.62, 0.23, 0.085)], ["lava", 1.0]]):
			m.set_shader_parameter(q[0], q[1])
		skies[n] = m
	env.sky.sky_material = skies[n]
	sun.light_color = t.sun[0]
	sun.light_energy = t.sun[1]
	fill.light_color = t.fill[0]
	fill.light_energy = t.fill[1]
	env.fog_light_color = t.fog[0]
	env.fog_density = t.fog[1]
	amb = t.amb
	env.ambient_light_energy = amb
	for q in tints:
		q[0].albedo_color = q[1] * t.stone
	rune.albedo_color = t.floor
	rune.emission = t.rune[0]
	rune.emission_energy_multiplier = t.rune[1]
	for q in flames:
		q[0].process_material.color = Color(t.fire, 0.8)
		q[1].emission = t.fire
	for l in fires:
		l.light_color = t.fire.lightened(0.12)
	dust.process_material.color = t.dust
	for w in get_tree().get_nodes_in_group("wisp"):
		w.mesh.material.albedo_color = t.wisp
	if n > 0 and not deco.has(n):
		deco[n] = _ice() if n == 1 else _forge()
	for k in deco:
		for d in deco[k]:
			d.set_meta("off", k != n)
			d.set_meta("hid", false)
			d.visible = k == n

## Crystals or basalt: six flat sides and a point.
func _shard(st: SurfaceTool, xf: Transform3D, r: float, h: float) -> void:
	var a := []
	var b := []
	var o := randf()
	for i in 6:
		var u := Vector3(cos(TAU * i / 6 + o), 0, sin(TAU * i / 6 + o))
		a.append(xf * (u * r))
		b.append(xf * (u * r * 0.82 + Vector3(0, h * (0.66 + 0.10 * sin(i * 2.4 + o * 9.0)), 0)))
	var top := xf * Vector3(r * 0.2, h, 0)
	var mid := xf * Vector3(0, h * 0.4, 0)
	for i in 6:
		var j := (i + 1) % 6
		for q in [[a[i], a[j], b[j]], [a[i], b[j], b[i]], [b[i], b[j], top]]:
			var nn: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
			if nn.dot((q[0] + q[1] + q[2]) / 3.0 - mid) < 0.0:
				q = [q[0], q[2], q[1]]
				nn = -nn
			for v in q:
				st.set_normal(nn)
				st.set_uv(Vector2(v.x + v.z, v.y) * 0.4)
				st.add_vertex(v)

func _clump(m: Material, at: Vector3, n: int, r: float, h: float, wide: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	for i in n:
		var a := i * 2.4 + randf()
		var u := sqrt(float(i) / n)
		var d := Vector3(cos(a), 0, sin(a)) * wide * u
		var b := Basis(Vector3(sin(a), 0, -cos(a)).normalized(), -0.55 * u)
		_shard(st, Transform3D(b, d), r * randf_range(0.7, 1.2) * (1.15 - 0.6 * u), h * randf_range(0.75, 1.15) * (1.15 - 0.75 * u))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = at
	add_child(mi)
	return mi

func _ring(m: Material, out: Array) -> void:
	seed(5)
	for i in 11: # beyond the edge, tall behind and low where the camera walks
		var a := deg_to_rad(-150.0 + 30.0 * i + randf_range(-7, 7))
		if absf(a) < 0.35:
			continue
		var r := randf_range(12.4, 15.0)
		var c := _clump(m, Vector3(sin(a) * r, -3.2, -cos(a) * r), 7, 0.62, randf_range(5.5, 9.5), 1.7)
		out.append(c)
		tall.append([c, Vector2(c.position.x, c.position.z), 1.9])
	for q in [[-42, 7.9], [42, 7.9], [-68, 8.0], [70, 8.0], [-97, 7.9], [97, 7.9], [-128, 8.0], [128, 8.0]]:
		var a := deg_to_rad(q[0])
		var c := _clump(m, Vector3(sin(a) * q[1], -0.1, -cos(a) * q[1]), 9, 0.17, randf_range(0.9, 1.7), 0.55)
		out.append(c)
		tall.append([c, Vector2(c.position.x, c.position.z), 0.7])

func _fall(n: int, life: float, tex: String, size: float, col: Color, box: Vector3, at: Vector3, g: Vector3, add: bool) -> GPUParticles3D:
	var f := particles(n, life, tex, col, size, false, add)
	var pm: ParticleProcessMaterial = f.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.gravity = g
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.7
	pm.spread = 180.0
	f.preprocess = life
	f.position = at
	f.visibility_aabb = AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24))
	add_child(f)
	return f

func _ice() -> Array:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.40, 0.66, 0.92)
	m.metallic = 0.25
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = Color(0.05, 0.22, 0.48)
	m.emission_energy_multiplier = 0.55
	m.rim_enabled = true
	m.rim = 0.7
	m.rim_tint = 0.2
	var o := []
	_ring(m, o)
	o.append(_fall(170, 6.0, "glow", 0.055, Color(0.92, 0.97, 1.0, 0.9), Vector3(8, 1.0, 8), Vector3(0, 5.2, -1), Vector3(0.10, -0.32, 0.05), false))
	return o

func _forge() -> Array:
	var m := stone(Color(0.115, 0.090, 0.088), 0.7)
	m.roughness = 0.75
	m.emission_enabled = true
	m.emission = Color(0.55, 0.07, 0.01)
	m.emission_energy_multiplier = 0.10
	var o := []
	_ring(m, o)
	var p := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(110, 110)
	p.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/lava.gdshader")
	sm.set_shader_parameter("noise", load("res://assets/tex/fx_noise.png"))
	p.material_override = sm
	p.position.y = -3.4
	add_child(p)
	o.append(p)
	o.append(_fall(90, 4.5, "glow", 0.06, Color(1.0, 0.36, 0.08, 1.0), Vector3(9, 0.4, 9), Vector3(0, 0.0, -1), Vector3(0.12, 0.42, 0.0), true))
	return o

static func stone(tint := Color.WHITE, uv := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load("res://assets/tex/stone_a.png")
	m.roughness_texture = load("res://assets/tex/stone_r.png")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/tex/stone_n.png")
	m.normal_scale = 1.1
	m.uv1_scale = Vector3.ONE * uv
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func sprite_mat(tex: String, col: Color, add := true, particle := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = load("res://assets/tex/%s.png" % tex)
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if particle else BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	m.disable_fog = true
	return m

func _ready() -> void:
	seed(12)
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/tex/sky.hdr")
	sky.sky_material = pm
	skies[0] = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.58, 0.42)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.45)
	sun.light_energy = 2.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 22.0
	sun.shadow_blur = 1.4
	add_child(sun)
	# the disc sits at azimuth -20, but a steeper light keeps the floor readable
	sun.look_at_from_position(Vector3(-3.6, 4.6, -9.0), Vector3.ZERO)
	fill.light_color = Color(0.62, 0.72, 1.0)
	fill.light_energy = 1.7
	fill.light_specular = 0.7
	add_child(fill)
	fill.look_at_from_position(Vector3(4.5, 4.0, 7.0), Vector3(0, 1, 0))
	_floor()
	_columns()
	_gate()
	for s in [-1.0, 1.0]:
		_brazier(Vector3(4.3 * s, 0, -4.6))
	_dust()

func _floor() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/floor_a.png")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/tex/floor_n.png")
	m.roughness_texture = load("res://assets/tex/floor_r.png")
	m.emission_enabled = true
	m.emission = Color(0.25, 0.6, 1.0)
	m.emission_texture = load("res://assets/tex/floor_e.png")
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 0.0
	rune = m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	var R := 9.0
	for i in 64:
		var a := TAU * i / 64
		var c := TAU * (i + 1) / 64
		for v in [Vector2.ZERO, Vector2(cos(a), sin(a)), Vector2(cos(c), sin(c))]:
			st.set_normal(Vector3.UP)
			st.set_uv(v * 0.5 + Vector2(0.5, 0.5))
			st.set_tangent(Plane(1, 0, 0, 1))
			st.add_vertex(Vector3(v.x * R, 0, v.y * R))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)
	var k := Kit.new()
	var S := stone(Color(0.95, 0.9, 0.85), 0.45)
	tints.append([S, S.albedo_color])
	k.lathe(S, Transform3D.IDENTITY, [Vector2(9.0, 0.0), Vector2(9.08, -0.06), Vector2(9.1, -0.4), Vector2(9.9, -0.42), Vector2(9.95, -0.9), Vector2(10.8, -0.92), Vector2(10.9, -1.6), Vector2(10.2, -4.0), Vector2(8.0, -8.0)], 64)
	# low broken wall round the edge
	for i in 40:
		var a := TAU * i / 40.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.32 or randf() < 0.22:
			continue
		var h := randf_range(0.25, 0.75)
		k.box(S, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3(0, 0, 1), randf_range(-0.04, 0.04)), Vector3(sin(a) * 8.75, h * 0.5 - 0.02, cos(a) * 8.75)), Vector3(randf_range(1.0, 1.36), h, 0.4), 0.035)
	for i in 46:
		var a := randf() * TAU
		var r := randf_range(7.1, 8.4)
		var z := cos(a) * r
		if absf(sin(a) * r) < 2.2 and z > 0.0:
			continue
		var s := randf_range(0.06, 0.34)
		k.box(S, Transform3D(Basis.from_euler(Vector3(randf(), randf() * 6.0, randf() * 0.6)), Vector3(sin(a) * r, s * 0.28, z)), Vector3(s * 1.5, s, s * 1.1), s * 0.14)
	k.commit(self)

func _columns() -> void:
	var S := stone(Color(1.0, 0.95, 0.88), 0.6)
	tints.append([S, S.albedo_color])
	var P := StandardMaterial3D.new()
	P.albedo_color = Color(0.50, 0.46, 0.41)
	P.roughness = 0.9
	P.normal_enabled = true
	P.normal_texture = load("res://assets/tex/metal_n.png")
	P.normal_scale = 0.7
	P.uv1_scale = Vector3.ONE * 0.8
	P.cull_mode = BaseMaterial3D.CULL_DISABLED
	tints.append([P, P.albedo_color])
	var k := Kit.new()
	var hs := {-30: 6.4, 30: 3.1, -55: 2.0, 55: 6.4, -82: 6.4, 82: 6.4, -112: 1.2, 112: 4.4, -145: 6.4, 145: 6.4}
	for deg in hs:
		var a := deg_to_rad(deg)
		var p := Vector3(sin(a) * 7.7, 0, -cos(a) * 7.7)
		var h: float = hs[deg]
		k.box(S, Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, 0.16, 0)), Vector3(1.35, 0.32, 1.35), 0.04)
		k.lathe(P, Kit.T(p.x, 0.32, p.z), [Vector2(0.58, 0.0), Vector2(0.62, 0.08), Vector2(0.55, 0.16), Vector2(0.50, 0.22)], 28)
		k.lathe(P, Kit.T(p.x, 0.5, p.z), [Vector2(0.48, 0.0), Vector2(0.47, h * 0.45), Vector2(0.43, h)], 64, {"flute": 0.09, "fn": 32.0})
		if h > 6.0:
			k.lathe(P, Kit.T(p.x, 0.5 + h, p.z), [Vector2(0.43, 0.0), Vector2(0.50, 0.05), Vector2(0.47, 0.12), Vector2(0.72, 0.42), Vector2(0.74, 0.5)], 28)
			k.box(S, Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, 7.12, 0)), Vector3(1.55, 0.26, 1.55), 0.04)
		else:
			k.lathe(P, Kit.T(p.x, 0.5 + h, p.z, 9, 0, 13), [Vector2(0.44, -0.12), Vector2(0.30, 0.10), Vector2(0.001, 0.03)], 9)
		tall.append([k.commit(self), Vector2(p.x, p.z), 0.95])
	# a fallen drum
	k.lathe(P, Kit.T(-7.0, 0.42, 3.2, 0, 65, 90), [Vector2(0.001, 0), Vector2(0.43, 0), Vector2(0.43, 1.7), Vector2(0.001, 1.75)], 48, {"flute": 0.08, "fn": 24.0})
	k.commit(self)

func _gate() -> void:
	var S := stone(Color(0.95, 0.88, 0.82), 0.42)
	tints.append([S, S.albedo_color])
	var k := Kit.new()
	var z := -10.6
	for i in 5:
		k.box(S, Kit.T(0, 0.10 + i * 0.2, -8.7 - i * 0.42), Vector3(6.6 - i * 0.3, 0.2, 1.4), 0.03)
	k.box(S, Kit.T(0, 0.2, -11.6), Vector3(9.0, 1.6, 3.4), 0.05)
	for s in [-1.0, 1.0]:
		k.box(S, Kit.T(2.75 * s, 3.4, z - 0.4), Vector3(1.5, 5.0, 1.5), 0.06, Vector2(0.94, 0.94))
		k.box(S, Kit.T(2.75 * s, 1.35, z - 0.4), Vector3(1.8, 0.7, 1.8), 0.08)
		k.box(S, Kit.T(2.75 * s, 5.95, z - 0.4), Vector3(1.85, 0.32, 1.85), 0.06)
		k.lathe(S, Kit.T(2.75 * s, 7.3 if s < 0 else 6.1, z - 0.4), [Vector2(0.75, 0.0), Vector2(0.55, 0.3), Vector2(0.4, 1.4), Vector2(0.001, 3.2)], 4)
		if s < 0:
			k.box(S, Kit.T(2.75 * s, 6.7, z - 0.4), Vector3(1.3, 1.25, 1.3), 0.05)
	var n := 13
	for i in n:
		var a := PI * (i + 0.5) / n
		if i in [3, 4]:
			continue
		k.box(S, Transform3D(Basis(Vector3(0, 0, 1), a - PI / 2), Vector3(cos(a) * 2.45, 5.9 + sin(a) * 2.1, z - 0.4)), Vector3(0.70, 0.85, 1.15), 0.05, Vector2(1.22, 1.0))
	tall.append([k.commit(self), Vector2(0, -10.8), 4.6])
	var St := StandardMaterial3D.new()
	St.albedo_color = Color(0.40, 0.37, 0.34)
	St.roughness = 0.95
	St.cull_mode = BaseMaterial3D.CULL_DISABLED
	tints.append([St, St.albedo_color])
	for s in [-1.0, 1.0]:
		var r = Armor.hero()
		Armor.statue(r, St)
		add_child(r)
		r.position = Vector3(5.6 * s, 1.0, -9.2)
		r.rotation.y = PI - 0.45 * s
		r.scale = Vector3.ONE * 1.75
		var p: Dictionary = r.stand()
		p.g = Vector3(0.05, 1.16, -0.34)
		p.d = Vector3(0, -1, -0.02)
		p.two = 1.0
		p.l = Vector3(0, 1.2, -0.3)
		p.nr = Vector3(-0.25, 0, 0)
		p.fr = Vector3(0.16, 0, 0)
		p.fl = Vector3(-0.16, 0, 0)
		r.solve(p)
		r.b.shield.visible = false
		tall.append([r, Vector2(5.6 * s, -9.2), 1.3])
		k.box(S, Kit.T(5.6 * s, 0.4, -9.2), Vector3(1.9, 1.2, 1.9), 0.06)
		k.commit(self)
		tall.append([Armor.flag(self, Kit.T(2.75 * s, 5.6, z + 0.52), 0.95, 0.95, 3.1, Color(0.30, 0.03, 0.045), Color(0.8, 0.5, 0.2), 0.07, 0.35), Vector2(0, -10.8), 4.6])

func _brazier(p: Vector3) -> void:
	var k := Kit.new()
	var I = Armor.metal(Color(0.16, 0.14, 0.14), 1.0)
	for i in 3:
		var a := TAU * i / 3
		k.tube(I, [Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), Vector3(cos(a) * 0.10, 0.55, sin(a) * 0.10), Vector3(cos(a) * 0.27, 1.12, sin(a) * 0.27)], [0.025], 6)
	k.lathe(I, Kit.T(0, 1.05, 0), [Vector2(0.05, 0.0), Vector2(0.27, 0.10), Vector2(0.36, 0.27), Vector2(0.39, 0.28)], 20)
	var coal = Armor.glow(Color(1.0, 0.35, 0.06), 3.5)
	k.lathe(coal, Kit.T(0, 1.25, 0), [Vector2(0.33, 0.0), Vector2(0.15, 0.05), Vector2(0.001, 0.07)], 12)
	var m := k.commit(self)
	m.position = p
	var f := particles(26, 0.8, "puff", Color(1.0, 0.45, 0.12, 0.8), 0.55)
	var pm: ParticleProcessMaterial = f.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.17
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, 0.8, 0)
	f.position = p + Vector3(0, 1.35, 0)
	add_child(f)
	flames.append([f, coal])
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.omni_range = 6.5
	l.light_energy = 2.5
	l.position = p + Vector3(0, 1.8, 0.2)
	add_child(l)
	fires.append(l)

static func particles(n: int, life: float, tex: String, col: Color, size: float, one := false, add := true) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = life
	g.one_shot = one
	g.explosiveness = 1.0 if one else 0.0
	g.emitting = not one
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = sprite_mat(tex, Color.WHITE, add, true)
	g.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.color = col
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0 if not one else 1), Color.WHITE, Color(1, 0.5, 0.4, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.25))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	pm.scale_min = 0.6
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	g.process_material = pm
	return g

func _dust() -> void:
	var f := particles(70, 9.0, "glow", Color(1.0, 0.7, 0.4, 0.55), 0.035)
	var pm: ParticleProcessMaterial = f.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(6, 2.2, 5)
	pm.gravity = Vector3(0.05, 0.03, 0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.35
	pm.spread = 180.0
	f.preprocess = 8.0
	f.position = Vector3(0, 2, -1.5)
	dust = f
	f.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 9, 16))
	add_child(f)
	# drifting cloud wisps past the edge
	for i in 9:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(9, 15), randf_range(2.4, 4.0))
		q.material = sprite_mat("puff", Color(1.0, 0.72, 0.58, 0.20), false)
		mi.mesh = q
		var a := deg_to_rad(-75.0 + 150.0 * i / 8.0)
		mi.position = Vector3(sin(a) * 14.0, randf_range(-1.6, -0.2), -cos(a) * 14.0)
		mi.set_meta("x", mi.position.x)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("wisp")
		add_child(mi)

func clear_view(eye: Vector3, who: Vector3) -> void:
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(who.x, who.z)
	for q in tall:
		var c := Geometry2D.get_closest_point_to_segment(q[1], a, b)
		var hide: bool = c.distance_to(q[1]) < q[2] or a.distance_to(q[1]) < q[2] + 1.3
		if q[0].get_meta("hid", false) != hide:
			q[0].set_meta("hid", hide)
			q[0].visible = not hide and not q[0].get_meta("off", false)
	fill.look_at_from_position(Vector3(eye.x, eye.y + 2.0, eye.z), who)

func _process(dt: float) -> void:
	_t += dt
	for i in fires.size():
		fires[i].light_energy = 2.4 + 0.5 * sin(_t * 11.0 + i * 2.0) + 0.35 * sin(_t * 23.0 + i)
	var i := 0
	for w in get_tree().get_nodes_in_group("wisp"):
		w.position.x = w.get_meta("x") + sin(_t * 0.07 + i) * 2.5
		i += 1
