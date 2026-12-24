extends Node3D
const Fight = preload("res://scripts/fight.gd")
const Armor = preload("res://scripts/armor.gd")
const Arena = preload("res://scripts/arena.gd")
const Hud = preload("res://scripts/hud.gd")
const Rig = preload("res://scripts/rig.gd")
enum M { MENU, INTRO, FIGHT, PAUSE, WIN, LOSE }
const SCALE := {"guard": 1.32, "frost": 1.12}

var mode := M.MENU
var fight: Fight
var arena: Arena
var hero: Rig
var rigs := {"guard": [], "frost": []} # built once, reused in every stage
var foes: Array[Rig] = [] # same order as fight.foes
var marks: Array[MeshInstance3D] = []
var hud: Hud
var cam := Camera3D.new()
var sv := {"lvl": 1, "xp": 0, "foe": 1, "gen": 1, "wins": 0, "diff": 1, "arrow": true, "sound": true, "music": true, "vib": true, "hq": true, "seen": {}}
var save_path := "user://save.cfg"
var mt := 0.0 # real seconds in this mode
var shake := 0.0
var stop_t := 0.0
var slow_t := 0.0
var slow_v := 1.0
var lesson := ""
var lesson_t := 0.0
var touches := {}
var joy := Vector2.ZERO # screen direction, y down, length 0..1
var joy_at := Vector2.ZERO
var joy_on := false
var walked := 0.0
var result := {}
var cam_yaw := 0.0
var cam_p := Vector3(0, 3, 6)
var cam_l := Vector3(0, 1.5, -2)
var foot := 0
# fx
var trails := []
var sparks: Array[GPUParticles3D] = []
var si := 0
var embers: GPUParticles3D
var blaze: GPUParticles3D
var motes: GPUParticles3D
var flash := OmniLight3D.new()
var star: MeshInstance3D
var ring: MeshInstance3D
var bolt: MeshInstance3D
var wave_node: MeshInstance3D
var dome: MeshInstance3D
var puff: GPUParticles3D
var music := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var snd := {}
var voices: Array[AudioStreamPlayer] = []
var vi := 0

func _ready() -> void:
	load_save()
	arena = Arena.new()
	add_child(arena)
	hero = Armor.hero()
	add_child(hero)
	cam.far = 200.0
	cam.near = 0.08
	cam.fov = 52.0
	add_child(cam)
	cam.current = true
	_make_fx()
	_make_audio()
	for i in 3:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		m.mesh = pm
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/reach.gdshader")
		m.material_override = sm
		m.visible = false
		add_child(m)
		marks.append(m)
	_rig("guard", 0)
	_rig("frost", 0)
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Hud.new()
	hud.main = self
	cl.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_settings()
	to_menu()

func _rig(kind: String, n: int) -> Rig:
	while rigs[kind].size() <= n:
		var r: Rig = Armor.titan() if kind == "guard" else Armor.frost()
		r.set_meta("kind", kind)
		r.scale = Vector3.ONE * SCALE[kind]
		add_child(r)
		rigs[kind].append(r)
		_add_trail(r, Color(1.0, 0.45, 0.16) if kind == "guard" else Color(0.35, 0.65, 1.0))
	return rigs[kind][n]

# ---------------------------------------------------------------- save and settings
func load_save() -> void:
	var c := ConfigFile.new()
	if c.load(save_path) == OK:
		for k in sv:
			sv[k] = c.get_value("s", k, sv[k])

func store() -> void:
	var c := ConfigFile.new()
	for k in sv:
		c.set_value("s", k, sv[k])
	c.save(save_path)

func apply_settings() -> void:
	AudioServer.set_bus_mute(0, false)
	music.volume_db = -11.0 if sv.music else -80.0
	wind.volume_db = -20.0 if sv.sound else -80.0
	get_viewport().scaling_3d_scale = 0.9 if sv.hq else 0.62
	arena.sun.shadow_enabled = true
	arena.env.glow_enabled = true

func buzz(ms: int) -> void:
	if sv.vib:
		Input.vibrate_handheld(ms)

# ---------------------------------------------------------------- modes
func set_mode(m: int) -> void:
	mode = m
	mt = 0.0
	touches.clear()
	joy = Vector2.ZERO
	joy_on = false

func _place(r: Rig, p: Vector2, y: float) -> void:
	r.position = Vector3(p.x, 0, p.y)
	r.rotation = Vector3(0, y, 0)
	r.step_v = Vector2.ZERO
	r.visible = true

func _clear() -> void:
	Engine.time_scale = 1.0
	for k in rigs:
		for r in rigs[k]:
			r.visible = false
			set_heat(1.0, r)
	for m in marks:
		m.visible = false
	foes.clear()
	dome.visible = false
	wave_node.visible = false
	arena.rune.emission_energy_multiplier = 0.0
	arena.env.ambient_light_energy = 0.62
	lesson = ""
	stop_t = 0.0
	slow_t = 0.0

func to_menu() -> void:
	_clear()
	fight = null
	_place(hero, Vector2(-0.42, 0.95), 0.0)
	hero.play(_h_idle, 0.0)
	var g := _rig("guard", 0)
	_place(g, Vector2(0.12, -1.55), PI)
	g.play(_f_idle.bind(g), 0.0)
	set_mode(M.MENU)

func start_stage() -> void:
	_clear()
	fight = Fight.new()
	fight.setup(sv.lvl, sv.foe, sv.diff)
	fight.rng.randomize()
	fight.ev.connect(_on_ev)
	result = {}
	walked = 0.0
	var n := {"guard": 0, "frost": 0}
	for f in fight.foes:
		var r := _rig(f.kind, n[f.kind])
		n[f.kind] += 1
		foes.append(r)
		_place(r, f.pos, f.yaw)
		r.play(_f_idle.bind(r), 0.0)
	_place(hero, fight.pos, 0.0)
	hero.play(_h_idle, 0.0)
	cam_yaw = 0.0
	set_mode(M.INTRO)
	play("roar", -4.0, 0.9)

func pause() -> void:
	if mode == M.FIGHT:
		set_mode(M.PAUSE)
		Engine.time_scale = 1.0

func resume() -> void:
	set_mode(M.FIGHT)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == M.FIGHT:
			pause()
		elif mode == M.PAUSE:
			resume()
		elif mode == M.MENU:
			if hud.page == "":
				get_tree().quit()
			hud.page = ""
		elif mode != M.INTRO:
			to_menu()
	elif w == NOTIFICATION_APPLICATION_PAUSED and fight:
		pause()

