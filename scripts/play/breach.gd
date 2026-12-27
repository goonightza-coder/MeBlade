extends RefCounted
## Gates that burst somewhere in the city. Monsters walk out of them, nobody can go in, and hunters run there to close them.
## Whoever helps gets his share; whoever does not loses nothing. Far away from the player it is only counted, near him it is real.
const S = preload("res://scripts/play/skills.gd")
const Books = preload("res://scripts/play/books.gd")
const Rift = preload("res://scripts/play/rift.gd")
const Hunter = preload("res://scripts/play/hunter.gd")
const Guard = preload("res://scripts/world/foes.gd")
const TAG := -9 # of everything that came out of such a gate
const NEAR := 62.0 # from here on it is real
const FAR := 84.0 # and beyond this it is only counted
const EVERY := [180.0, 300.0] # seconds of quiet between two of them
const BIG := 0.22 # how often it is a great one
const LOSE := 0.35 # how often the hunters cannot hold a great one by themselves
const AT_ONCE := 4 # so many monsters are out at the same time
const MOST := 3 # and so many hunters
const SIZE := [0.30, 0.42]
## where: [foot, the way out]. In the middle of the streets, with a free crossing in front.
const SPOT := [[Vector3(46, 0, 23), Vector3(-1, 0, 0)], [Vector3(-46, 0, 23), Vector3(1, 0, 0)], [Vector3(23, 0, 92), Vector3(0, 0, -1)], [Vector3(-23, 0, -92), Vector3(0, 0, 1)], [Vector3(69, 0, -46), Vector3(0, 0, 1)],
	[Vector3(-69, 0, 46), Vector3(0, 0, -1)], [Vector3(115, 0, 0), Vector3(0, 0, 1)], [Vector3(-92, 0, -23), Vector3(1, 0, 0)], [Vector3(69, 0, 92), Vector3(0, 0, -1)], [Vector3(-69, 0, -92), Vector3(0, 0, 1)], [Vector3(0, 0, 115), Vector3(1, 0, 0)]]
const PLAZA := [Vector3(-17, 0, 16), Vector3(17, 0, 16), Vector3(0, 0, 22), Vector3(-20, 0, -4), Vector3(20, 0, -2), Vector3(9, 0, -24), Vector3(-9, 0, -24), Vector3(12, 0, 6), Vector3(-12, 0, 7)]
enum { QUIET, OPEN, LOST, SHUT }
var main: Node
var rng := RandomNumberGenerator.new()
var state := QUIET
var t := 14.0 # until the next one, or how long this one stands open
var at := Vector3.ZERO
var out := Vector3(0, 0, 1)
var big := false
var to := "" # the dungeon it leads from
var lv := 1
var come := 0 # still behind the gate
var all := 0.0 # how much there was to do, a leader counts four
var help := 0.0 # what the player did of it
var chief := "" # the leader, when it is a great one
var led := false # he has come out
var real := false
var men: Array = [] # numbers of the hunters who go there
var due := 0.0 # when they are there
var gap := 0.0
var away := 0.0
var once := false # the hunters have lost here once
var rift: Rift
var _stroll := 0.0

func w() -> Node3D: return main.place.world
func b(): return main.battle
func mine() -> Array: return b().foes.filter(func(f): return f.tag == TAG and f.alive())
func far() -> float: return Vector2(at.x - main.me.position.x, at.z - main.me.position.z).length()
func busy() -> bool: return state in [OPEN, LOST]

## Which side of the city.
func side() -> String:
	var a := atan2(at.x, -at.z)
	return ["เหนือ", "ตะวันออกเฉียงเหนือ", "ตะวันออก", "ตะวันออกเฉียงใต้", "ใต้", "ตะวันตกเฉียงใต้", "ตะวันตก", "ตะวันตกเฉียงเหนือ"][posmod(roundi(a / (PI / 4)), 8)]

