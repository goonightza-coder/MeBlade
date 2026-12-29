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
	RenderingServer.render_loop_enabled = true
	for i in 3:
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [arg.shots, n])
	RenderingServer.render_loop_enabled = false # drawing what nobody keeps is slow without a graphics card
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
	if arg.has("store"): Pf.trial = false
	await start(true)
	if arg.has("store"): check("the version to give away starts small", g.prof.gold == 3000 and g.prof.stones == 20 and g.battle.rule.is_empty())
	var only: String = arg.get("only", "all")
	for q in [["look", look], ["bag", bag], ["fight", fight], ["fly", fly], ["upright", upright], ["raid", raid], ["lords", lords], ["guards", guards], ["story", story], ["book", book], ["gods", gods], ["sets", sets], ["pets", pets], ["nano", nano], ["crumble", crumble], ["arms", arms], ["hold", hold], ["alone", alone], ["boards", boards], ["tomes", tomes], ["fists", fists], ["bare", bare], ["person", person], ["lesson", lesson], ["master", master], ["keep", keep]]:
		if only == "all" or q[0] in only.split(","):
			print("== ", q[0])
			await q[1].call()
	if only == "film": await film()
	if only == "nanofilm": await nanofilm()
	if only == "crumblefilm": await crumblefilm()
	if only == "petfilm": await petfilm()
	if only == "count": await count()
	if only == "suited": await suited()
	if only == "ride": await ride()
	if only == "cost": await cost()
	if only == "pages": await pages()
	print("most triangles in a frame: ", top_tris)
	print("PLAY bad=", bad)
	get_tree().quit(1 if bad else 0)

var first := false
func start(fresh: bool) -> void:
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_play.save"
	if fresh:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	if fresh and arg.get("only", "") != "lesson" and not first: g.prof.taught.start = true
	g.prof.taught.start = not first
	add_child(g)
	g.hud.tells = false
	if first: g.prof.taught.erase("start")
	else: g.prof.taught.start = true
	if fresh and not first: lore()
	g.battle.rng.seed = 5
	g.battle.happened.connect(func(w, _d): seen[w] = seen.get(w, 0) + 1)
	for i in 900:
		if g.ready_to_walk: break
		await frames(1)

## Somebody who has read a little: four skills under the keys of every weapon.
func lore() -> void:
	for c in Sk.ORDER:
		for id in Sk.CLASS[c].pick: if not g.prof.knows(id): g.prof.known.append(id)
		for i in g.prof.crew.size(): g.prof.crew[i].kits[c] = Sk.CLASS[c].pick.duplicate()
	for k in ["skill", "hold", "super", "fly"]: g.prof.taught[k] = true
	if g.ready_to_walk: g.changed(false)
## Ordinary weapons in both places, so that only what is tested counts.
func plain_arms(c: String, grade := 0) -> void:
	var pf = g.prof
	for q in pf.arms(): if q != "fist": pf.crew[pf.cur].worn[q] = pf.add(pf.thing("weapon", grade if q == c else 0, 5, q)).id
	if "tank" in pf.arms(): pf.crew[pf.cur].worn.shield = pf.add(pf.thing("shield", 0, 5)).id

## Every person, class and page.
func look() -> void:
	await tap("who")
	await frames(3)
	check("the page opens", g.hud.page == "who")
	await tap("one_0")
	await frames(2)
	await tap("looks")
	await frames(2)
	for w in People.WHO:
		await tap("w_" + w)
		await tap("made")
		await frames(2)
		await tap("looks")
		await frames(2)
		check("becomes " + w, g.hud.page == "make" and g.prof.who == w and g.show_.hero.rig.get_meta("parts").size() >= 4)
	await tap("made")
	await frames(2)
	for c in Sk.ORDER:
		await tap("c_" + c)
		await frames(2)
		check("likes " + c, g.prof.crew[0].fav == c)
	for t in ["gear", "skill", "pet", "quest", "map", "set", "who"]:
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
		await tap("tabg_up")
		await frames(1)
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
	for i in 70: pf.add(pf.thing(Pf.SLOT[i % 7], i % 5, 3, pf.cls))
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
	check("plain things sold at once", pf.items.all(func(q): return q.g > 0 or pf.owner_of(q) >= 0))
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
	var from_book: String = pf.kit()[0] # one of the book, not of the weapon
	await tap("b_" + from_book)
	await frames(2)
	check("without a second copy nothing can be raised", not g.hud.keys.has("t_" + from_book))
	pf.find_book(from_book)
	await frames(2)
	await tap("t_" + from_book)
	await frames(2)
	check("a second copy makes it stronger", pf.skill_lv(from_book) == 2 and pf.copies(from_book) == 0)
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
		plain_arms(c); g.changed()
		g.battle.me.hp = g.battle.me.hp_max
		three(P0)
		for f in g.battle.foes: f.hp_max *= 3.0; f.hp = f.hp_max # strong enough for four skills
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
			var w: float = Sk.SKILL[g.battle.me.kit[i]].get("wait", 0.25)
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
	g.battle.me.hp = 1.0; g.battle.me.safe = 0.0; g.battle.me.perk = {}; g.battle.me.buff.clear() # nothing he wears may save him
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
	var stood := 0 # frames against a wall
	var last_at := Vector3.INF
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
			stood = stood + 1 if g.me.position.distance_to(last_at) < 0.02 and far > 6.0 else 0
			last_at = g.me.position
			if far > 16.0 or stood > 90: # the way there is not what is tested here
				beside(f, 5.0)
				stood = 0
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

## No gate bursts while something else is being tried.
func peace() -> void:
	var br = g.story.breach
	br.state = br.QUIET; br.t = 9999.0; br.real = false
	for i in g.place.world.breaks().size(): g.place.world.close_break(i)
	g.battle.folk.clear()
	g.battle.foes.assign(g.battle.foes.filter(func(f): return f.tag != br.TAG))

## Gates burst in the streets: monsters walk out of them, hunters come, who helps gets his share. Dungeons are entered in the guild.
func raid() -> void:
	await go("metro")
	g.become("kael", "great")
	var pf = g.prof
	var br = g.story.breach
	pf.cleared = {}; pf.known = []; pf.books = {}; pf.taught.erase("breach")
	pf.lv = 6
	g.changed()
	g.story.arrive("metro")
	var pace: float = g.place.world.clock_speed
	var hour: float = g.place.world.hour
	g.me.put(Vector3(0, 0, 25), 0.0) # one may have come back into the guild
	br.t = 0.1
	await frames(10)
	check("the first gate bursts near the player", br.state == br.OPEN and br.to == "station" and br.far() < 50.0 and br.real)
	check("nobody stands about before it is open", g.battle.foes.is_empty())
	# they walk out through it, one or two at a time
	var born := {}
	var good := true
	var through := true
	var most := 0
	var burst := 0
	for i in 900:
		await frames(1)
		g.battle.me.hp = g.battle.me.hp_max
		var new := 0
		for f in br.mine():
			if not born.has(f.id):
				born[f.id] = f.locked
				new += 1
				if br.before(f.pos) > 0.0 or not f.locked: good = false
			elif born[f.id] and not f.locked:
				born[f.id] = false
				if br.beside(f.pos) > 1.8 or br.before(f.pos) > 4.0: through = false
		burst = maxi(burst, new)
		most = maxi(most, br.mine().size())
		if i == 200: await snap("raid0")
	check("all begin behind the gate, %d of them" % born.size(), good and born.size() >= 5)
	check("and come out through it", through)
	check("never more than two at once, never more than five about", burst <= 2 and most <= br.AT_ONCE)
	check("a hunter has come", g.battle.folk.size() == 1 and g.battle.folk[0].body.post != Vector3.INF)
	# nobody goes in
	var map: String = g.place.world.map_name
	g.battle.calm = true
	for back in [1.0, -1.0]:
		g.me.put(br.at + br.out * 3.0 * back, atan2(br.out.x, br.out.z) + (0.0 if back > 0.0 else PI)); g.eye.behind(g.me)
		stick(Vector2(0, -1)); await frames(50); stick(Vector2.ZERO)
		check("one cannot walk through it from %s" % ("the front" if back > 0.0 else "behind"), br.before(g.me.position) * back > 0.3 and g.place.world.map_name == map)
	g.battle.calm = false
	# whoever only looks on gets nothing, and the hunters win
	g.me.put(br.at + br.out * 40.0, 0.0)
	seen = {}
	var gold: int = pf.gold
	for i in 3600:
		await frames(1)
		if not br.busy(): break
	check("the hunters close it alone", br.state == br.SHUT and br.help == 0.0)
	check("and nothing is paid for looking on", pf.gold == gold)
	print("   hunters fell %d times, houses hit %d times" % [seen.get("up", 0), seen.get("smash", 0)])
	await frames(200)
	check("the gate is gone and the next one will come", not g.place.world.breaks().any(func(q): return q.open) and br.state == br.QUIET and br.t > 100.0)
	check("day and night went on by themselves", g.place.world.clock_speed == pace and g.place.world.hour != hour)
	# with the player
	pf.taught.erase("breach")
	br.burst()
	g.me.put(br.at + br.out * 12.0, atan2(br.out.x, br.out.z)); g.eye.behind(g.me)
	var xp: int = pf.lv * 100000 + pf.exp
	var ok: bool = await hunt(150.0, func(): return not br.busy(), "raid")
	check("closed together, my share %d%%" % roundi(br.share() * 100), ok and br.share() > 0.3)
	check("gold, experience and the first book for it", pf.gold > gold and pf.lv * 100000 + pf.exp > xp and pf.copies(Pf.Books.FIRST.great) > 0)
	print("   level ", pf.lv, " gold ", pf.gold, " things ", pf.items.size())
	# far away it is only counted
	peace()
	g.me.put(Vector3(0, 0, 25), 0.0)
	br.burst(6, 0)
	check("a far gate costs nothing", br.far() > br.NEAR)
	var n := 0
	for i in 5400:
		await frames(1)
		n = maxi(n, br.mine().size())
		if not br.busy(): break
	check("and is closed by the hunters", not br.busy() and n == 0)
	# a great one
	peace()
	for k in 2:
		br.burst(3, 1)
		if k == 0:
			check("a great gate has a leader", br.chief != "" and br.men.size() == 3)
			br.come = 2; br.once = false
			g.me.put(br.at + br.out * 14.0, atan2(br.out.x, br.out.z)); g.eye.behind(g.me)
			ok = await hunt(200.0, func(): return not br.busy(), "great")
			check("the leader falls and it closes", ok and br.led)
			check("no more than three hunters", g.battle.folk.size() <= 3)
		else: # the hunters lose: it waits for somebody
			br.state = br.LOST; br.come = 5; br.men = []; br.t = 0.0
			g.me.put(br.at + br.out * 200.0, 0.0)
			await frames(300)
			check("a lost gate stays", br.state == br.LOST)
			g.story.leave(); g.story.arrive("metro")
			check("and is still there after a journey", br.state == br.LOST and g.place.world.breaks()[br.spot].open)
			br.t = 239.9
			await frames(30)
			check("until others come", br.state == br.OPEN and br.men.size() == 3)
	peace()
	# the door in the guild
	pf.cleared = {}; pf.lv = 6
	g.me.put(Vector3(0, 0, 25), 0.0)
	await frames(5)
	g.hud.open("quest"); await frames(2)
	check("all eight can be chosen from the beginning", Sk.DUN.keys().all(func(d): return g.hud.keys.has("g_" + d)))
	g.hud.press("g_desert"); g.hud.close()
	await frames(2)
	check("far from the door it shows the way", g.place.world.map_name == "metro" and g.story.wanted == "desert" and g.story.aim()[1].distance_to(g.story.door_pos()) < 4.0)
	g.me.put(g.story.door_pos() + g.story.door_out() * 3.0, 0.0)
	await frames(3)
	check("the door offers itself", g.near.get("kind", "") == "door")
	g.battle.me.calm = 9.0
	await frames(1)
	await tap("use"); await frames(2)
	check("and opens the choice", g.hud.page == "quest" and g.hud.arg == "door")
	g.hud.close(); await frames(130)
	g.me.put(g.story.door_pos() + g.story.door_out() * 2.5, atan2(g.story.door_out().x, g.story.door_out().z)); g.eye.behind(g.me)
	await frames(100)
	g._gate_wait = 0.0
	stick(Vector2(0, -1)); await frames(40); stick(Vector2.ZERO)
	for i in 900:
		await frames(1)
		if g.ready_to_walk and g.place.world.map_name == "desert": break
	check("walking in leads to the one that was chosen", g.place.world.map_name == "desert" and g.story.wanted == "")
	await frames(5)
	g.travel("metro")
	for i in 900:
		await frames(1)
		if g.ready_to_walk and g.place.world.map_name == "metro": break
	await frames(3)
	check("and comes back into the guild", g.me.position.distance_to(g.story.door_pos()) < 7.0)
	# hunters stroll about while it is quiet
	g.me.put(Vector3(0, 0, 25), 0.0)
	for i in 900:
		await frames(1)
		if g.battle.folk.size() >= 2: break
	var from: Array = g.battle.folk.map(func(h): return h.body.position)
	var way := 0.0
	for i in 600:
		await frames(1)
		if g.battle.folk.size() >= 2: way = maxf(way, g.battle.folk[0].body.position.distance_to(from[0]))
	check("two hunters walk about the square, %.0f m" % way, g.battle.folk.size() == 2 and way > 5.0)
	peace()

## Every lord falls, uses all his moves and gives something.
func lords() -> void:
	var dice := RandomNumberGenerator.new() # the same options every time
	dice.seed = 11
	for d in (arg.map.split(",") if arg.has("map") else ["station", "tale", "forest", "ice", "desert", "sea", "castle", "throne"]):
		await go(d)
		g.prof.lv = g.prof.dungeon_lv(d) + 2
		for s in Pf.SLOT: # dressed as one is when one gets here
			for c in (Sk.ORDER if s == "weapon" else [""]):
				var t: Dictionary = g.prof.add(g.prof.thing(s, 1 if g.prof.lv < 14 else 2, g.prof.lv, c, dice))
				t.up = mini(10, g.prof.lv / 3)
				g.prof.wear(t)
		g.become(["aria", "leon", "rin", "shin"][d.length() % 4], arg.get("cls", ["great", "swift", "tank", "mage"][d.length() % 4]))
		if arg.has("dress"): # how much faster with a whole set: --dress=lion
			for x in Pf.Sets.slots(arg.dress, g.prof.cls):
				var t: Dictionary = g.prof.add(Pf.piece(arg.dress, x, g.prof.lv, g.prof.cls))
				t.up = mini(10, g.prof.lv / 3)
				g.prof.wear(t)
			g.changed()
			print("   whole: ", g.battle.me.whole)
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
			check(f.kind + " used different moves", moves.size() >= 2 or secs[0] < 40 * 30) # with lucky options some fall early
			for i in 110: await frames(1)
			check("reward card", g.hud.page == "result" and g.prof.items.size() > items)
			if n == 0: await snap(d + "_card")
			if g.hud.page == "result": await tap("take")
			await frames(3)

