extends RefCounted
## What happens where: the gate opens in the city and monsters come out; whoever beats them may go in. In a dungeon the
## seals keep its lord, in the castle a lord keeps every floor. Hands out the rewards.
const S = preload("res://scripts/play/skills.gd")
const P = preload("res://scripts/play/profile.gd")
const Guard = preload("res://scripts/world/foes.gd")
const Books = preload("res://scripts/play/books.gd")
const Breach = preload("res://scripts/play/breach.gd")
const Crumble = preload("res://scripts/play/crumble.gd")
var main: Node
var breach := Breach.new() # gates that burst in the streets
var crumble := Crumble.new() # houses that fall when one fights beside them
const DRILL := -7 # tag of those one only trains with
var wanted := "" # the dungeon one is on the way to
var here := "" # the map we are in
var boss = null
var rng := RandomNumberGenerator.new()
var _struck := 0

func setup() -> void:
	if "drill" in w(): w().drill = true # the sword school stands in the city now
	rng.randomize()
	breach.main = main
	breach.rng.randomize()
	crumble.main = main
	crumble.setup()
	main.battle.happened.connect(_on)
	main.place.world.roots_cleared.connect(_unlocked)
	if main.place.world.has_signal("chest_opened"):
		main.place.world.chest_opened.connect(_chest)

func w() -> Node3D: return main.place.world

# ---------------------------------------------------------------- arriving somewhere
func arrive(map: String) -> void:
	here = map
	boss = null
	main.battle.clear()
	main.battle.folk.clear()
	_struck = 0
	if map == wanted: wanted = ""
	if map == "metro":
		_door_view()
		breach.arrive()
	elif S.DUN.has(map):
		_fill(map)

func _fill(map: String) -> void:
	var d: Dictionary = S.DUN[map]
	var b = main.battle
	var pf: P = main.prof
	if map == "castle":
		for n in range(1, pf.castle + 1):
			w().open_floor(n)
	for n in w().floor_count():
		var k := 0
		var post: Dictionary = Guard.posts(w(), map, n)
		for i in post: # the first lords, met on the way
			var f = b.add_foe(post[i], w().camps(n)[i], pf.dungeon_lv(map, n))
			f.tag = -1
			f.yaw = _toward(f.pos, w().spawn_at(n).origin)
			w().guards.append(f.home)
		for p in w().camps(n):
			if post.has(k):
				k += 1
				continue
			for i in (3 if k % 3 != 2 else 4):
				var a: float = TAU * i / 3.0 + k
				var q: Vector3 = w().push(p + Vector3(cos(a), 0, sin(a)) * 1.7, 0.6)
				b.add_foe(d.foes[(i + k) % d.foes.size()], q, pf.dungeon_lv(map, n))
			k += 1
	var seals: Array = w().roots()
	for i in seals.size():
		if w().root_alive(i):
			var f = b.add_foe("seal", seals[i], pf.dungeon_lv(map))
			f.tag = i
	if map == "castle":
		for n in range(pf.castle, S.LORDS.size()):
			var f = b.add_foe(S.LORDS[n], w().boss_pos(n), pf.dungeon_lv(map, n) + 1)
			f.tag = n
			f.yaw = _toward(f.pos, w().spawn_at(n).origin)
	else:
		boss = b.add_foe(d.boss, w().boss_pos(), pf.dungeon_lv(map) + 1)
		boss.locked = b.foes.any(func(f): return f.still)
		boss.yaw = _toward(boss.pos, w().spawn_at(0).origin)

static func _toward(a: Vector3, b: Vector3) -> float:
	return atan2(a.x - b.x, a.z - b.z)

func _unlocked() -> void:
	if boss:
		boss.locked = false
	main.hud.banner("ผนึกแตกครบแล้ว", "ทางไปหาบอสเปิดแล้ว", Color(1.0, 0.75, 0.35))

