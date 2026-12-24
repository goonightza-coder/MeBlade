extends Node
## Plays the real game through touch events: left thumb on the stick, right thumb swipes and taps. Args: --shots=/tmp/x --lose --fresh --stage=3
const Fight = preload("res://scripts/fight.gd")
var g: Node
var n := 0
var arg := {}
var side := 1
var log := {}
var joy := false
var seen_l := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(4)
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_%s.cfg" % ("lose" if arg.has("lose") else "win")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	if not arg.has("fresh"):
		for k in ["move", "parry", "red", "open", "super", "skill"]: g.sv.seen[k] = true
	g.sv.foe = int(arg.get("stage", "1")); g.sv.lvl = g.sv.foe
	add_child(g)
	run()
func shot(s: String) -> void:
	if not arg.has("shots"): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%02d_%s.jpg" % [arg.shots, n, s]); n += 1
func touch(p: Vector2, on: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; g._input(e)
func move(p: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; g._input(e)
func tap(id: String) -> void:
	var b = g.hud.btn.get(id)
	if b == null: print("NO BUTTON ", id); return
	var p: Vector2 = b.get_center() if b is Rect2 else Vector2(b.x, b.y)
	touch(p, true, 2); touch(p, false, 2)
func swipe(v: Vector2) -> void: # v is y up
	var c := Vector2(720, 330); var s := Vector2(v.x, -v.y)
	touch(c - s * 60, true, 3)
	for k in [-20.0, 30.0, 80.0]: move(c + s * k, 3)
	touch(c + s * 80, false, 3)
## walk on the floor in a world direction, through the stick
func walk(w: Vector2) -> void:
	var h: Vector2 = g.hud.joy_home()
	if w.length() < 0.1:
		if joy: touch(h, false, 1); joy = false
		return
	if not joy: touch(h, true, 1); joy = true
	move(h + w.normalized().rotated(g.cam_yaw) * 90.0, 1)
func frames(k: int) -> void:
	for i in k: await get_tree().process_frame
func run() -> void:
	await frames(12); await shot("menu")
	for pg in ["help", "settings"]:
		tap(pg); await frames(3); await shot(pg)
		if pg == "settings": tap("credits"); await frames(3)
		tap("back"); await frames(2)
	tap("play"); await frames(30); await shot("intro")
	while g.mode == g.M.INTRO: await frames(1)
	var f: Fight = g.fight
	f.rng.seed = 3
	f.ev.connect(func(a, d):
		var key: String = a + (("_" + d.id) if a == "skill" else ("_red" if a == "wind" and d.heavy else ""))
		log[key] = log.get(key, 0) + 1
		if arg.has("shots") and log[key] <= (2 if a in ["wind", "parry", "broken"] else 1): later(key))
	var start := f.pos
	var fr := 0
	while g.mode == g.M.FIGHT and fr < int(arg.get("max", "9000")):
		await get_tree().process_frame
		fr += 1
		if g.mode != g.M.FIGHT: break
		if arg.has("fresh") and g.lesson != "" and not seen_l.has(g.lesson):
			seen_l[g.lesson] = true; await frames(4); await shot("lesson_" + g.lesson)
		var t = f.target()
		if t == null: continue
		var to: Vector2 = t.pos - f.pos
		if arg.has("lose") and fr > 100: walk(to if to.length() > 1.8 else Vector2.ZERO); continue
		var k: int = f.stat.parry + f.stat.dodge
		if t.tti() < 9.0 and to.length() < f.reach(t) + 0.8:
			if t.heavy() or g.lesson == "red":
				walk(Vector2(-to.y, to.x))
				if t.tti() < 0.2 or g.lesson == "red": tap("dash")
			elif k % 4 == 2 and g.lesson != "parry": walk(-to)
			else:
				walk(Vector2.ZERO)
				if t.tti() < (0.17 if k % 2 else 0.3) and t.parry_q == 0: swipe(-t.a.dir)
		else:
			walk(to if to.length() > 1.9 else Vector2.ZERO)
			if t.st in [Fight.S.OPEN, Fight.S.BROKEN] and f.slash_t <= 0.0 and to.length() < 3.6:
				side = -side; swipe(Vector2(side, [0.0, -0.8, 0.7][fr % 3]).normalized())
			elif t.st == Fight.S.IDLE and to.length() < 4.5 and fr % 9 == 0:
				if f.super_m >= 100.0: tap("super")
				else:
					for s in ["wave", "fire", "thrust", "aegis", "bolt", "heal"]:
						if f.ready_skill(s): tap(s); break
		if fr == 260:
			walk(Vector2.ZERO); g.pause(); await frames(2); await shot("pause"); tap("resume"); joy = false
	print("END mode=", g.mode, " frames=", fr, " walked=", int(g.walked), " events=", log, " stat=", f.stat, " hp=", int(f.p_hp))
	await frames(14); await shot("end1"); await frames(60); await shot("result"); await frames(50); await shot("result2")
	print("save ", g.sv)
	if arg.has("fresh"):
		tap("again"); await frames(20); print("SECOND ", g.mode == g.M.INTRO, " foes=", g.foes.size()); tap("x") if false else null
	get_tree().quit()
func later(a: String) -> void:
	await frames({"wind": 20, "wind_red": 24, "strike": 5, "slash": 4, "parry": 3, "hurt": 3, "dash": 4, "missed": 2, "ehit": 1, "roar": 22, "broken": 16, "open": 7, "super": 5, "skill_wave": 9, "skill_fire": 9, "skill_thrust": 5, "skill_aegis": 10, "skill_bolt": 3, "skill_heal": 10, "kill": 22}.get(a, 2)); await shot(a)