## The first lords on the way: all are there, fall by hand, leave a thing, and the dungeon goes on.
func guards() -> void:
	var G = load("res://scripts/world/foes.gd").GUARD
	var met := {}
	for t in g.prof.items.duplicate(): # the bag may be full by now
		if g.prof.owner_of(t) < 0: g.prof.items.erase(t)
	g.prof.lv = 40
	g.prof.arm_best(g.prof.cur); g.changed()
	for d in ["station", "tale", "forest", "ice", "desert", "sea", "castle"]:
		await go(d)
		var here: Array = g.battle.foes.filter(func(f): return f.k.has("guard"))
		check("guardians on the small map of " + d, g.place.world.guards.size() == here.size() and here.size() > 0)
		for f in here:
			met[f.kind] = true
			f.hp = 5.0
			var n: int = g.prof.items.size()
			beside(f, 3.0)
			var ok: bool = await hunt(40.0, func(): return not f.alive(), "guard")
			await frames(4)
			check("%s falls and leaves a thing" % f.kind, ok and g.prof.items.size() > n)
			check("%s leaves the map" % f.kind, not g.place.world.guards.has(f.home))
			check("the dungeon goes on after " + f.kind, g.hud.page == "" and not g.prof.cleared.has(d) and g.battle.foes.any(func(q): return q.boss and q.alive() and not q.k.has("guard")))
	check("every guardian is met", met.size() == G.size())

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
			g.battle.me.calm = 9.0 # the key only shows a while after the last blow
			await frames(1)
			await tap("use")
			await frames(2)
			check("opens a page", g.hud.page != "")
			g.hud.close()
			await frames(1)
	await go("metro")
	check("the next one is recommended", g.prof.next_dungeon() == "tale")

## What was saved is there again.
## Every skill of the book: worn by a finger, used once, and it does what it says.
func book() -> void:
	await go("dojo")
	var P0 := Vector3(0, 0, -3.0)
	var pf = g.prof
	pf.lv = 10
	pf.known = []; pf.books = {}; pf.skill = {}; pf.crew[0].pas = ["", "", ""]; pf.crew[0].kits = {}
	for id in Pf.Books.all(): pf.books[id] = 1
	g.become("kael", "tank")
	g.hud.open("skill"); await frames(2)
	var n := 0
	for c in ["tank", "swift", "mage", "great", "fist", "all"]:
		await tap("line_" + c); await frames(1)
		for id in Sk.BOOK[c]:
			await tap("b_" + id); await frames(1)
			if not pf.knows(id): await tap("l_" + id); await frames(1)
			if pf.knows(id) and g.hud.keys.has("put_0"): n += 1
	check("all %d skills can be learnt" % n, n == 61 and pf.books.is_empty())
	await tap("line_all"); await frames(1)
	await tap("b_p_dash"); await frames(1); await tap("put_0"); await frames(1)
	await tap("b_p_hp"); await frames(1); await tap("put_1"); await frames(1)
	check("carried skills count", pf.crew[0].pas[0] == "p_dash" and g.battle.me.dashes == 2)
	g.hud.close()
	for c in Sk.ORDER:
		g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "dorn"}[c], c)
		for id in Sk.BOOK[c] + (Sk.SKILL.keys().filter(func(k): return k.begins_with("g_")) if c == "great" else []):
			if id.begins_with("g_"): g.battle.me.kit = [id, "sweep", "split", "leap"]
			else:
				pf.put_skill(id, 0); g.changed()
			three(P0, 12)
			for f in g.battle.foes: f.cool = 5.0
			g.me.put(P0 + Vector3(0, 0, 2.9), 0.0); g.eye.behind(g.me)
			g.battle.me.cd.clear(); g.battle.me.buff.clear(); g.battle.me.hp = g.battle.me.hp_max * 0.6; g.battle.me.busy = 0.0; g.battle.me.safe = 0.0
			seen = {}
			await frames(3)
			var hp: float = g.battle.me.hp
			await tap("s0")
			var s: Dictionary = Sk.SKILL[id]
			await frames(4)
			if arg.has("shots") and arg.has("clip"): await snap("k_%s_a" % id)
			var long: float = s.get("wait", 0.2) + s.get("hits", 1) * s.get("every", 0.0)
			await frames(int(minf(long, 1.2) * 30) + 8)
			await snap("k_" + id)
			await frames(int(maxf(long - 1.2, 0.0) * 30) + (60 if s.what == "summon" else 20))
			var did: bool = seen.has("skill") and (seen.has("hit") or (s.what == "buff" and (not g.battle.me.buff.values().filter(func(v): return v > 0.0).is_empty() or g.battle.me.hp > hp)))
			if not did: check("%s works %s" % [id, seen], false)
	check("all skills have been used", true)
	g.battle.clear()

## The shapes of the gods, with the skills they lend.
func gods() -> void:
	await go("dojo")
	var pf = g.prof
	pf.lv = 12
	for n in Sk.RELIC:
		var t: Dictionary = pf.add(Pf.holy(n, 12))
		var c: String = t.cls if t.cls != "" else "swift"
		g.become({"tank": "aria", "swift": "lyra", "mage": "shin", "great": "leon"}[c], c)
		pf.crew[0].worn = {}
		pf.arm_best(0)
		for s in ["ring", "neck", "ear", "brace"]: pf.crew[0].worn.erase(s)
		plain_arms(c, 1)
		pf.wear(t)
		g.changed()
		three(Vector3(0, 0, -3), 12)
		g.me.put(Vector3(0.6, 0, 1.0), 0.0); g.eye.behind(g.me)
		seen = {}
		g.battle.me.wait.clear(); g.battle.me.busy = 0.0
		await frames(3)
		var was: int = g.show_.hero.rig.get_meta("parts").size()
		await tap("god")
		await frames(16); await snap("g_%s_a" % n); await frames(20)
		var ok: bool = g.battle.me.god_t > 0.0 and g.battle.me.hand()[0] == Sk.RELIC[n][2][0] and g.show_.hero.rig.get_meta("parts").size() > was
		check("turns with " + n, ok)
		for i in Sk.RELIC[n][2].size():
			g.battle.me.busy = 0.0
			await tap("s%d" % i); await frames(16); await snap("g_%s_%d" % [n, i]); await frames(14)
		await frames(8)
		await tap("god")
		await frames(8)
		if g.battle.me.god_t > 0.0 or g.show_.hero.rig.get_meta("parts").size() != was: check("turns back " + n, false)
	# whenever one likes, for as long as one likes
	g.battle.clear()
	g.become("leon", "great")
	pf.wear(pf.add(Pf.holy("gungnir", 12)))
	g.changed()
	var me = g.battle.me
	me.wait.clear(); me.busy = 0.0; me.hp = me.hp_max * 0.3
	await frames(3)
	await tap("god")
	check("the first change heals", me.god_t > 0.0 and me.hp > me.hp_max * 0.6)
	await frames(30)
	me.hp = me.hp_max * 0.3
	await tap("god"); await frames(30); await tap("god")
	check("to and fro does not heal again", me.god_t > 0.0 and me.hp < me.hp_max * 0.45)
	await frames(30 * 45)
	check("it does not run out", me.god_t > 0.0 and me.hand()[0] == Sk.RELIC.gungnir[2][0])
	await go("metro")
	check("and stays on the way to another place", me.god_t > 0.0)
	peace()
	pf.crew[pf.cur].fly = "w_great"
	await tap("fly"); await frames(30)
	check("a god flies on his own wings", g.me.riding and g.show_.mount.is_empty() and g.show_.wings.size() == 1)
	await tap("god"); await frames(25)
	check("back again in the air", g.me.riding and me.god_t == 0.0 and g.show_.mount.size() == 1)
	await tap("god"); await frames(25)
	check("and once more", g.me.riding and me.god_t > 0.0)
	await snap("god_air")
	g.me.dismount()
	await frames(40)
	g.battle.clear()

## The big key of every kind of weapon, the finishing move, strokes over the screen, the other hand.
func hold() -> void:
	await go("dojo")
	for c in Sk.ORDER:
		g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "dorn"}[c], c)
		for gr in 3: # what the grade of the weapon brings
			plain_arms(c, gr); g.changed(); g.battle.me.super_m = 100.0; await frames(2)
			var n: int = g.battle.me.hand().filter(func(id): return id in Pf.Sets.ARTS.get("%s_w_%s" % [c, Pf.GRADE[gr]], []).slice(0, Pf.Sets.KEYS[gr])).size()
			if gr == 0: g.battle.hold(true); g.battle.finisher()
			if g.hud.keys.has("hold") != (gr > 0) or g.hud.keys.has("super") != (gr > 1) or pf_arts() != [0, 2, 3][gr] or n != [0, 2, 3][gr] or (gr == 0 and (g.battle.me.hold or g.battle.me.super_m < 100.0)): check("%s of grade %d brings the right keys" % [c, gr], false)
		three(Vector3(0, 0, -3), 6)
		if not c in ["tank", "swift"]:
			for f in g.battle.foes: f.cool = 9.0
		g.me.put(Vector3(-1.8, 0, -0.6), 0.0); g.eye.behind(g.me)
		g.battle.me.hp = g.battle.me.hp_max; g.battle.me.safe = 0.0; g.battle.me.busy = 0.0; g.battle.me.guard = 100.0; g.battle.me.buff.clear()
		await frames(4)
		seen = {}
		var p := at("hold")
		ev(p, true, 4)
		for i in (240 if c in ["tank", "swift"] else 45):
			await frames(1)
			if i == 24: await snap("h_%s" % c)
			if seen.has("blocked") or seen.has("riposte"): break
		if c in ["tank", "swift"]: await snap("h_%s_b" % c)
		ev(p, false, 4)
		await frames(6)
		if not c in ["tank", "swift"]: await snap("h_%s_b" % c)
		await frames(16)
		check("%s: %s" % [c, Sk.HOLD[c][0]], seen.has({"tank": "blocked", "swift": "riposte", "mage": "release", "great": "release"}[c]) and (c == "tank" or seen.has("hit")))
		g.battle.me.super_m = 100.0; g.battle.me.busy = 0.0; seen = {}
		three(g.me.position + Vector3(0, 0, -3), 8)
		await frames(2)
		await tap("super")
		await frames(int(Sk.SUPER_T[c] * 30) + 5); await snap("u_%s" % c); await frames(16)
		check(c + " finishes", seen.has("super") and seen.get("hit", 0) >= 3 and g.battle.me.super_m < 60.0)
	# strokes over the screen turn the camera and do nothing else
	three(Vector3(0, 0, -3), 8)
	g.me.put(Vector3(0, 0, -1.0), 0.0); g.eye.behind(g.me); g.battle.me.busy = 0.0; g.battle.me.cool = 0.0
	for f in g.battle.foes: f.st = 1
	await frames(12)
	seen = {}
	var m: Vector2 = g.hud.size * Vector2(0.55, 0.4)
	var yaw: float = g.eye.yaw
	ev(m, true, 6); drag(m, m + Vector2(45, 0), 6); drag(m + Vector2(45, 0), m + Vector2(110, 0), 6); await frames(1); ev(m + Vector2(110, 0), false, 6)
	check("a quick stroke turns the camera", absf(angle_difference(yaw, g.eye.yaw)) > 0.05)
	g.battle.me.dash_n = 1
	ev(m, true, 6); ev(m + Vector2(90, 0), true, 7)
	drag(m, m + Vector2(70, 0), 6); drag(m + Vector2(90, 0), m + Vector2(160, 0), 7)
	ev(m, false, 6); ev(m, false, 7); await frames(2)
	check("no blow and no dodge comes from strokes", not seen.has("cut") and not seen.has("dodge"))
	g.prof.set_.left = true; g.settings()
	await frames(3); await snap("left")
	check("the keys lie on the other side", at("attack").x < g.hud.size.x * 0.3 and g.hud.stick_home().x > g.hud.size.x * 0.7)
	var from: Vector3 = g.me.position
	g.battle.clear(); g.battle.me.busy = 0.0
	stick(Vector2(0, -1)); await frames(25); stick(Vector2.ZERO)
	check("and one walks with the right thumb", g.me.position.distance_to(from) > 1.5)
	g.prof.set_.left = false; g.settings()

func drag(a: Vector2, b: Vector2, i: int) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = b
	e.relative = b - a
	g._input(e)

func pf_arts() -> int: return g.prof.arts().size()

## A shield on the other arm, or none: with a sword, with a staff, never with weapons for both hands.
func boards() -> void:
	var pf = g.prof
	var worn0: Dictionary = pf.crew[pf.cur].worn.duplicate()
	var arms0: Array = pf.crew[pf.cur].arms.duplicate()
	pf.lv = 10
	await go("dojo")
	g.battle.clear()
	g.become("kael", "tank"); pf.crew[pf.cur].arms = ["tank", "mage"]
	plain_arms("tank", 1); g.changed(); await frames(3)
	var seen_board := func() -> bool: return g.show_.hero.rig.get_meta("parts").any(func(a): return a.get_parent() == g.show_.hero.rig.b.shield and a.visible)
	var with: Dictionary = pf.stats()
	g.show_.hero.arm(true, true)
	check("sword and shield", with.shield and g.battle.me.shield and seen_board.call() and Sk.hold_of("tank", true)[0] == "ยกโล่")
	g.hud.open("gear"); await frames(2)
	var s: Dictionary = pf.worn_in("shield")
	await tap("i_%d" % s.id); await frames(2); await snap("s_on")
	await tap("wear"); await frames(3); await snap("s_off")
	var free: Dictionary = pf.stats()
	check("a shield can be taken off", not free.shield and pf.worn_in("shield").is_empty() and g.hud.keys.has("fs_shield") and not g.battle.me.shield)
	check("the free hand strikes harder and faster, the shield keeps alive longer", free.atk > with.atk * 1.05 and free.quick < 1.0 and with.quick == 1.0 and with.hp > free.hp and with.def > free.def)
	g.hud.close()
	pf.whole_dress(); pf.arm_best(pf.cur, true); pf.arm_best(pf.cur); g.changed(); await frames(2)
	check("nobody puts it back on", pf.worn_in("shield").is_empty())
	var o := Pf.new()
	check("and it stays off in the save", o.take_code(pf.code()) and o.worn_in("shield").is_empty() and not o.stats().shield)
	plain_arms("tank", 1); pf.off_shield(); g.changed(); await frames(2)
	g.show_.hero.arm(true, true)
	check("none is seen", not seen_board.call() and g.show_.hero._rest() == "Sword_Idle")
	# the sword held up in the very moment, and too late
	three(g.me.position + Vector3(0, 0, -2.2), 8)
	for f in g.battle.foes: f.st = 1; f.cool = 99.0
	var f = g.battle.foes[0]
	var m = g.battle.me
	m.body.yaw = g.battle.yaw_to(f.pos - m.body.position)
	m.safe = 0.0; m.busy = 0.0; m.hold_cd = 0.0; m.guard = 60.0; m.buff.clear(); m.perk = {}; m.hp = m.hp_max
	seen = {}
	g.battle.hold(true)
	var had: float = f.hp
	g.battle._hurt(m, f, 20.0)
	check("parried in the moment: nothing lost, the blow comes back", seen.has("parried") and m.hp == m.hp_max and f.hp < had and m.guard > 60.0)
	m.safe = 0.0
	g.battle._hurt(m, f, 20.0)
	check("ready for the next one", seen.get("parried", 0) == 2 and m.hp == m.hp_max)
	m.safe = 0.0; m.hold_t = 1.0
	g.battle._hurt(m, f, 20.0)
	var late: float = m.hp_max - m.hp
	g.battle.hold(false)
	check("tapping without end is no parry", m.hold_cd > 0.2)
	m.hp = m.hp_max; m.safe = 0.0
	g.battle._hurt(m, f, 20.0)
	check("too late it takes a part only (%.1f of %.1f)" % [late, m.hp_max - m.hp], late > 0.0 and late < (m.hp_max - m.hp) * 0.8)
	m.hp = m.hp_max; m.safe = 0.0; m.hold_cd = 0.0; m.busy = 0.0; seen = {}
	g.battle.hold(true)
	g.battle._hurt(m, g.battle.foes[0], 20.0, (m.body.position - f.pos).normalized())
	check("what flies is struck away", seen.has("parried") and m.hp == m.hp_max)
	g.battle.hold(false); g.battle.clear(); await frames(20)
	# the staff
	pf.crew[pf.cur].cls = "mage"; g.changed(); await frames(2)
	var alone_: Dictionary = pf.stats()
	pf.crew[pf.cur].worn.shield = s.id; g.changed(); await frames(2)
	g.show_.hero.arm(true, true); await frames(1)
	var both: Dictionary = pf.stats()
	check("staff and shield", both.shield and seen_board.call() and both.hp > alone_.hp and alone_.pow > both.pow + 9.0 and Sk.hold_of("mage", true)[0] == "ชาร์จเวท")
	three(g.me.position + Vector3(0, 0, -6), 6); seen = {}
	for i in 40: g.battle.attack(); await frames(1)
	check("casts with it", seen.get("cut", 0) >= 2 and seen_board.call())
	g.battle.clear(); g.battle.me.busy = 0.0
	# weapons for both hands
	pf.crew[pf.cur].arms = ["mage", "great"]; pf.crew[pf.cur].cls = "mage"; pf.whole_dress(); g.changed(); await frames(30)
	g.show_.hero.arm(true, true)
	check("still there beside a great blade", seen_board.call())
	g.turn_arms(); await frames(3); g.show_.hero.arm(true, true)
	check("put away while both hands hold one blade", pf.cls == "great" and not seen_board.call() and not pf.stats().shield and not g.battle.me.shield and pf.free_hand().is_empty())
	await frames(30); g.turn_arms(); await frames(3); g.show_.hero.arm(true, true)
	check("and back", pf.cls == "mage" and seen_board.call() and g.battle.me.shield)
	pf.crew[pf.cur].arms = ["swift", "great"]; pf.crew[pf.cur].cls = "swift"; pf.whole_dress(); g.changed(); await frames(3)
	check("no arm for it", not pf.may_shield() and not pf.dress().any(func(q): return q[0] == "shield") and not seen_board.call())
	# a set is whole without its shield
	pf.crew[pf.cur].arms = ["tank", "great"]; pf.crew[pf.cur].cls = "tank"
	for x in ["weapon", "armor", "ear", "neck", "ring", "brace"]: pf.wear(pf.add(Pf.piece("lion", x, 10, "tank")))
	pf.off_shield()
	check("six pieces without the shield are a whole set", pf.whole() == "lion")
	for k in ["ear", "neck", "ring", "brace"]: pf.crew[pf.cur].worn.erase(k)
	pf.crew[pf.cur].worn = worn0; pf.crew[pf.cur].arms = arms0; pf.crew[pf.cur].cls = arms0[0]; g.changed(); g.muster(true)