# ---------------------------------------------------------------- the city
## The gate in the guild: every dungeon can be entered from the beginning, in any order.
func door_pos() -> Vector3: return w().portal_pos()
func door_out() -> Vector3: return Basis(Vector3.UP, w().gate.rotation.y) * Vector3(0, 0, 1)
func at_door() -> bool:
	return here == "metro" and main.me.position.distance_to(door_pos()) < 4.4
func _door_view() -> void: # what one sees in it: where one wants to go, or the next of the story
	var next: String = main.prof.next_dungeon()
	var d: String = wanted if wanted != "" else (next if next != "" else "castle")
	w().set_portal(d if d != "throne" else "castle")

func want(d: String) -> void: # chosen on the page far away from the door: the way there is shown
	wanted = d
	if here == "metro": _door_view()

func leave() -> void:
	if here == "metro": breach.leave()

## Whoever walks into it gets where the picture in it shows. The throne has no picture of its own.
func through(to: String) -> String:
	return wanted if here == "metro" and to == "castle" and wanted == "throne" else to

func tick(dt: float) -> void:
	if here == "metro":
		breach.tick(dt)
		crumble.tick(dt)

# ---------------------------------------------------------------- blows and their consequences
func _on(what: String, d: Dictionary) -> void:
	match what:
		"hit":
			if d.dead:
				_fallen(d.foe)
		"smash":
			if here == "metro" and _struck < 5:
				_struck += 1
				w().strike(d.at + Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5)), 1.0)
		"combo":
			main.prof.best_combo = maxi(main.prof.best_combo, d.n)
			main.prof.tell("combo", "", d.n)

