extends Node
## Checks the finger rules on the real game: one finger cuts, two fingers dash the way they are dragged.
const Fight = preload("res://scripts/fight.gd")
var g: Node
var got := []
var shots := ""
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.trim_prefix("--shots=")
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_touch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	for k in ["move", "parry", "red", "open", "super", "skill", "block", "take"]: g.sv.seen[k] = true
	g.sv.heroes.append(load("res://scripts/gear.gd").person("tank", "kael", "K"))
	add_child(g)
	run()
func t(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; g._input(e)
func m(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; g._input(e)
func frames(k: int) -> void:
	for i in k: await get_tree().process_frame
func spot(id: String) -> Vector2:
	var b = g.hud.btn[id]
	return b.get_center() if b is Rect2 else Vector2(b.x, b.y)
func press(id: String) -> void:
	t(9, spot(id), true); t(9, spot(id), false)
func drag(w: Array, v: Vector2, n := 6) -> void: ## moves fingers [index, start] together by v
	for k in range(1, n + 1):
		for q in w: m(q[0], q[1] + v * k / n)
		await frames(1)
func rest() -> void: ## calm field: full life, foes far and still, nothing on cooldown
	var f: Fight = g.fight
	g.touches.clear(); g.joy_on = false; g.joy = Vector2.ZERO
	f.me.pos = Vector2.ZERO; f.me.dash_t = -1.0; f.me.dash_n = f.me.dashes; f.me.slash_t = 0.0; f.me.busy = 0.0; f.me.hurt_t = 0.0; f.me.hp = f.me.hp_max; f.me.pend.clear(); f.me.vel = Vector2.ZERO; f.me.yaw = 0.0
	for k in f.me.cd: f.me.cd[k] = 0.0
	for q in f.foes: q.pos = Vector2(0, -7.0)
	got.clear()
func say(s: String, ok: bool) -> void:
	print(s, ": ", ok, "" if ok else "   " + str(got))
func n(e: String) -> int:
	return got.filter(func(x): return x[0] == e).size()
func away(want: Vector2) -> bool: ## one dash, and it went the way of the drag as seen on the screen
	return n("dash") == 1 and n("dash") > 0 and got.filter(func(x): return x[0] == "dash")[0][1].dot(want.normalized()) > 0.97
func run() -> void:
	await frames(12); press("play"); await frames(24)
	press("crowd_1"); await frames(30); press("go")
	while g.mode != g.M.FIGHT: await frames(1)
	var f: Fight = g.fight
	f.ev.connect(func(a, d): if d.hero == f.me.id and a in ["dash", "slash", "skill", "super"]: got.append([a, d.get("dir", Vector2.ZERO).rotated(g.cam_yaw)]))
	var A := Vector2(640, 330); var B := Vector2(780, 300)
	if shots != "": await film(A, B); get_tree().quit(); return
	for q in [["right", Vector2(150, 0)], ["left", Vector2(-150, 0)], ["up", Vector2(0, -150)], ["down", Vector2(0, 150)], ["slant", Vector2(110, -110)]]:
		rest(); t(2, A, true); await drag([[2, A]], q[1]); t(2, A + q[1], false); await frames(2)
		say("1 finger %s cuts only" % q[0], n("slash") == 1 and n("dash") == 0)
		rest(); t(2, A, true); t(3, B, true); await drag([[2, A], [3, B]], q[1])
		t(2, A + q[1], false); t(3, B + q[1], false); await frames(20)
		say("2 fingers %s dash that way, no cut" % q[0], away(q[1]) and n("slash") == 0)
	var R := Vector2(150, 0)
	rest(); t(2, A, true); m(2, A + R * 0.6); t(3, B, true); await drag([[2, A + R * 0.6], [3, B]], R); t(2, A, false); t(3, B, false)
	say("late second finger still dashes", away(R) and f.me.pend.is_empty())
	rest(); t(2, A, true); t(3, B, true); m(2, A + R * 0.25); m(3, B + R * 0.25); t(2, A + R * 0.25, false); t(3, B + R * 0.25, false); await frames(2)
	say("short flick dashes once", away(R) and n("slash") == 0)
	var J: Vector2 = g.hud.joy_home()
	rest(); t(1, J, true); m(1, J + Vector2(0, -90)); await frames(20); t(2, A, true); t(3, B, true); await drag([[2, A], [3, B]], R)
	say("walking up, 2 fingers right: goes right", away(R)); say("stick still held", g.joy_on and g.joy.y < -0.8); t(2, A, false); t(3, B, false); t(1, J, false)
	rest(); t(1, J, true); m(1, J + Vector2(0, -90)); await frames(20); t(2, A, true); await drag([[2, A]], R); t(2, A, false)
	say("walking, 1 finger: cuts, no dash", n("slash") == 1 and n("dash") == 0 and g.joy_on); t(1, J, false)
	rest(); t(1, J, true); t(2, A + Vector2(200, 0), true); await drag([[1, J], [2, A + Vector2(200, 0)]], R); t(2, A, false)
	say("both thumbs land together: walk and cut", n("slash") == 1 and n("dash") == 0 and g.joy_on); t(1, J, false)
	var L := Vector2(430, 400)
	rest(); t(2, L, true); t(3, L + Vector2(150, 0), true); await drag([[2, L], [3, L + Vector2(150, 0)]], -R); t(2, L, false); t(3, L, false)
	say("2 fingers left of centre dash", away(-R) and not g.joy_on)
	rest(); t(2, A, true); t(3, B, true); await drag([[3, B]], R * 1.6); t(3, B, false); t(2, A, false)
	say("resting finger, other cuts", n("slash") == 1 and n("dash") == 0)
	rest(); t(2, A, true); t(3, B, true)
	for k in 8: m(2, A - R * k / 8.0); m(3, B + R * k / 8.0); await frames(1)
	t(2, A, false); t(3, B, false); say("spreading fingers does nothing", got.is_empty())
	rest(); f.me.dash_n = 0; f.me.dash_cd = 9.0; t(2, A, true); t(3, B, true); await drag([[2, A], [3, B]], R); t(2, A, false); t(3, B, false)
	say("not ready: no dash and no stray cut", got.is_empty())
	rest(); f.foes[0].pos = Vector2(0, -2.0); var id: String = f.me.k.skills[0]; t(2, spot(id), true); t(3, spot(f.me.k.skills[1]), true); t(2, spot(id), false); t(3, spot(f.me.k.skills[1]), false); await frames(1)
	say("tapping two buttons together still works", n("skill") == 1)
	rest(); t(4, spot("block"), true); await frames(5); say("big button raises the shield", f.me.blocking); t(4, spot("block"), false); await frames(2); say("and lowers it", not f.me.blocking)
	await frames(30); rest(); f.foes[0].pos = Vector2(0, -2.0); press("attack"); await frames(3); say("attack button: one tap one cut", n("slash") == 1 and n("dash") == 0)
	await frames(30); rest(); f.foes[0].pos = Vector2(0, -2.0); t(5, spot("attack"), true); await frames(45); var many: int = n("slash"); t(5, spot("attack"), false); say("held it goes on", many >= 3); await frames(30); say("and stops with the finger", n("slash") <= many + 1)
	rest(); t(1, J, true); m(1, J + Vector2(90, 0)); await frames(3); press("dodge"); await frames(2); say("dodge button goes where the stick points", away(R)); t(1, J, false); await frames(20)
	rest(); f.foes[0].pos = Vector2(0, -2.0); await frames(2); press("dodge"); await frames(2); say("without the stick it goes away from the foe", n("dash") == 1 and got.filter(func(x): return x[0] == "dash")[0][1].y > 0.85); await frames(20)
	rest(); f.me.pos = Vector2(0, 3.0); t(1, J, true); m(1, J + Vector2(0, -90)); f.foes[0].pos = Vector2(0, -6.0); t(5, spot("attack"), true); await frames(20); say("walks and cuts at once", n("slash") >= 1 and g.joy_on and f.me.vel.length() > 0.5); t(5, spot("attack"), false); t(1, J, false)
	f.me.relic = true; f.me.god_m = 100.0; g.sv.heroes[0].worn.weapon = "spear_z"; g.sv.own.spear_z = 0; f.me.gods = ["g_storm", "g_spear"]
	for k in f.me.gods: f.me.cd[k] = 0.0
	await frames(3); rest(); press("god"); await frames(3); say("god button changes the shape and the skills", f.me.god_t > 19.0 and f.me.skills == f.me.gods and g.men[0].rig.get_meta("parts").body == "o_m_zeus")
	await frames(40); rest(); f.foes[0].pos = Vector2(0, -2.0); press("g_storm"); await frames(3); say("god skill works", n("skill") == 1)
	f.me.god_t = 0.05; await frames(6); say("and it ends", f.me.god_t <= 0.0 and not "g_storm" in f.me.skills and g.men[0].rig.get_meta("parts").body == "o_m_tank_c")
	await frames(30); rest(); t(2, A, true); await drag([[2, A]], R); t(2, A, false); t(2, A, true); await drag([[2, A]], -R); t(2, A, false)
	say("fingers leave no trace", g.touches.is_empty())
	get_tree().quit()
func film(A: Vector2, B: Vector2) -> void: ## stills for people: a cut close to the foe, then dashes; no time runs out between slow frames
	var f: Fight = g.fight
	for q in [["cut", Vector2(300, -150), 1], ["left", Vector2(-260, 0), 2], ["right", Vector2(260, 0), 2]]:
		rest(); f.foes[0].pos = Vector2(0, -2.3); await frames(14)
		t(2, A, true)
		if q[2] == 2: t(3, B, true)
		for k in range(1, 13):
			m(2, A + q[1] * k / 12.0)
			if q[2] == 2: m(3, B + q[1] * k / 12.0)
		for k in 9:
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s%s_%d.png" % [shots, q[0], k])
			await frames(1)
			for i in g.hud.streaks: for w in g.hud.streaks[i]: w[1] = Time.get_ticks_msec()
			if not g.hud.mark.is_empty(): g.hud.mark[2] = Time.get_ticks_msec() - 90
		t(2, A, false); t(3, B, false); print("FILM ", q[0], got); await frames(12)
