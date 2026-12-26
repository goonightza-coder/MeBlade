extends Node3D
## Shows figures side by side: -- --out=/tmp/x.png a b c  (names of foes, or @who:class:weapon:coat:relic for a person); --turn=radians --clip=name --t=seconds
const Rig = preload("res://scripts/body/rig.gd")
const Stray = preload("res://scripts/body/stray.gd")
const People = preload("res://scripts/body/people.gd")
func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.17, 0.18, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.80)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 5.0
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.15
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.55, 0)
	sun.light_energy = 1.9
	add_child(sun)
	var names := []
	var arg := {"turn": "0", "clip": "Sword_Idle", "t": "0.4", "gap": "1.3", "cols": "7", "zoom": "1"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var q := a.trim_prefix("--").split("=")
			arg[q[0]] = q[1]
		else: names.append(a)
	var cols := int(arg.cols)
	var rows := ceili(names.size() / float(cols))
	var gap := float(arg.gap)
	for i in names.size():
		var p := Vector3((i % cols - (mini(names.size(), cols) - 1) * 0.5) * gap, -(i / cols) * 2.35 * float(arg.zoom), 0)
		var n: String = names[i]
		var r: Node3D
		var st: Object
		if n.begins_with("@"):
			var q := n.substr(1).split(":")
			var god := {}
			if q.size() > 4 and q[4] != "": god = preload("res://scripts/play/skills.gd").RELIC[q[4]][1]
			var own := {}
			if q.size() > 5: own = str_to_var(q[5].replace(";", ":"))
			r = People.make(q[0], q[1], q[2], q[3], own, god)
			(r as Rig).staff = 1.0 if q[1] == "mage" else 0.0
			(r as Rig).carry(People.POSE.get(q[1], []), true)
		elif n.begins_with("x_") or n.contains("+"):
			var q := n.split("+")
			r = People.foe(q[0])
			for x in q.slice(1):
				var b := People._part("res://assets/people/f_%s.res" % x, [People._body])
				People._wear(r, b, People.info.body["f_" + x].bind)
		else: r = People.foe(n)
		add_child(r)
		r.position = p
		r.rotation.y = float(arg.turn) + PI
		if r is Rig and r._names.has("pelvis"):
			r.play_clip(arg.clip, true, 1.0, 0.0)
			for k in 20: r.advance(0.05)
			r.play_clip(arg.clip, true, 1.0, float(arg.t))
			for k in 3: r.advance(0.02)
		else:
			st = Stray.new(r, n)
			var T := float(arg.t)
			for k in 20: st.tick(0.05, Vector2(0, float(arg.get("v", "0"))), float(arg.turn) + PI)
			if arg.has("cut"):
				st.cut(arg.cut, 0.5)
				for k in int(T * 30): st.tick(1.0 / 30, Vector2.ZERO, float(arg.turn) + PI)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 2.35 * float(arg.zoom)
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.1 * float(arg.zoom) - (rows - 1) * 1.175 * float(arg.zoom) + 1.6, 6), Vector3(0, 1.1 * float(arg.zoom) - (rows - 1) * 1.175 * float(arg.zoom), 0))
	if arg.has("y"): cam.position.y = float(arg.y) # close to the faces
	if arg.has("y"): cam.rotation.x = -0.1
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arg.out)
	get_tree().quit()
