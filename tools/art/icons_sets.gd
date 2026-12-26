extends Node3D
## Takes the pictures of the sets for the bag: weapons, shields, jewels, coats and the signs of the weapon skills -> assets/icons. Needs a screen, --resolution 512x512.
const Actor = preload("res://scripts/body/actor.gd")
const People = preload("res://scripts/body/people.gd")
const Sets = preload("res://scripts/play/sets.gd")
const Lit = preload("res://scripts/fx/arms.gd")
## the sign of a skill: mesh, turn, size, place
const SIGN := {"w_lion1": ["f_lion", Vector3(0.05, PI + 0.5, 0), 0.72], "w_lion2": ["sun", Vector3.ZERO, 1.0], "w_moth1": ["f_moth", Vector3(PI / 2, PI, 0.25), 0.92], "w_moth2": ["moths", Vector3(PI / 2, PI, 0), 0.5], "w_lotus1": ["f_lotus", Vector3(0.55, 0, 0), 0.88], "w_lotus2": ["petals", Vector3.ZERO, 0.9], "w_magma1": ["w_magma", Vector3(0, PI, 0.7), 0.92], "w_magma2": ["horns", Vector3.ZERO, 1.0],
	"w_tort1": ["f_shell", Vector3(0.5, 0.3, 0), 0.82], "w_tort2": ["f_snake", Vector3(0.1, PI + 0.5, 0), 0.66], "w_bird1": ["f_bird", Vector3(1.25, PI, 0), 0.42], "w_bird2": ["feathers", Vector3.ZERO, 0.8], "w_drag1": ["x_dragon", Vector3(0.05, PI + 0.75, 0), 0.75], "w_drag2": ["pearl", Vector3.ZERO, 1.0], "w_tiger1": ["f_claw", Vector3(0, PI, 0.1), 0.86], "w_tiger2": ["f_tiger", Vector3(0.05, PI + 0.45, 0), 0.72],
	"w_spear": ["w_spear_z", Vector3(0, PI, 0.75), 2.0], "w_sea": ["w_great_g", Vector3(0, PI, -0.6), 2.0], "w_khop": ["w_dagger_g", Vector3(0, PI, 0.5), 2.7], "w_wand1": ["w_wand", Vector3(0, PI, 0), 2.6], "w_hamm": ["w_sword_g", Vector3(0, PI, 0.6), 2.4], "w_gung": ["w_gungnir", Vector3(0, PI, -0.75), 2.0], "w_reap": ["w_staff_g", Vector3(0, PI, 0.35), 1.75], "w_fang1": ["f_skull", Vector3(0.05, PI + 0.3, 0), 1.45]}
var cam := Camera3D.new()
var env := Environment.new()

func snap(path: String, px: int) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(px, px, Image.INTERPOLATE_LANCZOS)
	im.save_png(path)

func own(n: String, dir := "sets") -> MeshInstance3D:
	var box: Array = People.info.box[n]
	return People._part("res://assets/%s/%s.res" % [dir, n], [People._mat("body", {"pal": People._pal_of(n, box[2]) if box.size() > 2 else People._pal}, 0.0014)])

