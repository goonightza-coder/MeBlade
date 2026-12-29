extends Node3D
## Pictures of the nano machines on people: --out=file --kind=a,b --who=kael --clip=Sword_Idle --t=1 --k=1 --at=front|back|side --wing=1 --wear=1
const Suit = preload("res://scripts/body/suit.gd")
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
var o := {"out": "/tmp/n.png", "kind": "rose,flare,demon,volt", "who": "kael", "cls": "own", "clip": "", "t": "1.0", "k": "1", "at": "front", "wing": "1", "size": "2.5", "cols": "6", "ride": "", "run": "0", "bare": "0", "wear": "1", "coat": "r", "bust": "0"}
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
	var L: Array = o.kind.split(",")
	var who: Array = o.who.split(",")
	var ks: Array = o.k.split(",")
	var ts: Array = o.t.split(",")
	var n := maxi(maxi(L.size(), who.size()), maxi(ks.size(), ts.size()))
	var cols := mini(int(o.cols), n)
	var H := float(o.size)
	var rows := ceili(n / float(cols))
	cam.size = H * rows
	var W: float = cam.size * get_viewport().get_visible_rect().size.aspect() / cols
	var dir: Vector3 = {"front": Vector3(-2.2, 1.0, -8), "back": Vector3(3, 1.6, 7), "side": Vector3(-8, 0.8, -0.5), "ahead": Vector3(0, 0.2, -8)}[o.at]
	var bas := Basis.looking_at(-dir.normalized())
	cam.global_transform = Transform3D(bas, dir.normalized() * 30.0)
	sun.global_transform = Transform3D(Basis.looking_at((-dir.normalized() + Vector3(0.5, -0.9, 0.3)).normalized()), Vector3.ZERO)
	for i in n:
		var w: String = who[i % who.size()]
		var r := People.make(w, o.cls if o.cls != "own" else ["tank", "great", "mage", "swift"][i % 4], "n_" + L[i % L.size()], (o.coat.split(",") as Array)[i % o.coat.split(",").size()], {})
		add_child(r)
		var ac := Actor.new(r, o.cls if o.cls != "own" else ["tank", "great", "mage", "swift"][i % 4])
		ac.arm(o.bare == "0", true)
		if o.wear == "1":
			Suit.put(r, L[i % L.size()], true)
			r.get_meta("nano").k = float(ks[i % ks.size()])
			r.get_meta("nano").to = r.get_meta("nano").k
			for j in 50: Suit.step(r, 0.03)
		if o.wing == "1":
			Suit.wings(r, L[i % L.size()], true)
			for j in 40: Suit.beat(r, 0.03, 0.3, o.ride != "")
		if o.ride != "": 
			ac.ride(true, {"pose": o.ride})
			ac.stance.w = 1.0
			ac.air = Vector3(0.8, 0, 0)
		if o.clip != "": r.play_clip(o.clip, true, 1.0, 0.0, 30.0)
		for j in int(float(ts[i % ts.size()]) / 0.02):
			if o.clip != "": r.advance(0.02)
			else: ac.tick(0.02, Vector2(0, float(o.run)), 0.0)
		r.position = bas.x * ((i % cols) - (cols - 1) * 0.5) * W - bas.y * ((i / cols) - (rows - 1) * 0.5) * H - Vector3(0, 1.08, 0)
	get_viewport().mesh_lod_threshold = 0.0
	if o.bust != "0": # a card: the upper half on nothing; 2: the weapon alone, for the bag
		e.background_color = Color(0, 0, 0, 0)
		get_viewport().transparent_bg = true
		cam.size = 1.75
		cam.global_transform = Transform3D(bas, Vector3(-0.02, 0.62, 0) + dir.normalized() * 30.0)
		if o.bust == "2":
			for c in get_children(): if c is People.Rig: c.queue_free()
			var cls: String = {"rose": "tank", "flare": "great", "demon": "mage", "volt": "swift"}[L[0]]
			for i in (2 if cls == "swift" else 1):
				var m := Suit.arm(L[0])
				add_child(m)
				var box := m.mesh.get_aabb()
				var tilt := Basis(Vector3.BACK, [-0.72, 0.72][i]) * Basis(Vector3.UP, PI)
				m.transform = Transform3D(tilt, -(tilt * box.get_center()) + Vector3(0, 0, 0.1 * i))
			cam.size = 1.16
			cam.global_transform = Transform3D(Basis(Vector3.UP, 0), Vector3(0, 0, 20))
			sun.rotation = Vector3(-0.5, 0.5, 0)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(o.out)
	get_tree().quit()
