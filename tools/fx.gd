extends Node
## Photographs every skill in the real game. Args: --cls=tank --only=bash,quake --at=4,9,16 --shots=/tmp/x --hud
const R = preload("res://scripts/roster.gd")
const Fight = preload("res://scripts/fight.gd")
var arg := {}
var g: Node
func frames(k: int) -> void:
	for i in k: await get_tree().process_frame
const G = preload("res://scripts/gear.gd")
const WHO := {"tank": "kael", "swift": "lyra", "mage": "aria", "great": "dorn"}
const SELF := ["wall", "clone", "poison", "vanish", "barrier", "heal", "rage", "thorn", "banner", "drain", "blood", "g_dash", "g_scarab", "rock", "taunt"]
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("="); arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(7)
	g = load("res://main.tscn").instantiate(); g.save_path = "user://test_fx.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	for k in ["move", "parry", "red", "open", "super", "skill", "block", "take", "god"]: g.sv.seen[k] = true
	for i in G.ITEM: g.sv.own[i] = 0
	for k in R.BOOK:
		for i in R.BOOK[k]: g.sv.book[i] = 1
	for c in R.ORDER: g.sv.heroes.append(G.person(c, WHO[c], c))
	add_child(g)
	if arg.has("foe"): await foe(); get_tree().quit(); return
	var L := []
	if arg.has("all"):
		for k in ["tank", "swift", "mage", "great"]: L += R.BOOK[k]
		for r in G.RELIC:
			for i in G.RELIC[r][2]:
				if not i in L: L.append(i)
		if arg.has("part"): # --part=0/3
			var q: PackedStringArray = arg.part.split("/"); var M := []
			for i in L.size():
				if i % int(q[1]) == int(q[0]): M.append(L[i])
			L = M
	else: L = Array(arg.only.split(","))
	for id in L: await one(id)
	get_tree().quit()