# ---------------------------------------------------------------- coming and going
func arrive() -> void: # the player is in the city again
	b().folk.clear()
	real = false
	if not busy(): lv = main.prof.lv
	_stroll = 1.0
	if rift: rift.queue_free()
	rift = null
	if state == SHUT: _calm()
	if busy(): _stand()
	elif state == QUIET and not first(): t = clampf(t, 25.0, 60.0)
func leave() -> void: # he goes somewhere else; what is out there is only counted again
	if real: _fold()
	b().folk.clear()
	if rift: rift.queue_free()
	rift = null

func first() -> bool: return main.prof.known.is_empty() and main.prof.books.is_empty() and main.prof.cleared.is_empty() and not main.prof.taught.has("breach")

func _calm() -> void:
	state = QUIET
	t = rng.randf_range(EVERY[0], EVERY[1])

func _stand() -> void:
	rift = Rift.new()
	main.add_child(rift)
	rift.put(Vector3(at.x, w().floor_at(at.x, 1.0, at.z), at.z), out, SIZE[int(big)])
	rift.show_to(to)

## One bursts. spot: which place, -1 = by chance (the first one of a new game near the player)
func burst(spot := -1, great := -1) -> void:
	var L: Array = SPOT.duplicate()
	var me: Vector3 = main.me.position
	if first():
		L.sort_custom(func(p, q): return absf(p[0].distance_to(me) - 26.0) < absf(q[0].distance_to(me) - 26.0))
		spot = 0
	else:
		L = L.filter(func(p): return p[0].distance_to(at) > 5.0 and p[0].distance_to(me) > 14.0) if spot < 0 else L
	var q: Array = L[spot if spot >= 0 else rng.randi() % L.size()]
	at = q[0]
	out = q[1]
	var pf = main.prof
	lv = maxi(1, pf.lv)
	big = rng.randf() < BIG if great < 0 else great == 1
	if first(): big = false
	var from: Array = S.PATH.filter(func(d): return S.DUN[d].lv <= lv + 3)
	to = "station" if first() else from[rng.randi() % from.size()]
	chief = Guard.POST[to][0] if big and Guard.POST.has(to) else ("g_gate" if big else "")
	if big: lv += 1
	come = (6 if first() else 8) if not big else 9
	all = 0.0
	help = 0.0
	led = chief == ""
	once = false
	men = []
	var L2: Array = range(Hunter.ALL.size())
	for h in b().folk: # those who stroll about here run first
		if men.size() < (1 if first() else 2):
			men.append(h.body.who)
			_call(h)
	while men.size() < (1 if first() else (3 if big else 2)):
		var i: int = L2[rng.randi() % L2.size()]
		if not i in men: men.append(i)
	men = men.slice(0, MOST)
	due = 16.0 if first() else 9.0 + far() * 0.02
	t = 0.0
	gap = 2.8
	away = 0.0
	state = OPEN
	real = false
	_stand()
	w().sound.play("gate_open", at + Vector3(0, 4, 0), 2.0)
	main.story._struck = 0
	var where := "ทะลักมาจาก%s  ฝั่ง%s  %d ม." % [main.place.name_of(to), side(), roundi(far())]
	if far() < 90.0: main.hud.banner("เกจใหญ่แตก!" if big else "เกจแตก!", where, Color(1.0, 0.36, 0.26))
	else: _tell(("เกจใหญ่แตก " if big else "เกจแตก ") + where, Color(1.0, 0.55, 0.42))
	main.show_.play("roar", -4.0 if far() < 90.0 else -14.0, 0.6)
	pf.taught.breach = true

## Only a way out: whoever walks into it is pushed back to the side he came from.
var _said := 0.0
func _keep_out(dt: float) -> void:
	_said -= dt
	var me = main.me
	var d := rift.before(me.position)
	if absf(d) > 0.9 or rift.beside(me.position) > rift.wide * 0.85 or me.position.y - rift.position.y > rift.wide * 2.6: return
	var s := 1.0 if d >= 0.0 else -1.0
	var p: Vector3 = me.position + out * (s * 0.9 - d)
	me.position = Vector3(p.x, me.position.y, p.z)
	if _said <= 0.0 and rift.gate.open:
		_said = 4.0
		main.hud.say("เกจแตก เข้าไปไม่ได้ มีแต่มอนสเตอร์ออกมา")

