extends Node3D
## Pictures for the bag: the flying arms, the clothes of the schools and the signs of their skills -> assets/icons. Needs a screen, --resolution 512x512.
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
const Swarm = preload("res://scripts/fx/swarm.gd")
var cam := Camera3D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
func snap(path: String, px: int) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(px, px, Image.INTERPOLATE_LANCZOS)
	im.save_png("res://assets/icons/%s.png" % path)
## [mesh, place, turn about the eye, size]
func sign_of(id: String) -> Array:
	var o := []
	var wheel := func(k: String, n: int, r: float, s: float, from := 0.0, arc := TAU, inward := false, z := 0.0) -> void:
		for i in n:
			var a: float = from + arc * (i / float(n) if arc >= TAU else i / (n - 1.0))
			o.append([k, Vector3(sin(a) * r, cos(a) * r, z + 0.01 * i), -a + (PI if inward else 0.0), s])
	match id:
		"w_jade1":
			for i in 6: o.append(["jade", Vector3(-0.72 + 0.26 * i, -0.62 + 0.10 * i + 0.24 * sin(i * 1.4), 0.05 * i), -0.75 - 0.10 * i, 0.98])
		"w_jade2": wheel.call("jade", 8, 0.34, 0.66)
		"w_star1":
			for i in 3: o.append(["star", Vector3(-0.62 + 0.62 * i, [0.62, 0.98, 0.72][i], 0.1 * i), PI, 0.92])
		"w_star2": wheel.call("star", 7, 1.06, 0.60, 0.0, TAU, true)
		"w_qin1": o.append(["qin", Vector3(0, -0.05, 0), -0.7, 1.75])
		"w_qin2":
			o.append(["qin", Vector3(0, -0.30, 0), -PI / 2, 1.55])
			for i in 5: o.append(["ice", Vector3(-0.7 + 0.35 * i, 0.02, -0.2), 0.36 - 0.18 * i, 0.62])
		"w_ink1":
			for i in 11:
				var u := i / 10.0
				o.append(["ink", Vector3(sin(u * 5.4) * 0.52 * (1.1 - 0.3 * u), 0.90 - 1.75 * u, 0.02 * i), cos(u * 5.4) * 1.25 + PI * 0.12, 0.42 + 0.22 * (1.0 - u)])
		"w_ink2": wheel.call("ink", 9, 0.22, 0.50)
		"w_sickle1": o.append(["sickle", Vector3(-0.35, -0.42, 0), -0.35, 1.95])
		"w_sickle2": wheel.call("sickle", 4, 0.20, 1.25)
		"w_ice1": wheel.call("ice", 7, 0.10, 0.92, -1.25, 2.5)
		"w_ice2":
			for i in 3: o.append(["ice", Vector3(-0.68 + 0.42 * i, -0.18 - 0.36 * i, 0.1 * i), -0.80, 0.98])
		"w_umb1": o.append(["umbo", Vector3.ZERO, 0.0, 1.70, true])
		"w_umb2":
			o.append(["umbo", Vector3(0, 0.55, 0), 0.0, 1.55, false])
			for i in 5: o.append(["jade", Vector3(-0.72 + 0.36 * i, -0.45 - 0.16 * (i % 2), 0.2), PI, 0.36])
		"w_flame1":
			for sg in [-1.0, 1.0]:
				for i in 6: o.append(["flame", Vector3(sg * 0.10, -0.40 + 0.03 * i, 0.02 * i), -sg * (0.42 + 0.30 * i), 1.46 - 0.12 * i])
		"w_flame2":
			for i in 4: o.append(["flame", Vector3(-0.72 + 0.48 * i, 0.55 - 0.18 * (i % 2), 0.05 * i), PI + 0.2, 1.25])
		"w_fan1": wheel.call("fan", 5, 0.32, 1.15, -1.15, 2.3)
		"w_fan2": o.append(["fan", Vector3(0, -0.42, 0), -0.12, 2.35])
		"w_sun1": wheel.call("sun", 12, 0.24, 0.72)
		"w_sun2":
			for i in 5: o.append(["sun", Vector3(-0.84 + 0.42 * i, 0.60 - 0.30 * absf(i - 2.0), 0.02 * i), PI, 0.92])
		"w_ring1": o.append(["ring", Vector3(0, -0.70, 0), 0.0, 2.55])
		"w_ring2":
			for i in 3:
				var a := TAU * i / 3.0
				o.append(["ring", Vector3(sin(a) * 0.52, cos(a) * 0.52 - 0.36, 0.05 * i), 0.0, 1.30])
		"w_storm1":
			for i in 4: o.append(["storm", Vector3(-0.72 + 0.46 * i, 0.34 + 0.22 * (i % 2), 0.05 * i), PI + 0.16, 0.98])
		"w_storm2": o.append(["storm", Vector3(-0.42, -0.42, 0), -PI / 4, 1.55])
		"w_bell1": o.append(["bell", Vector3(0, 0.98, 0), PI, 2.05])
		"w_bell2":
			for i in 3: o.append(["bell", Vector3(-0.62 + 0.62 * i, [0.50, 0.92, 0.50][i], 0.2 * (i % 2)), PI, 1.10])
		"w_brush1": o.append(["brush", Vector3(-0.05, 0.10, 0), PI - 0.75, 1.10])
		"w_brush2":
			for x in [[-0.42, 0.45, 0.30], [0.42, 0.02, 0.36], [-0.32, -0.55, 0.26]]: o.append(["bird", Vector3(x[0], x[1], 0), 0.2, x[2]])
	return o
