extends Node
## Plays the fight and the flight through touch events: every class against the sparring partners, all skills, a fall, the sword in the sky.
## godot --headless --fixed-fps 30 res://tools/play.tscn [-- --shots=/tmp/x --cls=tank --only=fight|fly|look --map=tale]
const Sk = preload("res://scripts/play/skills.gd")
const Pf = preload("res://scripts/play/profile.gd")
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
	await start(true)
	var only: String = arg.get("only", "all")
	for q in [["look", look], ["bag", bag], ["fight", fight], ["fly", fly], ["raid", raid], ["lords", lords], ["story", story], ["keep", keep]]:
		if only in ["all", q[0]]:
			print("== ", q[0])
			await q[1].call()
	if only == "count": await count()
	if only == "ride": await ride()
	if only == "cost": await cost()
	if only == "pages": await pages()
	print("most triangles in a frame: ", top_tris)
	print("PLAY bad=", bad)
	get_tree().quit(1 if bad else 0)

func start(fresh: bool) -> void:
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_play.save"
	if fresh:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	add_child(g)
	g.battle.rng.seed = 5
	g.battle.happened.connect(func(w, _d): seen[w] = seen.get(w, 0) + 1)
	for i in 900:
		if g.ready_to_walk: break
		await frames(1)

## Every person, class and page.
func look() -> void:
	await tap("who")
	await frames(3)
	check("the page opens", g.hud.page == "who")
	for w in People.WHO:
		await tap("w_" + w)
		await frames(2)
		check("becomes " + w, g.prof.who == w and g.show_.hero.rig.get_meta("parts").size() >= 4)
	for c in Sk.ORDER:
		await tap("c_" + c)
		await frames(2)
		check("takes up " + c, g.battle.me.cls == c)
	for t in ["gear", "skill", "quest", "map", "set", "who"]:
		await tap("tab_" + t)
		await frames(3)
		check("page " + t, g.hud.page == t and g.hud.keys.has("close"))
	await tap("close")
	await frames(3)
	check("the page closes", g.hud.page == "")

## Things: wearing, strengthening, selling, buying, learning, tasks.
func bag() -> void:
	var pf = g.prof
	var t: Dictionary = pf.add(pf.thing("weapon", 2, 5, pf.cls))
	var was: float = g.battle.me.atk
	g.hud.open("gear")
	await frames(2)
	await tap("i_%d" % t.id)
	await frames(2)
	check("a thing is looked at", g.hud.pick == t.id)
	await tap("wear")
	await frames(3)
	check("a better weapon makes stronger", pf.on(t) and g.battle.me.atk > was * 1.1)
	was = g.battle.me.atk
	for i in 3:
		await tap("up")
		await frames(2)
	check("strengthened to +3", t.up == 3 and g.battle.me.atk > was)
	var n: int = pf.items.size()
	await tap("sell")
	check("what is worn cannot be sold", pf.items.size() == n)
	var junk: Dictionary = pf.add(pf.thing("ring", 0, 1))
	await frames(2)
	await tap("i_%d" % junk.id)
	await frames(2)
	var gold: int = pf.gold
	await tap("sell")
	await frames(2)
	check("junk turns into gold", pf.gold > gold and pf.by_id(junk.id).is_empty())
	for i in 70: pf.add(pf.thing(["weapon", "armor", "ring", "neck"][i % 4], i % 5, 3, pf.cls))
	await frames(2)
	await tap("fs_ring")
	await frames(2)
	check("only rings", g.hud.bag().all(func(q): return q.slot == "ring"))
	await tap("fg_4")
	await frames(2)
	check("only one grade", g.hud.bag().all(func(q): return q.g == 4))
	await tap("fg_4")
	await tap("fs_")
	await frames(2)
	await tap("clear_c")
	await frames(2)
	await tap("clear_c")
	await frames(2)
	check("plain things sold at once", pf.items.all(func(q): return q.g > 0 or pf.on(q)))
	g.hud.open("shop")
	await frames(2)
	n = pf.potions
	await tap("buy_100")
	await frames(2)
	check("buys a drink", pf.potions == n + 1)
	n = pf.items.size()
	await tap("buy_2")
	await frames(2)
	check("buys a weapon", pf.items.size() == n + 1)
	g.hud.open("skill")
	await frames(2)
	await tap("t_" + g.battle.me.k.pick[0])
	await frames(2)
	check("learns a skill", pf.skill_lv(g.battle.me.k.pick[0]) == 2)
	pf.quests[0].have = pf.quests[0].need
	g.hud.open("quest")
	await frames(2)
	gold = pf.gold
	await tap("q_0")
	await frames(2)
	check("a task pays", pf.gold > gold and pf.quests[0].done)
	g.hud.close()

