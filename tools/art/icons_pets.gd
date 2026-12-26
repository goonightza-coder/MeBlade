extends Node3D
## Portraits of the servants and the signs of their skills -> assets/icons. Needs a screen, --resolution 512x512.
const Pet = preload("res://scripts/body/pet.gd")
const Pets = preload("res://scripts/play/pets.gd")
const HEAD := {"wolf": [1.52, -1.10, 1.25], "tiger": [1.36, -1.18, 1.25], "horse": [1.98, -1.25, 1.45], "qilin": [1.98, -0.95, 1.55], "pega": [1.95, -1.12, 1.30], "sphinx": [1.78, -1.00, 1.70], "bird": [1.80, -0.72, 1.05], "drag": [1.30, -1.80, 2.0], "lava": [2.62, -1.15, 2.0]} # height, ahead, how much is seen
var cam := Camera3D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
func snap(path: String, px: int) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(px, px, Image.INTERPOLATE_LANCZOS)
	im.save_png(path)
func glow(c: Array, k := 0.55, dark := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c[0].lerp(c[1], 0.25 if not dark else 0.8)
	m.emission_enabled = true
	m.emission = c[1].lerp(c[0], 0.35 if not dark else 0.0)
	m.emission_energy_multiplier = k
	m.rim_enabled = true
	m.metallic = 0.2
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
func thing(h: Node3D, mesh: Mesh, at: Vector3, turn: Vector3, s: Vector3, mt: Material, mid := true) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mt
	var b := Basis.from_euler(turn) * Basis.from_scale(s)
	m.transform = Transform3D(b, at - (b * mesh.get_aabb().get_center() if mid else Vector3.ZERO))
	h.add_child(m)
func light_(n: String) -> Mesh: return load("res://assets/sets/%s.res" % n)
func spirit(h: Node3D, k: String, v: float, fly: float, roar: bool, at: Vector3, turn: Vector3, s: float, _mt: Material) -> void:
	var r = Pet.make(k)
	h.add_child(r)
	r.fly = fly
	for i in 60: r.tick(0.02, Vector2(0, v), 0.0)
	if roar:
		r.roar(2.0)
		for i in 26: r.tick(0.02, Vector2(0, v), 0.0)
	r.transform = Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3.ONE * s), at)