func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = env
	get_viewport().transparent_bg = true
	get_viewport().msaa_3d = Viewport.MSAA_4X
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.70, 0.86)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	add_child(e)
	sun.rotation = Vector3(-0.6, PI + 0.55, 0)
	sun.light_energy = 1.7
	add_child(sun)
	add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	People._ready_info()
	var want := OS.get_cmdline_user_args()
	cam.look_at_from_position(Vector3(0, 0, -8), Vector3.ZERO)
	if want.is_empty() or "arms" in want:
		for k in ["jade", "star", "qin", "ink", "sickle", "ice", "umb", "flame", "fan", "sun", "ring", "storm", "bell", "brush"]:
			var q: Array = People.info.box["w_" + k]
			var h := Node3D.new()
			add_child(h)
			var m := People._part("res://assets/robes/w_%s.res" % k, [People.painted("w_" + k)])
			h.add_child(m)
			var s: Vector3 = q[1] - q[0]
			m.position = -(q[0] + q[1]) * 0.5
			var flat: bool = k in ["fan", "ring", "bell", "sickle"]
			h.rotation = Vector3(-0.10, 0.25, 0.0 if flat else -0.70)
			if k == "bell": h.rotation = Vector3(0.15, 0.3, PI)
			cam.size = maxf(s.x, s.y) * (1.10 if flat else 0.86)
			if s.y > 1.5:
				cam.size = 1.30
				m.position.y = -(q[1].y - cam.size * 0.52)
			await snap("w_" + k, 192)
			h.free()
	if want.is_empty() or "signs" in want:
		cam.look_at_from_position(Vector3(0, 0, -8), Vector3.ZERO)
		cam.size = 2.3
		for id in Swarm.OF:
			var c: Array = Swarm.OF[id] if not id.begins_with("w_brush") else [Color(0.98, 0.92, 0.80), Color(0.62, 0.52, 0.38)]
			var h := Node3D.new()
			add_child(h)
			for q in sign_of(id):
				var m := MeshInstance3D.new()
				m.mesh = Swarm.form(q[0]) if q[0] != "bird" else load("res://assets/sets/f_bird.res")
				var mt := StandardMaterial3D.new()
				var tex: String = "res://assets/robes/w_%s_c.png" % q[0]
				if q[0] != "bird":
					mt.albedo_texture = load(tex)
					mt.emission_texture = load(tex)
				mt.albedo_color = c[0].lerp(c[1], 0.12)
				mt.emission_enabled = true
				mt.emission = c[1].lerp(c[0], 0.45)
				mt.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY if q[0] != "bird" else BaseMaterial3D.EMISSION_OP_ADD
				mt.emission_energy_multiplier = 0.95 if q[0] != "bird" else 0.45
				mt.rim_enabled = true
				mt.roughness = 0.45
				mt.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.material_override = mt
				# the eye looks from -z: x runs to the left there
				var b := Basis(Vector3(0, 0, 1), -float(q[2])) * Basis.from_scale(Vector3.ONE * float(q[3]))
				if q.size() > 4: b = (Basis(Vector3.RIGHT, -PI / 2) if q[4] else Basis(Vector3.RIGHT, 0.45)) * Basis.from_scale(Vector3.ONE * float(q[3]))
				if q[0] == "bird": b = Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, -1.05) * Basis.from_scale(Vector3.ONE * float(q[3]))
				m.transform = Transform3D(b, Vector3(-q[1].x, q[1].y, -q[1].z))
				h.add_child(m)
			await snap("sk_" + id, 160)
			h.free()
	if want.is_empty() or "coats" in want:
		get_viewport().transparent_bg = false
		env.background_color = Color(0.10, 0.09, 0.22)
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 40
		for s in Swarm.AURA:
			var r: Node3D = People.make({"cloud": "shin", "fiend": "kael", "lily": "neera", "phoen": "rin", "shade": "mira", "roam": "rio"}[s], "mage", "c", s)
			add_child(r)
			var ac := Actor.new(r, "tank")
			ac.arm(false, true)
			for i in 20: ac.tick(0.05, Vector2.ZERO, 0.0)
			for m in r.get_meta("arms"): m.visible = false
			cam.look_at_from_position(Vector3(0.62, 1.42, -2.45), Vector3(0, 1.22, 0))
			await snap("coat_all_" + s, 192)
			r.free()
	get_tree().quit()
