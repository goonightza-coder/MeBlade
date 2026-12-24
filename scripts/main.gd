extends Node3D
const Fight = preload("res://scripts/fight.gd")
const Armor = preload("res://scripts/armor.gd")
const Arena = preload("res://scripts/arena.gd")
const Hud = preload("res://scripts/hud.gd")
const Rig = preload("res://scripts/rig.gd")
const HERO := Vector3(-0.42, 0, 0.95)
const FOE := Vector3(0.12, 0, -1.55)
enum M { MENU, INTRO, FIGHT, MAGIC, PAUSE, WIN, LOSE }

var mode := M.MENU
var fight: Fight
var arena: Arena
var hero: Rig
var foe: Rig
var hud: Hud
var cam := Camera3D.new()
var sv := {"lvl": 1, "xp": 0, "foe": 1, "gen": 1, "wins": 0, "diff": 1, "arrow": true, "sound": true, "music": true, "vib": true, "hq": true, "seen": {}}
var save_path := "user://save.cfg"
var mt := 0.0 # real seconds in this mode
var shake := 0.0
var stop_t := 0.0
var slow_t := 0.0
var slow_v := 1.0
var hero_z := 0.95
var hero_x := 0.0
var lesson := ""
var lesson_t := 0.0
var touches := {}
var draw_pts := PackedVector2Array()
var result := {}
var heat := 1.0
var cam_p := Vector3(0, 3, 6)
var cam_l := Vector3(0, 1.5, -2)
var cam_f := 50.0
var step_acc := 0.0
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
	foe = Armor.titan()
	add_child(hero)
	add_child(foe)
	hero.position = HERO
	foe.position = FOE
	foe.rotation.y = PI
	foe.scale = Vector3.ONE * 1.32
	cam.far = 200.0
	cam.near = 0.08
	add_child(cam)
	cam.current = true
	_make_fx()
	_make_audio()
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Hud.new()
	hud.main = self
	cl.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_settings()
	to_menu()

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

func to_menu() -> void:
	Engine.time_scale = 1.0
	fight = null
	lesson = ""
	_reset_actors()
	set_mode(M.MENU)

func _reset_actors() -> void:
	hero.position = HERO
	hero.rotation = Vector3.ZERO
	hero_z = HERO.z
	hero_x = 0.0
	foe.position = FOE
	foe.rotation = Vector3(0, PI, 0)
	hero.play(_h_idle, 0.0)
	foe.play(_f_idle, 0.0)
	set_heat(1.0)
	arena.rune.emission_energy_multiplier = 0.0

func start_duel() -> void:
	Engine.time_scale = 1.0
	_reset_actors()
	fight = Fight.new()
	fight.setup(sv.lvl, sv.foe, sv.diff)
	fight.rng.randomize()
	fight.ev.connect(_on_ev)
	result = {}
	lesson = ""
	stop_t = 0.0
	slow_t = 0.0
	foe.position.z = -6.4
	hero.position.z = 3.6
	hero_z = HERO.z
	set_mode(M.INTRO)
	play("roar", -4.0, 0.9)

func pause() -> void:
	if mode == M.FIGHT or mode == M.MAGIC:
		set_mode(M.PAUSE)
		Engine.time_scale = 1.0

func resume() -> void:
	set_mode(M.FIGHT)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == M.FIGHT or mode == M.MAGIC:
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
			start_duel()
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
		if fight:
			fight.step(dt)
	elif mode == M.MAGIC:
		ts = 0.05
		if mt > 4.0:
			_finish_magic()
	elif mode == M.INTRO:
		_intro(dt)
	Engine.time_scale = ts
	hero.position.z = lerpf(hero.position.z, hero_z, 1.0 - exp(-dt * (14.0 if mode != M.INTRO else 0.0)))
	hero.position.x = HERO.x + hero_x
	hero.advance(dt)
	foe.advance(dt)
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

func _intro(dt: float) -> void:
	var k := clampf(mt / 3.0, 0.0, 1.0)
	foe.position.z = lerpf(-6.4, FOE.z, smoothstep(0.0, 1.0, k))
	hero.position.z = lerpf(3.6, HERO.z, smoothstep(0.0, 1.0, k))
	step_acc += dt
	if k < 0.95 and step_acc > 0.42:
		step_acc = 0.0
		play("step", -3.0, 0.8)
		shake = maxf(shake, 0.16)
	if mt > 3.5:
		set_mode(M.FIGHT)
		fight.begin()