func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = env
	get_viewport().transparent_bg = true
	get_viewport().mesh_lod_threshold = 0.0
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.84)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	add_child(e)
	sun.light_energy = 1.7
	add_child(sun)
	add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for k in HEAD:
		var r = Pet.make(k)
		add_child(r)
		for i in 40: r.tick(0.02, Vector2.ZERO, 0.0)
		var q: Array = HEAD[k]
		var o := Vector3(0, q[0], q[1])
		cam.size = q[2]
		var from := Vector3(-1.0, 0.16, -1.15).normalized()
		cam.look_at_from_position(o + from * 9.0, o)
		sun.look_at_from_position(Vector3.ZERO, Vector3(0.9, -0.9, 0.5))
		await snap("res://assets/icons/pet_%s.png" % k, 224)
		r.free()
	cam.look_at_from_position(Vector3(0, 0, 8), Vector3.ZERO)
	cam.size = 2.3
	sun.rotation = Vector3(-0.6, 0.5, 0)
	var ball := SphereMesh.new()
	var rod := CylinderMesh.new()
	rod.radial_segments = 6
	rod.top_radius = 0.0
	rod.bottom_radius = 0.16
	rod.height = 1.2
	var pyr := CylinderMesh.new()
	pyr.radial_segments = 4
	pyr.rings = 0
	pyr.top_radius = 0.0
	pyr.bottom_radius = 0.95
	pyr.height = 1.15
	var bolt := SurfaceTool.new()
	bolt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[0.28, 1.0, -0.42, -0.05, 0.02, 0.05], [0.28, 1.0, 0.02, 0.05, 0.10, 0.22], [-0.10, 0.12, 0.40, 0.14, -0.30, -1.0], [-0.10, 0.12, -0.12, -0.02, -0.30, -1.0]]:
		for i in 3:
			bolt.set_normal(Vector3(0, 0, 1))
			bolt.add_vertex(Vector3(t[i * 2], t[i * 2 + 1], 0))
	var zap := bolt.commit()
	for k in Pets.ORDER:
		for n in [1, 2]:
			var c: Array = Pets.PET[k].col
			var h := Node3D.new()
			add_child(h)
			var g := glow(c)
			var side := Vector3(0.05, PI / 2 + 0.45, 0) # looks to the left of the picture
			match k + str(n):
				"wolf1":
					spirit(h, "wolf", 11.0, 0.0, false, Vector3(0.05, -0.55, 0), side, 0.88, g)
					for i in 5: thing(h, rod, Vector3(-0.9 + 0.45 * i, -0.85, 0.6), Vector3(0, 0, 0.35 - 0.18 * i), Vector3.ONE * (0.5 + 0.12 * (i % 2)), glow([Color(0.9, 1, 1), c[1]], 0.8))
				"wolf2":
					thing(h, ball, Vector3(-0.15, 0.28, -2.0), Vector3.ZERO, Vector3.ONE * 1.35, glow([Color(1, 1, 0.92), Color(0.6, 0.8, 1)], 0.5))
					spirit(h, "wolf", 0.0, 0.0, true, Vector3(0.1, -1.0, 0), side, 0.78, glow(c, 0.5, true))
				"tiger1":
					thing(h, light_("f_claw"), Vector3(0, 0, 0), Vector3(0, PI, 0.1), Vector3.ONE * 0.86, g)
				"tiger2":
					spirit(h, "tiger", 0.0, 0.0, true, Vector3(0.12, -1.0, 0), side, 0.80, g)
					for x in [-0.80, 0.78]: thing(h, zap, Vector3(x, 0.25, -1.5), Vector3(0, 0, -0.2 * signf(x)), Vector3(0.62 * signf(x), 0.78, 1), glow([Color(1, 1, 1), c[0]], 0.8))
				"horse1":
					spirit(h, "horse", 11.0, 0.0, false, Vector3(0.30, -0.55, -2.2), side, 0.62, glow(c, 0.35, true))
					spirit(h, "horse", 11.0, 0.0, false, Vector3(-0.02, -0.86, 0), side, 0.72, g)
				"horse2":
					for x in [[0.0, 0.18, 1.25], [-0.68, -0.48, 0.78], [0.68, -0.48, 0.78]]: thing(h, light_("f_skull"), Vector3(x[0], x[1], 0), Vector3(0.05, PI + 0.3 * x[0], 0), Vector3.ONE * x[2] * 0.95, g)
				"qilin1": thing(h, light_("f_lotus"), Vector3.ZERO, Vector3(0.55, 0, 0), Vector3.ONE * 0.88, g)
				"qilin2":
					for i in 5: thing(h, rod, Vector3(-0.8 + 0.4 * i, -0.15 + 0.25 * (1 - absf(i - 2)), -absf(i - 2)), Vector3.ZERO, Vector3(1.25, 1.5 - 0.18 * absf(i - 2), 1.25), glow(c, 0.3 + 0.12 * (i % 2)))
				"pega1": spirit(h, "pega", 11.0, 1.0, false, Vector3(0.05, -0.78, 0), side, 0.56, g)
				"pega2":
					for x in [[0.0, 0.0, 1.0], [-0.72, 0.1, 0.72], [0.70, 0.12, 0.72]]: thing(h, zap, Vector3(x[0], x[1], 0), Vector3.ZERO, Vector3(x[2], x[2], 1), glow([Color(1, 1, 0.8), c[1].lerp(c[0], 0.6)], 0.8))
				"sphinx1":
					for i in 3: thing(h, rod, Vector3(-0.62, 0.05 - 0.36 * (i - 1), 0.4), Vector3(0, 0, PI / 2 + 0.42 * (i - 1)), Vector3(0.85, 1.05, 0.85), glow([Color(1, 0.9, 0.5), Color(0.9, 0.5, 0.05)], 0.7))
					spirit(h, "sphinx", 0.0, 0.0, false, Vector3(1.05, -1.95, 0), Vector3(0.05, PI / 2 + 0.35, 0), 1.30, g)
				"sphinx2":
					thing(h, pyr, Vector3(0, -0.1, 0), Vector3(0.16, 0.5, 0), Vector3.ONE * 1.12, glow([Color(1, 0.86, 0.4), Color(0.85, 0.45, 0.05)], 0.35))
					thing(h, ball, Vector3(0, 0.78, 0.5), Vector3.ZERO, Vector3.ONE * 0.34, glow([Color(0.8, 1, 0.95), c[1]], 0.9))
				"bird1": thing(h, light_("f_bird"), Vector3.ZERO, Vector3(1.05, PI, 0.5), Vector3.ONE * 0.40, g)
				"bird2":
					thing(h, ball, Vector3(0, 0.12, -3.0), Vector3.ZERO, Vector3.ONE * 1.5, glow([Color(1, 0.95, 0.7), c[0]], 0.6))
					spirit(h, "bird", 0.0, 0.0, true, Vector3(0, -1.0, 0), Vector3(0.1, PI + 0.25, 0), 0.66, glow(c, 0.45, true))
				"drag1": spirit(h, "drag", 9.0, 1.0, false, Vector3(1.05, -1.0, -0.5), Vector3(0.0, PI / 2 + 0.55, 0), 0.88, g)
				"drag2":
					thing(h, ball, Vector3(0, 0, -0.6), Vector3.ZERO, Vector3.ONE * 0.85, glow([Color(1, 1, 1), c[0]], 0.7))
					spirit(h, "drag", 9.0, 1.0, false, Vector3(0.45, -0.62, 0.6), Vector3(0.0, PI / 2 + 1.15, 0), 0.52, glow(c, 0.45, true))
					for x in [-0.72, 0.74]: thing(h, zap, Vector3(x, -0.30, 0), Vector3(0, 0, -0.2 * signf(x)), Vector3(0.45 * signf(x), 0.60, 1), glow([Color(1, 1, 1), c[0]], 0.8))
				"lava1": spirit(h, "lava", 0.0, 0.0, false, Vector3(0.80, -1.75, 0), Vector3(0.05, PI / 2 + 0.45, 0), 0.74, g)
				"lava2":
					for x in [[0.25, -0.2, 0.95], [-0.62, 0.45, 0.42], [0.75, 0.70, 0.36]]:
						thing(h, ball, Vector3(x[0], x[1], 0), Vector3.ZERO, Vector3.ONE * x[2], glow([Color(1, 0.6, 0.2), Color(0.9, 0.12, 0)], 0.35))
						for j in 3: thing(h, rod, Vector3(x[0] + 0.22 * x[2] + 0.18 * x[2] * (j - 1), x[1] + 0.55 * x[2] - 0.12 * x[2] * (j - 1), -0.3), Vector3(0, 0, -0.75), Vector3(1.3, 1.1, 1.3) * x[2], g)
			await snap("res://assets/icons/sk_sv_%s%d.png" % [k, n], 160)
			h.free()
	get_tree().quit()