func press(id: String) -> void:
	play("tap", -6.0)
	match id:
		"play", "again":
			start_stage()
		"resume":
			resume()
		"menu":
			to_menu()
		"settings", "help", "credits":
			hud.page = id
		"back":
			hud.page = ""
		"diff":
			sv.diff = (sv.diff + 1) % 3
		"arrow", "sound", "music", "vib", "hq":
			sv[id] = not sv[id]
		"replay":
			sv.seen = {}
			hud.toast("เปิดบทสอนใหม่แล้ว")
	apply_settings()
	store()

# ---------------------------------------------------------------- frame
func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	mt += real
	if mode == M.PAUSE:
		hud.queue_redraw()
		return
	stop_t -= real
	slow_t -= real
	var ts := 1.0
	if slow_t > 0.0:
		ts = slow_v
	if stop_t > 0.0:
		ts = 0.05
	if mode == M.FIGHT:
		ts = minf(ts, _lesson_scale(real))
		fight.move = Vector2(joy.x, joy.y).rotated(-cam_yaw)
		var p0 := fight.pos
		fight.step(dt)
		walked += fight.pos.distance_to(p0)
		if walked > 1.2:
			learned("move")
	elif mode == M.INTRO and mt > 2.6:
		set_mode(M.FIGHT)
		fight.begin()
		teach("move")
	Engine.time_scale = ts
	if fight:
		_sync(dt)
	hero.advance(dt)
	for k in rigs:
		for r in rigs[k]:
			if r.visible:
				r.advance(dt)
	_trail(dt)
	_camera(dt, real)
	flash.light_energy = maxf(0.0, flash.light_energy - dt * 34.0)
	for q in [star, ring]:
		if q.visible:
			var k: float = q.get_meta("t") + dt / q.get_meta("d")
			q.set_meta("t", k)
			q.scale = Vector3.ONE * lerpf(q.get_meta("a"), q.get_meta("b"), sqrt(k))
			q.mesh.material.albedo_color.a = (1.0 - k)
			q.visible = k < 1.0
	if bolt.visible:
		bolt.set_meta("t", bolt.get_meta("t") - dt)
		bolt.visible = bolt.get_meta("t") > 0.0 and int(bolt.get_meta("t") * 30.0) % 3 != 1
	hud.queue_redraw()

## Copies places from the rules to the figures, and gives the legs their speed.
func _sync(dt: float) -> void:
	var over := mode == M.WIN or mode == M.LOSE
	hero.position = Vector3(fight.pos.x, 0, fight.pos.y)
	hero.rotation.y = lerp_angle(hero.rotation.y, fight.yaw, 1.0 - exp(-dt * 22.0))
	var v := Vector2.ZERO if over or fight.dash_t >= 0.0 or fight.rush else fight.vel
	hero.step_v = _local(v, hero.rotation.y)
	var ph := int(hero.phase / PI)
	if ph != foot and hero.stride > 0.5:
		foot = ph
		play("step", -17.0, 1.7)
	for i in foes.size():
		var f: Fight.Foe = fight.foes[i]
		var r := foes[i]
		r.position.x = f.pos.x
		r.position.z = f.pos.y
		if f.alive():
			r.rotation.y = f.yaw
		r.step_v = Vector2.ZERO if over or not f.alive() or f.st in [Fight.S.BROKEN, Fight.S.ROAR] else _local(f.vel, f.yaw) / r.scale.x
		var m := marks[i]
		var up := f.st in [Fight.S.WIND, Fight.S.STRIKE] and not over
		var sm: ShaderMaterial = m.material_override
		var a := move_toward(sm.get_shader_parameter("a") if sm.get_shader_parameter("a") != null else 0.0, 0.9 if up else 0.0, dt * 6.0)
		sm.set_shader_parameter("a", a)
		m.visible = a > 0.01
		if up:
			m.position = Vector3(f.pos.x, 0.035, f.pos.y)
			m.rotation.y = f.yaw
			m.scale = Vector3.ONE * fight.reach(f)
			sm.set_shader_parameter("arc", fight.arc(f))
			sm.set_shader_parameter("col", Color(1.0, 0.12, 0.06) if f.heavy() else Color(1.0, 0.66, 0.25))
			sm.set_shader_parameter("fill", clampf(1.0 - f.tti() / maxf(f.dur + Fight.STRIKE_T, 0.1), 0.0, 1.0) if f.st == Fight.S.WIND else 1.0)
	wave_node.visible = not fight.waves.is_empty()
	if wave_node.visible:
		var w: Dictionary = fight.waves[0]
		wave_node.position = Vector3(w.pos.x, 0, w.pos.y)
		wave_node.rotation.y = Fight.yaw_to(w.dir)
		wave_node.scale = Vector3.ONE * (0.8 + w.t * 0.9)
		wave_node.material_override.albedo_color.a = clampf((0.8 - w.t) * 4.0, 0.0, 1.0)
	dome.visible = fight.aegis > 0.0 and not over
	dome.position = hero.position + Vector3(0, 1.0, 0)
	dome.material_override.set_shader_parameter("a", clampf(fight.aegis * 2.0, 0.0, 1.0))

static func _local(v: Vector2, y: float) -> Vector2:
	var f := Vector2(-sin(y), -cos(y))
	var r := Vector2(cos(y), -sin(y))
	return Vector2(v.dot(r), v.dot(f))

func _camera(_dt: float, real: float) -> void:
	var p: Vector3
	var l: Vector3
	var sp := 9.0
	if fight == null:
		var a := 0.42 + sin(mt * 0.13) * 0.30
		p = Vector3(sin(a) * 4.6, 1.15 + 0.25 * sin(mt * 0.17), -0.6 + cos(a) * 4.6)
		l = Vector3(-1.0, 1.75, -1.4)
		sp = 1.5 if mt > 0.1 else 1000.0
	else:
		# one distance all the time; it only turns so that the foe stays ahead
		var h := Vector3(fight.pos.x, 0, fight.pos.y)
		var t := fight.target(9.0)
		if t and mode == M.FIGHT:
			var to := t.pos - fight.pos
			cam_yaw = lerp_angle(cam_yaw, Fight.yaw_to(to), 1.0 - exp(-real * (3.2 if to.length() < 5.0 else 1.8) * clampf(to.length() / 1.6, 0.3, 1.0)))
		var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		p = h - f * 4.0 + r * 1.65 + Vector3(0, 3.2, 0)
		l = h + f * 2.3 + r * 0.55 + Vector3(0, 1.05, 0)
		if mode == M.INTRO:
			var k := smoothstep(0.0, 2.4, mt)
			p = Vector3(-2.6, 1.0, 1.6).lerp(p, k)
			l = Vector3(0.4, 1.9, -3.4).lerp(l, k)
			sp = 9.0 if mt > 0.1 else 1000.0
		elif mode == M.WIN or mode == M.LOSE:
			var a := cam_yaw + 0.5 + mt * 0.18
			p = h + Vector3(sin(a) * 3.8, 1.25, cos(a) * 3.8)
			l = h + Vector3(0, 1.1, 0)
			sp = 1.8
	var k2 := 1.0 - exp(-real * sp)
	cam_p = cam_p.lerp(p, k2)
	cam_l = cam_l.lerp(l, k2)
	shake = maxf(0.0, shake - real * 1.9)
	var s := shake * shake
	var n := Time.get_ticks_msec() * 0.001
	cam.look_at_from_position(cam_p, cam_l + Vector3(sin(n * 61.0), sin(n * 73.0 + 1.0), 0) * 0.16 * s)
	cam.rotate_object_local(Vector3(0, 0, 1), sin(n * 57.0) * 0.045 * s)
	arena.clear_view(cam_p, hero.position)