func _camera(dt: float, real: float) -> void:
	var p := Vector3(0.80 + hero_x * 0.62, 1.70, 2.95)
	var l := Vector3(0.06 + hero_x * 0.30, 1.54, -1.5)
	var f := 48.0
	var sp := 5.0
	if mode == M.MENU:
		var a := 0.42 + sin(mt * 0.13) * 0.30
		p = Vector3(sin(a) * 4.6, 1.15 + 0.25 * sin(mt * 0.17), -0.6 + cos(a) * 4.6)
		l = Vector3(-1.0, 1.75, -1.4)
		f = 46.0
		sp = 1.5 if mt > 0.1 else 1000.0
	elif mode == M.INTRO:
		var k := smoothstep(0.0, 3.3, mt)
		p = Vector3(-1.7, 0.5, 0.6).lerp(p, k)
		l = Vector3(0.2, 2.2, -5.0).lerp(l, k)
		sp = 9.0 if mt > 0.1 else 1000.0
	elif mode == M.WIN:
		var a := -0.5 + mt * 0.30
		p = Vector3(sin(a) * 3.7, 0.9 + mt * 0.10, -0.6 + cos(a) * 3.7)
		l = Vector3(-0.1, 1.05, -0.7)
		sp = 2.2
	elif mode == M.LOSE:
		p = Vector3(1.4, 0.55, 3.0)
		l = Vector3(-0.1, 1.15, -0.6)
		sp = 1.6
	elif fight:
		if fight.st == Fight.S.BROKEN:
			p = Vector3(0.62, 1.55, 2.25)
			l = Vector3(0.05, 1.18, -1.5)
			f = 48.0
		elif fight.st == Fight.S.ROAR:
			p = Vector3(0.95, 1.05, 1.55)
			l = Vector3(0.1, 1.95, -1.5)
		elif fight.st == Fight.S.WIND and fight.a.has("heavy"):
			f = 47.0
	var k2 := 1.0 - exp(-real * sp)
	cam_p = cam_p.lerp(p, k2)
	cam_l = cam_l.lerp(l, k2)
	cam_f = lerpf(cam_f, f, k2)
	shake = maxf(0.0, shake - real * 1.9)
	var s := shake * shake
	var n := Time.get_ticks_msec() * 0.001
	cam.look_at_from_position(cam_p, cam_l + Vector3(sin(n * 61.0), sin(n * 73.0 + 1.0), 0) * 0.16 * s)
	cam.rotate_object_local(Vector3(0, 0, 1), sin(n * 57.0) * 0.045 * s)
	cam.fov = cam_f

# ---------------------------------------------------------------- lessons: time slows until the player answers
func _lesson_scale(real: float) -> float:
	if lesson == "":
		return 1.0
	lesson_t += real
	if lesson_t > 6.0:
		lesson = ""
	return 0.04 if lesson in ["parry", "heavy"] else 1.0

func teach(id: String) -> void:
	if sv.seen.has(id) or lesson == id:
		return
	if lesson in ["parry", "heavy"]:
		return
	lesson = id
	lesson_t = 0.0

func learned(id: String) -> void:
	if lesson == id:
		lesson = ""
	elif id in ["parry", "heavy", "open"]:
		return
	if not sv.seen.has(id):
		sv.seen[id] = true
		store()

# ---------------------------------------------------------------- input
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
		if mt < 2.2 and mt > 0.3:
			mt = 2.2
		return
	if mode == M.MAGIC:
		draw_pts = PackedVector2Array([p])
		touches[i] = {"role": "draw"}
		return
	match id:
		"pause":
			pause()
			return
		"left", "right":
			_hud_dodge(-1 if id == "left" else 1)
			return
		"block":
			touches[i] = {"role": "block"}
			fight.set_block(true)
			return
		"super":
			if fight.use_super():
				learned("super")
			return
		"magic":
			if fight.can_cast():
				learned("magic")
				set_mode(M.MAGIC)
				draw_pts = PackedVector2Array()
				play("charge", -8.0, 1.3)
			return
	touches[i] = {"role": "swipe", "p": p, "t": Time.get_ticks_msec(), "last": Vector2.ZERO}

