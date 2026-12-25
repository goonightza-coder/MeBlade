extends Node
## Plays the real game through touch events: left thumb on the stick, right thumb swipes and taps.
## Args: --cls=mage --mates=tank,swift --crowd=3 --stage=2 --god=spear_z+neck_ra --lose --fresh --shots=/tmp/x --max=900
const Fight = preload("res://scripts/fight.gd")
const R = preload("res://scripts/roster.gd")
const G = preload("res://scripts/gear.gd")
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
	g.sv.foe = int(arg.get("stage", "1"))
	if not arg.has("fresh"):
		for c in R.ORDER:
			var p := G.person(c, {"tank": "kael", "swift": "lyra", "mage": "aria", "great": "dorn"}[c], {"tank": "เคล", "swift": "ไลรา", "mage": "อาเรีย", "great": "ดอร์น"}[c])
			p.lvl = g.sv.foe
			g.sv.heroes.append(p)
	if arg.has("left"): g.sv.left = true; g.sv.bsize = 2
	if arg.has("plus"): for i in G.ITEM: g.sv.own[i] = int(arg.plus)
	if arg.has("rich"): # everything found, legends on
		for i in G.ITEM: g.sv.own[i] = int(arg.get("plus", "2"))
		for k in R.BOOK:
			for i in R.BOOK[k]: g.sv.book[i] = 3
		for p in g.sv.heroes:
			for sl in ["weapon", "outfit", "shield"]: p.worn[sl] = p.worn[sl].trim_suffix("c") + arg.rich
			p.worn.ring = ["ring7", "ring8"]; p.worn.neck = "neck6"
	if arg.has("god"):
		for i in arg.god.split("+"):
			g.sv.own[i] = 3
			for p in g.sv.heroes:
				if G.ITEM[i][0] == "ring": p.worn.ring[0] = i
				else: p.worn[G.ITEM[i][0]] = i
	if arg.has("kit"): # skills to carry, joined by +
		for p in g.sv.heroes:
			var q: PackedStringArray = arg.kit.split("+")
			for i in q.size(): p.kit[i] = q[i]; g.sv.book[q[i]] = 3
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
func flick(w: Vector2) -> void: ## two fingers together, towards a world direction
	var s: Vector2 = w.normalized().rotated(g.cam_yaw) * 40.0; var a := Vector2(640, 330); var b := Vector2(780, 300)
	touch(a, true, 5); touch(b, true, 6)
	for k in [1, 2]: move(a + s * k, 5); move(b + s * k, 6)
	touch(a + s * 2, false, 5); touch(b + s * 2, false, 6)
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
	await frames(12 if not arg.has("shots") else 60); await shot("menu")
	if arg.has("fresh"): await born()
	for pg in (["help", "settings"] if not arg.has("quick") else []):
		tap(pg); await frames(3); await shot(pg)
		if pg == "settings": tap("credits"); await frames(3); tap("back"); await frames(2)
		tap("back"); await frames(2)
	if arg.has("pages"): await pages()
	if arg.has("gear"): await wardrobe()
	tap("play"); await frames(24)
	var cls: String = arg.get("cls", "tank")
	var who := func(c: String) -> int:
		for i in g.sv.heroes.size():
			if G.cls(g.sv.heroes[i].worn) == c: return i
		return 0
	if arg.has("god"): g.sv.lead = R.ORDER.find(cls); g.sv.mates = Array(arg.get("mates", "").split(",", false)).map(func(m): return R.ORDER.find(m))
	else:
		if g.sv.lead != who.call(cls): tap("lead_%d" % who.call(cls)); await frames(3)
		for m in arg.get("mates", "").split(",", false): tap("mate_%d" % who.call(m)); await frames(2)
	tap("crowd_" + arg.get("crowd", "2")); await frames(40); await shot("team")
	tap("go"); await frames(30); await shot("intro")
	while g.mode == g.M.INTRO: await frames(1)
	var f: Fight = g.fight
	if (f.me.cls != cls and not arg.has("god")) or f.foes.size() != int(arg.get("crowd", "2")) or f.heroes.size() != 1 + arg.get("mates", "").split(",", false).size(): print("TEAM WRONG ", f.me.cls, f.foes.size(), f.heroes.size())
	f.rng.seed = 3
	f.ev.connect(func(a, d):
		var mine: bool = d.hero == f.me.id
		var key: String = a + (("_" + d.id) if a in ["skill", "area"] else ("_red" if a == "wind" and d.heavy else ""))
		log[key] = log.get(key, 0) + 1
		if arg.has("shots") and log[key] <= 1 and (mine or a in ["down", "up", "roar", "kill"]): later(key))
	if arg.has("hold"): # shows the big button being held and let go
		f.foes[0].pos = Vector2(0.3, 1.9 if cls != "mage" else -1.5); f.me.pos = Vector2(0, 4.2); f.foes[0].cool = 9.0; f.foes[0].t = -9.0
		await frames(12); touch(spot("block"), true, 4)
		if cls == "swift": f._start_combo(f.foes[0], ["down"]); f.foes[0].tgt = f.me
		await frames(27); await shot("held"); touch(spot("block"), false, 4)
		await frames(5); await shot("let_go"); await frames(4); await shot("after"); get_tree().quit(); return
	if arg.has("weak"): for q in f.foes: q.hp = 20.0
	if arg.has("frail"): f.me.hp = 3.0
	var fr := 0
	var held := false
	var cost := 0.0
	var worst := 0.0
	while g.mode == g.M.FIGHT and fr < int(arg.get("max", "9000")):
		await get_tree().process_frame
		fr += 1
		cost += Performance.get_monitor(Performance.TIME_PROCESS); worst = maxf(worst, Performance.get_monitor(Performance.TIME_PROCESS))
		if g.mode != g.M.FIGHT: break
		if fr == 40 and arg.has("shots"): print("DRAWS ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " TRIS ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " VRAM MB ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6), " TEX ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6))
		if arg.has("fresh") and g.lesson != "" and not seen_l.has(g.lesson):
			seen_l[g.lesson] = true; await frames(4); await shot("lesson_" + g.lesson)
		if fr == 200 and f.heroes.size() > 1 and arg.has("swap"): tap("take_%d" % (1 if f.me.id != 1 else 2)); print("SWAP now ", f.me.cls)
		if fr == 260:
			walk(Vector2.ZERO); g.pause(); await frames(2); await shot("pause"); tap("resume"); joy = false
		var t = f.target(); var me: Fight.Hero = f.me
		if t == null: continue
		var to: Vector2 = t.pos - me.pos
		if (arg.has("lose") or (arg.has("revive") and g.lives == 0)) and fr > 60: walk(to if to.length() > 1.8 else Vector2.ZERO); continue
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
			elif me.cls == "swift" and k % 3 == 1 and me.shield > 26.0 and g.lesson == "":
				walk(Vector2.ZERO)
				if not held and hot.tti() < 0.25: touch(spot("block"), true, 4); held = true
			elif hot.heavy() or g.lesson == "red" or me.cls == "mage":
				walk(Vector2(-v.y, v.x))
				if hot.tti() < 0.2 or g.lesson == "red": flick(Vector2(-v.y, v.x))
			elif k % 4 == 2 and g.lesson != "parry": walk(-v)
			else:
				walk(Vector2.ZERO)
				if hot.tti() < (0.17 if k % 2 else 0.3) and hot.parry_q == 0: swipe(-hot.a.dir)
			continue
		if held and (me.cls in ["tank", "swift"] or me.charge >= 1.0 or not me.blocking): touch(Vector2.ZERO, false, 4); held = false
		if held: walk(Vector2.ZERO); continue
		if me.cls in ["mage", "great"] and to.length() < (7.0 if me.cls == "mage" else 3.2) and t.tti() > 9.0 and fr % 90 < 2 and me.hold_cd <= 0.0: touch(spot("block"), true, 4); held = true; continue
		walk(to if to.length() > far else Vector2.ZERO)
		if me.slash_t <= 0.0 and (me.cls == "mage" or (t.st in [Fight.S.OPEN, Fight.S.BROKEN] and to.length() < 3.6)):
			side = -side; swipe(Vector2(side, [0.0, -0.8, 0.7][fr % 3]).normalized())
		elif to.length() < 6.0 and fr % 11 == 0:
			if me.relic and me.god_m >= 100.0 and me.god_t <= 0.0: tap("god")
			elif me.super_m >= 100.0 and to.length() < 4.0: tap("super")
			else:
				for s in me.skills:
					if f.ready_skill(s) and (R.SKILL[s].what != "around" or to.length() < 2.6): tap(s); break
	if arg.has("revive") and g.mode == g.M.LOSE:
		await frames(90); await shot("lost"); var had: int = g.sv.gold; tap("revive"); await frames(3)
		must("revive", g.mode == g.M.FIGHT and g.sv.gold < had and f.me.alive()); await shot("revived")
		for q in f.alive(): q.hp = 1.0
		while g.mode == g.M.FIGHT and fr < 9000:
			fr += 1; f.me.super_m = 100.0; tap("super"); await frames(4)
	print("END mode=", g.mode, " gold=", g.sv.gold, " cls=", f.me.cls, " frames=", fr, " t=", int(f.stat.time), " hp=", int(f.me.hp), " foes left=", f.alive().size(), " stat=", f.stat, "\nFOUND ", g.result.get("find", "-"), "\nCPU ms per frame ", snappedf(1000.0 * cost / maxi(fr, 1), 0.01), " worst ", snappedf(1000.0 * worst, 0.1), "\nEVENTS ", log)
	await frames(14); await shot("end1"); await frames(60); await shot("result"); await frames(50); await shot("result2")
	if arg.has("fresh"):
		tap("team"); await frames(10); print("BACK TO TEAM ", g.hud.page == "team" and g.mode == g.M.MENU)
		tap("go"); await frames(20); print("SECOND ", g.mode == g.M.INTRO, " foes=", g.foes.size())
	get_tree().quit()