# ---------------------------------------------------------------- lessons: time slows until the player answers
func _lesson_scale(real: float) -> float:
	if lesson == "":
		return 1.0
	lesson_t += real
	if lesson_t > (9.0 if lesson == "move" else 6.0):
		lesson = ""
	return 0.04 if lesson in ["parry", "red"] else 1.0

func teach(id: String) -> void:
	if sv.seen.has(id) or lesson == id or lesson in ["parry", "red"]:
		return
	lesson = id
	lesson_t = 0.0

func learned(id: String) -> void:
	if lesson == id:
		lesson = ""
	elif id in ["parry", "red", "open"]:
		return
	if not sv.seen.has(id):
		sv.seen[id] = true
		store()

func _teach_attack(d: Dictionary) -> void:
	var id := "red" if d.heavy else "parry"
	if sv.seen.has(id):
		return
	var f := fight
	var g: Fight.Foe = f.foes[d.foe]
	var wait: float = maxf(0.05, d.time + Fight.STRIKE_T - 0.26)
	get_tree().create_timer(wait, false).timeout.connect(func():
		if fight == f and mode == M.FIGHT and g.tti() < 9.0 and g.parry_q == 0 and f.dash_t < 0.0 and f.in_blade(g):
			teach(id))

# ---------------------------------------------------------------- input: left thumb walks, right thumb swipes and taps
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index, e.position)
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position)

func _down(i: int, p: Vector2) -> void:
	var id: String = hud.hit(p)
	if mode in [M.MENU, M.PAUSE, M.WIN, M.LOSE]:
		if id != "":
			press(id)
		return
	if mode == M.INTRO:
		if mt > 0.3:
			mt = maxf(mt, 2.0)
		return
	if id == "pause":
		pause()
		return
	if id == "dash":
		do_dash()
		return
	if id == "" and p.x < hud.size.x * 0.40 and p.y > hud.size.y * 0.30 and not joy_on:
		joy_on = true
		joy_at = hud.joy_clamp(p)
		touches[i] = {"role": "joy"}
		_drag(i, p)
		return
	# a skill fires when the finger lifts, so a swipe may also begin on a button
	touches[i] = {"role": "swipe", "p": p, "t": Time.get_ticks_msec(), "last": Vector2.ZERO, "id": id}

func do_dash() -> void:
	if lesson == "parry":
		return
	if fight.dash():
		learned("red")

func do_skill(id: String) -> void:
	if lesson in ["parry", "red"]:
		return
	if id == "super":
		if fight.use_super():
			learned("super")
		elif fight.super_m < 100.0:
			hud.toast("ไม้ตายยังไม่เต็ม ปัดป้องและฟันเพื่อเพิ่ม")
	elif fight.skill(id):
		learned("skill")
	elif fight.cd[id] > 0.0:
		hud.toast("รออีก %d วินาที" % ceili(fight.cd[id]))
	elif fight.can_act():
		hud.toast("ศัตรูอยู่ไกลเกินไป")

func _drag(i: int, p: Vector2) -> void:
	if not touches.has(i):
		return
	var q: Dictionary = touches[i]
	if q.role == "joy":
		var v: Vector2 = (p - joy_at) / hud.JOY_R
		if v.length() > 1.6: # the stick follows a thumb that slides away
			joy_at = hud.joy_clamp(p - v.normalized() * hud.JOY_R * 1.6)
		joy = Vector2.ZERO if v.length() < 0.14 else v.limit_length(1.0)
		return
	if mode != M.FIGHT:
		return
	hud.swipe(i, p)
	var now := Time.get_ticks_msec()
	var v: Vector2 = p - q.p
	if v.length() > 62.0:
		q.id = ""
		var n := v.normalized()
		if q.last == Vector2.ZERO or n.dot(q.last) < 0.55:
			do_slash(Vector2(n.x, -n.y))
			q.last = n
		q.p = p
		q.t = now
	elif now - q.t > 260 and v.length() > 14.0:
		q.p = p
		q.t = now
		q.last = Vector2.ZERO

func do_slash(v: Vector2) -> void:
	if lesson == "red":
		hud.toast("ท่าแดงปัดป้องไม่ได้ กดปุ่มพุ่ง")
		return
	if lesson == "parry":
		var g := fight.target()
		if g and v.dot(g.a.get("dir", Vector2.ZERO)) > -0.5:
			hud.toast("ปัดตามลูกศร")
			return
	if fight.slash(v):
		learned("parry")
		var g := fight.target()
		if g and g.st in [Fight.S.OPEN, Fight.S.BROKEN]:
			learned("open")

func _up(i: int, _p: Vector2) -> void:
	hud.swipe_end(i)
	if not touches.has(i):
		return
	var q: Dictionary = touches[i]
	touches.erase(i)
	if q.role == "joy":
		joy_on = false
		joy = Vector2.ZERO
	elif q.id != "" and mode == M.FIGHT:
		do_skill(q.id)