func _hud_dodge(side: int) -> void:
	if lesson == "heavy" or lesson != "parry":
		if fight.dodge(side):
			learned("heavy")

func _drag(i: int, p: Vector2) -> void:
	hud.swipe(i, p)
	if not touches.has(i):
		return
	var q: Dictionary = touches[i]
	if mode == M.MAGIC and q.role == "draw":
		if draw_pts.is_empty() or draw_pts[-1].distance_to(p) > 5.0:
			draw_pts.append(p)
	elif q.role == "swipe" and mode == M.FIGHT:
		var now := Time.get_ticks_msec()
		var v: Vector2 = p - q.p
		if v.length() > 62.0:
			var n := v.normalized()
			if q.last == Vector2.ZERO or n.dot(q.last) < 0.55:
				do_slash(Vector2(n.x, -n.y))
				q.last = n
			q.p = p
			q.t = now
		elif now - q.t > 260:
			q.p = p
			q.t = now
			q.last = Vector2.ZERO

func do_slash(v: Vector2) -> void:
	if lesson == "heavy":
		return
	if lesson == "parry" and v.dot(fight.a.get("dir", Vector2.ZERO)) > -0.5:
		hud.toast("ปัดตามลูกศร")
		return
	if fight.slash(v):
		learned("parry")
		if fight.st in [Fight.S.OPEN, Fight.S.BROKEN]:
			learned("open")

func _up(i: int, _p: Vector2) -> void:
	hud.swipe_end(i)
	if not touches.has(i):
		return
	var role: String = touches[i].role
	touches.erase(i)
	if role == "block" and fight:
		fight.set_block(false)
	elif role == "draw" and mode == M.MAGIC and draw_pts.size() > 3:
		_finish_magic()

static func glyph(pts: PackedVector2Array) -> String:
	if pts.size() < 4:
		return ""
	var r := Rect2(pts[0], Vector2.ZERO)
	var ln := 0.0
	for i in range(1, pts.size()):
		r = r.expand(pts[i])
		ln += pts[i].distance_to(pts[i - 1])
	var dg := r.size.length()
	if dg < 70.0:
		return ""
	var gap := pts[0].distance_to(pts[-1])
	if gap / ln > 0.88:
		return "bolt"
	if gap < dg * 0.42 and minf(r.size.x, r.size.y) > dg * 0.3:
		return "heal"
	return "fire"

func _finish_magic() -> void:
	var g := glyph(draw_pts)
	set_mode(M.FIGHT)
	if g == "":
		hud.toast("วาดไม่ชัด ลองใหม่อีกครั้ง")
		return
	fight.cast(g)

