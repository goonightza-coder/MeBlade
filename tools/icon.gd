extends Node3D
const Armor = preload("res://scripts/armor.gd")
const Arena = preload("res://scripts/arena.gd")
func _ready() -> void:
	add_child(Arena.new())
	var t = Armor.titan(); add_child(t)
	t.rotation.y = PI + 0.25
	var q: Dictionary = t.stand(); q.g = Vector3(0.10, 1.32, -0.42); q.d = Vector3(-0.62, 0.78, -0.05); q.e = Vector3(1, 0.6, -0.3); q.two = 1.0
	t.solve(q)
	var l := OmniLight3D.new(); l.position = Vector3(1.4, 2.2, 1.8); l.light_energy = 2.5; l.light_color = Color(0.75, 0.82, 1); add_child(l)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 32
	cam.look_at_from_position(Vector3(0.0, 1.55, 2.6), Vector3(0.0, 1.70, 0))
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/icon.png")
	get_tree().quit()