func born() -> void: ## the first person is made
	must("starts in the creator", g.hud.page == "make" and g.sv.heroes.is_empty())
	await shot("make"); g.press("back"); await frames(2); must("cannot leave without a person", g.hud.page == "make")
	tap("msex_m"); await frames(2); tap("mf_b3"); tap("mh_5"); tap("mi_1"); tap("ms_4"); await frames(2)
	must("face chosen", g.hud.draft.who == "b3" and g.hud.draft.hc == 5 and g.hud.draft.skin == 4)
	var b: Rect2 = g.hud.btn["sl_jaw"]; touch(Vector2(b.get_center().x, b.get_center().y), true, 7); move(Vector2(b.end.x - 24, b.get_center().y), 7); touch(Vector2(b.end.x - 24, b.get_center().y), false, 7); await frames(2)
	must("slider", g.hud.draft.m.get("jaw", 0.0) > 0.8)
	tap("m_rnd"); await frames(2); tap("mc_" + arg.get("cls", "tank")); await frames(2); tap("m_dice"); await frames(2); await shot("made")
	tap("m_ok"); await frames(3); must("made", g.sv.heroes.size() == 1 and g.hud.page == "team" and g.sv.heroes[0].name != "")
	tap("make_1"); await frames(3); tap("mc_mage"); await frames(2); tap("m_ok"); await frames(3); must("a second one", g.sv.heroes.size() == 2 and g.sv.mates == [1]); await shot("two")
	tap("mate_1"); await frames(2); must("stays home", g.sv.mates.is_empty()); tap("back"); await frames(2)