## One plays alone. The other characters wait, only a servant comes along; saves from the days of the team still open.
func alone() -> void:
	var pf = g.prof
	pf.lv = 8
	while pf.crew.size() < 4: pf.add_person(Pf.person(["rin", "neera", "leon", "mira"][pf.crew.size()], ["swift", "mage", "great", "tank"][pf.crew.size()], "คนที่ %d" % pf.crew.size()))
	g.changed()
	await go("dojo")
	if pf.pet_out: g.call_servant(false)
	await frames(2)
	check("nobody else is on the field", g.show_.crew.size() == 1)
	g.battle.me.calm = 9.0
	g.hud.open("who"); await frames(2)
	await tap("play_2"); await frames(3)
	check("another character is played", pf.cur == 2 and g.show_.crew.size() == 1 and g.battle.me.cls == pf.crew[2].cls)
	g.battle.me.calm = 0.0
	await tap("play_1"); await frames(2)
	check("not in the middle of a fight", pf.cur == 2)
	g.hud.close()
	three(Vector3(0, 0, -4), 8)
	check("foes are as strong as for one", is_equal_approx(g.battle.foes[0].hp_max, g.battle.foes[0].k.hp * pow(1.125, 7)))
	g.battle.me.safe = 0.0; g.battle.me.buff.clear(); g.battle.me.perk = {}; g.battle.me.hp = 0.5
	g.battle._hurt(g.battle.me, g.battle.foes[0], 50.0)
	check("one falls", not g.battle.me.alive())
	await frames(120)
	check("and stands up again as the same", g.battle.me.alive() and pf.cur == 2)
	g.battle.clear()
	var old: Dictionary = pf.bundle().duplicate(true)
	old.v = 2
	for k in ["books", "want", "want_n"]: old.d.erase(k)
	old.d.team = [0, 1, 3]
	old.d.set_ = {"quality": 0, "mates": 3, "swipe": true, "music": 0.4}
	old.d.known = ["bash", "charge", "quake", "heal", "judge", "fire", "p_hp"]
	old.d.skill = {"fire": 4, "judge": 2}
	old.d.crew[2].kits = {"mage": ["fire", "bolt", "ice", "meteor"], "great": ["sweep", "judge", "leap", "rage"]}
	old.d.crew[2].pas = ["p_hp", "p_crit", ""]
	var o := Pf.new()
	check("a save with a team opens", o.unpack(old) and o.crew.size() == 4 and o.cur == 2 and o.set_.quality == 0 and is_equal_approx(o.set_.music, 0.4) and not o.set_.has("mates") and not o.set_.has("swipe"))
	check("skills everybody had for nothing are gone, bought and trained ones stay", o.known == ["judge", "fire", "p_hp"] and o.skill_lv("fire") == 4 and o.crew[2].kits.mage == ["fire", "", "", ""] and o.crew[2].kits.great == ["", "judge", "", ""] and o.crew[2].pas == ["p_hp", "", ""])
	pf.crew = [pf.crew[0]]; pf.cur = 0; g.hud.sel = 0
	lore(); g.muster(true)

## Skill books: an empty beginning, finding, the card, reading, the free key, copies, the one that is looked for, the lords.
func tomes() -> void:
	var o := Pf.new()
	check("in the beginning there are no skills", o.known.is_empty() and o.hand() == ["", "", "", ""] and o.hand(0, o.other()) == ["", "", "", ""] and not o.big() and not o.last())
	var B = Pf.Books
	var all: Array = B.all()
	var want: Array = Sk.BOOK.values().reduce(func(a, b): return a + b, [])
	check("61 books, each in one place", all.size() == 61 and want.all(func(id): return all.count(id) == 1))
	check("chests hold what is said", all.all(func(id): return id in B.in_chests(B.chest(id))))
	var pf = g.prof
	await go("dojo")
	pf.known = []; pf.books = {}; pf.skill = {}; pf.crew[0].kits = {}; pf.crew[0].pas = ["", "", ""]; pf.want = ""
	g.become("leon", "great"); plain_arms("great"); g.changed(); g.battle.clear()
	await frames(3)
	g.hud.unread.clear(); g.hud.tells = true
	check("four empty keys", g.battle.me.hand() == ["", "", "", ""] and g.hud.keys.has("s0") and not g.hud.keys.has("hold") and not g.hud.keys.has("super"))
	seen = {}
	await tap("s0"); await frames(2)
	check("an empty key only says so", not seen.has("skill") and g.hud.msg != "")
	await snap("b_empty")
	three(g.me.position + Vector3(0, 0, -5), 3)
	for f in g.battle.foes: f.st = 1
	g.found_book("erupt")
	await frames(10)
	check("the card waits while one fights", g.hud.page == "")
	g.battle.clear(); g.battle.me.calm = 5.0
	await frames(4)
	check("then it comes", g.hud.page == "book" and g.hud.arg == "erupt")
	await snap("b_card")
	await tap("read"); await frames(3)
	check("read, and under the first key", pf.knows("erupt") and pf.copies("erupt") == 0 and g.battle.me.hand()[0] == "erupt" and g.hud.page == "")
	g.found_book("fire"); await frames(4)
	await tap("take"); await frames(3)
	check("kept for later", g.hud.page == "" and not pf.knows("fire") and pf.copies("fire") == 1)
	g.found_book("erupt"); g.found_book("fire"); await frames(6)
	check("a second one shows no card", g.hud.page == "" and pf.copies("erupt") == 1 and pf.copies("fire") == 2)
	g.hud.open("skill"); await frames(2)
	await tap("line_mage"); await frames(1); await tap("b_fire"); await frames(2); await snap("b_shelf")
	await tap("l_fire"); await frames(2)
	check("read from the shelf", pf.knows("fire") and pf.hand()[1] == "fire" and pf.hand(0, pf.other())[1] == "fire")
	await tap("t_fire"); await frames(2)
	check("the copy raises it", pf.skill_lv("fire") == 2 and pf.copies("fire") == 0 and not g.hud.keys.has("t_fire"))
	await tap("put_1"); await frames(2)
	check("taken off the key", pf.hand() == ["erupt", "", "", ""])
	await tap("put_3"); await frames(2)
	check("and put under another", pf.hand() == ["erupt", "", "", "fire"])
	pf.wear(pf.add(pf.thing("weapon", 2, 10, "great"))); g.changed(); await frames(2)
	check("a weapon with three skills leaves the last key", pf.hand().slice(0, 3) == Pf.Sets.ARTS.great_w_l and pf.hand()[3] == "fire")
	pf.wear(pf.add(pf.thing("weapon", 1, 10, "great"))); g.changed(); await frames(2)
	check("one it displaced moves to a free key", pf.hand() == ["split", "leap", "erupt", "fire"])
	await tap("line_tank"); await frames(1); await tap("b_judge"); await frames(2)
	check("one nobody has cannot be read", not g.hud.keys.has("l_judge") and g.hud.keys.has("seek"))
	await tap("seek"); await frames(2); await snap("b_seek")
	check("looked for", pf.want == "judge")
	g.hud.close()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var most := 0
	for i in 300:
		pf.want = "judge"; pf.want_n = 0; pf.books = {}
		var n := 0
		while pf.want != "":
			n += 1
			pf.find_book(B.of_lord(pf, "castle", r))
		most = maxi(most, n)
	check("it comes at the latest with the fourth lord (%d)" % most, most == B.SURE)
	# how long until everything of a place is there
	var sum := 0
	for i in 200:
		pf.known = []; pf.books = {}
		var n := 0
		while B.HOME.station.any(func(id): return pf.copies(id) == 0):
			n += 1
			pf.find_book(B.of_lord(pf, "station", r))
			if r.randf() < 0.35: pf.find_book(B.pick(pf, B.HOME.station, r))
		sum += n
	print("   all eight of a place after %.1f lords" % (sum / 200.0))
	pf.known = all.duplicate(); pf.books = {}
	for id in all: pf.skill[id] = 10
	check("nothing comes when all is learnt", B.pick(pf, all, r) == "" and pf.known.all(func(id): return pf.full(id)))
	pf.known = []; pf.skill = {}; pf.books = {"bash": 24}
	check("copies on the shelf count", not pf.full("bash"))
	pf.books.bash = 26
	check("26 make it whole", pf.full("bash"))
	pf.books = {}
	var c := Pf.new()
	pf.known = ["fire", "p_hp"]; pf.books = {"judge": 2}; pf.want = "wave"; pf.want_n = 2
	check("kept with the save", c.take_code(pf.code()) and c.known == ["fire", "p_hp"] and c.books == {"judge": 2} and c.want == "wave" and c.want_n == 2)
	pf.want = ""; pf.want_n = 0
	# a lord leaves one, and it lies on the reward card
	pf.lv = 30; pf.arm_best(); g.changed()
	await go("station")
	g.story._unlocked()
	g.hud.unread.clear(); pf.books = {}; pf.known = []
	g.story._fallen(g.story.boss)
	check("a lord leaves a book", pf.books.size() + 0 >= 1 and pf.books.keys().all(func(id): return id in B.HOME.station) and g.hud.shown.read.size() >= 1)
	g.battle.clear(); g.battle.me.calm = 9.0
	for i in 200:
		await frames(1)
		if g.hud.page == "result": break
	await frames(2); await snap("b_reward")
	await tap("take"); await frames(4)
	check("after it the book is shown", g.hud.page == "book")
	await tap("take"); await frames(3)
	if g.hud.page == "book": await tap("take")
	g.hud.unread.clear(); g.hud.close()
	pf.books = {}; pf.known = []; g.hud.tells = false; lore()

## A new game played by a hand that is not very good: only cuts and dodges, plain things. The city, then the first dungeon.
func bare() -> void:
	g.free(); await frames(2)
	await start(true)
	var pf = g.prof
	pf.known = []; pf.books = {}; pf.crew[0].kits = {}
	for c in (Sk.ALL if not arg.has("cls") else [arg.cls]):
		pf.lv = 1; pf.exp = 0; pf.cleared = {}; pf.known = []; pf.books = {}; pf.crew[0].kits = {}
		pf.items = pf.items.filter(func(t): return t.g == 0)
		await go("metro")
		g.become("leon", c); pf.whole_dress(); plain_arms(c); g.changed(); g.muster(true)
		peace(); pf.taught.erase("breach"); g.story.arrive("metro"); g.story.breach.t = 0.1; await frames(12)
		g.me.put(g.story.breach.at + g.story.breach.out * 13.0, 0.0)
		seen = {}
		var t0 := [0]
		var ok: bool = await hunt(240.0, func():
			t0[0] += 1
			return not g.story.breach.busy(), "", false)
		await frames(10)
		check("%s: the city holds with cuts and dodges, %d s, fell %d times, level %d" % [c, t0[0] / 30, seen.get("up", 0), pf.lv], ok and seen.get("up", 0) <= 2)
		check("%s: the first book suits the weapon" % c, pf.copies(Pf.Books.FIRST[c]) > 0)
		pf.learn_skill(Pf.Books.FIRST[c]); g.hud.unread.clear(); g.hud.close(); g.changed(); g.muster(true)
		await go("station")
		for f in g.battle.foes.duplicate(): if not f.boss: g.battle.foes.erase(f)
		g.story._unlocked()
		beside(g.story.boss, 7.0); g.eye.behind(g.me)
		seen = {}; t0[0] = 0
		var boss = g.story.boss
		ok = await hunt(300.0, func():
			t0[0] += 1
			return not boss.alive(), "", false)
		check("%s: the first lord falls with one skill, %d s, fell %d times" % [c, t0[0] / 30, seen.get("up", 0)], ok and seen.get("up", 0) <= 4)
		check("%s: and leaves a weapon with skills" % c, pf.items.any(func(t): return t.slot == "weapon" and t.g > 0 and t.cls == pf.steel()))
		for i in 120: await frames(1)
		g.hud.unread.clear(); g.hud.close(); g.battle.clear()
	lore()

