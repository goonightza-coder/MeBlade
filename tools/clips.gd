extends Node
## Films every skill for the skill book: twelve small pictures in one file, assets/clips/<skill>.jpg. Needs a screen:
## godot --resolution 640x360 --fixed-fps 30 res://tools/clips.tscn [-- one two ...]
const Sk = preload("res://scripts/play/skills.gd")
const Pf = preload("res://scripts/play/profile.gd")
var g: Node

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _ready() -> void:
	Pf.trial = true
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://clips.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.prof.taught.start = true
	g.start_map = "throne"
	add_child(g)
	for i in 900:
		if g.ready_to_walk: break
		await frames(1)
	g.hud.visible = false
	g.prof.set_.shake = 0.3
	g.settings()
	DirAccess.make_dir_recursive_absolute("res://assets/clips")
	var want := OS.get_cmdline_user_args()
	var b = g.battle
	b.clear()
	g.eye.fov = 46.0
	var O: Vector3 = g.me.position + g.Battle.fwd(g.me.yaw) * 5.0
	var face: float = g.me.yaw
	for id in Sk.SKILL:
		var s: Dictionary = Sk.SKILL[id]
		if s.what == "pas" or (not want.is_empty() and not id in want): continue
		var cls := ""
		var relic := ""
		var fam := ""
		for c in Sk.ALL:
			if id in Sk.BOOK[c]: cls = c
		for n in Sk.RELIC:
			if id in Sk.RELIC[n][2]:
				relic = n
				cls = Pf.holy(n, 1).cls
		var arm := "" # the weapon of a set that has it
		for q in Pf.Sets.ARTS:
			if Pf.Sets.own(id) and id in Pf.Sets.ARTS[q]: arm = q
		if arm != "":
			for q in Pf.Sets.PIECE:
				for c in Sk.ORDER:
					if Pf.Sets.PIECE[q].get(c, [""])[0] == arm:
						cls = c
						relic = ""
						fam = q
		if cls == "": cls = "swift"
		g.prof.crew[0].worn = {}
		g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "leon", "fist": "kael"}[cls], cls)
		g.prof.arm_best(0)
		if relic != "": g.prof.wear(g.prof.add(Pf.holy(relic, 5)))
		elif fam != "":
			for x in ["weapon", "armor"]: g.prof.wear(g.prof.add(Pf.piece(fam, x, 5, cls)))
		elif cls != "fist": g.prof.wear(g.prof.add(g.prof.thing("weapon", 2, 5, cls)))
		g.changed()
		b.clear()
		g.show_.fx.clear()
		b.calm = true
		var P := O
		for q in [["frost", Vector3(-1.5, 0, 0.2)], ["stalker", Vector3(0.1, 0, -0.5)], ["brute", Vector3(1.6, 0, 0.3)]]:
			var f = b.add_foe(q[0], P + (q[1] + Vector3(0, 0.3, 0)).rotated(Vector3.UP, face), 30)
			f.yaw = face + PI
			f.locked = false
		g.me.put(P - g.Battle.fwd(face) * 3.4, face)
		g.eye.behind(g.me)
		g.eye.yaw = face + 0.42
		g.eye.tilt = -0.30
		b.me.cd.clear(); b.me.buff.clear(); b.me.busy = 0.0; b.me.god_t = 0.0; b.me.hp = b.me.hp_max * 0.7
		if relic != "":
			b.me.god_t = 60.0
			g.show_.dress(b.me, g.look_of(0))
		else: b.me.kit = [id, id, id, id]
		await frames(24)
		var sheet := Image.create(1280, 540, false, Image.FORMAT_RGB8)
		var long: float = clampf(s.get("wait", 0.2) + s.get("hits", 1) * s.get("every", 0.0) + 0.85 + (s.then[-1][0] if s.has("then") else 0.0), 1.1, 2.1 if not s.has("then") else 3.4)
		b.skill(id)
		for i in 12:
			RenderingServer.render_loop_enabled = false
			await frames(maxi(1, roundi(long * 30.0 / 12.0) - 1))
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(320, 180, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, 320, 180), Vector2i(i % 4 * 320, i / 4 * 180))
		sheet.save_jpg("res://assets/clips/%s.jpg" % id, 0.80)
		print("# ", id)
	get_tree().quit()
