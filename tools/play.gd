extends Node
## Plays the fight and the flight through touch events: every class against the sparring partners, all skills, a fall, the sword in the sky.
## godot --headless --fixed-fps 30 res://tools/play.tscn [-- --shots=/tmp/x --cls=tank --only=fight|fly|look --map=tale]
const Sk = preload("res://scripts/play/skills.gd")
const People = preload("res://scripts/body/people.gd")
var g: Node
var bad := 0
var arg := {}
var top_tris := 0
var seen := {}

func check(what: String, ok: bool) -> void:
	print(what, ": ", ok)
	if not ok: bad += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		var many: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		if many > top_tris + 15000 and many > 280000:
			var near: int = g.show_.foes.values().filter(func(a): return a.rig.visible and not a.rig.get_meta("plain", false)).size()
			print("# %d triangles, %d foes near, %d effects, %s" % [many, near, g.show_.fx.get_child_count(), seen])
		top_tris = maxi(top_tris, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func ev(p: Vector2, on: bool, i: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = p; e.pressed = on
	g._input(e)
func at(key: String) -> Vector2:
	var q = g.hud.keys.get(key)
	if q == null:
		check("key " + key + " is on the screen", false)
		return Vector2(-99, -99)
	return q.get_center() if q is Rect2 else Vector2(q.x, q.y)
func tap(key: String) -> void:
	var p := at(key)
	ev(p, true, 4); await frames(1); ev(p, false, 4)
func stick(v: Vector2) -> void:
	var h: Vector2 = g.hud.stick_home()
	if v == Vector2.ZERO:
		ev(h, false, 0); return
	if not g.touch.stick_on: ev(h, true, 0)
	var e := InputEventScreenDrag.new()
	e.index = 0; e.position = h + v * 80.0; e.relative = Vector2.ZERO
	g._input(e)
func snap(n: String) -> void:
	if not arg.has("shots"): return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [arg.shots, n])
func go(map: String) -> void:
	g.ready_to_walk = false
	g.battle.clear()
	g.place.go(map)
	for i in 900:
		await frames(1)
		if g.ready_to_walk: break
	await frames(10)
func toward(p: Vector3) -> Vector2: ## the stick that leads to a place
	var d: Vector3 = (p - g.me.position).rotated(Vector3.UP, -g.eye.yaw)
	return Vector2(d.x, d.z).normalized()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(3)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_play.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	add_child(g)
	g.battle.rng.seed = 5
	g.battle.happened.connect(func(w, _d): seen[w] = seen.get(w, 0) + 1)
	for i in 900:
		if g.ready_to_walk: break
		await frames(1)
	var only: String = arg.get("only", "all")
	if only in ["all", "look"]: await look()
	if only in ["all", "fight"]: await fight()
	if only in ["all", "fly"]: await fly()
	if only == "count": await count()
	if only == "ride": await ride()
	print("most triangles in a frame: ", top_tris)
	print("PLAY bad=", bad)
	get_tree().quit(1 if bad else 0)

## Every person in every coat can be put on, by the page.
func look() -> void:
	await tap("who")
	await frames(3)
	check("the page opens", g.hud.page == "who")
	for w in People.WHO:
		await tap("w_" + w)
		await frames(2)
		check("becomes " + w, g.who == w and g.show_.hero.rig.get_meta("parts").size() >= 4)
	for c in Sk.ORDER:
		await tap("c_" + c)
		await frames(2)
		check("takes up " + c, g.battle.me.cls == c)
	await snap("page")
	await tap("close")
	await frames(3)
	check("the page closes", g.hud.page == "")

func fight() -> void:
	await go(arg.get("map", "dojo"))
	check("there is somebody to fight", g.battle.foes.size() >= 3)
	for c in ([arg.cls] if arg.has("cls") else Sk.ORDER):
		g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "dorn"}[c], c)
		g.battle.me.hp = g.battle.me.hp_max
		g._people_the_map()
		seen = {}
		var P0: Vector3 = g.battle.foes[0].pos
		g.me.put(P0 + Vector3(1.0, 0, 6.0), 0.0)
		g.eye.behind(g.me)
		await frames(20)
		await snap(c + "_a")
		# skills one after the other, cuts in between
		for i in 4:
			for k in 30:
				if g.battle.me.busy <= 0.0 and not g.me.leaping(): break
				await frames(1)
			await tap("s%d" % i)
			var w: float = Sk.SKILL[g.battle.me.k.pick[i]].get("wait", 0.25)
			await frames(int(w * 30) + 3)
			await snap("%s_s%d" % [c, i])
			await frames(12)
		check(c + " used four skills", seen.get("skill", 0) == 4)
		g.battle.me.hp = g.battle.me.hp_max
		var p := at("attack")
		ev(p, true, 3)
		for i in 240:
			var f = g.battle.target(30.0)
			if f == null: break
			stick(toward(f.pos) if f.pos.distance_to(g.me.position) > 2.0 else Vector2.ZERO)
			if i % 40 == 24: await snap("%s_c%d" % [c, i / 40])
			await frames(1)
			if not g.battle.me.alive(): break
		ev(p, false, 3); stick(Vector2.ZERO)
		print("   ", c, " ", seen)
		check(c + " hits", seen.get("hit", 0) > 6)
		check(c + " meets resistance", seen.get("wind", 0) > 0)
	# a dodge at the right moment
	g.become("rio", "swift"); g._people_the_map(); seen = {}
	var f = g.battle.foes[0]
	g.me.put(f.pos + Vector3(0, 0, 2.0), 0.0); g.eye.behind(g.me)
	g.battle.me.hp = g.battle.me.hp_max; g.battle.me.safe = 0.0
	for i in 200:
		await frames(1)
		if g.battle.foes.any(func(q): return q.st == 2 and q.t > q.k.wind - 0.12): await tap("dodge")
		if seen.has("dodged"): break
	check("a dodge makes a blow miss", seen.has("dodged"))
	# and a fall
	seen = {}
	g.battle.me.hp = 1.0; g.battle.me.safe = 0.0
	for i in 400:
		await frames(1)
		var q = g.battle.target(30.0)
		if q and g.battle.me.alive() and not seen.has("up"): stick(toward(q.pos) if q.pos.distance_to(g.me.position) > 2.0 else Vector2.ZERO)
		g.battle.me.calm = 0.0
		if seen.has("up"): break
	stick(Vector2.ZERO)
	check("falls and stands up again", seen.has("hurt") and seen.has("up") and g.battle.me.alive())