func wardrobe() -> void: ## every place of every person: put on, take off, spend points; then the book
	var sv: Dictionary = g.sv
	for i in G.ITEM: sv.own[i] = 1
	tap("gear"); await frames(30)
	for w in sv.heroes.size():
		if sv.heroes.size() > 1: tap("wh_%d" % w); await frames(12)
		var p: Dictionary = sv.heroes[w]
		for t in G.slots(p.worn):
			if not t in G.slots(p.worn): continue
			tap("gs_" + t); await frames(4)
			for id in g.hud.folk.shelf(t).slice(0, 2):
				if not t in G.slots(p.worn) or not g.hud.btn.has("gi_" + id): continue
				var had: Array = G.worn_list(p.worn).duplicate()
				tap("gi_" + id); await frames(6)
				if g.hud.btn.has("wear"): tap("wear"); await frames(2); must("wears " + id, G.worn_list(p.worn) != had)
			await shot("gear_%d_%s" % [w, t])
		p.pts = 9; await frames(2); tap("at_str"); await frames(2); must("point", p.st.str >= 1 and p.pts == 8); tap("at_auto"); await frames(2); must("points", p.pts == 0); tap("at_zero"); await frames(2); must("points back", p.st.str == 0 and p.pts >= 9)
		must("the gods lend", G.lent(p.worn).size() >= 4 and not "" in p.gkit); tap("g_shape"); await frames(20); await shot("shape_%d" % w); tap("g_shape"); await frames(2)
	tap("skills"); await frames(6); await shot("book")
	var p: Dictionary = sv.heroes[g.hud.who]; p.lvl = 20; await frames(2)
	for k in ["tank", "swift", "mage", "great", "all"]:
		tap("kt_" + k); await frames(2)
		var id: String = R.BOOK[k][-1]
		tap("ks_" + id); await frames(2); var had: int = sv.gold; var n0: int = sv.book.get(id, 0); tap("k_learn"); await frames(2); must("learn " + id, sv.book.get(id, 0) == n0 + 1 and sv.gold == had - R.skill_cost(id, n0))
		tap("kset_0"); await frames(2); tap("kp_0" if k == "all" else "kl_2"); await frames(2); must("place " + id, (p.pas[0] if k == "all" else p.kit[2]) == id)
	tap("kt_god"); await frames(2); var gs: String = G.lent(p.worn)[0]; tap("ks_" + gs); await frames(2); tap("kl_3"); await frames(2); must("place god " + gs, p.gkit[3] == gs and p.gkit.count(gs) == 1); await shot("book_god")
	tap("kset_0"); await frames(2); tap("kl_1"); await frames(2); must("no god skill in the plain set", not gs in p.kit)
	tap("back"); await frames(3); tap("back"); await frames(5); must("wardrobe closes", g.hud.page == "")
	var w := G.start_worn("tank"); p.worn = w; g._tidy(p); must("skills leave with the thing", not p.gkit.any(func(i): return i.begins_with("g_")))
	sv.heroes[0].worn = G.start_worn(arg.get("cls", "tank")); sv.heroes[0].kit = R.CLASS[arg.get("cls", "tank")].pick.duplicate(); g._mend(); g._crowd()
	for i in sv.own: sv.own[i] = 0
	for q in sv.heroes: q.lvl = sv.foe
