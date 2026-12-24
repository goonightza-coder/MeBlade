extends Node
## Drives the real game through touch events and saves pictures. Args: --skill=1 --shots=/tmp/x --lose --fresh
const Fight = preload("res://scripts/fight.gd")
var g: Node
var n := 0
var arg := {}
var next := 0.0
var clock := 0.0
var side := 1
var swiping := []
var log := {}
var acted := ""
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(4)
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_%s.cfg" % ("lose" if arg.has("lose") else "win")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	if not arg.has("fresh"): g.sv.seen = {"parry": true, "heavy": true, "open": true, "super": true, "magic": true}
	if arg.has("low"): g.sv.hq = false
	add_child(g)
	run()
func shot(s: String) -> void:
	if not arg.has("shots"): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%02d_%s.jpg" % [arg.shots, n, s]); n += 1
func touch(p: Vector2, on: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; g._input(e)
func tap(id: String) -> void:
	var b = g.hud.btn.get(id)
	if b == null: print("NO BUTTON ", id); return
	var p: Vector2 = b.get_center() if b is Rect2 else Vector2(b.x, b.y)
	touch(p, true); touch(p, false)
func drag(pts: Array, i := 0) -> void:
	touch(pts[0], true, i)
	for p in pts.slice(1):
		var e := InputEventScreenDrag.new(); e.index = i; e.position = p; g._input(e)
	touch(pts[-1], false, i)
func swipe(v: Vector2) -> void: # v is y up
	var c := Vector2(640, 330); var s := Vector2(v.x, -v.y)
	drag([c - s * 60, c - s * 20, c + s * 30, c + s * 80])
func frames(k: int) -> void:
	for i in k: await get_tree().process_frame
func run() -> void:
	await frames(12); await shot("menu")
	for pg in ["help", "settings"]:
		tap(pg); await frames(3); await shot(pg)
		if pg == "settings": tap("credits"); await frames(3); await shot("credits")
		tap("back"); await frames(2)
	tap("play"); await frames(30); await shot("intro"); await frames(40); await shot("intro2")
	while g.mode == g.M.INTRO: await frames(1)
	var f: Fight = g.fight
	f.rng.seed = 3
	f.ev.connect(func(a, _d):
		log[a] = log.get(a, 0) + 1
		if arg.has("shots") and log[a] <= 2: later(a))
	var fr := 0
	while g.mode in [g.M.FIGHT, g.M.MAGIC] and fr < int(arg.get("max", "6000")):
		await get_tree().process_frame
		fr += 1
		if g.mode != g.M.FIGHT: continue
		if arg.has("lose") and fr > 200: continue
		var due: bool = f.tti() < (0.16 if f.stat.parry % 2 == 0 else 0.34)
		if arg.has("fresh") and g.lesson in ["parry", "heavy"]:
			if acted != g.lesson: acted = g.lesson; await frames(4); await shot("lesson_" + g.lesson)
			due = true
		elif arg.has("fresh") and not (g.sv.seen.has("parry")): due = false
		if due and f.parry_q == 0 and f.dodge_t < 0:
			if f.a.has("heavy"): tap("right" if fr % 2 else "left")
			elif f.stat.block < 1 and f.stat.parry == 2:
				var b: Vector3 = g.hud.btn["block"]; touch(Vector2(b.x, b.y), true, 1)
			else: touch(Vector2.ZERO, false, 1); swipe(-f.a.dir)
		elif f.st in [Fight.S.OPEN, Fight.S.BROKEN] and f.slash_t <= 0.0:
			side = -side; swipe(Vector2(side, [0.0, -0.8, 0.7][fr % 3]).normalized())
		elif f.st == Fight.S.IDLE and f.super_m >= 100.0: tap("super")
		elif f.st == Fight.S.IDLE and f.mana >= 100.0:
			tap("magic"); await frames(3)
			var k: int = log.get("cast", 0) % 3
			var pts := []
			for i in 21:
				var u := i / 20.0
				pts.append([Vector2(640 - 130 + 260 * u, 260 + 160 * (1.0 - absf(2 * u - 1))), Vector2(640, 240 + 220 * u), Vector2(640 + 110 * sin(TAU * u), 360 - 110 * cos(TAU * u))][k])
			touch(pts[0], true)
			for p in pts.slice(1):
				var e := InputEventScreenDrag.new(); e.position = p; g._input(e)
			await frames(2); await shot("magic%d" % k); touch(pts[-1], false)
			if g.mode == g.M.MAGIC: print("GLYPH FAILED ", k)
		if fr == 260:
			g.pause(); await frames(2); await shot("pause"); tap("resume")
	print("END mode=", g.mode, " frames=", fr, " events=", log, " stat=", f.stat, " hp=", int(f.p_hp), " foe=", int(f.e_hp))
	await frames(12); await shot("end1"); await frames(60); await shot("end2"); await frames(70); await shot("result")
	print("save ", g.sv)
	get_tree().quit()
func later(a: String) -> void:
	await frames({"wind": 22, "strike": 5, "slash": 3, "parry": 2, "hurt": 3, "dodge": 5, "ehit": 1, "roar": 25, "broken": 14, "open": 7, "super": 5, "cast": 4, "blocked": 1}.get(a, 2)); await shot(a)