# ---------------------------------------------------------------- what happens on screen for each rule event
func _on_ev(n: String, d: Dictionary) -> void:
	hud.on_ev(n, d)
	var r: Rig = foes[d.foe] if d.foe >= 0 else null
	var f: Fight.Foe = fight.foes[d.foe] if d.foe >= 0 else null
	var up: float = r.scale.x if r else 1.0
	match n:
		"idle":
			r.play(_f_idle.bind(r), 0.35)
		"wind":
			var w: float = d.time
			var L := Vector2(-d.dir.x, d.dir.y)
			if d.heavy:
				var back := 0.55 if d.name == "charge" else 0.25
				r.play(func(t): return r.thrust(-back * smoothstep(0.0, w * 0.8, t)), minf(0.4, w * 0.6))
				play("roar", -9.0, 1.5 if f.kind == "guard" else 1.9)
			else:
				r.play(func(t): return r.swing(L, lerpf(-88.0, -128.0, smoothstep(0.0, w, t))), minf(0.45, w * 0.65))
			_teach_attack(d)
		"strike":
			play("swing_big", -2.0, randf_range(0.9, 1.05) * (1.0 if f.kind == "guard" else 1.2))
			var L := Vector2(-d.dir.x, d.dir.y)
			if d.heavy:
				r.play(func(t): return r.thrust(pow(minf(t / Fight.STRIKE_T, 1.0), 2.0), minf(t / Fight.STRIKE_T, 1.0)), 0.05)
			else:
				r.play(func(t): return r.swing(L, lerpf(-128.0, 4.0, pow(minf(t / Fight.STRIKE_T, 1.0), 1.9)), 1.0, minf(t / Fight.STRIKE_T, 1.0)), 0.04)
		"slash":
			_hero_slash(d)
		"dash":
			play("swing1", -5.0, 0.65)
			var l := _local(d.dir, hero.rotation.y)
			hero.play(func(t): return _h_dash(t, l), 0.05)
			_dust(hero.position)
			buzz(12)
		"parry":
			var c := _clash(r)
			burst(c, 1.6 if d.perfect else 1.0, Color(1.0, 0.72, 0.42))
			play("parry" if d.perfect else "clang%d" % randi_range(1, 3), 0.0, randf_range(0.95, 1.05))
			shake = 0.75 if d.perfect else 0.5
			stop_t = 0.07 if d.perfect else 0.04
			if d.perfect:
				slow(0.35, 0.22)
				_pop(ring, c, 0.2, 2.6, 0.35, Color(1.0, 0.8, 0.45))
			buzz(35 if d.perfect else 20)
			var L := Vector2(-d.dir.x, d.dir.y)
			r.play(func(t): return _shock(r.swing(L, lerpf(0.0, -62.0, 1.0 - exp(-t * 11.0))), t), 0.03)
		"missed":
			_follow(r, f)
			if d.near:
				play("swing2", -6.0)
				if f.heavy():
					slow(0.45, 0.14)
					sv.seen["red"] = true
		"blocked":
			var c := hero.position.lerp(r.position, 0.35) + Vector3(0, 1.35, 0)
			burst(c, 1.0, Color(1.0, 0.85, 0.55))
			play("block", 0.0, randf_range(0.92, 1.05))
			shake = 0.45
			buzz(30)
			var L := Vector2(-f.a.dir.x, f.a.dir.y)
			if f.heavy():
				_follow(r, f)
			else:
				r.play(func(t): return _shock(r.swing(L, lerpf(0.0, -35.0, 1.0 - exp(-t * 9.0))), t), 0.05)
		"hurt":
			_follow(r, f)
			play("hurt")
			play("hit1", -4.0, 0.7)
			shake = 0.95
			stop_t = 0.05
			buzz(90)
			var dx: float = d.dir.x
			hero.play(func(t): return _h_hurt(t, dx), 0.05)
		"clink":
			burst(r.position + _toward(r) * 0.7 + Vector3(0, 1.32 * up, 0), 0.5, Color(1.0, 0.75, 0.4))
			play("clang%d" % randi_range(1, 3), -5.0, 1.25)
			shake = maxf(shake, 0.25)
			r.play(_f_guard.bind(r), 0.07)
			hud.toast("ศัตรูตั้งการ์ด ปัดป้องก่อน หรืออ้อมไปฟันด้านหลัง")
		"open":
			r.play(_f_open.bind(r), 0.18)
			teach("open")
		"broken":
			play("break", -2.0, 1.0 if f.kind == "guard" else 1.2)
			slow(0.35, 0.25)
			shake = maxf(shake, 0.7)
			burst(r.position + Vector3(0, 1.45 * up, 0) + _toward(r) * 0.4, 1.5, Color(1.0, 0.6, 0.25))
			_pop(ring, r.position + Vector3(0, 1.35 * up, 0), 0.3, 3.6, 0.45, Color(1.0, 0.6, 0.3))
			r.play(_f_broken.bind(r), 0.28)
			set_heat(0.25 if f.phase == 1 else 1.0, r)
			buzz(60)
			teach("open")
		"ehit":
			_foe_hit(r, f, d)
		"roar":
			r.play(_f_roar.bind(r), 0.3)
			set_heat(2.2, r)
			play("roar", 3.0, 0.8)
			shake = 1.1
			buzz(300)
			_pop(ring, r.position + Vector3(0, 1.6, 0), 0.5, 9.0, 0.9, Color(1.0, 0.35, 0.12))
			create_tween().tween_property(arena.env, "ambient_light_energy", 0.45, 1.2)
		"super":
			play("charge", 0.0, 1.4)
			play("crit")
			hero.play(_h_super, 0.05)
			shake = 1.0
			create_tween().tween_property(arena.rune, "emission_energy_multiplier", 0.0, 2.6).from(6.0)
			_pop(ring, hero.position + Vector3(0, 1.0, 0), 0.4, 9.0, 0.5, Color(0.4, 0.7, 1.0))
		"skill":
			_skill(d.id, r)
		"kill":
			play("break", 0.0, 0.8)
			play("crit", 0.0, 0.8)
			slow(0.3, 0.5)
			shake = 0.8
			buzz(120)
			_die(r)
			sv.seen["open"] = true
		"win":
			_win(r)
		"lose":
			_lose()

func _toward(r: Rig) -> Vector3:
	var v := hero.position - r.position
	v.y = 0.0
	return v.normalized()

func _dust(at: Vector3) -> void:
	puff.position = at + Vector3(0, 0.12, 0)
	puff.restart()

func slow(v: float, tm: float) -> void:
	slow_v = v
	slow_t = tm

func _clash(r: Rig) -> Vector3:
	return r.tip.lerp(r.base, 0.45).lerp(hero.position + _toward(r) * -0.9 + Vector3(0, 1.4, 0), 0.6)

func _follow(r: Rig, f: Fight.Foe) -> void:
	var L := Vector2(-f.a.dir.x, f.a.dir.y)
	if f.heavy():
		r.play(func(t): return r.thrust(1.0 - 0.5 * smoothstep(0.08, 0.4, t), 1.0 - smoothstep(0.1, 0.4, t)), 0.02)
	else:
		r.play(func(t): return r.swing(L, lerpf(4.0, 108.0, 1.0 - exp(-t * 13.0)), 1.0, 1.0 - 0.6 * smoothstep(0.1, 0.5, t)), 0.02)

