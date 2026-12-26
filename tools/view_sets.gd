extends Node3D
## Pictures of the sets: --mode=arms|people|jewels --out=file --who=.. --set=..
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
var o := {"mode": "people", "out": "/tmp/v.png", "back": "0", "set": "", "whole": "1"}
const W := {"lion": ["tank", "lion", "s_lion"], "moth": ["swift", "moth", ""], "lotus": ["mage", "lotus", ""], "magma": ["great", "magma", ""], "tort": ["tank", "tort", "s_tort"], "bird": ["swift", "bird", ""], "drag": ["mage", "drag", ""], "tiger": ["great", "tiger", ""], "zeus": ["tank", "spear_z", "g"], "ra": ["mage", "wand", ""], "odin": ["tank", "g", "s_odin"], "death": ["swift", "fang", ""]}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		if q.size() > 1: o[q[0]] = q[1]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.84)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 5.0
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.55, PI + 0.6 if o.back == "0" else 0.6, 0)
	sun.light_energy = 1.8
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	People._ready_info()
	var s := -1.0 if o.back == "0" else 1.0
	var n := 0
	if o.mode == "light":
		cam.size = 9.0
		cam.look_at_from_position(Vector3(4, 5, -12), Vector3.ZERO)
		for w in ["f_dragon", "f_bird", "f_lion", "f_tiger", "f_snake", "f_shell", "f_claw", "f_hand"]:
			var m := People._part("res://assets/sets/%s.res" % w, [People._mat("body", {"pal": People._pal_of(w, People.info.box[w][2])}, 0.0014)])
			add_child(m)
			m.position = Vector3(5.5 - 3.4 * (n % 4), 2.0 - 4.0 * (n / 4), 0)
			n += 1
	elif o.mode == "arms":
		cam.size = 3.3
		cam.look_at_from_position(Vector3(0, 0, -6), Vector3.ZERO)
		var L := ["w_lion", "w_tort", "w_moth", "w_bird", "w_fang", "w_lotus", "w_drag", "w_wand", "w_magma", "w_tiger", "w_s_lion", "w_s_tort", "w_s_odin"]
		for w in L:
			var m := People._part("res://assets/sets/%s.res" % w, [People._mat("body", {"pal": People._pal_of(w, People.info.box[w][2])}, 0.0014)])
			add_child(m)
			m.position = Vector3(2.65 - n * 0.50, -0.35, 0) if n < 10 else Vector3(-2.35, 1.0 - (n - 10) * 1.0, 0)
			n += 1
	elif o.mode != "cards":
		var L: Array = W.keys() if o.set == "" else o.set.split(",")
		cam.size = 5.0 if L.size() > 6 else (2.6 if L.size() > 1 else 2.3)
		cam.look_at_from_position(Vector3(0.0, 1.35, 9.0 * s), Vector3(0, 1.10 if L.size() <= 6 else 1.10, 0))
		var P := ["kael", "lyra", "neera", "leon", "dorn", "mira", "aria", "shin", "rio", "rin", "leon", "lyra"]
		for k in L:
			var i: int = W.keys().find(k)
			var r: Node3D = People.make(P[i], W[k][0], W[k][1], k, {"shield": W[k][2], "whole": k if o.whole == "1" else ""})
			add_child(r)
			var ac := Actor.new(r, W[k][0])
			ac.arm(true, true)
			for j in 14: ac.tick(0.05, Vector2.ZERO, 0.0)
			var cols := 6 if L.size() > 6 else L.size()
			r.position = Vector3((n % cols - (cols - 1) * 0.5) * 1.5 * -s * -1.0 * (1.0 if s > 0 else 1.0), -2.45 * (n / cols) + (1.2 if L.size() > 6 else 0.0), 0)
			r.rotation.y = float(o.get("turn", "0.35")) * (1.0 if s > 0 else 1.0)
			n += 1
	if o.mode == "cards": # one picture of each set: --out=/tmp/card
		for c in get_children(): if c is Node3D and c.has_meta("arms"): c.queue_free()
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 30
		cam.look_at_from_position(Vector3(0, 1.45, -5.6), Vector3(0, 1.22, 0))
		var P := ["kael", "lyra", "neera", "leon", "dorn", "mira", "aria", "shin", "rio", "rin", "leon", "lyra"]
		for k in W:
			e.background_color = Color(People.Sets.SET[k].col[4]).darkened(0.86).lerp(Color(0.05, 0.05, 0.10), 0.35)
			var r: Node3D = People.make(P[n], W[k][0], W[k][1], k, {"shield": W[k][2], "whole": k})
			add_child(r)
			var ac := Actor.new(r, W[k][0])
			ac.arm(true, true)
			for j in 14: ac.tick(0.05, Vector2.ZERO, 0.0)
			r.rotation.y = 0.30
			for i in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%02d_%s.png" % [o.out, n, k])
			r.free()
			n += 1
		get_tree().quit()
		return
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(o.out)
	get_tree().quit()
