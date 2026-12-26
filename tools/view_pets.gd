extends Node3D
## Pictures of the servants: --out=file --pet=a,b --pose=stand|run|fly|bite|roar --at=side|front|back
const Pet = preload("res://scripts/body/pet.gd")
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
var o := {"out": "/tmp/p.png", "pet": "", "pose": "stand", "at": "side", "rider": "0", "size": "3.6", "px": "0", "t": "0.9"}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		if q.size() > 1: o[q[0]] = q[1]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.17, 0.18, 0.27)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.84)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 5.0
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.7
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var L: Array = ["wolf", "qilin", "tiger", "horse", "pega", "sphinx", "drag", "bird", "lava"] if o.pet == "" else o.pet.split(",")
	var cols := 3 if L.size() > 4 else (2 if L.size() > 1 else 1)
	var W := float(o.size) * 1.45
	var H := float(o.size)
	var dir: Vector3 = {"side": Vector3(-6, 2.2, -5.0), "front": Vector3(-1.5, 1.6, -8), "back": Vector3(4, 3.0, 7), "top": Vector3(-3, 7, -3)}[o.at]
	cam.size = H * ceil(L.size() / float(cols))
	var bas := Basis.looking_at(-dir.normalized())
	cam.global_transform = Transform3D(bas, dir.normalized() * 30.0)
	sun.global_transform = Transform3D(Basis.looking_at((-dir.normalized() + Vector3(0.5, -0.9, 0.3)).normalized()), Vector3.ZERO)
	for i in L.size():
		var r = Pet.make(L[i])
		add_child(r)
		var c: int = i % cols
		var w: int = i / cols
		r.position = bas.x * (c - (cols - 1) * 0.5) * W - bas.y * (w - (ceil(L.size() / float(cols)) - 1) * 0.5) * H - bas.y * 1.05 + (Vector3.ZERO)
		var v := Vector2.ZERO
		match o.pose:
			"run": v = Vector2(0, 11)
			"walk": v = Vector2(0, 2.2)
			"fly":
				v = Vector2(0, 16)
				r.fly = 1.0
		for j in int(float(o.t) / 0.02): r.tick(0.02, v, 0.0)
		if o.pose == "bite":
			r.cut("x", 0.3)
			for j in 15: r.tick(0.02, v, 0.0)
		if o.pose == "roar":
			r.roar(1.0)
			for j in 25: r.tick(0.02, v, 0.0)
	get_viewport().mesh_lod_threshold = 0.0
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(o.out)
	get_tree().quit()