func _foe_hit(r: Rig, f: Fight.Foe, d: Dictionary) -> void:
	var up := r.scale.x
	var at := r.position + _toward(r) * 0.36 + Vector3(randf_range(-0.2, 0.2), (0.95 if f.st == Fight.S.BROKEN else 1.28) * up, 0)
	if d.kind == "burn":
		return
	var crit: bool = d.kind in ["crit", "thrust", "back"]
	if d.kind in ["slash", "crit", "back", "thrust", "wave"]:
		play("crit" if crit else "hit%d" % randi_range(1, 2), -1.0, randf_range(0.92, 1.1))
		burst(at, 1.3 if crit else 0.75, Color(0.5, 0.9, 1.0) if d.kind == "wave" else Color(1.0, 0.55, 0.22))
		embers.global_position = at
		embers.restart()
		shake = maxf(shake, 0.6 if crit else 0.33)
		stop_t = 0.06 if crit else 0.03
		buzz(25 if crit else 12)
	if f.st in [Fight.S.OPEN, Fight.S.BROKEN, Fight.S.IDLE, Fight.S.REC]:
		var dx: float = d.dir.x
		var fn := (_f_open if f.st == Fight.S.OPEN else (_f_broken if f.st == Fight.S.BROKEN else _f_idle)).bind(r)
		r.play(func(t):
			var p: Dictionary = fn.call(t)
			var k := exp(-t * 10.0)
			p.cr += Vector3(0.10, -dx * 0.30, dx * 0.12) * k
			p.nr += Vector3(0.12, -dx * 0.5, 0) * k
			return p, 0.03)

func _skill(id: String, r: Rig) -> void:
	match id:
		"thrust":
			play("swing_big", 0.0, 1.3)
			hero.play(func(t): return _h_rush(t) if t < 0.4 else Rig.mixp(_h_rush(0.4), _h_idle(t), smoothstep(0.45, 0.75, t)), 0.06)
			_dust(hero.position)
		"wave":
			play("swing_big", 0.0, 1.1)
			play("charge", -8.0, 2.0)
			hero.play(func(t): return Rig.mixp(hero.swing(Vector2(1, 0.35).normalized(), lerpf(-120.0, 112.0, 1.0 - exp(-t * 14.0)), 1.0, 0.7), _h_idle(t), smoothstep(0.3, 0.6, t)), 0.04)
			_light(hero.position + Vector3(0, 1.5, 0), Color(0.4, 0.9, 1.0), 7.0)
			shake = 0.4
		"heal":
			hero.play(_h_cast, 0.08)
			play("heal")
			motes.global_position = hero.position + Vector3(0, 0.9, 0)
			motes.restart()
			_light(hero.position + Vector3(0, 1.5, 0.3), Color(0.5, 1.0, 0.6), 7.0)
		"aegis":
			hero.play(_h_aegis, 0.06)
			play("charge", -3.0, 1.7)
			play("block", -6.0, 1.4)
			_light(hero.position + Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.5), 6.0)
		"bolt":
			hero.play(_h_cast, 0.05)
			play("thunder")
			_strike_bolt(r)
			shake = 1.0
			buzz(120)
		"fire":
			hero.play(_h_cast, 0.05)
			play("fire")
			play("thunder", -10.0, 1.6)
			blaze.global_position = r.position + Vector3(0, 0.8, 0)
			blaze.restart()
			_light(r.position + Vector3(0, 1.5, 0) + _toward(r), Color(1.0, 0.45, 0.12), 14.0)
			shake = 0.8
			buzz(100)

func _die(r: Rig) -> void:
	r.set_meta("fell", false)
	r.play(_f_death.bind(r), 0.12)
	create_tween().tween_method(set_heat.bind(r), 1.5, 0.0, 1.6)
	burst(r.position + Vector3(0, 1.8, 0), 2.0, Color(1.0, 0.6, 0.25))

func _win(r: Rig) -> void:
	set_mode(M.WIN)
	slow(0.22, 1.5)
	play("crit", 2.0, 0.8)
	play("break", 0.0, 0.8)
	_die(r)
	hero.play(_h_victory, 0.4)
	arena.env.ambient_light_energy = 0.62
	get_tree().create_timer(0.55).timeout.connect(func(): play("win"))
	buzz(200)
	var st: Dictionary = fight.stat
	var gain: int = 80 + 40 * fight.stage + st.perfect * 5 + st.parry * 2 + st.dodge + (40 if st.hurt == 0 else 0)
	_xp(gain, true)

func _lose() -> void:
	set_mode(M.LOSE)
	slow(0.3, 0.9)
	hero.play(_h_death, 0.12)
	for i in foes.size():
		if fight.foes[i].alive():
			foes[i].play(_f_idle.bind(foes[i]), 0.8)
	arena.env.ambient_light_energy = 0.62
	get_tree().create_timer(0.4).timeout.connect(func(): play("lose"))
	var left := 0.0
	var all := 0.0
	for f in fight.foes:
		left += f.hp
		all += f.hp_max
	_xp(int(20 + 70.0 * (1.0 - left / all)), false)

func _xp(gain: int, won: bool) -> void:
	var l0: int = sv.lvl
	sv.xp += gain
	while sv.xp >= need():
		sv.xp -= need()
		sv.lvl += 1
	if won:
		sv.foe += 1
		sv.wins += 1
	else:
		sv.gen += 1
	result = {"won": won, "xp": gain, "up": sv.lvl - l0, "stat": fight.stat, "foe": fight.stage}
	store()

func need() -> int:
	return 100 + 50 * (sv.lvl - 1)

# ---------------------------------------------------------------- poses
func _h_idle(t: float) -> Dictionary:
	var p := Rig.stand()
	var w := sin(hero.clock * 1.9)
	p.hip = Vector3(0.0, 0.875 + 0.008 * w, 0.0)
	p.hr = Vector3(-0.03, -0.32, 0)
	p.cr = Vector3(-0.13 + 0.015 * w, -0.40, 0)
	p.nr = Vector3(-0.02, -0.06, 0)
	p.g = Vector3(0.40, 1.02 + 0.012 * w, -0.24)
	p.d = Vector3(0.10, 0.62, -0.72)
	p.l = Vector3(-0.26, 1.10 + 0.01 * w, -0.38)
	p.sn = Vector3(-0.55, 0.05, -1)
	p.fr = Vector3(0.20, 0, 0.28)
	p.fl = Vector3(-0.16, 0, -0.24)
	return p

