extends Node
## Photographs every skill in the real game. Args: --cls=tank --only=bash,quake --at=4,9,16 --shots=/tmp/x --hud
const R = preload("res://scripts/roster.gd")
const Fight = preload("res://scripts/fight.gd")
var arg := {}
var g: Node
func frames(k: int) -> void:
	for i in k: await get_tree().process_frame
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("="); arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(7)
	g = load("res://main.tscn").instantiate(); g.save_path = "user://test_fx.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	for k in ["move", "parry", "red", "open", "super", "skill", "block", "take"]: g.sv.seen[k] = true
	add_child(g)
	if arg.has("foe"): await foe(); get_tree().quit(); return
	for c in arg.get("cls", "tank,swift,mage,great").split(","):
		for sl in ["weapon", "outfit", "shield"]:
			if g.sv.worn[c][sl] != "": g.sv.worn[c][sl] = g.sv.worn[c][sl].trim_suffix("c") + "r"
		var all: Array = R.CLASS[c].skills + ["super", "hold"]
		for id in all:
			if arg.has("only") and not id in arg.only.split(","): continue
			g.sv.cls = c; g.sv.crowd = 3; g.sv.kit[c] = R.CLASS[c].pick.duplicate()
			if R.SKILL.has(id) and not id in g.sv.kit[c]: g.sv.kit[c][0] = id
			g.start_stage(); g.set_mode(g.M.FIGHT); g.fight.begin()
			var f: Fight = g.fight
			f.rng.seed = 3
			f.me.pos = Vector2(0, 2.2)
			var far: bool = c == "mage" or id in ["disk", "knives", "wave", "charge", "pierce", "leap", "split"]
			var P := [Vector2(0.2, -2.0), Vector2(-1.9, -2.6), Vector2(2.1, -2.8)] if far else [Vector2(0.2, 0.2), Vector2(-1.7, 0.6), Vector2(1.9, 0.5)]
			if id in ["disk", "knives", "wave"]: P[0].y = -4.4
			for i in 3: f.foes[i].pos = P[i]; f.foes[i].t = -99.0; f.foes[i].cool = 99.0; f.foes[i].tgt = f.me; f.foes[i].yaw = PI; f.foes[i].hp = 99999.0; f.foes[i].hp_max = 99999.0
			g.cam_p = Vector3(0, 3.2, 6.2)
			for i in 26:
				for q in f.foes: q.t = -99.0
				await frames(1)
			g.hud.visible = arg.has("hud")
			if id == "super": f.me.super_m = 100.0; f.use_super()
			elif id == "hold":
				f.block(true); await frames(32 if c != "swift" else 6)
				if c in ["mage", "great"]: f.block(false)
				elif c == "swift": f._riposte(f.me, f.foes[0])
				else: f._emit("blocked", f.me, f.foes[0], {})
			else: f.skill(id)
			if arg.has("film"):
				for q in int(arg.film):
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s_%s_%s_%03d.jpg" % [arg.shots, c, id, q], 0.95)
					await frames(1)
				continue
			var n := 0
			var best := {"bash": "8,12", "charge": "6,12", "disk": "9,10", "quake": "14,20", "wall": "10,24", "pierce": "6,10", "storm": "10,18", "knives": "6,7,9", "clone": "6,14", "poison": "7,16", "vanish": "6,14", "fire": "7,12", "bolt": "8,12", "ice": "10,18", "meteor": "20,31,37", "barrier": "9,20", "heal": "8,18", "sweep": "5,9", "split": "15,21", "leap": "9,17", "wave": "6,7,9", "rage": "7,24", "shout": "14,20", "super": "9,14,20,26", "hold": "3,7"}
			for t in arg.get("at", best[id]).split(","):
				await frames(int(t) - n); n = int(t)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_%s_%s_%02d.jpg" % [arg.shots, c, id, n], 0.93)
	get_tree().quit()

## --foe=king --atk=slam,rtl --stage=5 --at=10,20,30: one foe does its things in its own scene
func foe() -> void:
	g.sv.cls = arg.get("cls", "tank"); g.sv.lvl = 10; g.sv.foe = 99; g.sv.stage = int(arg.get("stage", "1"))
	g.hud.lay = int(arg.get("lay", "1")); g.sv.left = arg.has("left")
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