func _fallen(f) -> void:
	var pf: P = main.prof
	if f.still:
		w().break_root(f.tag)
		var n: int = main.battle.foes.filter(func(q): return q.still and q.alive()).size()
		main.hud.pop("ผนึกแตก เหลืออีก %d" % n if n > 0 else "ผนึกแตกครบแล้ว", f.k.col)
		main.gain(20 + 6 * f.lv, 0, 1)
		return
	var part := 1.0
	if f.tag == Breach.TAG: # shared with the hunters
		part = breach.fallen(f)
		if part < 0.05: return
		part = clampf(part * 1.3, 0.2, 1.0)
	pf.kills += 1
	if here == "dojo" or f.tag == DRILL:
		return
	if main.battle.pet and pf.pet_learn(3 + f.lv / 2 if not f.boss else 60 + 6 * f.lv):
		main.changed(false)
		main.show_.pet_grown()
	main.trained(10 if not f.boss else (70 if f.k.has("guard") else 160))
	pf.tell("kill", f.kind)
	if not f.boss:
		main.gain(int((12 + 4 * f.lv) * part), int(rng.randi_range(30, 60) * (4 + f.lv) / 4 * part), 1 if rng.randf() < 0.35 * part else 0)
		if rng.randf() < 0.10 * part:
			main.found_thing(roll(f.lv, [58, 34, 8, 0, 0]))
		if rng.randf() < Books.FOE * part: main.found_book(Books.pick(pf, Books.HOME.get(here if here != "metro" else breach.to, Books.HOME.station), rng))
		return
	if f.k.has("guard"): # a good thing and a purse, but the dungeon goes on
		w().guards.erase(f.home)
		main.gain(int((60 + 28 * f.lv) * part), int((2000 + 700 * f.lv) * part), int((5 + f.lv / 3) * part), "ล้มผู้พิทักษ์")
		if part > 0.35: main.found_thing(roll(f.lv, [0, 45, 43, 12, 0]))
		if rng.randf() < Books.GUARD: main.found_book(Books.pick(pf, Books.HOME.get(here, Books.all()), rng))
		main.keep()
		return
	# a lord
	var loot := [roll(f.lv, [0, 45, 45, 10, 0]), roll(f.lv, [0, 30, 48, 20, 2])]
	var own: Array = P.Sets.SET.keys().filter(func(q): return P.Sets.SET[q].from == here and P.Sets.SET[q].g < 4) # the lord keeps the set of its place
	if not own.is_empty() and rng.randf() < 0.55:
		var q: String = own[rng.randi() % own.size()]
		var of: Array = P.Sets.SET[q].of
		var fit: Array = of.filter(func(x): return pf.crew.any(func(p): return x in p.arms)) # of a set with several weapons one that somebody carries
		var c: String = fit[rng.randi() % fit.size()] if not fit.is_empty() else of[rng.randi() % of.size()]
		var L: Array = P.Sets.slots(q, c)
		loot.append(P.piece(q, L[rng.randi() % L.size()], f.lv, c, rng))
	if f.kind == "b_demon":
		loot = [roll(f.lv, [0, 0, 30, 50, 20]), roll(f.lv, [0, 0, 30, 50, 20]), roll(f.lv, [0, 0, 0, 0, 100])]
	if not pf.items.any(func(t): return t.slot == "weapon" and t.g > 0 and t.cls == pf.steel()): # the first one that has skills suits the hand
		loot[0] = pf.thing("weapon", 1, f.lv, pf.steel(), rng)
	var read := [Books.of_lord(pf, here, rng)]
	if rng.randf() < 0.35: read.append(Books.pick(pf, Books.HOME.get(here, Books.all()), rng))
	for k in P.Pets.ORDER: # the lord may leave the contract of the servant of its place
		if P.Pets.PET[k].from == here and not pf.pets.has(k) and (rng.randf() < P.Pets.DROP or pf.cleared.get(here, 0) >= 3):
			pf.add_pet(k)
			main.hud.got_pet(k)
	for k in P.Nano.ORDER: # or the nano weapon that is told of there
		if P.Nano.NANO[k].from == here and not pf.has_nano(k) and (rng.randf() < P.Nano.DROP or pf.cleared.get(here, 0) >= 3):
			loot.append(P.nano_arm(k, f.lv))
			main.hud.feed_.append({"s": "ได้อาวุธนาโน %s สวมได้ที่หน้าอุปกรณ์" % P.Nano.NANO[k].name, "c": P.Nano.NANO[k].col[0], "t": -3.0})
	pf.tell("clear", here)
	var exp: int = 160 + 70 * f.lv
	var gold: int = 6000 + 2200 * f.lv
	var stones: int = 14 + f.lv
	if here == "castle":
		pf.castle = maxi(pf.castle, f.tag + 1)
		w().open_floor(f.tag + 1)
		if f.tag == S.LORDS.size() - 1:
			_cleared("castle")
	else:
		_cleared(here)
	main.result(f, exp, gold, stones, loot, read)

func _cleared(d: String) -> void:
	var pf: P = main.prof
	pf.cleared[d] = pf.cleared.get(d, 0) + 1
	if d == "throne": # the end, and a new beginning with stronger foes
		pf.round_ += 1
		pf.castle = 0
		for k in S.PATH:
			pf.cleared.erase(k)

func _chest(_m: String, _i: int, kind: int) -> void:
	var lv: int = main.prof.dungeon_lv(here) if S.DUN.has(here) else main.prof.lv
	main.prof.tell("chest", "")
	main.gain(0, [800, 2500, 8000][kind] * (6 + lv) / 6, [2, 5, 12][kind], "เปิดหีบ" + ["ไม้", "เงิน", "ทอง"][kind])
	main.found_thing(roll(lv, [[60, 35, 5, 0, 0], [15, 55, 26, 4, 0], [0, 25, 52, 20, 3]][kind]))
	if rng.randf() < Books.CHEST[kind]:
		var at: String = here if Books.HOME.has(here) else "station"
		main.found_book(Books.pick(main.prof, Books.in_chests(at) if rng.randf() < 0.6 else Books.HOME[at], rng))