func three(at: Vector3, lv := 1) -> void:
	g.battle.clear()
	for i in 3:
		g.battle.add_foe(["frost", "stalker", "brute"][i], at + Vector3(-1.8 + 1.8 * i, 0.3, 0), lv)

func fight() -> void:
	await go(arg.get("map", "dojo"))
	var P0: Vector3 = g.battle.foes[0].pos if g.battle.foes.size() > 0 else Vector3(0, 0, -3.0)
	for c in ([arg.cls] if arg.has("cls") else Sk.ORDER):
		g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "dorn"}[c], c)
		g.battle.me.hp = g.battle.me.hp_max
		three(P0)
		seen = {}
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
		if g.battle.target(30.0) == null: three(P0, 3)
		var p := at("attack")
		ev(p, true, 3)
		var best := 0
		for i in 300:
			var f = g.battle.target(30.0)
			if f == null: break
			stick(toward(f.pos) if f.pos.distance_to(g.me.position) > 2.0 else Vector2.ZERO)
			if i % 40 == 24: await snap("%s_c%d" % [c, i / 40])
			await frames(1)
			best = maxi(best, g.battle.combo)
			if not g.battle.me.alive(): break
		ev(p, false, 3); stick(Vector2.ZERO)
		print("   ", c, " best count ", best, " ", seen)
		check(c + " hits", seen.get("hit", 0) > 6)
		check(c + " counts blows", best > 4)
	# a dodge at the right moment
	g.become("rio", "swift"); three(P0); seen = {}
	var f = g.battle.foes[0]
	g.me.put(f.pos + Vector3(0, 0, 2.0), 0.0); g.eye.behind(g.me)
	g.battle.me.hp = g.battle.me.hp_max; g.battle.me.safe = 0.0
	for i in 200:
		await frames(1)
		if g.battle.foes.any(func(q): return q.st == 2 and q.t > q.mv.wind - 0.12): await tap("dodge")
		if seen.has("dodged"): break
	check("a dodge makes a blow miss and time stand still", seen.has("dodged") and g.battle.slow > 0.0)
	await frames(8); await snap("slow")
	# a drink, and a fall
	seen = {}
	g.battle.me.hp = g.battle.me.hp_max * 0.4
	await frames(2)
	await tap("drink")
	check("a drink helps", g.battle.me.hp > g.battle.me.hp_max * 0.7)
	g.battle.me.hp = 1.0; g.battle.me.safe = 0.0
	for i in 400:
		await frames(1)
		var q = g.battle.target(30.0)
		if q and g.battle.me.alive() and not seen.has("up"): stick(toward(q.pos) if q.pos.distance_to(g.me.position) > 2.0 else Vector2.ZERO)
		g.battle.me.calm = 0.0
		if seen.has("up"): break
	stick(Vector2.ZERO)
	check("falls and stands up again", seen.has("hurt") and seen.has("up") and g.battle.me.alive())

## On the same ground as a foe, a few steps away from it.
func beside(f, far: float) -> void:
	var w = g.place.world
	for i in 16:
		var a := TAU * i / 16.0
		var q: Vector3 = w.push(f.pos + Vector3(sin(a), 0.05, cos(a)) * (far if i < 8 or far < 4 else far * 0.6), 0.5)
		var y: float = w.floor_at(q.x, f.pos.y + 1.0, q.z)
		if absf(y - f.pos.y) < 0.6 and w.ray(q + Vector3(0, 1.2, 0), f.pos + Vector3(0, 1.2, 0)) > 0.97:
			w.focus(q, Vector3.ZERO)
			g.me.put(Vector3(q.x, y, q.z), 0.0)
			return
	g.me.put(f.pos + Vector3(0, 0, 2.0), 0.0)