func _tell(s: String, c: Color) -> void:
	main.hud.feed_.append({"s": s, "c": c, "t": -2.5})

# ---------------------------------------------------------------- time
func tick(dt: float) -> void:
	if rift:
		rift.tick(dt, main.eye.global_position, main.me.position)
		_keep_out(dt)
	match state:
		QUIET:
			t -= dt
			_walkers(dt)
			if t <= 0.0: burst()
		SHUT:
			_walkers(dt)
			if rift == null or rift.gone():
				if rift: rift.queue_free()
				rift = null
				_calm()
		_:
			t += dt
			var d := far()
			if not real and d < NEAR: _unfold()
			elif real and d > FAR: _fold()
			if real: _near(dt)
			else: _count(dt)
	for h in b().folk.duplicate():
		if h.body.position.distance_to(main.me.position) > FAR + 14.0: h.body.gone = true
		if h.body.gone: b().folk.erase(h)

## Near the player: they come out one after the other, in ones and twos.
func _near(dt: float) -> void:
	var L := mine()
	gap -= dt
	if gap <= 0.0 and rift.ready_():
		if come > 0 and L.size() < AT_ONCE:
			var n := mini(come, 2 if rng.randf() < 0.45 and L.size() < AT_ONCE - 1 else 1)
			for i in n: _out(S.DUN[to].foes[rng.randi() % S.DUN[to].foes.size()] if not S.DUN[to].foes.is_empty() else "stalker", (i - (n - 1) * 0.5) * 2.0)
			come -= n
			gap = rng.randf_range(1.8, 3.2)
		elif come == 0 and not led and L.size() <= 1:
			led = true
			_out(chief, 0.0)
			main.show_.play("roar", 0.0, 0.7)
	for f in L: # through the gate they cannot be touched
		if f.locked and rift.before(f.pos) > 1.6 + f.k.rad:
			f.locked = false
			f.goal = _aims()[(f.id) % 3]
			f.st = b().MARCH
	if state == OPEN and t > due:
		for i in men:
			if not b().folk.any(func(h): return h.body.who == i): _hunter(i, _where_from(), true)
		for h in b().folk:
			if h.body.who in men and h.body.post == Vector3.INF: _call(h)
	if come == 0 and led and L.is_empty(): _close(true)

## Where the monsters go when nobody stops them.
func _aims() -> Array:
	var s := Vector3(out.z, 0, -out.x)
	return [at + out * 15.0, at + out * 11.0 + s * 5.0, at + out * 11.0 - s * 5.0]

func _out(kind: String, off: float) -> void:
	var s := Vector3(out.z, 0, -out.x)
	var f = b().add_foe(kind, at - out * (1.4 + 0.6 * float(kind.begins_with("g_"))) + s * off, lv)
	f.tag = TAG
	f.locked = true
	f.pos.y = rift.position.y
	f.goal = at + out * 9.0 + s * off * 1.4
	f.st = b().MARCH
	f.yaw = atan2(-out.x, -out.z)
	f.set_meta("gate", [at, out])
	b().happened.emit("come", {"foe": f})

## Hunters come round the next corner, not out of the air: a street end that nobody looks at.
func _where_from() -> Vector3:
	var s := Vector3(out.z, 0, -out.x)
	var me: Vector3 = main.me.position
	var L: Array = [at + out * 23.0 + s * 17.0, at + out * 23.0 - s * 17.0, at + out * 38.0, at + out * 23.0 + s * 26.0, at + out * 23.0 - s * 26.0]
	var good: Array = L.filter(func(p): return p.distance_to(me) > 12.0 and not _seen(p))
	if not good.is_empty(): return good[rng.randi() % good.size()] + s * rng.randf_range(-1.5, 1.5)
	L.sort_custom(func(p, q): return p.distance_to(me) > q.distance_to(me))
	return L[0]