func _hero_slash(d: Dictionary) -> void:
	var v: Vector2 = d.dir
	var T: float = d.time
	var par: bool = d.parry
	play("swing%d" % randi_range(1, 2), -5.0, randf_range(0.92, 1.12))
	hero.play(func(t):
		var th: float
		if t < T:
			th = lerpf(-105.0, 0.0, pow(t / T, 2.0 if par else 1.3))
		elif par:
			th = -32.0 * (1.0 - exp(-(t - T) * 16.0))
		else:
			th = lerpf(0.0, 112.0, 1.0 - exp(-(t - T) * 17.0))
		var p := hero.swing(v, th, 1.0, 0.45)
		var k := smoothstep(T + 0.20, T + 0.42, t)
		return Rig.mixp(p, _h_idle(t), k) if k > 0.0 else p, 0.05)

func _h_dash(t: float, l: Vector2) -> Dictionary: # l = body-space direction, x right, y forward
	var p := _h_idle(t)
	var k := sin(clampf(t / 0.34, 0.0, 1.0) * PI)
	p.hip += Vector3(l.x * 0.08, -0.26, -l.y * 0.08) * k
	p.cr += Vector3(-0.50 * l.y - 0.12, 0, -0.55 * l.x) * k
	p.nr += Vector3(-0.1, 0, -0.2 * l.x) * k
	p.fr = p.fr.lerp(Vector3(0.14 - l.x * 0.34, 0.10, 0.10 + l.y * 0.44), k)
	p.fl = p.fl.lerp(Vector3(-0.14 + l.x * 0.26, 0.02, -0.05 - l.y * 0.30), k)
	p.g += Vector3(0.08, -0.12, 0.20) * k
	return p

func _h_rush(t: float) -> Dictionary:
	var p := hero.thrust(minf(1.0, 0.25 + t * 3.0), 1.0)
	p.hip.y = 0.70
	p.cr.x -= 0.25
	p.fr = Vector3(0.16, 0.16, 0.55)
	return p

func _h_aegis(t: float) -> Dictionary:
	var p := _h_idle(t)
	var k := smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.55, 0.85, t))
	p.l = p.l.lerp(Vector3(0.0, 1.36, -0.45), k)
	p.sn = Vector3(p.sn).lerp(Vector3(0, 0.1, -1), k)
	p.cr.y = lerpf(p.cr.y, 0.25, k)
	return p

func _h_hurt(t: float, dx: float) -> Dictionary:
	var p := _h_idle(t)
	var k := exp(-t * 6.0)
	p.cr += Vector3(0.55, -dx * 0.6, -dx * 0.25) * k
	p.nr += Vector3(0.35, -dx * 0.7, 0) * k
	p.hip += Vector3(dx * 0.08, -0.08, 0.14) * k
	p.g += Vector3(0.12, -0.15, 0.2) * k
	p.l += Vector3(-0.15, -0.1, 0.12) * k
	return p

func _h_super(t: float) -> Dictionary:
	if t < 0.16:
		return hero.swing(Vector2(0, -1), lerpf(-140.0, 0.0, pow(t / 0.16, 1.6)), 1.0, 1.0)
	return Rig.mixp(hero.swing(Vector2(0, -1), 55.0, 1.0, 1.0), _h_idle(t), smoothstep(0.5, 0.9, t))

func _h_cast(t: float) -> Dictionary:
	var p := _h_idle(t)
	var k := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.55, 0.9, t))
	p.g = p.g.lerp(Vector3(0.25, 1.85, -0.18), k)
	p.d = Vector3(p.d).lerp(Vector3(0, 1, -0.05), k)
	p.cr += Vector3(0.18, 0.3, 0) * k
	p.nr += Vector3(0.3, 0, 0) * k
	return p

func _h_victory(t: float) -> Dictionary:
	if t < 0.9:
		return hero.swing(Vector2(0.8, -0.6), lerpf(-120.0, 112.0, smoothstep(0.0, 0.55, t)), 1.0, 0.8)
	var p := Rig.stand()
	p.hip = Vector3(0, 0.90, 0)
	p.g = Vector3(0.40, 0.98, -0.12)
	p.d = Vector3(0.18, -0.92, -0.25)
	p.l = Vector3(-0.32, 0.98, -0.05)
	p.sn = Vector3(-1, 0, -0.2)
	p.cr = Vector3(0.03, -0.1, 0)
	p.nr = Vector3(-0.12, 0.15, 0)
	return Rig.mixp(hero.swing(Vector2(0.8, -0.6), 112.0, 1.0, 0.8), p, smoothstep(0.9, 2.2, t))

func _h_death(t: float) -> Dictionary:
	var p := _h_idle(t)
	var k := smoothstep(0.0, 0.7, t)
	p.hip = Vector3(0, lerpf(0.86, 0.46, k), lerpf(0.0, 0.12, k))
	p.fr = Vector3(0.16, 0.05 * k, 0.42)
	p.fl = Vector3(-0.15, 0.05 * k, 0.40)
	p.hr = Vector3(-0.1, 0, 0)
	p.cr = Vector3(-0.55 * k + 0.05 * sin(t * 1.6), 0, 0.05)
	p.nr = Vector3(-0.8 * k, 0, 0)
	p.g = Vector3(0.24, lerpf(1.0, 0.78, k), -0.52)
	p.d = Vector3(0.03, -1, -0.12)
	p.l = Vector3(-0.42, lerpf(1.0, 0.42, k), -0.05)
	return p

func _f_base(t: float) -> Dictionary:
	var p := Rig.stand()
	p.two = 1.0
	p.hip = Vector3(0, 0.86, 0)
	p.fr = Vector3(0.23, 0, 0.24)
	p.fl = Vector3(-0.21, 0, -0.20)
	p.yr = -0.7
	return p

func _f_idle(t: float, r: Rig) -> Dictionary:
	var p := _f_base(t)
	var w := sin(r.clock * 1.5)
	p.hip.y += 0.012 * w
	p.cr = Vector3(-0.10 + 0.03 * w, -0.28, 0)
	p.hr = Vector3(-0.03, -0.2, 0)
	p.nr = Vector3(-0.10, 0.05 * sin(r.clock * 0.7), 0)
	p.g = Vector3(0.26, 1.06 + 0.02 * w, -0.33)
	p.d = Vector3(0.42, 0.80, -0.30)
	p.e = Vector3(0.6, 0, -0.6)
	return p