func must(s: String, ok: bool) -> void:
	if not ok: print("PAGE WRONG ", s)
func pages() -> void: ## everything that gold can do, the training ground, the admin page and the save code
	var sv: Dictionary = g.sv
	must("start gold", sv.gold == G.START_GOLD)
	tap("shop"); await frames(6); await shot("shop")
	for t in ["swift", "mage", "great", "outfit", "jewel", "god", "tank"]:
		tap("sh_" + t); await frames(3)
		var id: String = g.hud.more.goods()[-1]; var had: int = sv.gold
		if not g.hud.btn.has("si_" + id): tap("s_leaf"); await frames(3)
		tap("si_" + id); await frames(3); await shot("shop_" + t); tap("buy"); await frames(3)
		must("buy " + id, sv.own.has(id) and sv.gold == had - G.price(id))
	tap("wear_shop"); await frames(3); must("wear from shop", "tank_w_n" in G.worn_list(sv.heroes[0].worn))
	var lv: int = sv.heroes[0].lvl; tap("buy_lvl"); await frames(2); must("buy level", sv.heroes[0].lvl == lv + 1 and sv.heroes[0].pts >= 3)
	tap("buy_all"); await frames(3); must("buy all", sv.own.size() == G.ITEM.size()); await shot("shop_full")
	var tab := "tank"
	tap("back"); await frames(3); tap("forge"); await frames(4)
	tap("sh_" + tab); await frames(2); tap("si_tank_w_l"); await frames(3); await shot("forge")
	for i in 3:
		var had: int = sv.gold; tap("forge_go"); await frames(6); await shot("forge_blow%d" % i); await frames(60)
		must("forge pays", sv.gold < had)
	must("forge rises", sv.own.tank_w_l == 3)
	tap("forge_safe"); await frames(2); tap("forge_run"); var n0 := 0
	while sv.own.tank_w_l < 10 and n0 < 6000: await frames(1); n0 += 1
	await frames(16); await shot("forge_top"); await frames(40); must("forge to the top %d" % sv.own.tank_w_l, sv.own.tank_w_l == 10 and not g.forge_on)
	print("TO +10 with ", sv.tally.forge, " blows, gold left ", sv.gold)
	tap("back"); await frames(3); tap("goals"); await frames(4); await shot("goals")
	var had: int = sv.gold; tap("goal_d_forge"); await frames(2); must("claim", sv.gold == had + 20000 and not g.hud.btn.has("goal_d_forge"))
	tap("goal_l_best"); await frames(2); tap("back"); await frames(2)
	tap("settings"); await frames(2); var c: String = g.code(); var lv2: int = sv.heroes[0].lvl
	sv.heroes[0].lvl = 1; sv.own.erase("neck6"); must("save code", g.take_code(c + "\n") and sv.heroes[0].lvl == lv2 and sv.own.has("neck6")); must("bad code", not g.take_code(c.left(-9) + "00-abcdef") and not g.take_code("hello")); print("CODE LENGTH ", c.length())
	tap("admin"); await frames(3); await shot("admin")
	for k in ["gold2", "lv+10", "book", "st+5", "max", "god", "one", "cd", "sup", "foe_hp", "foe_dmg", "speed", "luck", "drop"]: tap("ad_" + k); await frames(2)
	must("admin", sv.book.size() >= 50 and sv.foe >= 6 and sv.own.ring1 == 10 and g.cheat("god") and g.cheat("luck") == 30); await shot("admin_on")
	tap("ad_plain"); await frames(2); must("plain", sv.own.ring1 == 0); tap("ad_max"); await frames(2)
	tap("ad_off"); await frames(2); must("off", not g.cheat("god")); tap("ad_st-1"); await frames(2)
	tap("back"); await frames(2); must("back to settings", g.hud.page == "settings"); tap("back"); await frames(2)
	tap("gear"); await frames(40); tap("gi_tank_w_l"); await frames(2); tap("wear"); await frames(4); tap("gi_tank_w_n"); await frames(8); await shot("compare"); tap("gi_tank_w_l"); await frames(20); await shot("shine"); tap("forge"); await frames(3); must("gear to forge", g.hud.page == "forge" and g.hud.s_item == "tank_w_l")
	tap("back"); await frames(2); must("forge back to gear", g.hud.page == "gear"); tap("back"); await frames(2)
	tap("drill"); await frames(10); must("drill", g.mode == g.M.FIGHT and not g.drill.is_empty())
	for k in R.FOE.size() - 1:
		await frames(12); await shot("drill_" + g.drill.foe); tap("dr_foe"); await frames(3)
	tap("dr_n"); await frames(3); must("three dummies", g.foes.size() == 3); tap("dr_calm"); await frames(3)
	for i in 5:
		for s in g.fight.me.skills: tap(s); await frames(20)
		tap("super"); await frames(30)
	await shot("drill"); var f: Fight = g.fight; must("dummies stand", f.alive().size() == 3 and f.me.hp == f.me.hp_max)
	g.pause(); await frames(2); tap("menu"); await frames(3); must("drill over", g.drill.is_empty() and g.mode == g.M.MENU)
	tap("play"); await frames(3); tap("stage_dn"); await frames(2); var st: int = sv.stage; must("stage down", st == sv.foe - 1); tap("stage_up"); await frames(2); must("stage up", sv.stage == sv.foe)
	if arg.has("stage"): sv.stage = int(arg.stage)
	tap("back"); await frames(3)
func later(a: String) -> void:
	await frames({"wind": 20, "wind_red": 24, "strike": 5, "slash": 4, "parry": 3, "hurt": 3, "dash": 5, "missed": 2, "ehit": 1, "roar": 22, "broken": 16, "open": 9, "super": 5, "blocked": 2, "down": 30, "up": 16, "kill": 22, "take": 6, "release": 6, "riposte": 4, "guard": 14}.get(a, 5)); await shot(a)
