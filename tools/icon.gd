extends Node3D
## The face on the app's icon, without a background: godot --resolution 1024x1024 res://tools/icon.tscn -- /tmp/face.png 21 (32 for the adaptive one)
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
func _ready() -> void:
	get_viewport().transparent_bg = true
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.66, 0.66, 0.85)
	e.environment.ambient_light_energy = 0.9
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.environment.tonemap_white = 5.0
	add_child(e)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.5, 0.7, 0)
	s.light_energy = 1.9
	add_child(s)
	var r := People.make("neera", "swift", "n", "l", {"iris": 7}, {"outfit": "zeus", "crown": "zeus", "back": "zeus"})
	add_child(r)
	var a := Actor.new(r, "swift")
	a.arm(false, true)
	for i in 20: a.tick(0.05, Vector2.ZERO, PI - 0.35)
	var c := Camera3D.new()
	c.fov = float(OS.get_cmdline_user_args()[1])
	add_child(c)
	c.current = true
	c.look_at_from_position(Vector3(0.09, 1.575, 1.62), Vector3(-0.055, 1.565, 0))
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