func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = env
	get_viewport().transparent_bg = true
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.80)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, PI + 0.55, 0)
	sun.light_energy = 1.5
	add_child(sun)
	add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	People._ready_info()
	var want := OS.get_cmdline_user_args()
	var all := want.is_empty()
	cam.look_at_from_position(Vector3(0, 0, -8), Vector3.ZERO)
	if all or "arms" in want:
		for n in People.info.box:
			if People.info.box[n].size() < 4 or n.begins_with("f_"): continue
			var m := own(n)
			var h := Node3D.new()
			add_child(h)
			h.add_child(m)
			var q: Array = People.info.box[n]
			m.position = -(q[0] + q[1]) * 0.5
			var s: Vector3 = q[1] - q[0]
			if n.begins_with("j_") or n.begins_with("w_s_"):
				h.rotation = Vector3(-0.12, 0.28, 0)
				cam.size = maxf(s.x, s.y) * 1.12
			else: # slanting, the head where one sees it
				h.rotation = Vector3(0, 0.25, -0.70)
				cam.size = s.y * 0.80
				if s.y > 1.35: # only the better end of what is long
					cam.size = 1.05 if n != "w_magma" else 1.45
					m.position = Vector3(0, -(q[1].y - cam.size * 0.52), 0)
			await snap("res://assets/icons/%s.png" % n, 192)
			h.free()
	if all or "signs" in want:
		cam.look_at_from_position(Vector3(0, 0, 8), Vector3.ZERO)
		cam.size = 2.3
		for id in SIGN:
			var q: Array = SIGN[id]
			var c: Array = Lit.OF[id]
			var h := Node3D.new()
			add_child(h)
			var put := func(mesh: String, at: Vector3, turn: Vector3, s: float, inner := false) -> void:
				var m := MeshInstance3D.new()
				for d in ["sets", "arms", "gods"]:
					if ResourceLoader.exists("res://assets/%s/%s.res" % [d, mesh]): m.mesh = load("res://assets/%s/%s.res" % [d, mesh])
				var mt := StandardMaterial3D.new()
				mt.albedo_color = c[0].lerp(c[1], 0.25)
				mt.emission_enabled = true
				mt.emission = c[1].lerp(c[0], 0.35)
				mt.emission_energy_multiplier = 0.55
				mt.rim_enabled = true
				mt.metallic = 0.2
				mt.roughness = 0.45
				mt.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.material_override = mt
				var b := Basis.from_euler(turn) * Basis.from_scale(Vector3.ONE * s)
				m.transform = Transform3D(b, at)
				h.add_child(m)
			sun.rotation = Vector3(-0.6, 0.5, 0)
			var mid := func(n: String) -> Vector3: # brings the middle of a mesh to the middle of the picture
				var m: Mesh
				for d in ["sets", "arms", "gods"]:
					if ResourceLoader.exists("res://assets/%s/%s.res" % [d, n]): m = load("res://assets/%s/%s.res" % [d, n])
				var bx := m.get_aabb()
				var c0 := bx.position + bx.size * 0.5
				if n.begins_with("w_"): c0.y = bx.end.y - {"w_gungnir": 0.42, "w_spear_z": 0.42, "w_great_g": 0.40, "w_dagger_g": 0.36, "w_sword_g": 0.30, "w_staff_g": 0.42, "w_wand": 0.36}.get(n, bx.size.y * 0.5) # the better end
				return -(Basis.from_euler(q[1]) * c0) * float(q[2])
			match q[0]:
				"sun": put.call("f_lion", Vector3(0, 0, -0.4), Vector3(0, PI, 0), 0.95)
				"moths":
					for x in [[-0.45, 0.45, 0.5, 0.4], [0.45, 0.15, 0.62, -0.35], [-0.25, -0.55, 0.42, 0.15]]: put.call("f_moth", Vector3(x[0], x[1], 0), Vector3(PI / 2, PI, x[3]), x[2])
				"petals", "feathers":
					for x in [[-0.5, 0.3, 0.7], [0.0, 0.0, 0.7], [0.5, -0.3, 0.7]]: put.call("f_petal" if q[0] == "petals" else "f_feather", Vector3(x[0], x[1] * 1.2, 0), Vector3(-PI / 2 + 0.35, 0.7, 0), 1.25 if q[0] == "petals" else 1.0)
				"horns": put.call("w_magma", Vector3(0, -0.45, 0), Vector3(0, PI, 0), 3.6)
				"pearl":
					var b := MeshInstance3D.new()
					b.mesh = SphereMesh.new()
					var mt := StandardMaterial3D.new()
					mt.albedo_color = c[0]
					mt.emission_enabled = true
					mt.emission = c[1].lerp(c[0], 0.5)
					mt.rim_enabled = true
					b.material_override = mt
					b.scale = Vector3.ONE * 0.75
					h.add_child(b)
					put.call("f_snake", Vector3(0, -0.85, 0), Vector3(0.25, PI + 0.4, 0), 0.72)
				"x_dragon": put.call("f_dragon", Vector3(0.1, -0.2, 1.0), q[1], 1.05)
				_: put.call(q[0], mid.call(q[0]) if not q[0] in ["f_lion", "f_tiger", "f_bird"] else Vector3.ZERO, q[1], q[2])
			await snap("res://assets/icons/sk_%s.png" % id, 160)
			h.free()
	if all or "coats" in want:
		get_viewport().transparent_bg = false
		env.background_color = Color(0.10, 0.09, 0.22)
		sun.rotation = Vector3(-0.55, 0.65, 0)
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 40
		for s in Sets.SET:
			for c in ["tank", "swift", "mage", "great"]:
				var r: Node3D = People.make("kael", c, "c", s)
				add_child(r)
				var ac := Actor.new(r, c)
				ac.arm(false, true)
				for i in 20: ac.tick(0.05, Vector2.ZERO, 0.0)
				People.parts(r)[1].visible = false
				People.parts(r)[2].visible = false
				sun.rotation = Vector3(-0.55, PI + 0.5, 0)
				cam.look_at_from_position(Vector3(0.75, 1.25, -2.25), Vector3(0, 1.02, 0))
				await snap("res://assets/icons/coat_%s_%s.png" % [c, s], 192)
				r.free()
	get_tree().quit()
