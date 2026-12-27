extends Node
## Pictures for the store: godot --resolution 1920x1080 --fixed-fps 30 res://tools/shots.tscn -- /folder [name ...]
## and the wide one: --resolution 1024x500 ... -- /folder wide
const Sk = preload("res://scripts/play/skills.gd")
const Pf = preload("res://scripts/play/profile.gd")
const Battle = preload("res://scripts/play/battle.gd")
var g: Node
var dir := "/tmp"
var want: Array = []

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false
func go(m: String) -> void:
	g.ready_to_walk = false
	g.battle.clear()
	g.place.go(m)
	for i in 900:
		await frames(1)
		if g.ready_to_walk: break
	g.hud.ban = {}
	g.story.breach.state = 0; g.story.breach.t = 999.0; g.battle.folk.clear()
	g.hud.feed_.clear(); g.hud.cards.clear(); g.battle.combo = 0
func on(n: String) -> bool: return want.is_empty() or n in want
func crowd(kinds: Array, at: Vector3, face: float, lv := 24) -> void:
	for i in kinds.size():
		var f = g.battle.add_foe(kinds[i], at + Vector3(-2.2 + 4.4 * i / maxf(kinds.size() - 1, 1), 0.3, 0.6 * (i % 2)).rotated(Vector3.UP, face), lv)
		f.yaw = face + PI
		f.st = 1
		f.cool = 0.4 + 0.5 * i
