extends Node
## Walks through the real menus and takes a picture after every step.
## --do=play,wait,shot:team,edit_0,...  ; --faces=/tmp/f_ renders the face pictures; words with : are orders, the rest are buttons
const G = preload("res://scripts/gear.gd")
const R = preload("res://scripts/roster.gd")
const Figs = preload("res://scripts/figs.gd")
var g: Node
var arg := {}
var n := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(7)
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_pages.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	if not arg.has("fresh"): fill(g.sv)
	add_child(g)
	run()
static func fill(sv: Dictionary) -> void:
	for i in G.ITEM: sv.own[i] = [0, 3, 5, 7][hash(i) % 4]
	for k in R.BOOK:
		for i in R.BOOK[k]: sv.book[i] = 1 + hash(i) % 4
	var T := [["swift", "aria", "อาเรีย"], ["tank", "kael", "เคล"], ["mage", "lyra", "ไลรา"], ["great", "dorn", "ดอร์น"]]
	for q in T:
		var p := G.person(q[0], q[1], q[2])
		p.lvl = 12; p.pts = 6; p.xp = 200
		for a in p.st: p.st[a] = 5
		sv.heroes.append(p)
	sv.heroes[0].worn = {"weapon": "swift_w_n", "outfit": "swift_o_n", "shield": "tank_s_c", "ring": ["ring9", "ring_raven"], "neck": "neck_ra", "ear": "ear1", "brace": "brace_hermes"}
	sv.heroes[1].worn = {"weapon": "spear_z", "outfit": "tank_o_l", "shield": "tank_s_l", "ring": ["", ""], "neck": "", "ear": "", "brace": ""}
	sv.heroes[2].worn = {"weapon": "mage_w_n", "outfit": "mage_o_n", "shield": "tank_s_c", "ring": ["ring1", ""], "neck": "neck7", "ear": "", "brace": ""}
	sv.heroes[3].worn = {"weapon": "great_w_n", "outfit": "great_o_n", "shield": "tank_s_c", "ring": ["", ""], "neck": "neck_skull", "ear": "", "brace": ""}
	sv.heroes[0].pas = ["p_crit", "p_dash"]
	sv.foe = 7; sv.lead = 0; sv.mates = [1, 2]; sv.lvl = 12
func wait(k: int) -> void:
	for i in k: await get_tree().process_frame
func shot(s: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%02d_%s.png" % [arg.get("out", "/tmp/pg_"), n, s]); n += 1
func faces() -> void:
	g.hud.visible = false
	g.hud.page = "make"; g.hud.draft_i = 0
	for w in Figs.WHO:
		g.hud.draft = G.person("mage", w, "x"); g.dress(0); g.turn = 0.32
		await wait(14)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(arg.faces + w + ".png")
## upper bodies in an outfit on nothing, for the pictures in the bag
func bags() -> void:
	g.hud.visible = false
	g.hud.page = "make"; g.hud.draft_i = 0; g.hud.m_body = true
	for x in g.arena.find_children("*", "GeometryInstance3D", true, false): x.visible = false
	g.arena.env.background_mode = Environment.BG_CLEAR_COLOR; g.arena.env.fog_enabled = false; g.arena.env.glow_enabled = false
	get_viewport().transparent_bg = true
	var who := {"tank": "kael", "swift": "lyra", "mage": "aria", "great": "dorn"}
	for c in who:
		g.hud.draft = G.person("mage", who[c], "x"); g.hud.draft.worn.outfit = c + "_o_n"; for i in g.sv.own: g.sv.own[i] = 0
		g.dress(0); g.pool.h0[0].get_meta("held")[0].visible = false; g.turn = 0.30
		await wait(30)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(arg.bags + c + ".png")
func run() -> void:
	await wait(12)
	g.hud.wait_t = 0.0
	if arg.has("faces"): await faces(); get_tree().quit(); return
	if arg.has("bags"): await bags(); get_tree().quit(); return
	for id in arg.do.split(","):
		var q: PackedStringArray = id.split(":")
		if q[0] == "shot": await wait(int(arg.get("w", "10"))); await shot(q[1])
		elif q[0] == "wait": await wait(int(q[1]) if q.size() > 1 else 10)
		elif q[0] == "set": g.hud.set(q[1], q[2])
		elif q[0] == "fight": while g.mode != g.M.FIGHT: await wait(1)
		elif q[0] == "stat": print("#DRAWS ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " TRIS ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " VRAM MB ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6), " TEX ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6))
		elif q[0] == "full": g.fight.me.god_m = 100.0; g.fight.me.super_m = 100.0
		elif q[0] == "win": 
			for f in g.fight.alive(): f.hp = 1.0
			for f in g.fight.alive().duplicate(): g.fight._damage(g.fight.me, f, 1e9, "super")
		elif q[0] == "turn": g.turn = float(q[1])
		else:
			await wait(2)
			if not g.hud.btn.has(id): print("NO BUTTON ", id, " on ", g.hud.page, " have ", g.hud.btn.keys())
			else: g.press(id)
	get_tree().quit()
