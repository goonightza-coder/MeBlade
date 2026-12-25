extends Node3D
## Takes the portraits of the ten people: assets/people/icon_<name>.png. Needs a screen (xvfb), --resolution 512x512.
const Actor = preload("res://scripts/body/actor.gd")
const People = preload("res://scripts/body/people.gd")

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	get_viewport().transparent_bg = false
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.10, 0.09, 0.22)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.62, 0.80)
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.55, 0.65, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 14.5
	add_child(cam)
	cam.current = true
	for w in People.WHO:
		var r: Node3D = People.make(w, "swift", "n")
		add_child(r)
		var ac := Actor.new(r, "swift")
		ac.arm(false, true)
		for i in 20:
			ac.tick(0.05, Vector2.ZERO, 0.0)
			await get_tree().process_frame
		var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
		var b := sk.find_bone("head")
		var h: Vector3 = (sk.global_transform * sk.get_bone_global_pose(b)).origin + Vector3(0, 0.09, 0)
		var f := 1.0 if arg_back() else -1.0
		cam.look_at_from_position(h + Vector3(0.40, 0.02, 1.35 * f), h)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(160, 160, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://assets/people/icon_%s.png" % w)
		r.free()
	# the coats in all five trimmings, seen from the front
	cam.fov = 38
	for c in ["tank", "swift", "mage", "great"]:
		for g in ["c", "r", "l", "n", "g"]:
			var r: Node3D = People.make("kael", c, "c", g)
			add_child(r)
			var ac := Actor.new(r, c)
			ac.arm(false, true)
			for i in 20:
				ac.tick(0.05, Vector2.ZERO, 0.0)
			People.parts(r)[1].visible = false
			People.parts(r)[2].visible = false
			cam.look_at_from_position(Vector3(0.75, 1.15, -2.25), Vector3(0, 0.98, 0))
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.resize(192, 192, Image.INTERPOLATE_LANCZOS)
			im.save_png("res://assets/icons/coat_%s_%s.png" % [c, g])
			r.free()
	get_tree().quit()

func arg_back() -> bool:
	return "--back" in OS.get_cmdline_user_args()