## A thing by chance. odds: hundredths for each grade.
func roll(lv: int, odds: Array) -> Dictionary:
	var x := rng.randf() * 100.0
	var g := 0
	for i in 5:
		x -= odds[i]
		if x < 0.0:
			g = i
			break
	var slot: String = ["weapon", "weapon", "armor", "ring", "neck", "ear", "brace", "shield"][rng.randi() % 8]
	var pf: P = main.prof
	var c: String = pf.crew[rng.randi() % pf.crew.size()].arms[rng.randi() % 2] if rng.randf() < 0.65 else S.ORDER[rng.randi() % 4]
	if c == "fist": c = S.ORDER[rng.randi() % 4]
	if slot == "shield" and not pf.crew.any(func(p): return p.arms.any(func(a): return a in S.ONE)): slot = "brace"
	var L: int = maxi(1, lv + rng.randi_range(-1, 1))
	if g >= 2 and rng.randf() < 0.5: # half of the good things belong to a set, most often to the one of this place
		var all: Array = P.Sets.at(g)
		var near: Array = all.filter(func(q): return P.Sets.SET[q].from == here)
		var from: Array = near if not near.is_empty() and rng.randf() < 0.6 else all
		var want: Array = from.filter(func(q): return pf.crew.any(func(p): return p.arms.any(func(a): return a in P.Sets.SET[q].of)))
		if not want.is_empty() and rng.randf() < 0.75: from = want
		var q: String = from[rng.randi() % from.size()]
		if slot == "shield" and not P.Sets.PIECE[q].has("shield"): slot = "armor"
		var of: Array = P.Sets.SET[q].of
		return P.piece(q, slot, L, c if c in of else of[rng.randi() % of.size()], rng)
	return main.prof.thing(slot, g, L, c, rng)

# ---------------------------------------------------------------- what to do next
## [text, place or INF]
func aim() -> Array:
	var me: Vector3 = main.me.position
	if here == "metro":
		var way: Vector3 = door_pos() + Vector3(0, 2, 0)
		if wanted != "": return ["ไป%s  เข้าทางประตูในสมาคม" % main.place.name_of(wanted), way]
		if breach.busy(): return breach.aim()
		if main.prof.cleared.is_empty() and main.prof.taught.has("breach"): return ["เข้าดันเจี้ยนได้ที่ประตูในสมาคม", way]
	if here == "castle":
		var n: int = w().floor_of(me.y)
		if main.prof.castle >= S.LORDS.size():
			return ["ขึ้นยอดปราสาท เข้าห้องบัลลังก์", w().boss_pos(9) + Vector3(0, 1.5, 0)]
		var f = _near(func(q): return q.boss)
		if f:
			return ["ล้มเจ้าแห่งชั้นที่ %d" % (main.prof.castle + 1) if n <= main.prof.castle else "", w().boss_pos(main.prof.castle) + Vector3(0, 2, 0)]
	if S.DUN.has(here):
		var f = _near(func(q): return q.still)
		if f:
			var all: int = w().roots().size()
			var n: int = main.battle.foes.filter(func(q): return q.still and q.alive()).size()
			return ["ทำลายผนึก %d/%d" % [all - n, all], f.pos + Vector3(0, 2, 0)]
		if boss and boss.alive():
			return ["ล้ม" + boss.k.name, boss.pos + Vector3(0, 2.5, 0)]
		for e in w().exits() if w().has_method("exits") else []:
			if e.to == "metro" or here == "throne":
				return ["กลับออกทางประตู", e.pos + Vector3(0, 2, 0)]
	return ["", Vector3.INF]

func _near(ok: Callable):
	var best = null
	var bd := 1e9
	for f in main.battle.foes:
		if f.alive() and ok.call(f):
			var d: float = f.pos.distance_to(main.me.position)
			if d < bd:
				bd = d
				best = f
	return best