## Bare hands: putting both weapons away and taking them up again, what the level and the bracelet do, the chain, turning a blow aside, the six books, what flies, keeping.
func fists() -> void:
	await go("dojo")
	var pf = g.prof
	var p: Dictionary = pf.crew[pf.cur]
	pf.pet_out = false
	pf.lv = 10; p.worn = {}; g.become("kael", "tank"); plain_arms("tank", 2); g.changed(); await frames(4)
	g.hud.open("gear"); await frames(3)
	var had: Array = pf.arms().duplicate()
	for n in 2:
		var t: Dictionary = pf.worn_in("weapon", had[n])
		g.hud.pick = t.id; await frames(3)
		await tap("wear"); await frames(4)
		if n == 0: await snap("f_gear1")
		check("%s is put away" % had[n], pf.arms()[n] == "fist" and pf.owner_of(t) < 0 and pf.cls == "fist" and g.battle.me.cls == "fist")
	await snap("f_gear2")
	g.hud.close(); await frames(3)
	check("both hands are bare: nothing to change to, nothing to fly with, but the big key", pf.arms() == ["fist", "fist"] and not g.hud.keys.has("arm") and pf.flyer().is_empty() and not g.hud.keys.has("fly") and g.hud.keys.has("hold") and not g.hud.keys.has("super"))
	p.worn.erase("brace"); var a0: float = pf.stats().atk
	pf.lv = 11; var a1: float = pf.stats().atk; pf.lv = 10
	var b: Dictionary = pf.add(pf.thing("brace", 2, 10)); b.opt = []; b.perk = ""; pf.wear(b)
	var a2: float = pf.stats().atk
	b.up = 10; var a3: float = pf.stats().atk
	b.g = 4; var a4: float = pf.stats().atk
	print("# fists %.1f, a level more %.1f, a bracelet %.1f, +10 %.1f, of the gods %.1f" % [a0, a1, a2, a3, a4])
	check("the level, the bracelet, its + and its grade make the fists harder", a0 < a1 and a1 < a2 and a2 < a3 and a3 < a4)
	b.g = 2; b.up = 0
	g.changed(); await frames(2)
	# the chain
	three(Vector3(0, 0, -3), 14); g.battle.calm = true
	g.me.put(Vector3(0, 0, -1.4), 0.0); g.eye.behind(g.me); g.eye.yaw = 0.9
	var said := []
	var look := func(w, d): if w == "cut": said.append(d.name)
	g.battle.happened.connect(look)
	seen = {}
	var k := at("attack")
	ev(k, true, 4)
	for i in 52:
		await frames(1)
		if arg.has("shots") and i in [4, 13, 21, 29, 38]: await snap("f_c%02d" % i)
	ev(k, false, 4)
	g.battle.happened.disconnect(look)
	check("five blows one after the other", said.slice(0, 5) == Sk.CLASS.fist.chain and seen.get("hit", 0) >= 5)
	var r = g.show_.hero.rig
	check("the hands are closed and empty", r.get_meta("fists", false) and r.get_meta("arms", []).is_empty())
	await frames(20)
	check("and wait in the guard", r.clip == "Fist_Idle")
	# the big key
	g.battle.calm = false; g.battle.me.guard = 100.0; seen = {}
	three(Vector3(0, 0, -3), 10); await frames(3)
	var f = g.battle.foes[0]
	g.me.put(f.pos + Vector3(0, 0, 1.9), 0.0); g.battle.me.safe = 0.0; g.battle.me.busy = 0.0; g.battle.me.hold_cd = 0.0
	k = at("hold"); ev(k, true, 4); await frames(3)
	var hp: float = f.hp
	g.battle.me.safe = 0.0; g.battle._hurt(g.battle.me, f, 20.0); await frames(3); await snap("f_parry")
	check("turned aside and answered", seen.has("parried") and f.hp < hp and g.battle.me.hp > 0.0)
	await frames(24); await snap("f_cover")
	g.battle.me.safe = 0.0; var mine: float = g.battle.me.hp
	g.battle._hurt(g.battle.me, f, 20.0)
	check("too late takes a part of it", seen.has("blocked") and g.battle.me.hp < mine and g.battle.me.hp > mine - 20.0)
	ev(k, false, 4); await frames(8)
	# the books
	g.battle.calm = true
	var B = Pf.Books
	check("six books of the fists lie in six places", Sk.BOOK.fist.size() == 6 and Sk.BOOK.fist.all(func(id): return B.home(id) != ""))
	pf.known = []; pf.books = {}; p.kits = {}
	check("without a book bare hands know nothing", pf.hand() == ["", "", "", ""])
	for id in Sk.BOOK.fist:
		pf.find_book(id); pf.learn_skill(id)
	check("four of them lie under the keys", pf.hand() == Sk.BOOK.fist.slice(0, 4))
	for id in Sk.BOOK.fist:
		three(Vector3(0, 0, -3), 14); await frames(2)
		g.me.put(Vector3(0, 0, -1.0 if id != "f_soar" else 2.5), 0.0); g.eye.behind(g.me); g.eye.yaw = 0.7
		g.battle.me.kit = [id, "", "", ""]; g.battle.me.cd.clear(); g.battle.me.busy = 0.0; g.battle.me.cool = 0.0
		await frames(4); seen = {}
		await tap("s0")
		var n: int = roundi((Sk.SKILL[id].get("wait", 0.0) + Sk.SKILL[id].get("secs", 0.0)) * 30.0) + 3
		await frames(n); await snap("f_" + id)
		if id == "f_hundred": await frames(23); await snap("f_" + id + "_b")
		await frames(34)
		check(id + " lands", seen.has("skill") and seen.get("hit", 0) >= (2 if id != "f_soar" else 1))
	# one weapon and one fist: changing in the middle, the books stay with the fists, one flies with the other weapon
	pf.wear(pf.add(pf.thing("weapon", 2, 10, "great")), pf.cur, 0); p.cls = "great"; g.changed(); await frames(3)
	check("a weapon takes one place only", pf.arms() == ["great", "fist"] and not pf.hand().any(func(id): return id.begins_with("f_")))
	await tap("arm"); await frames(6)
	check("over to the fists and back", pf.cls == "fist" and g.battle.me.cls == "fist")
	check("the other weapon still carries one", not pf.flyer().is_empty())
	await frames(24); await tap("arm"); await frames(4)
	check("the hands open round the handle", pf.cls == "great" and not g.show_.hero.rig.get_meta("fists", false))
	pf.strip("great"); pf.whole_dress(); pf.arm_best(0)
	check("nobody puts a weapon back unasked", pf.arms() == ["fist", "fist"])
	for i in 300: # what is found is always a real thing
		var t: Dictionary = g.story.roll(5, [20, 20, 20, 20, 20])
		if t.slot == "weapon" and not t.cls in Sk.ORDER: check("a real weapon is found", false)
	var o := Pf.new()
	check("bare hands are kept", o.take_code(pf.code()) and o.arms() == ["fist", "fist"] and o.cls == "fist" and o.hand() == pf.hand())
	for q in ["who", "gear", "shop", "skill"]:
		g.hud.open(q); await frames(4)
		if q == "skill": await tap("line_fist"); await frames(3)
		await snap("f_p_" + q)
		if q == "who": await tap("one_0"); await frames(4); await snap("f_p_one")
	g.hud.close()
	g.battle.calm = false; g.battle.clear()
	p.arms = ["tank", "great"]; p.cls = "tank"; pf.whole_dress(); g.changed(); lore()

## What a frame costs at a great gate with a machine worn: six kinds, the skills going, looked at from all sides. Needs a screen.
func suited() -> void:
	await go("metro")
	var pf = g.prof
	var b = g.battle
	var br = g.story.breach
	pf.lv = 30; pf.taught.breach = true
	pf.add_pet("drag"); pf.pet = "drag"; pf.pet_out = not arg.has("nopet")
	var top := 0
	var wide := DisplayServer.window_get_size().x # a small window is quicker; the meshes stay as fine as on a screen 1280 wide
	get_viewport().mesh_lod_threshold = wide / 1280.0
	var L: Array = Pf.Nano.ORDER if not arg.has("kind") else [arg.kind]
	for k in L:
		var to: String = Sk.PATH[Pf.Nano.ORDER.find(k) + 1]
		hand_nano(k)
		RenderingServer.render_loop_enabled = false
		peace(); b.clear(); g.changed(); b.me.wait.clear()
		if not b.me.suit: b.transform()
		await frames(60)
		br.burst(int(arg.get("spot", "3")), 1)
		br.to = to; br.chief = br.Guard.POST[to][0] if br.Guard.POST.has(to) else "g_gate"; br.due = 0.0
		g.me.put(br.at + br.out * 12.0, atan2(br.out.x, br.out.z))
		await frames(20)
		br._out(br.chief, 0.0); br.led = true
		var worst := [0, 0, 0, 0]
		for i in 600:
			b.me.hp = b.me.hp_max
			for f in b.foes: f.hp = f.hp_max
			for h in b.folk: h.hp = h.hp_max; h.down = 0.0
			var f = b.target(30.0)
			if f and i % 5 == 0: g.me.yaw = atan2(g.me.position.x - f.pos.x, g.me.position.z - f.pos.z)
			if i % 12 == 0: b.attack()
			if i % 45 == 20: b.me.cd.clear(); b.me.busy = 0.0; b.skill(b.me.hand()[i / 45 % 4])
			var draw: bool = i > 200 and i % 8 == 0
			if draw: # from every side, the lords in the middle of the picture half of the time
				g.eye.yaw = TAU * (i / 8 % 9) / 9.0 if i % 16 == 0 or f == null else atan2(g.me.position.x - f.pos.x, g.me.position.z - f.pos.z)
				g.eye.tilt = -0.25
			RenderingServer.render_loop_enabled = draw
			await frames(1)
			if draw:
				var n: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
				if n > worst[0]:
					if arg.has("parts") and n > worst[0] + 12000: await _parts(n)
					worst = [n, br.mine().size(), b.folk.size(), i]
		if arg.has("shots"): await snap("suited_" + k)
		print("# %-7s gate of %-8s most %6d triangles (%d monsters, %d hunters, frame %d)" % [k, to, worst[0], worst[1], worst[2], worst[3]])
		top = maxi(top, worst[0])
	check("never more than 400000 triangles with a machine at a great gate (%d)" % maxi(top, top_tris), top > 0 and maxi(top, top_tris) <= 400000)

## What the picture of this moment is made of.
func _parts(n: int) -> void:
	g.set_process(false)
	RenderingServer.render_loop_enabled = true
	var o := "#   %d =" % n
	var left: int = await tris()
	var S = g.show_
	var groups := []
	for id in S.foes: groups.append(["foe " + str(S.foes[id].kind) + ("" if S.foes[id].rig.get_meta("plain", false) else "*"), [S.foes[id].rig]])
	for id in S.crew: groups.append(["me" if id == g.battle.me.id else "pet" if g.battle.pet and id == g.battle.pet.id else "hunter", [S.crew[id].rig if "rig" in S.crew[id] and S.crew[id].rig else S.crew[id]]])
	groups.append(["fx", [S.fx]])
	groups.append(["world", [g.place]])
	for q in groups:
		var was := []
		for x in q[1]: was.append(x.visible if "visible" in x else true); if "visible" in x: x.visible = false
		var now: int = await tris()
		if left - now > 1500: o += " %s %d," % [q[0], left - now]
		left = now
		q.append(was)
	for q in groups: for i in q[1].size(): if "visible" in q[1][i]: q[1][i].visible = q[2][i]
	print(o, " rest ", left)
	var by := {} # the light, by its kind of piece
	for x in S.fx.find_children("*", "GeometryInstance3D", true, false):
		if not x.is_visible_in_tree(): continue
		var m: Mesh = x.multimesh.mesh if x is MultiMeshInstance3D else x.mesh
		var k: String = x.material_override.shader.resource_path.get_file().get_basename() if x.material_override is ShaderMaterial else x.name
		k += " " + m.resource_path.get_file()
		if not by.has(k): by[k] = [0, 0]
		by[k][0] += 1
		by[k][1] += m.get_faces().size() / 3 * (x.multimesh.instance_count if x is MultiMeshInstance3D else 1)
	var L: Array = by.keys().filter(func(k): return by[k][1] > 1500)
	print("#     light: ", ", ".join(L.map(func(k): return "%s x%d %d" % [k, by[k][0], by[k][1]])))
	g.set_process(true)

## Somebody new, with gifts, and the code of the save.
func person() -> void:
	var pf = g.prof
	while pf.crew.size() > 1: pf.dismiss(pf.crew.size() - 1)
	pf.lv = 5
	g.changed()
	g.hud.open("who"); await frames(2)
	await tap("add"); await frames(3)
	check("the page for somebody new", g.hud.page == "make")
	await tap("w_rin"); await frames(1); await tap("c_mage"); await frames(1); await tap("col_hc_5"); await frames(1); await tap("dice"); await frames(1)
	var r: Rect2 = g.hud.keys.sl_eye
	ev(r.get_center(), true, 1); drag(r.get_center(), Vector2(r.end.x - 20, r.get_center().y), 1); ev(Vector2(r.end.x - 20, r.get_center().y), false, 1)
	check("a slider moves", g.hud.mk.m.get("eye", 0.0) > 0.7)
	await frames(2)
	await tap("made"); await frames(3)
	check("joins the crew", pf.crew.size() == 2 and pf.crew[1].hc == 5 and pf.crew[1].cls == "mage" and not pf.worn_in("weapon", "", 1).is_empty())
	var hp: float = pf.stats("", 1).hp
	await tap("st_vit_10"); await frames(2)
	check("gifts count", pf.crew[1].st.vit == 10 and pf.points(1) == 2 and pf.stats("", 1).hp > hp * 1.05)
	g.battle.me.calm = 9.0
	await tap("play"); await frames(3)
	check("is played", pf.cur == 1 and g.battle.me.cls == "mage")
	await tap("all"); await frames(2)
	g.battle.me.calm = 9.0
	await tap("play_0"); await frames(3)
	check("played from the licence", pf.cur == 0)
	await tap("dress_1"); await frames(2)
	check("the things of the other", g.hud.page == "gear" and g.hud.sel == 1)
	await tap("fset"); await frames(2)
	check("only pieces of sets", g.hud.bag().all(func(t): return Pf.Sets.of(t) != "")); await tap("fset")
	await tap("tab_who"); await frames(2); g.battle.me.calm = 9.0; await tap("play_1"); await frames(3)
	for s in ["shield", "ear", "brace"]:
		var t: Dictionary = pf.add(pf.thing(s, 3, 9))
		g.hud.sel = 0
		g.hud.open("gear"); g.hud.sel = 0; await frames(2)
		await tap("i_%d" % t.id); await frames(1); await tap("wear"); await frames(2)
		if pf.owner_of(t) != 0: check("wears a " + s, false)
	pf.gold = 777
	var code: String = pf.code()
	print("   a save code of %d letters" % code.length())
	pf.gold = 1; pf.crew[1].name = "x"
	check("a code brings everything back", pf.take_code(code) and pf.gold == 777 and pf.crew[1].name != "x")
	check("a wrong code does nothing", not pf.take_code(code.substr(0, code.length() - 30)) and not pf.take_code("MB1hello") and pf.gold == 777)
	g.hud.close(); g.muster(true)

