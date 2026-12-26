extends Node3D
## Pictures of the clothes of the schools: --out --who=a,b --coat=a,b --cls=a,b --clip= --yaw= --arm=
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
const Flock = preload("res://scripts/fx/flock.gd")
var o := {"out": "/tmp/v.png", "who": "kael", "coat": "sword", "cls": "tank", "yaw": "0.3", "ride": "", "walk": "0", "size": "2.35", "arm": "l", "y": "1.05", "t": "0.8", "cut": ""}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		if q.size() > 1: o[q[0]] = q[1]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.22, 0.24, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.84)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 5.0
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.60, PI + 0.65, 0)
	sun.light_energy = 1.8
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(o.size)
	cam.look_at_from_position(Vector3(0, float(o.y) + 0.25, -9), Vector3(0, float(o.y), 0))
	cam.current = true
	get_viewport().mesh_lod_threshold = 0.0
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var W: PackedStringArray = o.who.split(",")
	var C: PackedStringArray = o.coat.split(",")
	var K: PackedStringArray = o.cls.split(",")
	var Y: PackedStringArray = o.yaw.split(",")
	var A: PackedStringArray = o.arm.split(",")
	var n := maxi(maxi(W.size(), C.size()), Y.size())
	for i in n:
		var c := K[i % K.size()]
		var r: Node3D = People.make(W[i % W.size()], c, A[i % A.size()] if o.arm != "0" else "l", C[i % C.size()], {})
		add_child(r)
		var ac := Actor.new(r, c)
		ac.arm(o.arm != "0", true)
		if o.ride != "":
			ac.ride(true, {"pose": o.ride})
			ac.stance.w = 1.0
			ac.air = Vector3(0.8, 0, 0)
		if o.cut != "": ac.cut(o.cut, 0.3)
		for j in int(float(o.t) / 0.02): ac.tick(0.02, Vector2(0, float(o.walk)), 0.0)
		if o.arm == "0":
			for m in r.get_meta("arms"): m.visible = false
		r.rotation.y = float(Y[i % Y.size()])
		r.position.x = -(i - (n - 1) * 0.5) * float(o.get("gap", "1.45"))
		if o.has("float") and r.get_meta("swarm", "") != "": # with the arms that hang round him
			var q := Flock.new(r.get_meta("swarm"), self)
			q.t = float(o.float)
			for j in 40: q.tick(0.02, r.position, r.rotation.y, 1.0, true)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(o.out)
	get_tree().quit()