func one(id: String) -> void:
	var god: bool = id.begins_with("g_") or id == "ascend"
	var item: String = arg.get("item", "spear_z") if id == "ascend" else (G.lender(id) if god else "")
	var c: String = arg.get("cls", "")
	if c == "":
		c = R.line(id) if not god else (G.ITEM[item][1] if G.ITEM[item][1] != "" else {"neck_ra": "mage", "ring_scarab": "tank", "ring_raven": "great", "brace_hermes": "swift"}.get(item, "mage"))
		if not c in R.ORDER: c = "tank"
	var n0: int = R.ORDER.find(c)
	var p: Dictionary = g.sv.heroes[n0]
	p.worn = G.start_worn(c); p.kit = R.CLASS[c].pick.duplicate(); p.gkit = ["", "", "", ""]
	for sl in ["weapon", "outfit", "shield"]: p.worn[sl] = p.worn[sl].trim_suffix("c") + arg.get("tier", "r")
	if god:
		if G.ITEM[item][0] == "ring": p.worn.ring[0] = item
		else: p.worn[G.ITEM[item][0]] = item
	g._tidy(p)
	if R.SKILL.has(id):
		if god: p.gkit[0] = id
		elif not id in p.kit: p.kit[0] = id
	g.sv.lead = n0; g.sv.crowd = 3; g.sv.mates = []
	g.start_stage(); g.set_mode(g.M.FIGHT); g.fight.begin()
	var f: Fight = g.fight
	f.rng.seed = 3
	if god and id != "ascend":
		f.me.god_t = 99.0; f.me.skills = f.me.gods
		G.shape(p.worn)
		load("res://scripts/figs.gd").dress(g.men[0].rig, g.look_of(p, p.worn, true)); g.men[0].rig.set_meta("god", G.RELIC[item][0])
	f.me.pos = Vector2(0, 2.2)
	var s: Dictionary = R.SKILL.get(id, {})
	var what: String = s.get("what", "")
	var far: bool = what in ["shot", "hook", "chain", "at"] or id in ["charge", "pierce", "leap", "step", "ray", "g_storm", "g_sun"]
	if what == "at" and s.r < 1.7: far = c == "mage"
	var P := [Vector2(0.2, -2.0), Vector2(-1.9, -2.6), Vector2(2.1, -2.8)] if far else [Vector2(0.2, 0.2), Vector2(-1.7, 0.6), Vector2(1.9, 0.5)]
	if what == "line": P = [Vector2(0.1, 0.0), Vector2(-0.4, -2.0), Vector2(0.5, -3.9)]
	if what == "shot": P[0].y = -3.6
	if what == "summon": P = [Vector2(0.2, -1.6), Vector2(-2.6, -1.2), Vector2(2.8, -1.3)]
	for i in 3: f.foes[i].pos = P[i]; f.foes[i].t = -99.0; f.foes[i].cool = 99.0; f.foes[i].tgt = f.me; f.foes[i].yaw = PI; f.foes[i].hp = 99999.0; f.foes[i].hp_max = 99999.0
	if s.has("exec"):
		for q in f.foes: q.hp = 20000.0
	g.cam_p = Vector3(0, 3.2, 6.2)
	for i in 26:
		for q in f.foes: q.t = -99.0
		await frames(1)
	g.hud.visible = arg.has("hud")
	if id == "super": f.me.super_m = 100.0; f.use_super()
	elif id == "ascend": f.me.god_m = 100.0; f.ascend()
	elif id == "hold":
		f.block(true); await frames(32 if c != "swift" else 6)
		if c in ["mage", "great"]: f.block(false)
		elif c == "swift": f._riposte(f.me, f.foes[0])
		else: f._emit("blocked", f.me, f.foes[0], {})
	elif not f.skill(id): print("#DID NOT GO ", id)
	if arg.has("film"): # the little films of the skill pages
		var w: float = s.get("wait", 0.2) + s.get("every", 0.0) * s.get("hits", 1)
		var secs := clampf(w + (1.5 if what != "buff" else 1.7), 1.9, 3.6)
		if id in SELF: secs = 2.6
		var k := 0
		for q in int(secs * 30.0):
			if id in SELF and q == 30: f.slash(Vector2(1, 0.2)) # shows what the light is for
			if id in SELF and q == 46: f.slash(Vector2(-1, -0.3))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s%s_%03d.jpg" % [arg.film, id, k], 0.95); k += 1
			await frames(1)
			for z in f.foes: z.t = minf(z.t, -9.0) if z.st == Fight.S.IDLE else z.t
		return
	var n := 0
	var t0 := int(s.get("wait", 0.2) * 30.0)
	for t in arg.get("at", "%d,%d,%d" % [t0 + 3, t0 + 8, t0 + 18]).split(","):
		await frames(int(t) - n); n = int(t)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s_%02d.jpg" % [arg.shots, id, n], 0.93)

## --foe=king --atk=slam,rtl --stage=5 --at=10,20,30: one foe does its things in its own scene
func foe() -> void:
	g.sv.lead = R.ORDER.find(arg.get("cls", "tank")); g.sv.foe = 99; g.sv.stage = int(arg.get("stage", "1"))
	g.sv.left = arg.has("left")
	if arg.has("real"): g.drill = {}; g.sv.foe = 8; g.sv.stage = 8; g.sv.crowd = 2
	else: g.drill = {"foe": arg.foe, "n": int(arg.get("n", "1")), "calm": true, "free": true}
	for a in arg.get("atk", "slam").split(","):
		g.start_stage()
		if arg.has("real"): g.set_mode(g.M.FIGHT); g.fight.begin()
		var f: Fight = g.fight; f.me.pos = Vector2(0, 2.6); f.foes[0].pos = Vector2(0.3, -0.2) if a != "cast" and a != "fan" else Vector2(0.3, -2.6); f.foes[0].yaw = PI; g.hud.visible = arg.has("hud"); g.cam_p = Vector3(0, 3.2, 6.2)
		await frames(16)
		if a == "roar": f._roar(f.foes[0])
		elif a == "fall": f.rule.dummy = false; f._damage(f.me, f.foes[0], 1e9, "super")
		else: f._start_combo(f.foes[0], [a])
		var n := 0
		for t in arg.get("at", "14,34,38").split(","):
			await frames(int(t) - n); n = int(t)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%s_%s_%02d.jpg" % [arg.shots, arg.foe, a, n], 0.93)