func lesson() -> void:
	g.free(); await frames(2)
	first = true
	await start(true)
	first = false
	check("lessons begin", g.lesson.on())
	await frames(3); await snap("t_0")
	check("only what has been explained is there", not g.hud.keys.has("arm") and not g.hud.keys.has("pet") and not g.hud.keys.has("fly") and not g.hud.keys.has("hold") and not g.hud.keys.has("super"))
	stick(Vector2(0, -1)); await frames(50); stick(Vector2.ZERO)
	var m: Vector2 = g.hud.size * Vector2(0.55, 0.45)
	ev(m, true, 6)
	for i in 12: drag(m, m + Vector2(30, 0), 6); await frames(1)
	ev(m, false, 6); await frames(2)
	check("walking and looking", g.lesson.i == 2)
	await frames(12); await snap("t_2")
	var t0 := 0
	var L: int = g.lesson.i
	for i in 2400:
		await frames(1)
		if not g.lesson.on(): break
		var f = g.battle.target(30.0)
		match g.lesson.STEPS[g.lesson.i][0]:
			"cut":
				if f and f.pos.distance_to(g.me.position) > 2.5: stick(toward(f.pos))
				else: stick(Vector2.ZERO)
				if i % 12 == 0: await tap("attack")
			"skill": if i % 20 == 0: await tap("s0")
			"hold":
				if i % 40 == 0: ev(at("hold"), true, 5)
				elif i % 40 == 30: ev(at("hold"), false, 5)
			"dodge": if i % 20 == 0: await tap("dodge")
			"super": if i % 20 == 0: await tap("super")
			"arms": if i % 30 == 0: await tap("arm")
			"fly": if i % 100 == 0: await tap("fly")
			"pet": if i % 60 == 0 and g.battle.pet == null: await tap("pet")
			"mount": if i % 40 == 0 and not g.me.riding: await tap("fly")
		if g.lesson.i != L:
			L = g.lesson.i
			if L >= 0: await snap("t_%d" % L)
	check("all lessons done", not g.lesson.on() and g.prof.taught.has("start"))
	check("a new game begins with cuts and dodges", g.prof.known.is_empty() and g.battle.me.hand() == ["", "", "", ""] and g.prof.flyer().is_empty() and g.prof.taught.has("arms") and g.prof.taught.has("books"))

func master() -> void:
	g.hud.open("master"); await frames(2)
	var pf = g.prof
	var n: int = pf.gold
	await tap("m_gold"); await tap("m_relic"); await tap("m_book"); await tap("m_t_god"); await frames(2)
	check("the master gives", pf.gold == n + 1000000 and pf.items.filter(func(t): return Pf.relic(t) != "").size() >= 12 and pf.known.size() == 61 and g.battle.rule.get("god", false))
	await tap("m_t_god"); await tap("m_open"); await frames(1)
	await tap("m_go_ice")
	for i in 600:
		await frames(1)
		if g.ready_to_walk and g.place.world.map_name == "ice": break
	check("and sends one anywhere", g.place.world.map_name == "ice")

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
	four()
	for m in ["dojo", "metro", "forest", "castle"]:
		await go(m)
		if m == "metro":
			g.story.breach.burst(0, 1)
			g.me.put(g.story.breach.at + g.story.breach.out * 9.0, 0.0)
			await frames(600)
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
	g.prof.crew.append(Pf.person("rin", "swift", "ริน")); g.prof.crew.append(Pf.person("neera", "mage", "นีรา")); g.prof.crew[2].hc = 6; g.prof.crew[2].m = {"eye": 0.8}
	g.prof.lv = 24; g.prof.add(Pf.holy("hammer", 20)); g.prof.add(Pf.holy("ear_soul", 20)); g.prof.add(Pf.holy("khopesh", 20))
	for i in 3: g.prof.arm_best(i)
	g.changed()
	for p in ["who", "gear", "shop", "skill", "pet", "quest", "map", "set", "master"]:
		g.hud.open(p)
		await frames(4)
		if p == "gear": await tap("asgod"); await frames(8)
		if p in ["who", "gear"]: RenderingServer.render_loop_enabled = true; await frames(24)
		await snap("p_" + p)
		if p == "who":
			await tap("one_2"); await frames(10); await snap("p_one"); await tap("looks"); await frames(10); await snap("p_make"); await tap("near"); await frames(4); await snap("p_make2"); g.hud.open("who")
		if p == "shop": await tap("shelf_god"); await frames(3); await snap("p_shop2")
		if p == "shop":
			g.hud.fam = "phoen"; await tap("shelf_set"); await frames(3); await snap("p_shop3")
	g.hud.close()

## The nano weapons: in the hand, closed round the body, 16 skills, flying on the wings alone, shop, bag, keeping, what is paid back for the machines of old.
const Suit = preload("res://scripts/body/suit.gd")
## Pictures of houses falling: by the skills of a suit, by a ray, by a lord. --only=crumblefilm --shots=/tmp/x/c [--every=1]
func crumblefilm() -> void:
	var B = g.battle
	await go("metro")
	peace()
	B.clear()
	if g.prof.pet_out: g.call_servant(false)
	g.hud.visible = false
	var W = g.place.world
	W.mend(); await frames(60)
	var c := [0, 0]
	var roll := func(n: int, yaw: float, tilt: float) -> void:
		for i in n:
			g.eye.yaw = lerp_angle(g.eye.yaw, yaw, 0.06)
			g.eye.tilt = tilt
			await frames(1)
			if c[0] % int(arg.get("every", "1")) == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [arg.shots, c[1]], 0.92)
				c[1] += 1
			c[0] += 1
	var had := []
	for part in (arg.part.split(",") if arg.has("part") else ["flare", "rose", "lord"]):
		var q := {}
		for i in W.breaks().size():
			var br: Dictionary = W.breaks()[i]
			for t in W.break_targets(i):
				var h = W.map.havoc._beside(t)
				if h == null or h in had: continue
				var v := Vector3(br.pos.x + br.out.x * 10.0 - h.p.x, 0, br.pos.z + br.out.z * 10.0 - h.p.z)
				var o := Vector3(clampf(v.x, -h.x, h.x), 0, clampf(v.z, -h.z, h.z))
				var n := (v - o).normalized()
				if maxf(absf(n.x), absf(n.z)) < 0.98: continue
				var open: bool = range(3, 13).all(func(k): return not W.blocked(h.p.x + o.x + n.x * k, 0.5, h.p.z + o.z + n.z * k, 0.4))
				if open and q.is_empty(): q = {"h": h, "at": h.p + o, "n": n}
		if q.is_empty(): continue
		had.append(q.h)
		W.mend(); await frames(60)
		g.become({"flare": "kael", "rose": "rin", "lord": "leon"}[part], "tank")
		hand_nano({"flare": "flare", "rose": "rose", "lord": "flare"}[part])
		B.me.wait = {}
		var back: float = atan2(q.n.x, q.n.z)
		g.me.put(q.at + q.n * (7.5 if part == "flare" else 9.0) + Vector3.UP * 0.2, back)
		g.eye.yaw = back + 0.45
		await frames(12)
		B.transform()
		await frames(45)
		B.me.safe = 99.0
		if part == "lord":
			B.calm = false
			B.add_foe("b_forest", q.at + q.n * 4.5, 5)
			for k in 26:
				B.me.safe = 99.0
				await roll.call(15, back + 0.25, -0.05)
				var f = B.foes[0] if not B.foes.is_empty() else null
				if f and k == 0: f.hp_max *= 90.0; f.hp = f.hp_max
				if f and f.pos.distance_to(g.me.position) > 7.0: g.me.put(q.at + q.n * 7.0, back)
				if q.h.stage == 2 and k > 18: break
			print("# the lord brought it to ", q.h.stage, " power ", q.h.power)
			B.clear()
			continue
		for k in 6:
			B.me.busy = 0.0
			B.me.cd = {}
			if part == "flare" and k > 0: g.me.put(q.at + q.n * 7.5 + Vector3.UP * 0.2, back)
			g.me.yaw = back
			await tap("s%d" % ([3, 2, 3, 3, 3, 3] if part == "flare" else [1, 1, 1, 1, 1, 1])[k])
			await roll.call(66, back + 0.45 - 0.12 * k, -0.02)
			if q.h.stage == 2: break
		await roll.call(130, back - 0.35, 0.06)
		print("# %s: stage %d" % [part, q.h.stage])
	print("# frames ", c[1])

## Houses of the city open and fall under heavy blows, not under light ones, and stand again when it has long been quiet.
func crumble() -> void:
	var pf = g.prof
	var B = g.battle
	await go("metro")
	peace()
	B.clear()
	if pf.pet_out: g.call_servant(false)
	var W = g.place.world
	var hv = W.map.havoc
	var C = g.story.crumble
	W.mend(); await frames(60)
	var beside := func(i: int, far: float) -> Dictionary: # before the front of a house at break i, the way one stands, face to the wall
		var br: Dictionary = W.breaks()[i]
		var best = null
		for t in W.break_targets(i):
			var h = hv._beside(t)
			if h == null or h.stage > 0: continue
			var v := Vector3(br.pos.x + br.out.x * 8.0 - h.p.x, 0, br.pos.z + br.out.z * 8.0 - h.p.z)
			var o := Vector3(clampf(v.x, -h.x, h.x), 0, clampf(v.z, -h.z, h.z))
			var n := (v - o).normalized()
			var p: Vector3 = h.p + o + n * far
			if W.push(p, 0.4).distance_to(p) < 0.6: best = {"h": h, "at": Vector3(p.x, W.floor_at(p.x, 1.0, p.z), p.z), "n": n}
		return best if best else {}
	var stand := func(q: Dictionary) -> void:
		g.me.put(q.at, atan2(q.n.x, q.n.z))
		g.eye.yaw = g.me.yaw + 0.5
	var spots := []
	for i in W.breaks().size():
		var q: Dictionary = beside.call(i, 2.2)
		if not q.is_empty() and not spots.any(func(o): return o.h == q.h): spots.append(q)
	check("places beside houses (%d)" % spots.size(), spots.size() >= 4)
	if spots.size() < 4: return
	# far from any wall nothing happens
	g.me.put(Vector3(0, 0.1, 30), 0.0)
	C._on("area", {"by": B.me, "id": "meteor", "at": Vector3(0, 0, 30), "r": 4.2, "i": 0, "n": 1, "dmg": 9.0})
	check("in the open no house suffers", hv.houses.all(func(h): return h.power == 0.0))
	# a light skill scratches, heavy ones open and fell
	var q0: Dictionary = spots[0]
	stand.call(q0)
	g.become("leon", "great"); plain_arms("great", 2); g.changed()
	await frames(10)
	B.me.busy = 0.0
	B._area(B.me, "sweep", g.me.position, {"r": 4.0, "dmg": 2.9, "what": "around"}, 0)
	await frames(30)
	check("one ordinary skill does not open a wall (%.2f)" % q0.h.power, q0.h.power > 0.2 and q0.h.stage == 0)
	hand_nano("flare")
	await frames(20)
	B.me.wait = {}
	stand.call(q0)
	await tap("nano"); await frames(50)
	var n := 0
	while q0.h.stage < 2 and n < 10:
		stand.call(q0)
		B.me.busy = 0.0; B.me.cd = {}
		await tap("s3")
		if n == 0: await frames(26); await snap("cr_blow")
		await frames(90)
		n += 1
		if q0.h.stage == 1 and not q0.has("seen"):
			q0.seen = true
			await snap("cr_hole")
	check("the last skill of a nano weapon brings a house down (%d times)" % n, q0.h.stage == 2 and n >= 2 and n <= 5)
	var br: Vector3 = q0.h.p + (q0.at - q0.h.p) + q0.n * 9.0
	if not W.blocked(br.x, 0.3, br.z, 0.5): g.me.put(br, atan2(q0.n.x, q0.n.z)); g.eye.yaw = g.me.yaw
	await frames(30)
	await snap("cr_fallen")
	check("one can still walk", W.push(g.me.position, 0.3).distance_to(g.me.position) < 0.7)
	# a line, a shot against a wall and a lord
	await tap("nano"); await frames(30)
	var q1: Dictionary = spots[1]
	C._on("area", {"by": B.me, "id": "n_rose2", "at": q1.at, "from": q1.at + q1.n * 8.0, "to": q1.at - q1.n * 12.0, "r": 1.5, "i": 0, "n": 1, "dmg": 4.4, "what": "line"})
	check("a ray reaches the house (%.2f)" % q1.h.power, q1.h.power > 0.3 and q1.h.power < 1.0)
	var q2: Dictionary = spots[2]
	stand.call(q2)
	await frames(5)
	B._shot(B.me, "knives", q2.at + Vector3(0, 1.2, 0), -q2.n, 20.0, 1.7, null, 0.0, false)
	await frames(30)
	check("what is thrown chips the wall (%.2f)" % q2.h.power, q2.h.power > 0.0 and q2.h.power < 0.4)
	B.add_foe("brute", q2.at + q2.n * 3.0, 5)
	B.calm = true
	for i in 2:
		C._on("boom", {"foe": {"boss": true}, "at": q2.at, "r": 4.0, "big": true})
		await frames(150)
	check("two blows of a lord fell one", q2.h.stage == 2)
	C.t = 1000.0
	await frames(10)
	check("while monsters are about nobody builds", q2.h.stage == 2 and q0.h.stage == 2)
	B.clear(); B.calm = false
	# somebody stands in it
	g.me.put(q2.h.p + Vector3(0, 0.3, 0) + q2.n * 1.0, 0.0)
	C.t = 1000.0
	for k in 40:
		g.me.position = Vector3(q2.h.p.x, 0.3, q2.h.p.z) + q2.n * 1.0
		await frames(1)
	check("no house is put on top of anybody", q2.h.stage == 2 and q0.h.stage == 0)
	g.me.put(Vector3(0, 0.1, 30), 0.0)
	await frames(60)
	check("when all is quiet they stand again", hv.houses.all(func(h): return h.stage == 0))
	W.mend()

func hand_nano(k: String, i := 0) -> Dictionary:
	var t: Dictionary = g.prof.add(Pf.nano_arm(k, 24))
	g.prof.wear(t, i)
	g.prof.crew[i].cls = t.cls
	g.changed()
	return t
