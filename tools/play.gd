extends Node
## Plays the real game through touch events: left thumb on the stick, right thumb swipes and taps.
## Args: --cls=mage --mates=tank,swift --crowd=3 --stage=2 --lose --fresh --shots=/tmp/x --max=900
const Fight = preload("res://scripts/fight.gd")
const R = preload("res://scripts/roster.gd")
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
	g.save_path = "user://test_%s.cfg" % arg.get("cls", "x")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	if not arg.has("fresh"):
		for k in ["move", "parry", "red", "open", "super", "skill", "block", "take"]: g.sv.seen[k] = true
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
func spot(id: String) -> Vector2:
	var b = g.hud.btn.get(id)
	if b == null: print("NO BUTTON ", id); return Vector2(-99, -99)
	return b.get_center() if b is Rect2 else Vector2(b.x, b.y)
func tap(id: String) -> void:
	var p := spot(id); touch(p, true, 2); touch(p, false, 2)
func swipe(v: Vector2) -> void: # v is y up
	var c := Vector2(720, 330); var s := Vector2(v.x, -v.y)
	touch(c - s * 60, true, 3)
	for k in [-20.0, 30.0, 80.0]: move(c + s * k, 3)
	touch(c + s * 80, false, 3)
func walk(w: Vector2) -> void: ## walk on the floor in a world direction, through the stick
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
	tap("play"); await frames(24)
	var cls: String = arg.get("cls", "tank")
	if g.sv.cls != cls: tap("lead_" + cls); await frames(3)
	for m in arg.get("mates", "").split(",", false): tap("mate_" + m); await frames(2)
	tap("crowd_" + arg.get("crowd", "2")); await frames(40); await shot("team")
	tap("go"); await frames(30); await shot("intro")
	while g.mode == g.M.INTRO: await frames(1)
	var f: Fight = g.fight
	if f.me.cls != cls or f.foes.size() != int(arg.get("crowd", "2")) or f.heroes.size() != 1 + arg.get("mates", "").split(",", false).size(): print("TEAM WRONG ", f.me.cls, f.foes.size(), f.heroes.size())
	f.rng.seed = 3
	f.ev.connect(func(a, d):
		var mine: bool = d.hero == f.me.id
		var key: String = a + (("_" + d.id) if a in ["skill", "area"] else ("_red" if a == "wind" and d.heavy else ""))
		log[key] = log.get(key, 0) + 1
		if arg.has("shots") and log[key] <= 1 and (mine or a in ["down", "up", "roar", "kill"]): later(key))
	var fr := 0
	var held := false
	var cost := 0.0
	var worst := 0.0
	while g.mode == g.M.FIGHT and fr < int(arg.get("max", "9000")):
		await get_tree().process_frame
		fr += 1
		cost += Performance.get_monitor(Performance.TIME_PROCESS); worst = maxf(worst, Performance.get_monitor(Performance.TIME_PROCESS))
		if g.mode != g.M.FIGHT: break
		if arg.has("fresh") and g.lesson != "" and not seen_l.has(g.lesson):
			seen_l[g.lesson] = true; await frames(4); await shot("lesson_" + g.lesson)
		if fr == 200 and f.heroes.size() > 1 and arg.has("swap"): tap("take_%d" % (1 if f.me.id != 1 else 2)); print("SWAP now ", f.me.cls)
		if fr == 260:
			walk(Vector2.ZERO); g.pause(); await frames(2); await shot("pause"); tap("resume"); joy = false
		var t = f.target(); var me: Fight.Hero = f.me
		if t == null: continue
		var to: Vector2 = t.pos - me.pos
		if arg.has("lose") and fr > 60: walk(to if to.length() > 1.8 else Vector2.ZERO); continue
		var far := 5.0 if me.cls == "mage" else 1.9
		var hot: Fight.Foe = null
		for q in f.foes:
			if q.tti() < 9.0 and f.in_blade(q) and (hot == null or q.tti() < hot.tti()): hot = q
		var k: int = f.stat.parry + f.stat.dodge
		if hot:
			var v: Vector2 = hot.pos - me.pos
			if me.cls == "tank" and k % 2 == 1 and g.lesson != "parry":
				walk(Vector2.ZERO)
				if not held and hot.tti() < 0.5: touch(spot("block"), true, 4); held = true
				if hot.tti() < 0.03: f.stat.dodge += 1
			elif hot.heavy() or g.lesson == "red" or me.cls == "mage":
				walk(Vector2(-v.y, v.x))
				if hot.tti() < 0.2 or g.lesson == "red": tap("dash")
			elif k % 4 == 2 and g.lesson != "parry": walk(-v)
			else:
				walk(Vector2.ZERO)
				if hot.tti() < (0.17 if k % 2 else 0.3) and hot.parry_q == 0: swipe(-hot.a.dir)
			continue
		if held: touch(Vector2.ZERO, false, 4); held = false
		walk(to if to.length() > far else Vector2.ZERO)
		if me.slash_t <= 0.0 and (me.cls == "mage" or (t.st in [Fight.S.OPEN, Fight.S.BROKEN] and to.length() < 3.6)):
			side = -side; swipe(Vector2(side, [0.0, -0.8, 0.7][fr % 3]).normalized())
		elif to.length() < 6.0 and fr % 11 == 0:
			if me.super_m >= 100.0 and to.length() < 4.0: tap("super")
			else:
				for s in me.k.skills:
					if f.ready_skill(s) and (R.SKILL[s].what != "around" or to.length() < 2.6): tap(s); break
	print("END mode=", g.mode, " cls=", f.me.cls, " frames=", fr, " t=", int(f.stat.time), " hp=", int(f.me.hp), " foes left=", f.alive().size(), " stat=", f.stat, "\nCPU ms per frame ", snappedf(1000.0 * cost / maxi(fr, 1), 0.01), " worst ", snappedf(1000.0 * worst, 0.1), "\nEVENTS ", log)
	await frames(14); await shot("end1"); await frames(60); await shot("result"); await frames(50); await shot("result2")
	if arg.has("fresh"):
		tap("team"); await frames(10); print("BACK TO TEAM ", g.hud.page == "team" and g.mode == g.M.MENU)
		tap("go"); await frames(20); print("SECOND ", g.mode == g.M.INTRO, " foes=", g.foes.size())
	get_tree().quit()
func later(a: String) -> void:
	await frames({"wind": 20, "wind_red": 24, "strike": 5, "slash": 4, "parry": 3, "hurt": 3, "dash": 5, "missed": 2, "ehit": 1, "roar": 22, "broken": 16, "open": 9, "super": 5, "blocked": 2, "down": 30, "up": 16, "kill": 22, "take": 6}.get(a, 5)); await shot(a)