func tris() -> int:
	await frames(3)
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)

## What a frame costs in every map, standing among the first camp and looking round. Needs a screen.
func count() -> void:
	for m in ["metro", "dojo", "forge", "station", "tale", "forest", "ice", "desert", "sea", "castle", "throne"]:
		await go(m)
		var worst := [0, 0, 0, 0]
		if g.battle.foes.size() > 0:
			var f = g.battle.foes[0]
			var p: Vector3 = g.place.world.push(f.pos + Vector3(0, 0, 4.0), 0.5)
			g.me.put(p, 0.0)
		g.set_process(false)
		for i in 8:
			g.eye.yaw = TAU * i / 8.0
			g.eye.follow(g.me, 1.0, g.place.world)
			g.place.world.focus(g.me.position, Vector3.ZERO)
			g.show_.tick(0.03)
			var all: int = await tris()
			var far: Array = g.show_.foes.values()
			for a in far: a.rig.visible = false
			var one: int = await tris()
			g.me.visible = false
			var none: int = await tris()
			g.me.visible = true
			for a in far: a.rig.visible = true
			if all > worst[0]: worst = [all, all - one, one - none, none]
		g.set_process(true)
		print("# %-8s all %6d = foes %6d (%d) + me %6d + world %6d" % [m, worst[0], worst[1], g.battle.foes.size(), worst[2], worst[3]])

## The stance on the sword from three sides.
func ride() -> void:
	await go("ice")
	await tap("fly")
	await frames(40)
	g.set_process(false)
	for i in 4:
		g.eye.yaw = g.me.yaw + [0.0, 0.9, 1.6, 3.0][i]
		g.eye.tilt = -0.3
		for k in 3: g.eye.follow(g.me, 1.0, g.place.world)
		g.eye.fov = 34.0
		g.eye.rotate_object_local(Vector3.RIGHT, -0.16)
		g.hud.visible = false
		await frames(2)
		await snap("ride%d" % i)
	g.set_process(true)

func fly() -> void:
	await go(arg.get("sky", "metro"))
	g.become("aria", "swift")
	await frames(5)
	await snap("sky0")
	var y0: float = g.me.position.y
	await tap("fly")
	check("steps onto the sword", g.me.riding)
	await frames(20)
	await snap("sky1")
	ev(at("up"), true, 5); await frames(70); ev(Vector2.ZERO, false, 5)
	check("rises", g.me.position.y > y0 + 8.0)
	stick(Vector2(0.25, -1)); await frames(40); await snap("sky2"); await frames(30)
	check("flies fast", Vector2(g.me.vel.x, g.me.vel.z).length() > 12.0)
	await tap("attack"); await frames(8); await snap("sky3")
	check("throws light from the air", seen.has("air_cut"))
	await tap("dodge"); await frames(6); await snap("sky4")
	ev(at("up"), true, 5); await frames(300); ev(Vector2.ZERO, false, 5)
	check("stays under the ceiling", g.me.position.y <= g.place.world.ceiling() + 0.1)
	stick(Vector2.ZERO); await frames(20); await snap("sky5")
	await tap("fly")
	for i in 400:
		await frames(1)
		if not g.me.riding: break
	check("comes down on its feet", not g.me.riding and absf(g.me.position.y - g.place.world.floor_at(g.me.position.x, g.me.position.y + 0.5, g.me.position.z)) < 0.05)
	check("not inside a wall", not g.place.world.blocked(g.me.position.x, g.me.position.y, g.me.position.z, 0.3))
	await go("forge")
	await tap("fly")
	check("no flying under a low roof", not g.me.riding)