func nano() -> void:
	var pf = g.prof
	var B = g.battle
	await go("dojo")
	if pf.pet_out: g.call_servant(false)
	B.clear()
	await frames(4)
	check("an ordinary weapon does not turn into anything", B.me.nano == "" and not g.hud.keys.has("nano") and not B.transform())
	var L := Pf.Nano.ORDER.duplicate()
	if arg.has("kind"): L = arg.kind.split(",")
	for k in L:
		var t: Dictionary = hand_nano(k)
		three(g.me.position + Vector3(0, 0, -6), 6)
		B.calm = true
		for f in B.foes:
			f.hp_max *= 60.0
			f.hp = f.hp_max * 0.99
		await frames(40)
		var r = g.show_.hero.rig
		check(k + " is a weapon in the hand", B.me.nano == k and B.me.cls == Pf.Nano.NANO[k].cls and g.hud.keys.has("nano") and pf.arts().size() == 3 and B.me.last and B.me.big and Pf.title(t) == Pf.Nano.NANO[k].name)
		var got := {"n": 0, "hurt": 0.0}
		var note := func(w, e):
			if w == "hit" and e.by == B.me:
				got.n += 1
				got.hurt += e.dmg
			if w == "skill": got[e.id] = true
		B.happened.connect(note)
		for z in 2: await tap("attack"); await frames(20)
		check(k + " cuts like one", got.n > 0 or t.cls == "mage")
		check(k + ": its clothes are still on", not Suit.worn(r) and not r.has_meta("vanes") and r.get_meta("parts")[0].visible)
		if arg.has("shots"): await snap("n_%s_hand" % k)
		await tap("nano")
		if arg.has("shots"):
			for q in 3:
				await frames(8)
				await snap("n_%s_on%d" % [k, q])
		await frames(40)
		r = g.show_.hero.rig
		check(k + " is worn", B.me.suit and Suit.worn(r) and r.get_meta("nano").k > 0.99 and not r.get_meta("nano").body[0].visible and r.has_meta("vanes") and r.get_meta("arms")[0].visible and B.me.hand() == Pf.Nano.NANO[k].skills and r.leg > 1.19)
		await snap("n_%s_worn" % k)
		for i in 4:
			for f in B.foes: f.hp = f.hp_max
			if B.foes.is_empty() or B.foes[0].pos.distance_to(g.me.position) > 9.0:
				three(g.me.position + Vector3(0, 0, -4), 6)
				for f in B.foes:
					f.hp_max *= 60.0
					f.hp = f.hp_max
			B.me.busy = 0.0
			B.me.cd = {}
			await frames(20)
			var had: float = got.hurt
			await tap("s%d" % i)
			if arg.has("shots"):
				await frames(int(30 * minf(0.9, Sk.SKILL[Pf.Nano.NANO[k].skills[i]].get("wait", 0.25) + 0.14)))
				await snap("n_%s_s%d" % [k, i + 1])
			await frames(80)
			check("%s: %s works" % [k, Sk.SKILL[Pf.Nano.NANO[k].skills[i]].name], got.has(Pf.Nano.NANO[k].skills[i]) and got.hurt > had)
		B.happened.disconnect(note)
		await tap("nano")
		await frames(50)
		check(k + " goes back into the hand", not B.me.suit and not Suit.worn(r) and not r.has_meta("vanes") and r.leg == 1.0 and r.get_meta("parts")[0].visible and r.get_meta("arms")[0].visible)
	if arg.has("brief"): return
	B.calm = false
	# in the air: the wings alone
	await go("metro")
	peace()
	B.clear()
	B.me.wait = {}
	hand_nano("rose")
	await frames(20)
	await tap("fly")
	await frames(20)
	var q := at("up")
	ev(q, true, 5); await frames(60); ev(q, false, 5)
	var r = g.show_.hero.rig
	if arg.has("say"): print(g.me.riding, g.me.fly, r.has_meta("vanes"), r.get_meta("vanes", {}).get("k"), Suit.worn(r), r.get_meta("parts")[0].visible, r.get_meta("arms")[0].visible, g.show_.mount)
	check("only the wings come out for flying", g.me.riding and g.me.fly.pose == "wing" and r.has_meta("vanes") and r.get_meta("vanes").k > 0.99 and not Suit.worn(r) and r.get_meta("parts")[0].visible and r.get_meta("arms")[0].visible and g.show_.mount.is_empty())
	stick(Vector2(0, -1))
	await frames(60)
	await snap("n_fly")
	check("fast", g.me.vel.length() > 14.0)
	stick(Vector2.ZERO)
	await frames(10)
	await tap("nano")
	await frames(60)
	r = g.show_.hero.rig
	check("the suit closes in the air", r.get_meta("vanes").mi.visible and B.me.suit and g.me.riding and Suit.worn(r) and r.has_meta("vanes"))
	stick(Vector2(0, -1)); await frames(40); await snap("n_fly2"); stick(Vector2.ZERO)
	B.me.wait = {}
	await tap("nano")
	await frames(60)
	check("taken off in the air one goes on flying on the wings", not B.me.suit and g.me.riding and not Suit.worn(r) and r.has_meta("vanes"))
	await tap("fly")
	await frames(200)
	check("on the ground they fold away", not g.me.riding and g.me.on_floor and not g.show_.hero.rig.has_meta("vanes"))
	# another weapon, other clothes, death
	B.me.wait = {}
	await tap("nano"); await frames(50)
	pf.crew[0].cut = "mage" if pf.crew[0].cut != "mage" else "tank"
	g.muster(); await frames(3)
	check("new clothes under the plates", Suit.worn(g.show_.hero.rig) and g.show_.hero.rig.get_meta("nano").k > 0.99)
	pf.wear(pf.add(pf.thing("weapon", 2, 20, pf.other())), 0); g.changed(); await frames(3)
	B.me.busy = 0.0; B.me.arm_cd = 0.0
	check("the other weapon is at hand", B.me.suit and g.turn_arms())
	await frames(40)
	check("with another weapon in the hand the suit is gone", B.me.nano == "" and not B.me.suit and not Suit.worn(g.show_.hero.rig) and not g.hud.keys.has("nano"))
	g.turn_arms(); await frames(30)
	B.me.wait = {}
	await tap("nano"); await frames(40)
	B.me.hp = 1.0; B.me.safe = 0.0; B.me.buff = {}; B.me.perk = {}
	three(g.me.position + Vector3(0, 0, -5), 6)
	B._hurt(B.me, B.foes[0], 1e6)
	B.clear()
	await frames(5)
	check("who falls loses it", not B.me.alive() and not B.me.suit)
	await frames(130)
	# shop, bag, page of the servants
	for c in Sk.ORDER: # none of them is left
		if Pf.Nano.of(pf.worn_in("weapon", c, 0)) != "": pf.crew[0].worn.erase(c)
	pf.items = pf.items.filter(func(t): return Pf.Nano.of(t) == "")
	pf.whole_dress(); g.changed()
	pf.gold = 1000000
	g.hud.open("shop"); await frames(3)
	await tap("shelf_nano"); await frames(4)
	await snap("n_shop")
	await tap("buy_3"); await frames(2); await tap("buy_3"); await frames(2)
	check("made for gold", pf.has_nano("volt") and pf.gold < 1000000)
	g.hud.open("gear"); await frames(3)
	var mine: Dictionary = pf.items.filter(func(t): return Pf.Nano.of(t) == "volt")[0]
	pf.wear(mine); pf.crew[0].cls = "swift"; g.changed(); await frames(10)
	await snap("n_gear1")
	await tap("asnano"); await frames(20)
	await snap("n_gear2")
	await tap("asnano"); await tap("flypick"); await frames(20)
	await snap("n_gear3")
	await tap("flypick")
	var was: int = pf.stats().nano_lv
	mine.up = 15
	check("every + makes its skills stronger", was == 1 and pf.stats().nano_lv == 10 and pf.stats().skill.n_volt1 == 10)
	g.hud.open("pet"); await frames(12)
	await snap("n_pets")
	check("no machines among the servants", not g.hud.keys.has("half_nano"))
	g.hud.close()
	var other = Pf.new()
	check("nano weapons are kept", other.take_code(pf.code()) and other.has_nano("volt") and other.back.is_empty())
	var old: Dictionary = pf.bundle()
	old.d.nanos = {"aegis": {"lv": 3}, "titan": {"lv": 2}}
	old.d.nano = "titan"; old.d.nano_out = true
	var o2 = Pf.new()
	check("the machines of old are paid back", o2.unpack(old) and o2.gold == pf.gold + 220000 + 3000 + 6000 + 3000 and o2.stones == pf.stones + 5 + 7 + 5 and not o2.bundle().d.has("nanos") and o2.items.size() == pf.items.size())

## The servants: called, put away, fighting alone, carrying one over land and through the air, page, bond, contract, keeping.
func pets() -> void:
	var pf = g.prof
	var B = g.battle
	await go("dojo")
	pf.pets = {"wolf": {"lv": 1, "exp": 0}}
	pf.pet = "wolf"
	if pf.pet_out: g.call_servant(false)
	B.clear()
	await frames(4)
	check("nobody is out", B.pet == null and g.hud.keys.has("pet"))
	await tap("pet")
	await frames(20)
	check("the servant comes", B.pet != null and g.show_.crew.has(B.pet.id) and pf.pet_out)
	await snap("pet_out")
	var walk: float = g.battle.me.walk
	stick(Vector2(0, -1))
	await frames(40)
	stick(Vector2.ZERO)
	await frames(30)
	check("it follows", B.pet.body.position.distance_to(g.me.position) < 6.0)
	g.me.put(g.place.world.push(g.me.position + Vector3(0, 0, 40), 0.5), 0.0)
	await frames(30)
	check("it is there in a wink when one is far", B.pet.body.position.distance_to(g.me.position) < 8.0)
	await go("dojo")
	check("it comes along to another map", B.pet != null and B.pet.body.position.distance_to(g.me.position) < 6.0)
	for k in Pf.Pets.ORDER: # each fights by itself, with both skills
		pf.add_pet(k)
		pf.pet = k
		g.call_servant(true)
		three(g.me.position + Vector3(0, 0, -6), 6)
		B.calm = true
		B.me.hp = B.me.hp_max * 0.5
		B.me.hp = B.me.hp_max * 0.5
		for f in B.foes:
			f.hp_max *= 30.0
			f.hp = f.hp_max * 0.99 # one of the master's blows has begun the fight
		var got := {"n": 0, "hurt": 0.0, "at": 0}
		var note := func(w, e):
			if e.get("by") == B.pet and w == "skill": got[e.id] = true
			if e.get("by") == B.pet and w == "hit":
				got.n += 1
				got.hurt += e.dmg
			if w in ["hit"] and e.foe.tgt == B.pet: got.at += 1
		B.happened.connect(note)
		for i in 30 * 14:
			await frames(1)
			if arg.has("talk") and k == arg.talk and i % 15 == 0: print(i, " ", B.pet.body.position, " v ", B.pet.body.vel, " way ", B.pet.body._way, " slow ", B.pet.slow_t, " busy ", B.pet.busy, " prey ", B.pet.body.prey.pos if B.pet.body.prey else null, " foes ", B.foes.map(func(f): return [f.pos, f.st, f.hp < f.hp_max]))
		B.happened.disconnect(note)
		check(k + " fights by itself with both skills", got.n > 8 and got.has("sv_%s1" % k) and got.has("sv_%s2" % k))
		check("no foe goes for " + k, got.at == 0)
		if not (got.has("sv_%s1" % k) and got.has("sv_%s2" % k)): print("   ?? ", got, " ", B.pet.cd, " busy ", B.pet.busy, " at ", B.pet.body.position, " prey ", B.pet.body.prey, " me ", g.me.position)
		print("   %s: %d blows, %.1f times the master's strength in 14 s" % [k, got.n, got.hurt / B.me.atk])
	# riding
	B.calm = false
	for k in Pf.Pets.ORDER:
		if k == "wolf": await go("metro")
		if k != "wolf": g._arrived(g.Place.as_place(g.place.world.spawn()))
		peace()
		B.clear()
		pf.pet = k
		g.call_servant(true)
		await frames(8)
		await tap("fly")
		await frames(6)
		check("one sits on " + k, g.me.riding and g.me.gallop and B.on_pet())
		var from: Vector3 = g.me.position
		stick(Vector2(0.4, -1).normalized())
		var top := 0.0
		for i in 45:
			await frames(1)
			top = maxf(top, Vector2(g.me.vel.x, g.me.vel.z).length())
		await snap("run_" + k)
		check("%s runs faster than its master (%.1f)" % [k, top], top > 9.5 and g.me.gallop)
		var p := at("up")
		ev(p, true, 5)
		await frames(50)
		check("%s flies (%.0f m up)" % [k, g.me.position.y - from.y], not g.me.gallop and g.me.riding and g.me.position.y > from.y + 4.0)
		await snap("sky_" + k)
		ev(p, false, 5)
		await frames(3)
		seen = {}
		var f = B.add_foe("brute", g.me.position + B.fwd(g.me.yaw) * 12.0, 3)
		f.pos = g.place.world.push(B.ground(g.me.position + B.fwd(g.me.yaw) * 9.0), 0.6)
		f.hp_max *= 20.0; f.hp = f.hp_max
		stick(Vector2.ZERO)
		await frames(2)
		for i in 2:
			B.pet.cd.clear(); B.pet.busy = 0.0
			var was: int = seen.get("skill", 0)
			await tap("pet%d" % i)
			await frames(2)
			if seen.get("skill", 0) == was: print("   ?? foe ", f.pos, " alive ", f.alive(), " me ", g.me.position, " below ", B.pet.body.position, " free ", g.place.world.ray(B.pet.body.mouth, f.pos + Vector3(0, 1.2, 0)))
			check("%s uses skill %d with somebody on its back" % [k, i + 1], seen.get("skill", 0) > was)
			await frames(44)
		p = at("attack")
		ev(p, true, 3); await frames(20); ev(p, false, 3)
		check("one shoots from the back of " + k, seen.get("air_cut", 0) >= 1)
		await tap("fly")
		var down := false
		for i in 400:
			await frames(1)
			if g.me.gallop: down = true; break
		check(k + " lands and goes on running", down and g.me.riding)
		await tap("fly")
		await frames(12)
		check("one gets off " + k, not g.me.riding and g.show_.hero.rig.position.length() < 0.01 and absf(g.show_.hero.rig.rotation.x) < 0.01 and g.show_.crew[B.pet.id].get_parent() == g.show_)
	# travelling on its back, falling, putting it away in the air
	await tap("fly")
	await frames(4)
	await go("station")
	check("one rides through a gate", g.me.riding and g.me.gallop)
	B.me.hp = 1.0; B.me.safe = 0.0; B.me.buff.clear(); B.me.perk = {} # nothing worn may save him
	var foe = B.foes[0]
	B._hurt(B.me, foe, 99999.0)
	await frames(6)
	if g.me.riding or B.me.alive(): print("   ?? ", B.me.hp, " safe ", B.me.safe, " buff ", B.me.buff, " cls ", B.me.cls, " hold ", B.me.hold, " rule ", B.rule, " riding ", g.me.riding, " down ", B.me.down, " perk ", B.me.perk)
	check("who falls, falls from the saddle", not g.me.riding and not B.me.alive())
	for i in 200:
		await frames(1)
		if B.me.alive(): break
	await go("metro")
	peace()
	B.clear()
	await tap("fly")
	var q := at("up")
	ev(q, true, 5); await frames(50); ev(q, false, 5)
	await tap("pet")
	await frames(90)
	check("put away in the air one comes down by oneself", B.pet == null and not g.me.riding and g.me.on_floor)
	# page, bond, contract, keeping
	pf.pets = {"wolf": {"lv": 1, "exp": 0}}; pf.pet = "wolf"
	g.hud.open("pet")
	await frames(3)
	pf.gold = 1000000; pf.stones = 100
	await tap("pt_drag"); await frames(2)
	await snap("p_pet_new")
	await tap("pet_buy"); await frames(2); await tap("pet_buy"); await frames(2)
	check("a contract for gold", pf.pets.has("drag") and pf.gold < 1000000)
	var gift: float = pf.stats().pow
	await tap("pet_use"); await frames(3)
	check("called from the page, its gift counts", B.pet and B.pet.beast == "drag" and pf.stats().pow > gift)
	var strong: float = B.pet.atk
	await tap("pet_feed"); await frames(2)
	check("the bond makes it stronger", pf.pet_lv("drag") == 2 and B.pet.atk > strong)
	for x in ["run", "sky"]: await tap("pose_" + x); await frames(6)
	await tap("pet_rest"); await frames(2)
	check("put away from the page", B.pet == null)
	g.hud.close()
	var other = Pf.new()
	check("contracts are kept", other.take_code(pf.code()) and other.pets.has("drag") and other.pets.drag.lv == 2)
	var old: Dictionary = pf.bundle()
	old.d.erase("pets"); old.d.erase("pet"); old.d.erase("pet_out")
	var o2 = Pf.new()
	check("a save from before has the wolf", o2.unpack(old) and o2.pets.has("wolf") and o2.pet == "wolf")
	# the lord of the forest leaves his contract, at the latest the fourth time
	g.story.here = "forest"
	pf.cleared.forest = 3
	pf.pets.erase("tiger")
	var lord = B.add_foe("b_forest", g.me.position + Vector3(0, 0, -5), 7)
	g.story._fallen(lord)
	B.foes.erase(lord)
	check("a lord leaves the contract of his servant", pf.pets.has("tiger"))
	g.hud.shown = {}
	g.hud.close()
	g.story.here = "metro"
	check("the bond grows by fighting", pf.pet_learn(200, "wolf") and pf.pet_lv("wolf") > 1)