func _f_guard(t: float, r: Rig) -> Dictionary:
	var p := _f_base(t)
	var k := exp(-t * 9.0)
	p.cr = Vector3(-0.08 + 0.15 * k, 0.1, 0)
	p.g = Vector3(0.20, 1.24, -0.42 + 0.08 * k)
	p.d = Vector3(-0.88, 0.45, -0.12)
	p.e = Vector3(0, 0.2, -1)
	return p

func _f_open(t: float, r: Rig) -> Dictionary:
	var p := _f_base(t)
	var w := sin(r.clock * 4.0)
	p.two = 0.0
	p.hip = Vector3(0.03, 0.80, -0.05)
	p.cr = Vector3(-0.42 + 0.05 * w, 0.30, 0.08)
	p.nr = Vector3(-0.35, 0.1, 0.1)
	p.g = Vector3(0.44, 0.80, -0.22)
	p.d = Vector3(0.55, -0.28, -0.75)
	p.l = Vector3(-0.34, 0.86, -0.34)
	return p

func _f_broken(t: float, r: Rig) -> Dictionary:
	var p := _f_base(t)
	var w := sin(r.clock * 3.4)
	p.two = 0.0
	p.hip = Vector3(0.02, 0.50, 0.02)
	p.fr = Vector3(0.18, 0.06, 0.40)
	p.fl = Vector3(-0.20, 0, -0.34)
	p.cr = Vector3(-0.38 + 0.05 * w, 0.12, 0.06)
	p.nr = Vector3(-0.50 + 0.06 * w, 0, 0.08)
	p.g = Vector3(0.42, 0.88, -0.34)
	p.d = Vector3(0.62, -0.42, -0.45)
	p.l = Vector3(-0.22, 0.62, -0.40)
	return p

func _f_roar(t: float, r: Rig) -> Dictionary:
	var p := _f_base(t)
	var k := smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(1.4, 1.8, t))
	var j := sin(r.clock * 47.0) * 0.012 * k
	p.two = 0.0
	p.cr = Vector3(0.32 * k + j, 0, j)
	p.nr = Vector3(0.45 * k + j, 0, 0)
	p.g = Vector3(0.62, 1.12 + 0.1 * k, -0.1)
	p.d = Vector3(0.75, 0.55, 0.15)
	p.l = Vector3(-0.62, 1.12 + 0.1 * k, -0.1)
	return p

func _f_death(t: float, r: Rig) -> Dictionary:
	var a := _f_broken(t, r)
	a.hip = Vector3(0, 0.44, 0.08)
	a.fr = Vector3(0.18, 0.05, 0.42)
	a.fl = Vector3(-0.18, 0.05, 0.42)
	a.g = Vector3(0.46, 0.50, -0.12)
	a.d = Vector3(0.75, -0.18, -0.6)
	a.l = Vector3(-0.42, 0.45, -0.05)
	var k := smoothstep(1.3, 2.3, t)
	r.rotation.x = -k * k * 1.32
	r.position.y = 0.10 * k
	a.cr = Vector3(lerpf(0.30, -0.15, smoothstep(0.2, 1.2, t)), 0, 0)
	a.nr = Vector3(lerpf(0.45, -0.55, smoothstep(0.3, 1.2, t)) * (1.0 - k), 0, 0)
	if t > 2.1 and not r.get_meta("fell", false):
		r.set_meta("fell", true)
		play("block", 2.0, 0.6)
		play("step", 4.0, 0.6)
		shake = 1.0
	return a

func _shock(p: Dictionary, t: float) -> Dictionary:
	var k := exp(-t * 7.0)
	p.cr += Vector3(0.28, 0, 0) * k
	p.nr += Vector3(0.25, 0, 0) * k
	p.hip += Vector3(0, -0.02, 0.10) * k
	return p

# ---------------------------------------------------------------- effects
func set_heat(v: float, r: Rig) -> void:
	var m: StandardMaterial3D = r.get_meta("glow")
	if r.get_meta("kind") == "frost":
		m.emission_energy_multiplier = 1.7 * v
		return
	m.emission_energy_multiplier = 3.2 * v
	m.emission = Color(1.0, 0.42, 0.10) if v < 1.5 else Color(1.0, 0.16, 0.05)

func _make_fx() -> void:
	for i in 4:
		var g := Arena.particles(34, 0.55, "glow", Color(1.0, 0.75, 0.4), 0.05, true)
		var pm: ParticleProcessMaterial = g.process_material
		pm.direction = Vector3(0, 0.6, 1)
		pm.spread = 75.0
		pm.initial_velocity_min = 1.5
		pm.initial_velocity_max = 6.5
		pm.gravity = Vector3(0, -9, 0)
		pm.damping_min = 1.0
		pm.damping_max = 3.0
		add_child(g)
		sparks.append(g)
	embers = Arena.particles(16, 1.1, "glow", Color(1.0, 0.35, 0.10), 0.07, true)
	embers.process_material.spread = 60.0
	embers.process_material.initial_velocity_max = 2.4
	embers.process_material.gravity = Vector3(0, 0.8, 0)
	add_child(embers)
	blaze = Arena.particles(70, 1.1, "puff", Color(1.0, 0.42, 0.10, 0.9), 1.1, true)
	blaze.explosiveness = 0.55
	blaze.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	blaze.process_material.emission_sphere_radius = 0.6
	blaze.process_material.direction = Vector3.UP
	blaze.process_material.spread = 25.0
	blaze.process_material.initial_velocity_min = 1.0
	blaze.process_material.initial_velocity_max = 4.0
	blaze.process_material.gravity = Vector3(0, 1.5, 0)
	add_child(blaze)
	motes = Arena.particles(50, 1.5, "glow", Color(0.5, 1.0, 0.55), 0.09, true)
	motes.explosiveness = 0.4
	motes.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motes.process_material.emission_sphere_radius = 0.6
	motes.process_material.direction = Vector3.UP
	motes.process_material.spread = 10.0
	motes.process_material.initial_velocity_max = 1.4
	motes.process_material.gravity = Vector3(0, 0.6, 0)
	add_child(motes)
	puff = Arena.particles(12, 0.6, "puff", Color(0.8, 0.65, 0.5, 0.35), 0.7, true, false)
	puff.process_material.spread = 80.0
	puff.process_material.initial_velocity_max = 1.6
	puff.process_material.gravity = Vector3(0, 0.4, 0)
	add_child(puff)
	flash.omni_range = 7.0
	flash.light_energy = 0.0
	add_child(flash)
	star = _sprite("glow")
	ring = _sprite("ring")
	bolt = MeshInstance3D.new()
	bolt.visible = false
	add_child(bolt)
	wave_node = MeshInstance3D.new()
	wave_node.mesh = _crescent()
	wave_node.material_override = _glow_mat()
	wave_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave_node.visible = false
	add_child(wave_node)
	dome = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.05
	sm.height = 2.1
	dome.mesh = sm
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/dome.gdshader")
	dome.material_override = dm
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.visible = false
	add_child(dome)
	_add_trail(hero, Color(0.55, 0.78, 1.0))