# ---------------------------------------------------------------- what happens on screen for each rule event
func _on_ev(n: String, d: Dictionary) -> void:
	hud.on_ev(n, d)
	match n:
		"idle":
			foe.play(_f_idle, 0.35)
			hero_z = HERO.z
		"wind":
			var w: float = d.time
			var L := Vector2(-d.dir.x, d.dir.y)
			if d.heavy:
				foe.play(func(t): return foe.thrust(-0.25 * smoothstep(0.0, w * 0.8, t)), minf(0.4, w * 0.6))
				play("roar", -9.0, 1.5)
			else:
				foe.play(func(t): return foe.swing(L, lerpf(-88.0, -128.0, smoothstep(0.0, w, t))), minf(0.45, w * 0.65))
			hero_z = HERO.z
			_teach_attack(d)
		"strike":
			play("swing_big", -2.0, randf_range(0.9, 1.05))
			var L := Vector2(-d.dir.x, d.dir.y)
			if d.heavy:
				foe.play(func(t): return foe.thrust(pow(minf(t / Fight.STRIKE_T, 1.0), 2.0), minf(t / Fight.STRIKE_T, 1.0)), 0.05)
			else:
				foe.play(func(t): return foe.swing(L, lerpf(-128.0, 4.0, pow(minf(t / Fight.STRIKE_T, 1.0), 1.9)), 1.0, minf(t / Fight.STRIKE_T, 1.0)), 0.04)
		"rec":
			pass
		"slash":
			_hero_slash(d)
		"dodge":
			var s: int = d.side
			play("swing1", -8.0, 0.7)
			hero.play(func(t): return _h_dodge(t, s), 0.06)
			var tw := create_tween()
			tw.tween_property(self, "hero_x", s * 1.0, 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(self, "hero_x", 0.0, 0.33).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		"guard":
			hero.play(_h_block if d.on else _h_idle, 0.09)
		"parry":
			var c := _clash()
			burst(c, 1.6 if d.perfect else 1.0, Color(1.0, 0.72, 0.42))
			play("parry" if d.perfect else "clang%d" % randi_range(1, 3), 0.0, randf_range(0.95, 1.05))
			shake = 0.75 if d.perfect else 0.5
			stop_t = 0.07 if d.perfect else 0.04
			if d.perfect:
				slow(0.35, 0.22)
				_pop(ring, c, 0.2, 2.6, 0.35, Color(1.0, 0.8, 0.45))
			buzz(35 if d.perfect else 20)
			var L := Vector2(-d.dir.x, d.dir.y)
			foe.play(func(t): return _shock(foe.swing(L, lerpf(0.0, -62.0, 1.0 - exp(-t * 11.0))), t), 0.03)
			teach("open")
		"dodged":
			if fight.a.has("heavy"):
				sv.seen["heavy"] = true
			_foe_follow()
			play("swing2", -6.0)
			slow(0.45, 0.16)
			teach("open")
		"blocked":
			var c := hero.global_position + Vector3(0.0, 1.35, -0.6)
			burst(c, 0.8, Color(1.0, 0.75, 0.45))
			play("block", 0.0, randf_range(0.92, 1.05))
			shake = 0.55
			buzz(40)
			hero.play(func(t): return _h_block(t, exp(-t * 9.0)), 0.02)
			foe.play(func(t): return _shock(foe.swing(Vector2(-fight.a.dir.x, fight.a.dir.y), lerpf(0.0, -35.0, 1.0 - exp(-t * 9.0))), t), 0.05)
			if d.broke:
				play("break", -3.0, 1.2)
		"hurt":
			_foe_follow()
			play("hurt")
			play("hit1", -4.0, 0.7)
			shake = 0.95
			stop_t = 0.05
			buzz(90)
			var dx: float = d.dir.x
			hero.play(func(t): return _h_hurt(t, dx), 0.05)
			hero.position.z += 0.3
		"clink":
			burst(foe.global_position + Vector3(0, 1.75, 0.75), 0.5, Color(1.0, 0.75, 0.4))
			play("clang%d" % randi_range(1, 3), -5.0, 1.25)
			shake = maxf(shake, 0.25)
			foe.play(func(t): return _f_guard(t), 0.07)
			hud.toast("ศัตรูตั้งการ์ดอยู่ รอจังหวะปัดป้อง")
		"open":
			foe.play(_f_open, 0.18)
			hero_z = 0.35
			teach("open")
		"broken":
			play("break")
			slow(0.3, 0.35)
			shake = 0.8
			burst(foe.global_position + Vector3(0, 1.9, 0.4), 1.6, Color(1.0, 0.6, 0.25))
			_pop(ring, foe.global_position + Vector3(0, 1.8, 0.4), 0.3, 4.0, 0.5, Color(1.0, 0.6, 0.3))
			foe.play(_f_broken, 0.28)
			hero_z = 0.12
			set_heat(0.25)
			buzz(60)
			lesson = "" if lesson != "parry" else lesson
			teach("open")
		"ehit":
			_foe_hit(d)
		"roar":
			foe.play(_f_roar, 0.3)
			hero.play(_h_block, 0.15)
			hero_z = 1.35
			set_heat(2.2)
			play("roar", 3.0, 0.8)
			shake = 1.1
			buzz(300)
			_pop(ring, foe.global_position + Vector3(0, 1.6, 0.3), 0.5, 9.0, 0.9, Color(1.0, 0.35, 0.12))
			create_tween().tween_property(arena.env, "ambient_light_energy", 0.45, 1.2)
		"super":
			play("charge", 0.0, 1.4)
			play("crit")
			hero.play(func(t): return _h_super(t), 0.05)
			hero_z = 0.0
			shake = 1.0
			create_tween().tween_property(arena.rune, "emission_energy_multiplier", 0.0, 2.6).from(6.0)
			_pop(ring, hero.global_position + Vector3(0, 1.0, -0.6), 0.3, 6.0, 0.5, Color(0.4, 0.7, 1.0))
		"cast":
			_cast(d.kind)
		"win":
			_win()
		"lose":
			_lose()

func _teach_attack(d: Dictionary) -> void:
	var id := "heavy" if d.heavy else "parry"
	if sv.seen.has(id):
		return
	var f := fight
	var wait: float = maxf(0.05, d.time + Fight.STRIKE_T - 0.26)
	get_tree().create_timer(wait, false).timeout.connect(func():
		if fight == f and mode == M.FIGHT and f.st in [Fight.S.WIND, Fight.S.STRIKE] and f.parry_q == 0 and f.dodge_t < 0.0:
			teach(id))

func slow(v: float, tm: float) -> void:
	slow_v = v
	slow_t = tm

func _clash() -> Vector3:
	return foe.tip.lerp(foe.base, 0.45).lerp(hero.global_position + Vector3(0.1, 1.45, -0.95), 0.6)

func _foe_follow() -> void:
	var L := Vector2(-fight.a.dir.x, fight.a.dir.y)
	if fight.a.has("heavy"):
		foe.play(func(t): return foe.thrust(1.0 - 0.5 * smoothstep(0.08, 0.4, t), 1.0 - smoothstep(0.1, 0.4, t)), 0.02)
	else:
		foe.play(func(t): return foe.swing(L, lerpf(4.0, 108.0, 1.0 - exp(-t * 13.0)), 1.0, 1.0 - 0.6 * smoothstep(0.1, 0.5, t)), 0.02)

func _foe_hit(d: Dictionary) -> void:
	var at := foe.global_position + Vector3(randf_range(-0.2, 0.2), 1.25 if fight.st == Fight.S.BROKEN else 1.7, 0.42)
	match d.kind:
		"slash", "crit":
			var crit: bool = d.kind == "crit"
			play("crit" if crit else "hit%d" % randi_range(1, 2), -1.0, randf_range(0.92, 1.1))
			burst(at, 1.3 if crit else 0.75, Color(1.0, 0.55, 0.22))
			embers.global_position = at
			embers.restart()
			shake = maxf(shake, 0.6 if crit else 0.33)
			stop_t = 0.06 if crit else 0.03
			buzz(25 if crit else 12)
			if fight.st in [Fight.S.OPEN, Fight.S.BROKEN]:
				var dx: float = d.dir.x
				var fn := _f_open if fight.st == Fight.S.OPEN else _f_broken
				foe.play(func(t):
					var p: Dictionary = fn.call(t)
					var k := exp(-t * 10.0)
					p.cr += Vector3(0.10, -dx * 0.30, dx * 0.12) * k
					p.nr += Vector3(0.12, -dx * 0.5, 0) * k
					return p, 0.03)

func _cast(kind: String) -> void:
	hero.play(func(t): return _h_cast(t), 0.08)
	match kind:
		"heal":
			play("heal")
			motes.global_position = hero.global_position + Vector3(0, 0.9, 0)
			motes.restart()
			_light(hero.global_position + Vector3(0, 1.5, 0.3), Color(0.5, 1.0, 0.6), 7.0)
		"bolt":
			play("thunder")
			_strike_bolt()
			shake = 1.0
			buzz(120)
		"fire":
			play("fire")
			play("thunder", -10.0, 1.6)
			blaze.global_position = foe.global_position + Vector3(0, 0.9, 0.3)
			blaze.restart()
			_light(foe.global_position + Vector3(0, 1.5, 1.0), Color(1.0, 0.45, 0.12), 14.0)
			shake = 0.8
			buzz(100)

func _win() -> void:
	set_mode(M.WIN)
	hero_z = 0.3
	slow(0.22, 1.5)
	play("crit", 2.0, 0.8)
	play("break", 0.0, 0.8)
	burst(foe.global_position + Vector3(0, 1.8, 0.4), 2.2, Color(1.0, 0.6, 0.25))
	foe.play(_f_death, 0.12)
	hero.play(func(t): return _h_victory(t), 0.4)
	create_tween().tween_method(set_heat, heat, 0.0, 2.0)
	arena.env.ambient_light_energy = 0.62
	get_tree().create_timer(0.55).timeout.connect(func(): play("win"))
	buzz(200)
	var st: Dictionary = fight.stat
	var gain: int = 80 + 40 * fight.elvl + st.perfect * 5 + st.parry * 2 + (40 if st.hurt == 0 else 0)
	_xp(gain, true)

func _lose() -> void:
	set_mode(M.LOSE)
	slow(0.3, 0.9)
	hero.play(_h_death, 0.12)
	foe.play(_f_idle, 0.8)
	arena.env.ambient_light_energy = 0.62
	get_tree().create_timer(0.4).timeout.connect(func(): play("lose"))
	_xp(int(20 + 70.0 * (1.0 - fight.e_hp / fight.e_max)), false)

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
	result = {"won": won, "xp": gain, "up": sv.lvl - l0, "stat": fight.stat, "foe": fight.elvl}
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
	if mode == M.INTRO and mt < 3.0:
		_walk(p, hero.clock * 6.4, 0.24)
	return p

func _walk(p: Dictionary, a: float, s: float) -> void:
	p.fr = Vector3(0.12, maxf(0.0, cos(a)) * 0.13, -sin(a) * s)
	p.fl = Vector3(-0.12, maxf(0.0, -cos(a)) * 0.13, sin(a) * s)
	p.hip.y += 0.02 * cos(2.0 * a)

func _hero_slash(d: Dictionary) -> void:
	var v: Vector2 = d.dir
	var T: float = d.time
	var par: bool = d.parry
	play("swing%d" % randi_range(1, 2), -5.0, randf_range(0.92, 1.12))
	if not par and fight.st in [Fight.S.OPEN, Fight.S.BROKEN]:
		hero_z = -0.12 if fight.st == Fight.S.BROKEN else 0.0
	hero.play(func(t):
		var th: float
		if t < T:
			th = lerpf(-105.0, 0.0, pow(t / T, 2.0 if par else 1.3))
		elif par:
			th = -32.0 * (1.0 - exp(-(t - T) * 16.0))
		else:
			th = lerpf(0.0, 112.0, 1.0 - exp(-(t - T) * 17.0))
		var p := hero.swing(v, th, 1.0, 0.55)
		var k := smoothstep(T + 0.20, T + 0.42, t)
		return Rig.mixp(p, _h_idle(t), k) if k > 0.0 else p, 0.05)

func _h_dodge(t: float, s: int) -> Dictionary:
	var p := _h_idle(t)
	var k := sin(clampf(t / 0.46, 0.0, 1.0) * PI)
	p.hip += Vector3(-0.10 * s, -0.24, 0.05) * k
	p.cr += Vector3(-0.30, 0, -0.42 * s) * k
	p.hr += Vector3(0, 0, -0.2 * s) * k
	p.fr += Vector3(0.12 + 0.1 * s, 0.05, 0.1) * k
	p.fl += Vector3(-0.12 + 0.1 * s, 0.05, 0.0) * k
	p.g += Vector3(0.05, -0.12, 0.1) * k
	return p

func _h_block(t: float, kick := 0.0) -> Dictionary:
	var p := _h_idle(t)
	p.hip = Vector3(0, 0.80, 0.03 + 0.10 * kick)
	p.cr = Vector3(-0.18 + 0.2 * kick, 0.25, 0)
	p.l = Vector3(0.0, 1.27, -0.44 + 0.17 * kick)
	p.sn = Vector3(0, 0.12, -1)
	p.g = Vector3(0.40, 0.92, 0.05)
	p.d = Vector3(0.2, 0.35, -0.9)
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

func _f_idle(t: float) -> Dictionary:
	var p := _f_base(t)
	var w := sin(foe.clock * 1.5)
	p.hip.y += 0.012 * w
	p.cr = Vector3(-0.10 + 0.03 * w, -0.28, 0)
	p.hr = Vector3(-0.03, -0.2, 0)
	p.nr = Vector3(-0.10, 0.05 * sin(foe.clock * 0.7), 0)
	p.g = Vector3(0.26, 1.06 + 0.02 * w, -0.33)
	p.d = Vector3(0.42, 0.80, -0.30)
	p.e = Vector3(0.6, 0, -0.6)
	if mode == M.INTRO and mt < 3.0:
		_walk(p, foe.clock * 7.4, 0.26)
	return p

func _f_guard(t: float) -> Dictionary:
	var p := _f_base(t)
	var k := exp(-t * 9.0)
	p.cr = Vector3(-0.08 + 0.15 * k, 0.1, 0)
	p.g = Vector3(0.20, 1.24, -0.42 + 0.08 * k)
	p.d = Vector3(-0.88, 0.45, -0.12)
	p.e = Vector3(0, 0.2, -1)
	return p

func _f_open(t: float) -> Dictionary:
	var p := _f_base(t)
	var w := sin(foe.clock * 4.0)
	p.two = 0.0
	p.hip = Vector3(0.03, 0.80, -0.05)
	p.cr = Vector3(-0.42 + 0.05 * w, 0.30, 0.08)
	p.nr = Vector3(-0.35, 0.1, 0.1)
	p.g = Vector3(0.44, 0.80, -0.22)
	p.d = Vector3(0.55, -0.28, -0.75)
	p.l = Vector3(-0.34, 0.86, -0.34)
	return p

func _f_broken(t: float) -> Dictionary:
	var p := _f_base(t)
	var w := sin(foe.clock * 3.4)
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

func _f_roar(t: float) -> Dictionary:
	var p := _f_base(t)
	var k := smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(1.4, 1.8, t))
	var j := sin(foe.clock * 47.0) * 0.012 * k
	p.two = 0.0
	p.cr = Vector3(0.32 * k + j, 0, j)
	p.nr = Vector3(0.45 * k + j, 0, 0)
	p.g = Vector3(0.62, 1.12 + 0.1 * k, -0.1)
	p.d = Vector3(0.75, 0.55, 0.15)
	p.l = Vector3(-0.62, 1.12 + 0.1 * k, -0.1)
	return p