## Two weapons: changing them in the middle of the chain, what stays, what they bring, learning them, wearing them, old saves.
func arms() -> void:
	var pf = g.prof
	var B = g.battle
	await go("dojo")
	if pf.pet_out: g.call_servant(false)
	while pf.crew.size() > 1: pf.dismiss(pf.crew.size() - 1)
	pf.lv = 12
	for a in Sk.ORDER:
		for b in Sk.ORDER:
			if a == b: continue
			g.become("leon", a)
			pf.carry(b, 1 - pf.arms().find(a))
			pf.whole_dress()
			g.changed()
			await frames(3)
			check("%s and %s are carried" % [a, b], B.me.cls == a and pf.other() == b and g.hud.keys.has("arm"))
			var hp: float = B.me.hp_max
			var parts: int = g.show_.hero.rig.get_instance_id()
			three(g.me.position + Vector3(0, 0, -5), 6)
			for f in B.foes: f.hp_max *= 50.0; f.hp = f.hp_max
			await tap("attack"); await frames(24)
			B.me.super_m = 40.0
			B.me.cd["fire"] = 5.0
			B.me.entry_cd = 0.0; B.me.arm_cd = 0.0; B.me.busy = 0.0
			B.combo = maxi(B.combo, 3); B.combo_t = 2.0
			var n: int = B.combo
			for i in 30:
				if B.can_turn(): break
				await frames(1)
			seen = {}
			var part: float = B.me.hp / B.me.hp_max
			await tap("arm")
			await frames(1)
			check("%s -> %s in the hand" % [a, b], B.me.cls == b and pf.cls == b and g.show_.hero.kind == b and g.show_.hero.rig.get_meta("arms") == g.show_.hero.rig.get_meta("both")[b][0])
			check("nothing is built anew", g.show_.hero.rig.get_instance_id() == parts)
			check("life, gauge and waiting times stay", absf(B.me.hp / B.me.hp_max - part) < 0.03 and is_equal_approx(B.me.hp_max, pf.stats().hp) and B.me.super_m >= 40.0 and B.me.cd.get("fire", 0.0) > 3.0)
			check("the keys belong to " + b, B.me.hand() == pf.hand(0, b))
			await frames(30)
			check("it strikes at once and the count goes on (%d > %d)" % [B.combo, n], seen.get("hit", 0) > 0 and B.combo > n)
			if a == "swift" and b == "great": await snap("arms")
			var shown: Array = g.show_.hero.rig.get_meta("both")[a][0]
			check("the other one is put away", shown.all(func(m): return not m.visible or (b in Sk.ONE and m in g.show_.hero.rig.get_meta("both")[b][0])))
			B.clear()
	# pressed in the middle of a blow it comes right after it
	three(g.me.position + Vector3(0, 0, -7), 6)
	for f in B.foes: f.hp_max *= 50.0; f.hp = f.hp_max
	B.me.arm_cd = 0.0
	var held: String = B.me.cls
	B.me.busy = 0.25
	await tap("arm")
	check("not at once", B.me.cls == held)
	await frames(12)
	check("but right after the blow", B.me.cls != held)
	B.clear()
	# not in the air
	g.become("leon", "great")
	pf.wear(pf.add(pf.thing("weapon", 1, 10, "great"))); g.changed()
	await go("metro"); peace(); B.clear()
	await tap("fly"); await frames(20)
	if not g.me.riding or g.hud.keys.has("arm"): print("   ?? ", g.me.riding, " ", g.hud.keys.has("arm"), " ", pf.flyer(), " ", pf.arms(), " ", g.place.world.ceiling() - g.me.position.y)
	check("no other weapon in the air", g.me.riding and not g.hud.keys.has("arm") and not g.turn_arms())
	await tap("fly")
	for i in 200:
		await frames(1)
		if not g.me.riding: break
	await frames(20)
	await go("dojo")
	# in the shape of a god
	pf.wear(pf.add(Pf.holy("hammer", 12)), 0, 1 - pf.arms().find("great")); g.changed()
	pf.cls = "tank"; g.changed(); await frames(2)
	B.ascend(); await frames(40)
	check("a god", B.me.god_t > 0.0)
	B.me.arm_cd = 0.0
	await tap("arm"); await frames(20)
	check("stays a god with the other weapon", B.me.god_t > 0.0 and B.me.cls == "great")
	B.ascend(); await frames(30)
	# sets count both, the same set only once
	for x in ["armor", "ear", "neck", "ring", "brace"]: pf.wear(pf.add(Pf.piece("magma", x, 12)))
	pf.wear(pf.add(Pf.piece("magma", "weapon", 12, "great"))); g.changed()
	check("a whole set", pf.whole() == "magma")
	B.me.arm_cd = 0.0; g.turn_arms(); await frames(2)
	check("it stays whole with the other weapon in the hand", B.me.cls == "tank" and pf.whole() == "magma" and B.me.whole == "magma")
	# learning by fighting
	pf.crew[0].mast = {}; pf.crew[0].fav = "great"
	var read: Array = pf.known.duplicate()
	var before: float = pf.stats("tank").atk
	var got: int = pf.mast_learn("tank", 400)
	check("skill at arms grows (%d)" % pf.mast_lv("tank"), got >= 3 and pf.stats("tank").atk > before * 1.02)
	pf.mast_learn("great", 400)
	check("the one he likes best grows faster", pf.mast_lv("great") > pf.mast_lv("tank"))
	pf.mast_learn("tank", 10000000)
	check("up to the last level, and it teaches no skill", pf.mast_lv("tank") == Pf.MASTER and pf.known == read)
	three(g.me.position + Vector3(0, 0, -4), 1)
	pf.crew[0].mast = {}
	for f in B.foes: g.story.here = "x"; g.story._fallen(f)
	g.story.here = "dojo"
	check("foes teach", pf.crew[0].mast.has(B.me.cls))
	B.clear()
	# the pages
	g.hud.open("gear"); await frames(2)
	var t: Dictionary = pf.add(pf.thing("weapon", 3, 12, "mage"))
	await frames(2)
	if not g.hud.keys.has("i_%d" % t.id): print("   ?? ", g.hud.page, " ", g.hud.sel, " ", pf.items.size(), " ", g.hud.keys.keys())
	await tap("i_%d" % t.id); await frames(2)
	check("two places are offered", g.hud.keys.has("wear") and g.hud.keys.has("wear2"))
	var first: String = pf.arms()[0]
	await tap("wear2"); await frames(3)
	check("worn in the second", pf.arms() == [first, "mage"] and pf.worn_in("weapon", "mage").id == t.id and pf.items.size() > 0)
	check("what was there lies in the bag", pf.items.filter(func(q): return q.slot == "weapon" and not q.cls in pf.arms()).all(func(q): return pf.owner_of(q) < 0))
	g.hud.open("skill"); await frames(2)
	await tap("arm_1"); await frames(1); await tap("line_mage"); await frames(1); await tap("b_bolt"); await frames(1); await tap("put_3"); await frames(2)
	if pf.kit(0, "mage")[3] != "bolt": await tap("put_3"); await frames(2)
	check("every weapon has its own keys", pf.kit(0, "mage")[3] == "bolt" and pf.kit(0, first)[3] != "bolt")
	g.hud.open("shop"); await frames(2)
	await tap("shelf_arm"); await frames(1); await tap("kind_mage"); await frames(1)
	check("the shop shows any kind", g.hud._offers()[0].cls == "mage")
	await tap("kind_swift"); await frames(1)
	check("and another", g.hud._offers()[0].cls == "swift")
	g.hud.wares = ""
	g.hud.close()
	# keeping
	var o := Pf.new()
	check("kept", o.take_code(pf.code()) and o.arms() == pf.arms() and o.crew[0].mast.size() == pf.crew[0].mast.size())
	var old: Dictionary = pf.bundle().duplicate(true)
	var s: Dictionary = pf.add(pf.thing("weapon", 4, 24, "swift"))
	s.up = 12 # by far the best, whatever chance gives the others
	old = pf.bundle().duplicate(true)
	var p: Dictionary = old.d.crew[0]
	for k in ["arms", "cut", "fav", "mast"]: p.erase(k)
	p.cls = "great"
	p.worn.swift = s.id
	old.d.lv = 24
	var o2 := Pf.new()
	var ok2: bool = o2.unpack(old)
	print("   old ", ok2, o2.arms(), " ", o2.crew[0].fav, " ", o2.crew[0].mast, o2.crew[0].cut)
	check("a save with a class: it becomes the weapon, the best other one the second", ok2 and o2.arms() == ["great", "swift"] and o2.cls == "great" and o2.crew[0].fav == "great" and o2.crew[0].cut == "great" and o2.mast_lv("great") == 12)
	check("nothing is lost", o2.items.size() >= old.d.items.size() and o2.gold == pf.gold)

## Films the servants. --what=skills|ride --pet=a,b --shots=
func petfilm() -> void:
	var pf = g.prof
	var B = g.battle
	RenderingServer.render_loop_enabled = true
	g.hud.visible = arg.has("hud")
	for k in Pf.Pets.ORDER: pf.add_pet(k)
	var k_ := [0]
	var shoot := func() -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [arg.get("shots", "/tmp/pf"), k_[0]], 0.92)
		k_[0] += 1
	var L: Array = arg.pet.split(",") if arg.has("pet") else Pf.Pets.ORDER
	if arg.get("what", "") == "poster": # every servant with a rider on a clear ground, for a picture with names
		g.hud.visible = false
		var bt = g.hud.booth
		for k in L:
			for ps in ["run", "sky"]:
				bt.turn = 0.35
				for j in 46:
					bt.beast(k, ps, g.look_of(pf.cur))
					bt.size = Vector2i(1140, 900)
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				bt.get_texture().get_image().save_png("%s_%s_%s.png" % [arg.shots, k, ps])
		return
	if arg.get("what", "") == "page":
		g.hud.visible = true
		for k in ["horse", "lava"]: pf.pets.erase(k)
		pf.pets.bird.lv = 4
		pf.pet = "bird"
		g.call_servant(true)
		g.hud.open("pet")
		for i in L.size():
			g.hud.beast = L[i]
			g.hud.pose = ["stand", "run", "sky"][i % 3] if not arg.has("pose") else arg.pose
			for j in 40: await get_tree().process_frame
			await shoot.call()
		return
	if arg.get("what", "skills") == "skills":
		await go(arg.get("map", "throne"))
		var stand: Vector3 = g.me.position
		var face: float = g.me.yaw
		for k in L:
			pf.pet = k
			g.call_servant(true)
			for s in Pf.Pets.PET[k].skills:
				B.clear(); g.show_.fx.clear(); B.calm = true
				g.me.put(stand, face)
				for q in [["frost", -1.6, 7.0], ["stalker", 0.2, 7.8], ["brute", 1.7, 7.0]]: B.add_foe(q[0], stand + B.fwd(face) * q[2] + Vector3(q[1], 0.3, 0).rotated(Vector3.UP, face), 90).locked = false
				g.eye.behind(g.me)
				g.eye.yaw = face + 0.5
				g.eye.tilt = -0.30
				B.pet.body.put(stand + B.fwd(face) * 2.4 + Vector3(-0.6, 0, 0).rotated(Vector3.UP, face), face)
				for h in B.pet.kit: B.pet.cd[h] = 99.0
				await frames(16)
				B.pet.body.put(stand + B.fwd(face) * 2.4 + Vector3(-0.6, 0, 0).rotated(Vector3.UP, face), face)
				B.pet.cd.clear(); B.pet.busy = 0.0; B.pet.slow_t = 0.0
				B.skill(s, B.pet, B.foes[1])
				B.pet.cool = 9.0
				for h in B.pet.kit: B.pet.cd[h] = 99.0
				print("# ", s, " ", k_[0])
				for i in int(arg.get("n", "66")):
					await frames(1)
					if i % int(arg.get("every", "2")) == 0: await shoot.call()
	else:
		await go(arg.get("map", "metro"))
		peace()
		B.clear()
		var stand: Vector3 = g.me.position
		var face: float = g.me.yaw
		for k in L:
			if g.me.riding: g.me.dismount()
			g.call_servant(false)
			g.me.put(stand, face)
			g.eye.behind(g.me)
			g.eye.yaw = face + 0.9
			pf.pet = k
			await frames(8)
			g.call_servant(true)
			print("# ", k, " ", k_[0])
			var st := int(arg.get("step", "2"))
			for i in 14:
				for j in 2 / st:
					await frames(st); await shoot.call()
			g.press("fly")
			await frames(4)
			stick(Vector2(-0.55, -0.85))
			var up := false
			for i in int(arg.get("n", "60")):
				g.eye.yaw = lerp_angle(g.eye.yaw, g.me.yaw + 0.75, 0.10)
				g.eye.tilt = -0.20
				stick(Vector2(0, -1).rotated(-angle_difference(g.eye.yaw, face - 0.1 * i / 10.0)))
				if i == 26:
					g.hud.visible = true; g.hud.queue_redraw(); await frames(2)
					ev(at("up"), true, 5); up = true
					g.hud.visible = arg.has("hud")
				if i == 46: ev(Vector2(-99, -99), false, 5)
				for j in 2 / st:
					await frames(st); await shoot.call()
			stick(Vector2.ZERO)

func tris() -> int:
	await frames(3)
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)

## What a frame costs in every map, standing among the first camp and looking round. Needs a screen.
func count() -> void:
	four()
	for m in ["metro", "dojo", "forge", "station", "tale", "forest", "ice", "desert", "sea", "castle", "throne"]:
		await go(m)
		var worst := [0, 0, 0, 0]
		if g.battle.foes.size() > 0:
			var f = g.battle.foes[0]
			for q in g.battle.foes:
				if q.boss: f = q
			var p: Vector3 = g.place.world.push(f.pos + Vector3(0, 0, 4.0), 0.5)
			g.me.put(p, 0.0)
		var k := 0
		for h in [g.battle.me]:
			if h != g.battle.me: h.body.put(g.me.position + Vector3(-2 + 2 * k, 0, 1.5), 0.0); k += 1
		g.set_process(false)
		for i in 8:
			g.eye.yaw = TAU * i / 8.0
			g.eye.follow(g.me, 1.0, g.place.world)
			g.place.world.focus(g.me.position, Vector3.ZERO)
			g.show_.tick(0.03)
			var all: int = await tris()
			var far: Array = g.show_.foes.values()
			for a in far: a.rig.visible = false
			var two: int = await tris()
			for h in g.show_.crew: if h != g.battle.me.id: g.show_.crew[h].rig.visible = false
			var one: int = await tris()
			g.me.visible = false
			var none: int = await tris()
			g.me.visible = true
			for a in far: a.rig.visible = true
			if all > worst[0]: worst = [all, all - two, one - none, none, two - one]
		g.set_process(true)
		print("# %-8s all %6d = foes %6d (%d) + me %6d + world %6d + others %6d" % [m, worst[0], worst[1], g.battle.foes.size(), worst[2], worst[3], worst[4] if worst.size() > 4 else 0])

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