func form(i: int, relic: String) -> void:
	g.prof.wear(g.prof.add(Pf.holy(relic, 24)), i)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	want = a.slice(1)
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://shots.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	var pf = g.prof
	pf.taught.start = true
	pf.lv = 24
	pf.cleared = {"station": 1, "tale": 1}
	pf.gold = 84250
	pf.stones = 126
	add_child(g)
	for i in 900:
		if g.ready_to_walk: break
		await frames(1)
	for q in [["lyra", "swift", "ไลรา"], ["neera", "mage", "นีรา"], ["leon", "great", "ลีออน"]]: pf.add_person(Pf.person(q[0], q[1], q[2]))
	for i in 34: pf.add(pf.thing(Pf.SLOT[(i * 5) % 7], [1, 2, 3, 1, 2, 3, 2][i % 7], 14 + i % 9, Sk.ORDER[i % 4]))
	for i in 4:
		pf.arm_best(i)
		pf.spend_all(i)
	for id in ["judge", "rain", "tornado", "spin", "hole", "p_hp", "p_crit"]: pf.known.append(id)
	g.changed()
	var b = g.battle
	g.hud.safe()
	if on("1_team"):
		await go("tale")
		b.clear()
		var f: float = g.me.yaw
		g.me.put(g.me.position + Battle.fwd(f) * 6.0, f); g.eye.behind(g.me)
		crowd(["puppet", "puppet", "puppet", "bramble"], g.me.position + Battle.fwd(f) * 4.4, f)
		await frames(40)
		b.me.busy = 0.0; b.skill("quake"); await frames(13)
		await snap("1_team")
	if on("2_god"):
		await go("throne")
		b.clear()
		form(0, "spear_z"); g.changed()
		var f: float = g.me.yaw
		g.me.put(g.me.position + Battle.fwd(f) * 4.0, f); g.eye.behind(g.me); g.eye.yaw = f + 0.25
		crowd(["brute", "witch", "frost", "stalker"], g.me.position + Battle.fwd(f) * 5.0, f)
		await frames(3); b.ascend(); await frames(70)
		g.hud.ban = {}
		b.me.busy = 0.0; b.skill("g_storm"); await frames(14)
		await snap("2_god")
		b.me.god_t = 0.01; await frames(3)
	if on("3_fly"):
		await go("metro")
		var o: Vector3 = g.me.position
		g.me.mount(g.place.world)
		g.me.put(o + Vector3(0, 46, 0) - Battle.fwd(g.me.yaw) * 60.0, g.me.yaw); g.me.riding = true
		g.eye.behind(g.me); g.eye.tilt = -0.20
		g.touch.stick_on = true; g.touch.stick_at = g.hud.stick_home(); g.touch.stick = Vector2(0.12, -1)
		await frames(34)
		await snap("3_fly")
		g.touch.clear(); g.me.dismount()
	if on("4_lord"):
		await go("desert")
		var L = b.foes.filter(func(q): return q.boss)[0]
		for q in b.foes.duplicate():
			if q != L: b.foes.erase(q)
		L.locked = false
		var f: float = L.yaw + PI
		g.me.put(g.place.world.push(L.pos - Battle.fwd(f) * 6.0, 0.5), f); g.eye.behind(g.me)
		L.st = 1
		for i in 130:
			b.me.hp = b.me.hp_max
			if i % 14 == 0: b.attack()
			await frames(1)
		g.hud.ban = {}
		b.me.super_m = 100.0; b.me.busy = 0.0; b.finisher(); await frames(11)
		await snap("4_lord")
	if on("5_ice"):
		await go("ice")
		b.clear()
		g.prof.cur = 2; g.muster(true); await frames(4)
		var f: float = g.me.yaw
		g.me.put(g.me.position + Battle.fwd(f) * 3.0, f); g.eye.behind(g.me)
		crowd(["icewolf", "icewolf", "icewolf"], g.me.position + Battle.fwd(f) * 6.0, f)
		await frames(20)
		b.me.busy = 0.0; b.skill("meteor"); await frames(32)
		await snap("5_ice")
	if on("6_make"):
		RenderingServer.render_loop_enabled = true
		g.hud.open("who"); g.hud.sel = 2; await frames(3)
		g.hud.press("looks"); await frames(2)
		g.hud.mk.hc = 6; g.hud.mk.m = {"eye": 0.5, "jaw": -0.3}; g.hud.booth_near = true
		await frames(12); await snap("6_make")
	if on("7_skill"):
		g.hud.open("skill"); g.hud.sel = 0; g.hud.look_at = "judge"; g.hud.line = "tank"; g.hud.clip_t = 0.75
		await frames(3); await snap("7_skill")
	if on("8_gear"):
		RenderingServer.render_loop_enabled = true
		form(0, "hammer")
		g.changed()
		g.hud.open("gear"); g.hud.sel = 0; g.hud.pick = pf.worn_in("weapon", "", 0).id; g.hud.as_god = true
		await frames(8); await snap("8_gear")
	if want.has("wide"):
		await go("throne")
		b.clear()
		for i in 4: form(i, ["spear_z", "khopesh", "scythe", "gungnir"][i])
		g.changed()
		var f: float = g.me.yaw
		var o: Vector3 = g.me.position + Battle.fwd(f) * 6.0
		for h in [b.me]:
			h.god_t = 20.0
			g.show_.dress(h, g.look_of(h.who))
		g.set_process(false)
		g.hud.visible = false
		var k := 0
		for h in [b.me]:
			var a_ = g.show_.crew[h.id]
			var p: Vector3 = o + Vector3([-0.2, -1.7, -3.2, -4.6][k], 0, [0.0, 0.7, 0.2, 0.9][k]).rotated(Vector3.UP, f)
			if h == b.me: g.me.put(p, 0.0)
			a_.rig.position = Vector3.ZERO if h == b.me else p
			a_.arm(true, true)
			for i in 20: a_.tick(0.05, Vector2.ZERO, f + [0.10, 0.0, -0.1, -0.2][k])
			g.show_.People.plain(a_.rig, false)
			k += 1
		g.eye.fov = 34.0
		var c: Vector3 = o + Vector3(-1.35, 1.35, 0).rotated(Vector3.UP, f)
		g.eye.look_at_from_position(c + Vector3(0, 0.25, -6.6).rotated(Vector3.UP, f), c)
		g.show_.fx.sigil(o + Vector3(-2.2, 0.03, 0).rotated(Vector3.UP, f), 5.0, g.show_.fx.BLUE, 9.0, 8.0)
		g.show_.fx.tick(0.8)
		var ui := CanvasLayer.new()
		ui.layer = 9
		add_child(ui)
		for q in [["MeBlade", 92, Vector2(48, 150), "res://assets/fonts/Kanit-SemiBoldItalic.ttf", Color(1, 1, 1)], ["ดาบเหนือเมฆ", 44, Vector2(56, 262), "res://assets/fonts/Kanit-SemiBoldItalic.ttf", Color(1.0, 0.82, 0.42)]]:
			var l := Label.new()
			l.text = q[0]
			l.position = q[2]
			l.add_theme_font_override("font", load(q[3]))
			l.add_theme_font_size_override("font_size", q[1])
			l.add_theme_color_override("font_color", q[4])
			l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.08, 0.9))
			l.add_theme_constant_override("outline_size", 18)
			ui.add_child(l)
		await frames(3)
		await snap("wide")
	get_tree().quit()