## Out of the player's sight only the numbers change.
func _count(dt: float) -> void:
	if state == LOST:
		if t > 240.0: # others come and end it
			state = OPEN
			due = 0.0
			t = 0.0
			while men.size() < MOST:
				var i := rng.randi() % Hunter.ALL.size()
				if not i in men: men.append(i)
		return
	if t < due: return
	away += dt * men.size()
	if away < 7.0: return
	away = 0.0
	if come > 0:
		come -= 1
		all += 1.0
		return
	if not led:
		if not once and rng.randf() < LOSE:
			once = true
			state = LOST
			t = 0.0
			come = 5
			men = []
			_tell("ฮันเตอร์ต้านเกจใหญ่ฝั่ง%sไม่อยู่ ต้องการคนช่วย" % side(), Color(1.0, 0.45, 0.35))
			return
		led = true
		all += 4.0
		return
	_close(false)

func _unfold() -> void:
	real = true
	gap = 0.6 if t > 4.0 else gap
	_alarm(true)
	if t > due + 3.0 and state == OPEN: # they are at it already
		for i in men.size():
			_hunter(men[i], at + out * (7.0 + i) + Vector3(out.z, 0, -out.x) * (i - 1) * 3.0, false)
		for i in mini(come, 3):
			_out(S.DUN[to].foes[i % S.DUN[to].foes.size()], (i - 1) * 2.0)
			var f = b().foes[-1]
			f.pos = w().push(at + out * (5.0 + i), f.k.rad)
			f.locked = false
			f.goal = _aims()[i]
			come -= 1
func _fold() -> void:
	real = false
	for f in mine():
		if f.boss: led = false
		else: come += 1
	b().foes = b().foes.filter(func(f): return f.tag != TAG)
	b().folk.clear()
	_alarm(false)

func _alarm(on: bool) -> void: # people run and cars are gone as long as one is near
	var m = w().map
	if m and "crowd" in m: m.crowd.set_alarm(on)

## He runs to the gate.
func _call(h) -> void:
	_strong(h)
	h.body.post = at + out * 8.0
	h.body.yaw_of = atan2(out.x, out.z)
	h.body.go(h.body.post, 7.0)

## How much of a monster the player killed himself.
func fallen(f) -> float:
	var part := clampf(f.mine / f.hp_max, 0.0, 1.0)
	var n := 4.0 if f.boss else 1.0
	all += n
	help += part * n
	return part

func share() -> float: return help / maxf(all, 1.0)

func _close(here_: bool) -> void:
	state = SHUT
	if rift: rift.shut()
	w().sound.play("gate_close", at + Vector3(0, 4, 0), 0.0)
	_alarm(false)
	var pf = main.prof
	var k := share()
	for h in b().folk:
		h.body.post = Vector3.INF
		h.body.prey = null
		h.body.go(PLAZA[rng.randi() % PLAZA.size()], 1.9)
		h.body.rest = rng.randf_range(2.0, 4.0)
		h.set_meta("cheer", 0.6)
	if k < 0.03:
		_tell("ฮันเตอร์ปิดเกจฝั่ง%sแล้ว" % side(), Color(0.62, 0.88, 1.0))
		return
	var part := clampf(k * 1.5, 0.15, 1.0) * (2.5 if big else 1.0) * (1.4 if once else 1.0)
	main.gain(int((120 + 30 * lv) * part), int((1500 + 500 * lv) * part), int((6 + lv / 3) * part), "ปิดเกจสำเร็จ")
	if pf.known.is_empty() and pf.copies(Books.FIRST[pf.cls]) == 0: main.found_book(Books.FIRST[pf.cls]) # the very first one suits the weapon in the hand
	elif rng.randf() < Books.RAID * part: main.found_book(Books.pick(pf, Books.HOME.get(to, Books.all()), rng))
	if big and k > 0.2: main.found_thing(main.story.roll(lv, [0, 45, 43, 12, 0]))
	main.hud.banner("ปิดเกจสำเร็จ", "คุณช่วยไป %d%%" % roundi(k * 100.0), Color(0.55, 0.88, 1.0))
	w().mend()
	main.keep()