func _f_death(t: float) -> Dictionary:
	var a := _f_broken(t)
	a.hip = Vector3(0, 0.44, 0.08)
	a.fr = Vector3(0.18, 0.05, 0.42)
	a.fl = Vector3(-0.18, 0.05, 0.42)
	a.g = Vector3(0.46, 0.50, -0.12)
	a.d = Vector3(0.75, -0.18, -0.6)
	a.l = Vector3(-0.42, 0.45, -0.05)
	var k := smoothstep(1.3, 2.3, t)
	foe.rotation.x = -k * k * 1.32
	foe.position.y = 0.10 * k
	a.cr = Vector3(lerpf(0.30, -0.15, smoothstep(0.2, 1.2, t)), 0, 0)
	a.nr = Vector3(lerpf(0.45, -0.55, smoothstep(0.3, 1.2, t)) * (1.0 - k), 0, 0)
	if t > 2.1 and not has_meta("fell"):
		set_meta("fell", true)
		play("block", 2.0, 0.6)
		play("step", 4.0, 0.6)
		shake = 1.0
	elif t < 1.0 and has_meta("fell"):
		remove_meta("fell")
	return a

func _shock(p: Dictionary, t: float) -> Dictionary:
	var k := exp(-t * 7.0)
	p.cr += Vector3(0.28, 0, 0) * k
	p.nr += Vector3(0.25, 0, 0) * k
	p.hip += Vector3(0, -0.02, 0.10) * k
	return p

# ---------------------------------------------------------------- effects
func set_heat(v: float) -> void:
	heat = v
	var m: StandardMaterial3D = foe.get_meta("glow")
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
	flash.omni_range = 7.0
	flash.light_energy = 0.0
	add_child(flash)
	star = _sprite("glow")
	ring = _sprite("ring")
	bolt = MeshInstance3D.new()
	bolt.visible = false
	add_child(bolt)
	for q in [[hero, Color(0.55, 0.78, 1.0)], [foe, Color(1.0, 0.45, 0.16)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
		var m := Arena.sprite_mat("glow", Color.WHITE)
		m.albedo_texture = null
		m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		add_child(mi)
		trails.append({"rig": q[0], "col": q[1], "node": mi, "pts": []})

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

func _strike_bolt() -> void:
	var k := preload("res://scripts/kit.gd").new()
	var m := Armor.glow(Color(0.55, 0.75, 1.0), 14.0)
	var end := foe.global_position + Vector3(0, 2.0, 0.1)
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