## Fights by itself until nothing is left that fits, or time runs out.
func hunt(secs: float, ok: Callable, shots := "", immortal := true) -> bool:
	var p := at("attack")
	ev(p, true, 3)
	var t := 0.0
	var k := 0
	var done := false
	while t < secs:
		var b = g.battle
		if immortal: b.me.hp = maxf(b.me.hp, b.me.hp_max * 0.5)
		if g.hud.page != "": break
		if ok.call():
			done = true
			break
		var f = b.target(60.0)
		if f == null: # nobody in sight: walk to the nearest
			f = g.story._near(func(q): return not q.locked)
		if f and b.me.alive():
			var far: float = Vector2(f.pos.x - g.me.position.x, f.pos.z - g.me.position.z).length()
			if far > 16.0: # the way there is not what is tested here
				beside(f, 5.0)
			var danger: bool = b.foes.any(func(q): return q.st == 2 and q.t > q.mv.wind - 0.12 and q.pos.distance_to(g.me.position) < 7.0) or b.marks.any(func(m): return m.t < 0.15 and m.pos.distance_to(g.me.position) < m.r)
			stick(toward(f.pos) if far > f.k.rad + 1.6 else Vector2.ZERO)
			g.eye.yaw = lerp_angle(g.eye.yaw, atan2(g.me.position.x - f.pos.x, g.me.position.z - f.pos.z), 0.15)
			if danger and int(t * 30) % 3 != 0: await tap("dodge")
			elif int(t * 30) % 25 == 0: await tap("s%d" % ((int(t * 30) / 25) % 4))
		await frames(1)
		t += 1.0 / 30
		if arg.has("talk") and int(t * 30) % 150 == 0: print("   t ", int(t), " me ", g.me.position, " alive ", b.me.alive(), " riding ", g.me.riding, " way ", g.me._way, " foe ", f.kind if f else "-", " st ", f.st if f else -1, " at ", f.pos if f else 0, " map ", g.place.world.map_name, " walk ", g.ready_to_walk)
		if shots != "" and int(t * 30) % 45 == 30:
			await snap("%s_%d" % [shots, k]); k += 1
	ev(p, false, 3)
	stick(Vector2.ZERO)
	return done

## The gate opens, three waves come, the way in is free.
func raid() -> void:
	await go("metro")
	g.become("kael", "great")
	g.prof.cleared = {}
	g.prof.lv = 6
	g.changed()
	g.story.held = ""
	g.story.arrive("metro")
	g.story.t = 0.2
	await frames(20)
	check("the gate opens", g.story.state == g.story.ALARM and g.story.gate == "station")
	await frames(110)
	check("monsters come out", g.story.state == g.story.RAID and g.battle.foes.size() >= 4)
	check("one cannot slip in", not g.story.may_enter("station"))
	await snap("raid0")
	# left alone they walk into the city and break things
	var far0: float = g.battle.foes[0].pos.distance_to(g.battle.foes[0].goal)
	g.me.put(g.place.world.push(Vector3(48, 0, 40), 0.5), 0.0)
	seen = {}
	for i in 1500:
		await frames(1)
		if seen.get("smash", 0) > 1: break
	print("   first walked from ", far0, " to ", g.battle.foes[0].pos.distance_to(g.battle.foes[0].goal))
	check("they reach the houses and smash them", seen.get("smash", 0) > 1)
	var ok: bool = await hunt(150.0, func(): return g.story.state == g.story.WON, "raid")
	check("three waves beaten", ok and g.story.wave == 3)
	check("the way in is free", g.story.may_enter("station"))
	print("   level ", g.prof.lv, " gold ", g.prof.gold, " things ", g.prof.items.size())

## Every lord falls, uses all his moves and gives something.
func lords() -> void:
	for d in (arg.map.split(",") if arg.has("map") else ["station", "tale", "forest", "ice", "desert", "sea", "castle", "throne"]):
		await go(d)
		g.prof.lv = g.prof.dungeon_lv(d) + 2
		for s in Pf.SLOT: # dressed as one is when one gets here
			for c in (Sk.ORDER if s == "weapon" else [""]):
				var t: Dictionary = g.prof.add(g.prof.thing(s, 1 if g.prof.lv < 14 else 2, g.prof.lv, c))
				t.up = mini(10, g.prof.lv / 3)
				g.prof.wear(t)
		g.become(["aria", "leon", "rin", "shin"][d.length() % 4], arg.get("cls", ["great", "swift", "tank", "mage"][d.length() % 4]))
		var floors: Array = range(5) if d == "castle" else [0]
		for n in floors:
			for f in g.battle.foes.duplicate(): # the seals and the small ones are tested in "story"
				if not f.boss: g.battle.foes.erase(f)
			if d != "castle": g.story._unlocked()
			var f = null
			for q in g.battle.foes:
				if q.boss and (d != "castle" or q.tag == n): f = q
			check("%s has its lord %d" % [d, n], f != null)
			if f == null: continue
			beside(f, 7.0)
			g.eye.behind(g.me)
			seen = {}
			var moves := {}
			var note := func(w, e): if w == "foe_cut" and e.foe == f: moves[e.mv.do] = moves.get(e.mv.do, 0) + 1
			g.battle.happened.connect(note)
			var items: int = g.prof.items.size()
			var t0 := Time.get_ticks_msec()
			var secs := [0]
			var ok: bool = await hunt(float(arg.get("secs", "170")), func():
				secs[0] += 1
				return not f.alive(), "%s%d" % [d, n])
			g.battle.happened.disconnect(note)
			for a in g.show_.foes.values():
				if a.rig.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.layers != 3): check("layers of " + a.kind, false)
			print("   %s: %.0f s, moves %s, broken %d, hurt %d, dodged %d, %.0f of life left" % [f.k.name, secs[0] / 30.0, moves, seen.get("broken", 0), seen.get("hurt", 0), seen.get("dodged", 0), f.hp])
			if arg.has("secs"): continue
			check(f.kind + " falls", ok)
			check(f.kind + " used different moves", moves.size() >= 2)
			for i in 110: await frames(1)
			check("reward card", g.hud.page == "result" and g.prof.items.size() > items)
			if n == 0: await snap(d + "_card")
			if g.hud.page == "result": await tap("take")
			await frames(3)