## Nobody leans back or bends his back hollow in the air, with whatever carries him: hovering, starting, racing, climbing, stopping.
func upright() -> void:
	await go("metro") # where there is a sky
	peace()
	for q in [["sword", "tank", "", "weapon"], ["board", "tank", "", "shield"], ["skate", "swift", "", "weapon"], ["seat", "mage", "", "weapon"], ["wing", "tank", "hammer", "w_tank"], ["machine", "tank", "", "weapon"]]:
		if g.me.riding: g.me.dismount()
		g.prof.crew[g.prof.cur].worn = {}
		g.become("kael", q[1])
		g.prof.wear(g.prof.add(g.prof.thing("weapon", 2, 20, q[1]) if q[2] == "" else Pf.holy(q[2], 24)))
		g.prof.wear(g.prof.add(g.prof.thing("armor", 2, 20)))
		if q[1] == "tank": g.prof.wear(g.prof.add(g.prof.thing("shield", 2, 20)))
		g.prof.crew[g.prof.cur].fly = q[3]
		g.prof.pet_out = false
		if q[0] == "machine": hand_nano("rose")
		g.changed()
		if q[0] == "machine" and not g.battle.me.suit: g.battle.transform(); await frames(50)
		g.me.put(Vector3(0, 60, 150), 0.0)
		g.press("fly"); g.eye.behind(g.me); g.eye.tilt = -0.24
		await frames(20)
		var lo := [99.0, 99.0]
		for i in 230:
			stick(Vector2(0, -1) if i > 60 and i < 180 else Vector2.ZERO)
			g.eye.tilt = -0.24 if i < 120 else 0.35
			await frames(1)
			var r = g.show_.hero.rig
			var f := Vector3(0, 0, -1).rotated(Vector3.UP, g.me.yaw)
			var d: Vector3 = r.b["head"].global_position - r.b["pelvis"].global_position
			var up := func(n): return rad_to_deg(atan2(r.b[n].global_basis.y.dot(f), r.b[n].global_basis.y.y))
			lo = [minf(lo[0], rad_to_deg(atan2(d.dot(f), d.y))), minf(lo[1], up.call("chest") - up.call("pelvis"))]
		stick(Vector2.ZERO)
		check("%s: never leans back in the air (%.0f), the back is not hollow (%.0f)" % [q[0], lo[0], lo[1]], g.me.riding and lo[0] > 0.0 and lo[1] > -4.0)
	if g.battle.me.suit: g.battle.transform()
	g.me.dismount()
	g.changed()

func fly() -> void:
	await go(arg.get("sky", "metro"))
	g.become("aria", "swift")
	peace()
	plain_arms("swift")
	for x in ["ring", "neck", "ear", "brace"]: g.prof.worn.erase(x) # wings may come with a jewel
	g.changed()
	await frames(5)
	g.press("fly")
	check("plain things do not carry one", not g.me.riding and not g.hud.keys.has("fly"))
	g.prof.wear(g.prof.add(g.prof.thing("weapon", 1, 1, g.prof.cls))); g.changed(); await frames(2)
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
	var tilt: float = g.eye.tilt # racing and climbing: the head is never left behind the hips
	for t in [0.0, 0.3, 0.5]:
		stick(Vector2(0, -1))
		var least := 9.0
		for i in 60:
			g.eye.tilt = t
			await frames(1)
			var r = g.show_.hero.rig
			if i > 25: least = minf(least, ((r.b["head"].global_transform * Vector3(0, 0.12, 0)) - r.b["pelvis"].global_position).dot(g.Battle.fwd(g.me.yaw)))
		check("the head stays over the hips at tilt %.1f (%.2f)" % [t, least], least > 0.0)
	stick(Vector2.ZERO)
	g.eye.tilt = tilt
	g.me.put(g.me.position, g.me.yaw)
	await frames(20)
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

func four() -> void:
	if arg.has("crew"): # everybody along
		while g.prof.crew.size() < 4: g.prof.add_person(Pf.person(["rin", "neera", "leon", "mira"][g.prof.crew.size()], ["swift", "mage", "great", "tank"][g.prof.crew.size()], "x"))
		g.changed()


## The sets: every piece, what 2, 4 and 6 give, the skills of their weapons, options, the shop and old saves.
func sets() -> void:
	var pf = g.prof
	var Sets = Pf.Sets
	pf.items = pf.items.filter(func(t): return pf.owner_of(t) >= 0)
	await go("throne")
	var spot: Vector3 = g.me.position
	for id in Sets.SET:
		check("picture of the coat " + id, g.hud.pic("coat_tank_%s" % id) != null)
		for c in Sets.SET[id].of:
			g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "leon"}[c], c)
			for w in Sets.slots(id, c):
				var t: Dictionary = pf.add(Pf.piece(id, w, 20, c))
				check("%s %s: %s" % [id, w, Pf.title(t)], g.hud.pic(t.pic) != null or w == "armor")
				if t.opt.size() != Sets.OPTS[t.g]: check("options of " + t.pic, false)
			pf.wear_set(id)
			g.changed()
			await frames(3)
			var h = g.battle.me
			var hand: Array = h.hand()
			check("%s for %s is whole, %s" % [id, c, hand], h.whole == id and hand.size() == 4 and hand.slice(0, 1) == Sets.ARTS[pf.worn_in("weapon").pic].slice(0, 1))
			check("  one key stays free", pf.arts().size() == 3 and (hand[3] in pf.kit() if hand[3] != "" else pf.kit().any(func(q): return q in pf.arts()))) # empty when the weapon brings the very skill that was chosen
			var fl: Array = pf.flyers().filter(func(f): return f.key in ["w_" + c, "shield"])
			var rides: bool = fl.size() == (2 if pf.may_shield() and not pf.worn_in("shield").is_empty() else 1)
			for f in fl:
				pf.crew[pf.cur].fly = f.key
				var base := Node3D.new()
				add_child(base)
				for m in g.show_.Flyer.put(f, g.show_.hero.rig, base):
					rides = rides and m.mesh != null
					m.queue_free()
				base.queue_free()
			check("  what it flies with: %s" % str(fl.map(func(f): return f.get("mesh", f.get("wing", "")))), rides)
			for k in hand:
				if not Sets.own(k): continue
				g.battle.clear()
				g.show_.fx.clear()
				g.battle.calm = true
				g.me.position = spot # some skills carry him away, to an edge where nobody can stand before him
				g.me.yaw = 0.0
				var o: Vector3 = g.me.position
				for q in [["frost", -1.4], ["stalker", 0.2], ["brute", 1.5]]: g.battle.add_foe(q[0], o + g.Battle.fwd(g.me.yaw) * 3.6 + Vector3(q[1], 0.3, 0).rotated(Vector3.UP, g.me.yaw), 60).locked = false
				h.cd.clear(); h.busy = 0.0; h.buff.clear(); h.hp = h.hp_max
				await frames(3)
				var before: int = seen.get("hit", 0)
				var ok: bool = g.battle.skill(k)
				await frames(30)
				if k == hand[0]: await snap("set_%s_%s" % [id, c])
				await frames(80 if not k in ["w_tort1", "w_bell1"] else 160)
				var blows: int = seen.get("hit", 0) - before
				check("  %s (%s) lands %d blows" % [Sk.SKILL[k].name, k, blows], ok and blows >= 3)
			for x in pf.items.duplicate():
				if pf.owner_of(x) < 0: pf.items.erase(x)
	g.battle.calm = false
	# parts of two sets
	g.become("kael", "tank")
	plain_arms("tank")
	for q in [["zeus", "weapon"], ["zeus", "armor"], ["zeus", "neck"], ["zeus", "ring"], ["odin", "shield"], ["odin", "brace"], ["lion", "ear"]]: pf.wear(pf.add(Pf.piece(q[0], q[1], 20, "tank")))
	g.changed()
	var n: Dictionary = pf.sets_of()
	var st: Dictionary = pf.stats()
	check("four of one and two of another", n.zeus == 4 and n.odin == 2 and st.perk.has("thunder") and st.whole == "")
	# the page
	pf.gold += 9000000
	pf.stones += 900
	var t: Dictionary = pf.worn_in("weapon")
	g.hud.open("gear")
	g.hud.pick = t.id
	await frames(2)
	await snap("page_values")
	for q in ["arts", "set", "up"]:
		await tap("tabg_" + q)
		await frames(2)
		await snap("page_" + q)
	await tap("tabg_")
	await frames(2)
	var was: String = str(t.opt)
	await tap("roll")
	await frames(2)
	await tap("roll")
	await frames(2)
	check("options can be rolled anew", str(t.opt) != was)
	g.hud.open("shop")
	await frames(2)
	await tap("shelf_set")
	await frames(2)
	await tap("fam_tort")
	await frames(2)
	await snap("shop_sets")
	await tap("setall")
	await frames(2)
	await tap("setall")
	await frames(2)
	await tap("wearset_tort")
	await frames(3)
	check("a whole set from the shop is worn", g.battle.me.whole == "tort")
	g.hud.open("skill")
	await frames(2)
	await tap("slot_k_0")
	await frames(2)
	await snap("page_skill")
	check("the first key belongs to the weapon", g.hud.look_at == "w_tort1")
	g.hud.open("gear")
	await frames(3)
	await snap("page_whole")
	g.hud.close()
	# keeping, and what was kept before there were options
	var b: Dictionary = bytes_to_var(var_to_bytes(pf.bundle()))
	var p2 = Pf.new()
	check("kept with its options", p2.unpack(b) and p2.whole() == "tort" and str(p2.worn_in("weapon").opt) == str(pf.worn_in("weapon").opt))
	for x in b.d.items:
		x.erase("opt")
		x.erase("perk")
	var p3 = Pf.new()
	check("an old save gets options", p3.unpack(b) and p3.items.all(func(x): return x.opt.size() == Sets.OPTS[x.g]))
	# loot
	var got := 0
	for i in 400:
		if Sets.of(g.story.roll(20, [0, 0, 40, 40, 20])) != "": got += 1
	check("half of the good loot belongs to sets: %d of 400" % got, got > 130 and got < 280)

## For the camera: every nano weapon in the hand, closing round the body, two of its skills, and one in the air. --kind=rose,volt --map=tale
func nanofilm() -> void:
	var pf = g.prof
	RenderingServer.render_loop_enabled = true
	await go(arg.get("map", "throne"))
	peace()
	g.hud.visible = arg.has("hud")
	var B = g.battle
	var k := [0]
	var stand: Vector3 = g.me.position
	var face: float = g.me.yaw
	var roll := func(n: int):
		for i in n:
			await frames(1)
			if i % int(arg.get("every", "2")) == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [arg.get("shots", "/tmp/film"), k[0]], 0.92)
				k[0] += 1
	var L: Array = arg.kind.split(",") if arg.has("kind") else Pf.Nano.ORDER
	for i in L.size():
		var id: String = L[i]
		g.become({"rose": "rin", "flare": "kael", "demon": "neera", "volt": "shin"}[id], "tank")
		pf.crew[pf.cur].worn = {}
		pf.crew[pf.cur].cut = {"rose": "tank", "flare": "great", "demon": "mage", "volt": "swift"}[id]
		hand_nano(id)
		B.clear()
		g.show_.fx.clear()
		B.calm = true
		g.me.put(stand, face)
		for q in [["frost", -1.8, 6.0], ["stalker", 0.2, 6.8], ["brute", 2.0, 6.0]]:
			var f = B.add_foe(q[0], stand + g.Battle.fwd(face) * q[2] + Vector3(q[1], 0, 0).rotated(Vector3.UP, face), 6)
			f.hp_max *= 60.0
			f.hp = f.hp_max * 0.99
		B.me.wait = {}
		B.me.cd.clear()
		g.eye.behind(g.me)
		g.eye.fov = 34.0
		g.eye.yaw = face + 2.5
		g.eye.tilt = -0.10
		await frames(50)
		print("# ", id, " ", k[0])
		B.me.calm = 0.0
		await roll.call(24)
		B.transform()
		await roll.call(54)
		g.eye.fov = 50.0
		g.eye.yaw = face + 0.55
		g.eye.tilt = -0.22
		for s in ([0, 1, 3] if not arg.has("sky") else []):
			B.me.busy = 0.0
			B.me.cd.clear()
			B.skill(B.me.hand()[s])
			await roll.call(38 if s != 3 else 66)
		if i == L.size() - 1 or arg.has("fly"):
			B.clear()
			if arg.has("indoors"): await go("metro")
			peace()
			if arg.has("indoors"): # out of the hall, under the sky
				var br: Dictionary = g.story.breach.w().breaks()[int(arg.get("spot", "3"))]
				g.me.put(br.pos + br.out * 9.0 + Vector3.UP, atan2(-br.out.x, -br.out.z))
				await frames(20)
			if B.me.suit: B.transform() # first the wings alone, then the whole suit
			await frames(40)
			g.eye.fov = 50.0
			g.eye.behind(g.me)
			g.press("fly")
			var q := at("up")
			ev(q, true, 5); await frames(int(arg.get("up", "120"))); ev(q, false, 5)
			g.eye.tilt = -0.16
			stick(Vector2(0.10, -1))
			await roll.call(80)
			B.me.wait = {}
			B.transform()
			await roll.call(80)
			stick(Vector2.ZERO)
		if B.me.suit: B._strip(B.me)
	print("# frames ", k[0])

## For the camera: one skill after the other. --set=lion --cls=tank --every=2
func film() -> void:
	var pf = g.prof
	RenderingServer.render_loop_enabled = true
	await go("throne")
	g.hud.visible = arg.has("hud")
	var k := 0
	var stand: Vector3 = g.me.position
	var face: float = g.me.yaw
	for id in (arg.set.split(",") if arg.has("set") else Pf.Sets.SET.keys()):
		for c in ([arg.cls] if arg.has("cls") else Pf.Sets.SET[id].of):
			g.become({"tank": "kael", "swift": "lyra", "mage": "neera", "great": "leon"}[c], c)
			for w in Pf.Sets.slots(id, c): pf.add(Pf.piece(id, w, 20, c))
			pf.wear_set(id)
			g.changed()
			g.battle.clear()
			g.show_.fx.clear()
			g.battle.calm = true
			g.me.put(stand, face)
			var o: Vector3 = g.me.position
			for q in [["frost", -1.6, 4.0], ["stalker", 0.2, 4.8], ["brute", 1.7, 4.0]]: g.battle.add_foe(q[0], o + g.Battle.fwd(g.me.yaw) * q[2] + Vector3(q[1], 0.3, 0).rotated(Vector3.UP, g.me.yaw), 90).locked = false
			g.eye.behind(g.me)
			g.eye.yaw = g.me.yaw + float(arg.get("side", "0.45"))
			g.eye.tilt = -0.24
			var h = g.battle.me
			h.cd.clear(); h.busy = 0.0; h.buff.clear(); h.hp = h.hp_max
			await frames(20)
			for s in h.hand():
				if not Pf.Sets.own(s) or (arg.has("id") and arg.id != s) or (arg.has("first") and s != h.hand()[0]): continue
				h.cd.clear(); h.busy = 0.0
				g.battle.skill(s)
				print("# ", s, " ", k)
				for i in int(arg.get("n", "72")) + (56 if s == "w_tort1" else 0):
					await frames(1)
					if i % int(arg.get("every", "2")) == 0:
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [arg.get("shots", "/tmp/film"), k], 0.92)
						k += 1
			for x in pf.items.duplicate():
				if pf.owner_of(x) < 0: pf.items.erase(x)