# ---------------------------------------------------------------- the hunters
func _hunter(i: int, p: Vector3, runs: bool):
	var h = b().add_folk(Hunter.ALL[i][2])
	h.name = Hunter.ALL[i][0]
	h.body = Hunter.new()
	h.body.who = i
	h.body.tag = TAG
	p = w().push(p, 0.4)
	h.body.put(Vector3(p.x, w().floor_at(p.x, 1.0, p.z), p.z), atan2(out.x, out.z))
	_strong(h)
	if not runs:
		h.body.post = at + out * 8.0
		h.body.yaw_of = atan2(out.x, out.z)
		h.calm = 0.0
	return h

## As strong as the gate needs: one of them ends a common monster in about eleven seconds, whatever its level.
func _strong(h) -> void:
	var life := 0.0
	var L: Array = S.DUN[to].foes if to != "" and not S.DUN[to].foes.is_empty() else ["stalker"]
	for k in L: life += S.FOE[k].hp / L.size()
	var rate: float = (1.0 / (h.k.cut * 1.6)) * b().MATE * 1.1
	var hit: float = life * pow(1.125, lv - 1) / 11.0 / rate
	var c: String = h.cls
	b().arm({"lv": lv + 2 + h.body.who % 4, "atk": hit, "hp": S.LIFE * pow(1.09, lv - 1) * 2.4, "def": 25.0, "crit": 12.0, "cd": 0.0, "pow": 0.0, "skill": {}, "kit": S.CLASS[c].pick.slice(0, 2) + ["", ""], "big": false, "last": false, "shield": Hunter.ALL[h.body.who][6] != ""}, h)
	h.hp = h.hp_max

## Two of them stroll about the square while it is quiet and somebody is there to see them.
func _walkers(dt: float) -> void:
	var me: Vector3 = main.me.position
	var on: bool = maxf(absf(me.x), absf(me.z)) < 62.0 and not main.lesson.on()
	for h in b().folk:
		var q = h.body
		if q.position.distance_to(me) > 75.0: q.gone = true
		elif q.way.is_empty() and q.rest <= 0.0:
			q.go(PLAZA[rng.randi() % PLAZA.size()], rng.randf_range(1.6, 2.1))
			q.rest = rng.randf_range(3.0, 8.0)
	_stroll -= dt
	if not on or _stroll > 0.0 or b().folk.size() >= 2: return
	_stroll = 4.0
	var L: Array = PLAZA.filter(func(p): return p.distance_to(me) > 13.0) # nobody appears before one's eyes
	L = L.filter(func(p): return not _seen(p))
	if L.is_empty(): return
	var i := rng.randi() % Hunter.ALL.size()
	if b().folk.any(func(h): return h.body.who == i): return
	var h = _hunter(i, L[rng.randi() % L.size()], true)
	h.body.go(PLAZA[rng.randi() % PLAZA.size()], 1.9)
func _seen(p: Vector3) -> bool:
	var e: Camera3D = main.eye
	return not e.is_position_behind(p) and Rect2(Vector2.ZERO, e.get_viewport().get_visible_rect().size).grow(60).has_point(e.unproject_position(p + Vector3(0, 1, 0))) and w().ray(e.global_position, p + Vector3(0, 1.5, 0)) > 0.97

## The line at the top and the place it points to.
func aim() -> Array:
	if not busy(): return []
	var d := far()
	var n: int = come + mine().size() + int(not led)
	if d > 40.0: return ["%s ฝั่ง%s%s" % ["เกจใหญ่แตก" if big else "เกจแตก", side(), "  ฮันเตอร์ต้องการคนช่วย" if state == LOST else ("  ฮันเตอร์กำลังสู้" if t > due else "  ฮันเตอร์กำลังไป")], at + Vector3(0, 4, 0)]
	return ["ปิดเกจ เหลือมอนสเตอร์ %d ตัว" % n, at + Vector3(0, 3, 0)]