## From the gate through a dungeon and back: seals, lord, a chest, the next gate.
func story() -> void:
	g.prof.cleared = {}; g.prof.round_ = 0; g.prof.lv = 8
	g.become("aria", "swift")
	await go("station")
	var b = g.battle
	var seals: int = b.foes.filter(func(f): return f.still).size()
	check("seals and a locked lord", seals > 1 and g.story.boss.locked)
	var ok: bool = await hunt(200.0, func(): return not g.story.boss.locked)
	check("all seals broken by hand", ok)
	await frames(30)
	g.place.world.focus(g.story.boss.pos, Vector3.ZERO)
	ok = await hunt(150.0, func(): return not g.story.boss.alive())
	check("the lord falls", ok and g.prof.cleared.has("station"))
	check("next is tale", g.prof.next_dungeon() == "tale")
	for i in 100: await frames(1)
	if g.hud.page == "result": await tap("take")
	var c: Array = g.place.world.chests()
	if c.size() > 0:
		g.me.put(c[0].pos + Vector3(0, 0, 1.6), 0.0)
		await frames(3)
		check("a chest can be used", g.near.get("kind", "") == "chest")
		var gold: int = g.prof.gold
		await tap("use")
		check("and gives gold", g.prof.gold > gold)
	for d in ["forge", "guild"]:
		await go(d)
		for s in g.place.world.spots():
			g.me.put(g.place.world.push(s.pos + Vector3(0, 0, 0.8), 0.4), 0.0)
			await frames(3)
			check("place " + s.name, g.near.get("kind", "") == "spot")
			await tap("use")
			await frames(2)
			check("opens a page", g.hud.page != "")
			g.hud.close()
			await frames(1)
	await go("metro")
	g.story.t = 0.2
	await frames(10)
	check("the next gate leads on", g.story.gate == "tale")

## What was saved is there again.
func keep() -> void:
	g.prof.gold = 123456
	g.prof.lv = 17
	g.keep()
	var n: int = g.prof.items.size()
	var who: String = g.prof.who
	g.free()
	await frames(2)
	await start(false)
	check("gold, level and things are back", g.prof.gold == 123456 and g.prof.lv == 17 and g.prof.items.size() == n and g.prof.who == who)

## Time of the scripts for a frame in the middle of a fight (without a picture, on this machine).
func cost() -> void:
	for m in ["dojo", "metro", "forest", "castle"]:
		await go(m)
		if m == "metro":
			g.story.t = 0.0
			await frames(160)
		elif m == "dojo": three(Vector3(0, 0, -3))
		if g.battle.foes.size() > 0: beside(g.battle.foes[0], 4.0)
		var sum := 0
		for i in 150:
			g.battle.me.hp = g.battle.me.hp_max
			if i % 40 == 5: g.battle.attack()
			var t0 := Time.get_ticks_usec()
			g._process(1.0 / 30)
			sum += Time.get_ticks_usec() - t0
			if i % 10 == 0: await frames(1)
		print("# %-7s %.2f ms, %d foes" % [m, sum / 150000.0, g.battle.foes.size()])

## Pictures of all pages.
func pages() -> void:
	for i in 40: g.prof.add(g.prof.thing(["weapon", "armor", "ring", "neck", "weapon"][i % 5], (i * 7) % 5, 3 + i % 6, g.prof.cls if i % 3 else Sk.ORDER[i % 4]))
	g.prof.cleared = {"station": 2, "tale": 1}
	for p in ["who", "gear", "shop", "skill", "quest", "map", "set"]:
		g.hud.open(p)
		await frames(4)
		await snap("p_" + p)
	g.hud.close()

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
			for q in g.battle.foes:
				if q.boss: f = q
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
	g.story.t = 999.0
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
