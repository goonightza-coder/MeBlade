extends Node3D
const Armor = preload("res://scripts/armor.gd")
const Arena = preload("res://scripts/arena.gd")
var cam := Camera3D.new()
func _ready() -> void:
	add_child(Arena.new())
	var h = Armor.hero()
	var t = Armor.titan()
	add_child(h); add_child(t); add_child(cam)
	h.position = Vector3(-0.35, 0, 1.0)
	t.position = Vector3(0, 0, -1.55); t.rotation.y = PI; t.scale = Vector3.ONE * 1.32
	var p: Dictionary = h.stand()
	h.solve(p)
	var q: Dictionary = t.stand()
	q.two = 1.0; q.g = Vector3(0.18, 1.06, -0.34); q.d = Vector3(-0.25, 0.85, -0.45)
	t.solve(q)
	cam.current = true
	var shots := [[Vector3(0.95, 1.95, 3.7), Vector3(0.0, 1.35, -1.0), 50.0], [Vector3(0.3, 1.7, 0.7), Vector3(0, 1.65, -1.5), 60.0], [Vector3(-1.8, 1.3, -0.4), Vector3(-0.35, 1.05, 1.0), 55.0], [Vector3(6, 4, 7.5), Vector3(0, 1.5, -3), 60.0]]
	for i in shots.size():
		cam.look_at_from_position(shots[i][0], shots[i][1]); cam.fov = shots[i][2]
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/s%d.jpg" % i)
	print("tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