func _glow_mat() -> StandardMaterial3D:
	var m := Arena.sprite_mat("glow", Color.WHITE)
	m.albedo_texture = null
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _add_trail(r: Rig, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -9, -12), Vector3(24, 18, 24))
	mi.material_override = _glow_mat()
	add_child(mi)
	trails.append({"rig": r, "col": col, "node": mi, "pts": []})

func _crescent() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lay in 3:
		var prev := []
		for i in 33:
			var u := i / 32.0
			var a := lerpf(-1.35, 1.35, u)
			var w := sin(u * PI)
			var d := Vector3(sin(a), 0.42 * sin(a), -cos(a))
			var c := Vector3(0, 1.15, 0.75 + lay * 0.05)
			var cur := [[c + d * (1.25 - lay * 0.03), Color(0.85, 1, 1, [1.0, 0.7, 0.35][lay] * w)], [c + d * (1.25 - [0.10, 0.34, 0.75][lay] * w) + Vector3(0, 0.35 * w * lay * 0.5, 0), Color(0.2, 0.8, 1, 0)]]
			if i > 0:
				for q in [prev[0], cur[0], cur[1], prev[0], cur[1], prev[1]]:
					st.set_color(q[1])
					st.add_vertex(q[0])
			prev = cur
	return st.commit()

func _sprite(tex: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.material = Arena.sprite_mat("glow" if tex == "glow" else "ring", Color.WHITE)
	q.material.no_depth_test = true
	mi.mesh = q
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _pop(s: MeshInstance3D, at: Vector3, a: float, b: float, d: float, col: Color) -> void:
	s.position = at
	s.set_meta("t", 0.0)
	s.set_meta("d", d)
	s.set_meta("a", a)
	s.set_meta("b", b)
	s.mesh.material.albedo_color = col
	s.scale = Vector3.ONE * a
	s.visible = true

func _light(at: Vector3, col: Color, e: float) -> void:
	flash.position = at
	flash.light_color = col
	flash.light_energy = e

func burst(at: Vector3, s: float, col: Color) -> void:
	var g := sparks[si]
	si = (si + 1) % sparks.size()
	g.position = at
	g.process_material.initial_velocity_max = 6.5 * sqrt(s)
	g.process_material.color = col
	g.restart()
	_light(at + Vector3(0, 0.1, 0.35), col, 4.5 * s)
	_pop(star, at, 0.5 * s, 1.7 * s, 0.13, col)

func _strike_bolt(r: Rig) -> void:
	var k := preload("res://scripts/kit.gd").new()
	var m := Armor.glow(Color(0.55, 0.75, 1.0), 14.0)
	var end := r.global_position + Vector3(0, 2.0, 0.1)
	var pts := []
	for i in 15:
		var u := i / 14.0
		pts.append(end + Vector3(0, 11.0 * (1.0 - u), 0) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.55 * (1.0 - u) * float(i > 0) + Vector3(randf_range(-0.12, 0.12), 0, 0))
	k.tube(m, pts, [0.05], 5)
	for j in 4:
		var s: Vector3 = pts[3 + j * 3]
		var b := [s]
		for i in 4:
			b.append(b[-1] + Vector3(randf_range(-0.7, 0.7), -0.5, randf_range(-0.4, 0.4)))
		k.tube(m, b, [0.022, 0.018, 0.012, 0.008, 0.002], 4)
	var tmp := k.commit(bolt, false)
	bolt.mesh = tmp.mesh
	tmp.queue_free()
	bolt.set_meta("t", 0.42)
	bolt.visible = true
	_light(end + Vector3(0, 0.6, 1.0), Color(0.6, 0.75, 1.0), 16.0)
	burst(end, 1.8, Color(0.6, 0.8, 1.0))

func _trail(_dt: float) -> void:
	for q in trails:
		var r: Rig = q.rig
		if not r.visible:
			q.node.mesh.clear_surfaces()
			q.pts.clear()
			continue
		var pts: Array = q.pts
		var now := r.clock
		# fill in between frames so a fast swing stays round
		if not pts.is_empty():
			var l: Array = pts[-1]
			var sp: float = l[0].distance_to(r.tip) / maxf(now - l[2], 0.001)
			var c := r.global_position + Vector3(0, 1.4 * r.scale.x, 0)
			for i in range(1, 4):
				var u := i / 4.0
				var a: Vector3 = (l[0] - c).slerp(r.tip - c, u) + c if (l[0] - c).normalized().dot((r.tip - c).normalized()) > -0.95 else l[0].lerp(r.tip, u)
				pts.append([a, l[1].lerp(r.base, u), lerpf(l[2], now, u), smoothstep(4.0, 12.0, sp)])
			pts.append([r.tip, r.base, now, smoothstep(4.0, 12.0, sp)])
		else:
			pts.append([r.tip, r.base, now, 0.0])
		while pts.size() > 2 and now - pts[0][2] > 0.13:
			pts.pop_front()
		var im: ImmediateMesh = q.node.mesh
		im.clear_surfaces()
		if pts.size() < 3:
			continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in pts:
			var k: float = clampf(1.0 - (now - p[2]) / 0.13, 0.0, 1.0) * p[3]
			var col: Color = q.col
			im.surface_set_color(Color(col.r, col.g, col.b, 0.42 * k * k))
			im.surface_add_vertex(p[0])
			im.surface_set_color(Color(col.r, col.g, col.b, 0.0))
			im.surface_add_vertex(p[0].lerp(p[1], 0.62))
		im.surface_end()

# ---------------------------------------------------------------- audio
func _make_audio() -> void:
	for n in ["swing1", "swing2", "swing_big", "clang1", "clang2", "clang3", "parry", "block", "hit1", "hit2", "crit", "hurt", "step", "roar", "break", "thunder", "fire", "heal", "charge", "tap", "win", "lose"]:
		snd[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for q in [[music, "music"], [wind, "wind"]]:
		var s: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % q[1])
		s.loop = true
		q[0].stream = s
		add_child(q[0])
		q[0].play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not sv.sound:
		return
	var v := voices[vi]
	vi = (vi + 1) % voices.size()
	v.stream = snd[n]
	v.volume_db = db - 3.0
	v.pitch_scale = pitch
	v.play()
