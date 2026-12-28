extends "res://scripts/ui/beasts.gd"
## The screen while one plays: life, goal, stick and keys, foes, the lord, numbers of damage and the count of blows.
## where the keys lie, seen from the middle of the attack key, and how big they are (layout A)
const LAY := {"attack": [0, 0, 76], "dodge": [-158, -28, 52], "hold": [-57, -149, 52], "fly": [42, -258, 38], "super": [-26, -352, 46], "god": [-214, -314, 44], "s0": [-291, 23, 44], "s1": [-271, -96, 44], "s2": [-208, -194, 44], "s3": [-120, -257, 44], "pet": [-322, -200, 38], "arm": [52, -146, 39], "nano": [-322, -296, 40]}
const SKILL_C := {"fire": Color(1.0, 0.50, 0.20), "bolt": Color(0.50, 0.62, 1.0), "ice": Color(0.50, 0.90, 1.0), "meteor": Color(1.0, 0.38, 0.18), "heal": Color(0.50, 1.0, 0.60), "rage": Color(1.0, 0.30, 0.25), "vanish": Color(0.62, 0.42, 1.0)}
const RANK := [[100, "SSS", Color(1.0, 0.30, 0.26)], [70, "SS", Color(1.0, 0.42, 0.75)], [45, "S", Color(1.0, 0.72, 0.28)], [28, "A", Color(0.85, 0.52, 1.0)], [14, "B", Color(0.45, 0.72, 1.0)], [5, "C", Color(0.62, 0.95, 0.80)], [0, "", Color(0.85, 0.88, 1.0)]]
const Hunter = preload("res://scripts/play/hunter.gd")
const Lit = preload("res://scripts/fx/arms.gd")
const Swarm = preload("res://scripts/fx/swarm.gd")
var last := 0.0
var msg := ""
var msg_t := 0.0
var lag := 1.0
var boss_lag := 1.0
var map := Control.new() # the small map of the world, when there is a world
var nums: Array = [] # {at, s, crit, t, dx}
var pops: Array = [] # {s, c, t}
var feed_: Array = [] # {s, c, t} what one got
var cards: Array = [] # {it, t} things found
var ban := {} # {a, b, c, t}
var unread: Array = [] # skill books that wait to be shown
var tells := true # the tests play on without the cards
var beat := 0.0
var _combo := 0

func _ready() -> void:
	add_child(booth)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == "WorldMinimap" and not main.place.flat:
			map = load("res://scripts/ui/chart.gd").new()
			map.main = main
			map.world = main.place.world
			map.mouse_filter = Control.MOUSE_FILTER_IGNORE
			map.show_behind_parent = false
			add_child(map)

func say(s: String) -> void:
	msg = s
	msg_t = 2.0
func number(at: Vector3, d: float, crit: bool, small := false) -> void:
	nums.append({"at": at, "s": str(maxi(1, roundi(d))), "crit": crit and not small, "small": small, "t": 0.0, "dx": randf_range(-34, 34), "dy": randf_range(-10, 14)})
	if nums.size() > 26:
		nums.pop_front()
func pop(s: String, c: Color) -> void:
	pops.append({"s": s, "c": c, "t": 0.0})
	if pops.size() > 3:
		pops.pop_front()
func banner(a: String, b: String, c: Color) -> void:
	ban = {"a": a, "b": b, "c": c, "t": 0.0}
func banner_pet(n: String, c: Color) -> void:
	feed_.append({"s": "ได้พันธสัญญา %s เรียกได้ที่หน้าผู้รับใช้" % n, "c": c.lerp(PALE, 0.4), "t": -2.0})
func arrived(m: String) -> void:
	nums.clear()
	boss_lag = 1.0
	var lv := ""
	if Sk.DUN.has(m):
		lv = "เลเวลแนะนำ %d" % main.prof.dungeon_lv(m)
	banner(main.place.name_of(m), lv, Sk.DUN[m].col if Sk.DUN.has(m) else LIGHT)
func gained(exp: int, gold: int, stones: int, why: String) -> void:
	var s := PackedStringArray()
	if why != "": s.append(why)
	if exp > 0: s.append("EXP +%d" % exp)
	if gold > 0: s.append("ทอง +%s" % money(gold))
	if stones > 0: s.append("หิน +%d" % stones)
	if s.is_empty(): return
	feed_.append({"s": "  ".join(s), "c": Color(1.0, 0.88, 0.56), "t": 0.0})
	if feed_.size() > 5:
		feed_.pop_front()
func drop(t: Dictionary) -> void:
	cards.append({"it": t, "t": 0.0})
	if cards.size() > 3:
		cards.pop_front()

func tick(dt: float) -> void:
	last += dt
	msg_t = maxf(msg_t - dt, 0.0)
	note_t = maxf(note_t - dt, 0.0)
	for L in [[nums, 0.85], [pops, 1.5], [feed_, 3.6], [cards, 4.5]]:
		for q in L[0].duplicate():
			q.t += dt
			if q.t > L[1]:
				L[0].erase(q)
	if not ban.is_empty():
		ban.t += dt
		if ban.t > 3.4:
			ban = {}
	beat = maxf(beat - dt * 5.0, 0.0)
	var n: int = main.battle.combo
	if n > _combo:
		beat = 1.0
	_combo = n
	if not shown.is_empty() and shown.wait > 0.0: # the card comes when the lord has fallen
		shown.wait -= dt
		if shown.wait <= 0.0:
			open("result")
	elif tells and page == "" and not unread.is_empty() and main.ready_to_walk and _quiet():
		var id: String = unread.pop_front()
		if main.prof.copies(id) > 0 and not main.prof.knows(id):
			open("book", id)
			main.show_.play("win", -8.0, 1.4)
	if name_box: name_box.visible = page == "make"
	var s := safe()
	if map.has_method("show_at"):
		var big := page in ["map", "warp"]
		map.visible = page == "" or big and area.size.y > 0.0
		map.big = big
		if big:
			map.position = area.position
			map.size = Vector2.ONE * area.size.y
		else:
			map.size = Vector2(150, 150)
			map.position = Vector2(s.end.x - 152, s.position.y + 2)
		map.show_at(main.me.position, main.me.yaw, main.eye.yaw)
	booth.tick(dt)
	queue_redraw()

## Nobody fights, nothing is being shown.
func _quiet() -> bool:
	var h = main.battle.me
	return h.alive() and h.calm > 1.5 and not main.lesson.on() and not main.me.riding and not main.battle.foes.any(func(f): return f.alive() and not f.still and not f.st in [main.Battle.IDLE, main.Battle.HOME] and f.pos.distance_to(main.me.position) < 16.0)

## The part of the screen without a notch or a rounded corner.
func safe() -> Rect2:
	var r := Rect2(Vector2.ZERO, size).grow(-22)
	if OS.has_feature("mobile"):
		var w := Vector2(DisplayServer.window_get_size())
		var s := Rect2(DisplayServer.get_display_safe_area())
		if w.x > 0 and s.size.x > 0:
			var k := size / w
			r = r.intersection(Rect2(s.position * k, s.size * k).grow(-10))
	return r

func stick_home() -> Vector2:
	var s := safe()
	return Vector2(s.position.x + 140 if not main.prof.set_.left else s.end.x - 140, s.end.y - 140)

func key_at(p: Vector2) -> String:
	var best := ""
	var top := "" # what is drawn last lies on top
	var bd := 1e9
	for k in keys:
		var q = keys[k]
		if q is Rect2:
			if q.grow(4).has_point(p):
				top = k
		else:
			var d := p.distance_to(Vector2(q.x, q.y))
			if d < q.z * 1.22 and d - q.z < bd:
				bd = d - q.z
				best = k
	return top if top != "" else best

func _draw() -> void:
	if main == null or main.place.world == null:
		return
	keys = {}
	if page != "":
		draw_page()
		return
	_play()
	if msg_t > 0.0:
		txt(Vector2(size.x * 0.5, size.y * 0.72), msg, 26, Color(PALE, minf(msg_t * 3.0, 1.0)), 1, fb, 8)

func _play() -> void:
	var s := safe()
	var h = main.battle.me
	var col: Color = h.k.col
	if main.battle.slow > 0.0: # time stands almost still
		var k := minf(main.battle.slow * 3.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.22, 0.60, 0.20 * k))
	if h.hp < h.hp_max * 0.3 and h.alive():
		var k := 0.20 + 0.10 * sin(last * 6.0)
		for q in [[Rect2(0, 0, 90, size.y), true], [Rect2(size.x - 90, 0, 90, size.y), false]]:
			var r: Rect2 = q[0]
			var a := Color(0.9, 0.05, 0.08, k)
			var b := Color(0.9, 0.05, 0.08, 0.0)
			draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, b, a] if q[1] else [b, a, a, b]))
	_me(s, h, col)
	_goal(s)
	_names()
	_foes()
	_boss(s)
	_numbers()
	_count(s)
	_got(s)
	_stick()
	_keys(h, col)
	_lesson(s)
	_words()
	if main.me.riding and not main.me.gallop:
		var w = main.place.world
		txt(Vector2(size.x * 0.5, s.end.y - 8), "%d ม." % roundi(main.me.position.y - w.floor_at(main.me.position.x, main.me.position.y, main.me.position.z)), 22, PALE, 1, ft)
	if not h.alive():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.0, 0.02, 0.55))
		txt(size * 0.5, "ล้มลง", 60, Color(1.0, 0.45, 0.45), 1, ft, 10)
		txt(size * 0.5 + Vector2(0, 44), "ลุกอีกครั้งใน %d" % ceili(h.down), 24, PALE, 1)

func _me(s: Rect2, h, col: Color) -> void:
	var pf = main.prof
	var w = main.place.world
	var at := s.position
	var g := Color(INK, 0.66)
	var g0 := Color(INK, 0.0)
	draw_polygon(PackedVector2Array([at + Vector2(-60, -30), at + Vector2(330, -30), at + Vector2(500, -30), at + Vector2(440, 100), at + Vector2(300, 100), at + Vector2(-60, 100)]), PackedColorArray([g, g, g0, g0, g, g]))
	var pc := at + Vector2(42, 44)
	keys.who = Vector3(pc.x, pc.y, 42)
	face_i(pf.cur, pc, 40, col if h.god_t <= 0.0 else Sk.GOD[h.god.of][1])
	if h.god_t > 0.0: hexl(pc, 48, Sk.GOD[h.god.of][1], 4.0)
	if pf.points() > 0:
		draw_circle(pc + Vector2(-30, -32), 11, Color(1.0, 0.30, 0.25), true, -1, true)
		txt(pc + Vector2(-30, -26), "+", 20, PALE, 1, fb, 0)
	hexa(pc + Vector2(28, 34), 18, Color(1.0, 0.8, 0.35), 1.4)
	hexl(pc + Vector2(28, 34), 18, Color(1.0, 0.8, 0.35), 1.5)
	txt(pc + Vector2(28, 41), str(pf.lv), 19, PALE, 1, ft, 3)
	txt(at + Vector2(98, 26), pf.crew[pf.cur].name, 24, PALE, 0, ft)
	txt(at + Vector2(400, 26), h.k.name, 17, Color(PALE, 0.75), 2)
	var pk: float = h.hp / h.hp_max
	lag = pk if lag < pk else move_toward(lag, pk, 0.008)
	bar(Rect2(at + Vector2(98, 38), Vector2(302, 16)), pk, lag, Color(0.30, 0.86, 0.62) if pk > 0.3 else Color(0.95, 0.25, 0.25))
	txt(at + Vector2(394, 53), "%d / %d" % [ceili(h.hp), ceili(h.hp_max)], 15, PALE, 2, ft, 4)
	draw_rect(Rect2(at + Vector2(100, 62), Vector2(296, 4)), Color(PALE, 0.15))
	draw_rect(Rect2(at + Vector2(100, 62), Vector2(296 * clampf(pf.exp / float(pf.need()), 0, 1), 4)), Color(1.0, 0.80, 0.35))
	txt(at + Vector2(100, 86), "%s   %s" % [main.place.name_of(w.map_name), w.time_text()], 17, LIGHT)
	txt(at + Vector2(394, 86), "ทอง " + money(pf.gold), 16, Color(1.0, 0.86, 0.5), 2)
	# a drink
	var d := Vector3(at.x + 452, at.y + 42, 30)
	keys.drink = d
	var left: float = h.cd.get("drink", 0.0)
	var c := Vector2(d.x, d.y)
	hexa(c, 32, GOOD, 1.0 if left <= 0.0 and pf.potions > 0 else 0.15)
	hexl(c, 32, GOOD.lerp(PALE, 0.4), 2.2, 1.0 if left <= 0.0 else 1.0 - left / 8.0)
	ic("p_hp", c, 17, Color(GOOD.lerp(PALE, 0.5), 1.0 if left <= 0.0 and pf.potions > 0 else 0.35))
	txt(c + Vector2(26, 30), str(pf.potions), 18, PALE, 1, ft, 5)
	# the bag
	var m := Vector3(s.end.x - 194, s.position.y + 36, 32)
	keys.menu = m
	c = Vector2(m.x, m.y)
	hexa(c, 34, LIGHT, 1.0)
	hexl(c, 34, LIGHT.lerp(PALE, 0.3), 2.2)
	for i in 3:
		draw_line(c + Vector2(-13, -10 + i * 10), c + Vector2(13, -10 + i * 10), PALE, 3.5, true)
	txt(c + Vector2(0, 54), "เมนู", 17, Color(PALE, 0.85), 1, fb, 4)
	keys.map = Vector3(s.end.x - 77, s.position.y + 77, 60)
	var i := 0
	for b in h.buff:
		if h.buff[b] > 0.0:
			var q := at + Vector2(24 + 46 * i, 158)
			var n: String = {"hide": "vanish", "stone": "rock", "might": "banner", "fury": "blood", "wings": "p_dash", "scarab": "heal"}.get(b, b)
			hexa(q, 20, SKILL_C.get(n, LIGHT), 1.2)
			ic(n, q, 14, PALE)
			txt(q + Vector2(0, 38), str(ceili(h.buff[b])), 15, PALE, 1, ft, 4)
			i += 1

## What to do next, and a mark that shows where.
func _goal(s: Rect2) -> void:
	var q: Array = main.story.aim()
	if q[0] == "":
		return
	var at := s.position + Vector2(8, 128)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -13), at + Vector2(7, -6), at + Vector2(0, 1), at + Vector2(-7, -6)]), Color(1.0, 0.82, 0.35))
	txt(at + Vector2(16, 0), q[0], 20, Color(1.0, 0.92, 0.70), 0, fb, 6)
	if q[1] == Vector3.INF:
		return
	var d: float = q[1].distance_to(main.me.position)
	if d < 4.0:
		return
	var p := _on_screen(q[1], 74.0)
	var k := 1.0 + 0.12 * sin(last * 4.0)
	var c := Color(1.0, 0.82, 0.35, 0.95)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11 * k), p + Vector2(9 * k, 0), p + Vector2(0, 11 * k), p + Vector2(-9 * k, 0)]), c)
	draw_polyline(PackedVector2Array([p + Vector2(0, -18), p + Vector2(15, 0), p + Vector2(0, 18), p + Vector2(-15, 0), p + Vector2(0, -18)]), Color(c, 0.6), 2.0, true)
	txt(p + Vector2(0, 38), "%d ม." % roundi(d), 17, c, 1, ft, 5)

## A place in the world on the screen, kept inside its edge.
func _on_screen(at: Vector3, rim: float) -> Vector2:
	var cam: Camera3D = main.eye
	var l := cam.global_transform.affine_inverse() * at
	var p := cam.unproject_position(at)
	var mid := size * 0.5
	var r := Rect2(Vector2.ZERO, size).grow(-rim)
	if l.z > -0.1 or not r.has_point(p):
		var v := Vector2(l.x, -l.y) if l.z > -0.1 else p - mid
		if l.z > -0.1:
			v = Vector2(l.x, absf(l.z) * 0.35)
		if v.length() < 0.001:
			v = Vector2(0, 1)
		v = v.normalized()
		var k := minf(absf((r.size.x * 0.5) / v.x) if absf(v.x) > 0.001 else 1e9, absf((r.size.y * 0.5) / v.y) if absf(v.y) > 0.001 else 1e9)
		p = mid + v * k
	return p

## A small bar over every foe that is awake, and arrows to those out of sight.
func _foes() -> void:
	var cam: Camera3D = main.eye
	for f in main.battle.foes:
		if not f.alive() or f.boss or (not f.still and (f.st == 0 or f.st == 7) and f.hp >= f.hp_max):
			continue
		var at: Vector3 = f.pos + Vector3(0, f.k.tall + 0.25 + f.air, 0)
		var far := cam.global_position.distance_to(at)
		if far > (32.0 if not f.still else 22.0):
			continue
		if cam.is_position_behind(at) or not Rect2(Vector2.ZERO, size).grow(-30).has_point(cam.unproject_position(at)):
			if far < 16.0 and f.st in [1, 2, 3]: # one of those who are after us
				var p := _on_screen(f.pos + Vector3(0, 1, 0), 46.0)
				var v := (p - size * 0.5).normalized()
				var c := Color(1.0, 0.25, 0.25) if f.st == 2 else Color(1.0, 0.55, 0.45, 0.7)
				draw_colored_polygon(PackedVector2Array([p + v * 17, p + v.orthogonal() * 11, p - v.orthogonal() * 11]), c)
			continue
		var p := cam.unproject_position(at)
		var k: float = f.hp / f.hp_max
		txt(p - Vector2(0, 6), "%s  Lv.%d" % [f.k.name, f.lv] if not f.still else f.k.name, 16, Color(PALE, 0.9), 1, fb, 4)
		bar(Rect2(p.x - 48, p.y, 96, 6), k, k, Color(0.95, 0.22, 0.34) if not f.still else f.k.col)

## Who the hunters of the city are, for those who come near.
func _names() -> void:
	var cam: Camera3D = main.eye
	for h in main.battle.folk:
		var at: Vector3 = h.body.position + Vector3(0, 2.15, 0)
		var far := cam.global_position.distance_to(at)
		if far > 24.0 or cam.is_position_behind(at): continue
		var p := cam.unproject_position(at)
		if not Rect2(Vector2.ZERO, size).grow(-20).has_point(p): continue
		var q: Array = Hunter.ALL[h.body.who]
		var fight: bool = h.body.post != Vector3.INF
		txt(p - Vector2(0, 6), "%s  Lv.%d" % [q[0], h.lv], 16, Color(0.66, 0.90, 1.0, 0.95), 1, fb, 4)
		if fight: bar(Rect2(p.x - 40, p.y, 80, 5), h.hp / h.hp_max, h.hp / h.hp_max, Color(0.35, 0.80, 1.0))
		elif far < 11.0: txt(p + Vector2(0, 11), q[12], 14, Color(PALE, 0.8), 1, ft, 4)

func _boss(s: Rect2) -> void:
	var near = main.story._near(func(q): return q.boss and not q.st in [0, 6])
	for f in ([near] if near and near.pos.distance_to(main.me.position) < 45.0 else []):
		var w := minf(size.x - 1000.0, 520.0)
		var x := size.x * 0.5 - w * 0.5 + 40.0
		var y := s.position.y + 30.0
		txt(Vector2(x, y), f.k.name, 24, PALE, 0, ft)
		txt(Vector2(x + w, y), "Lv.%d" % f.lv, 20, Color(1.0, 0.82, 0.4), 2, ft)
		var k: float = f.hp / f.hp_max
		boss_lag = k if boss_lag < k else move_toward(boss_lag, k, 0.0025)
		bar(Rect2(x, y + 12, w, 16), k, boss_lag, f.k.col.lerp(Color(0.95, 0.12, 0.20), 0.55))
		draw_line(Vector2(x + w * 0.5 + 5, y + 11), Vector2(x + w * 0.5 + 5, y + 29), Color(PALE, 0.7), 2.0)
		var b: float = f.poise / f.poise_max if f.st != 10 else 1.0 - f.t / 4.0
		bar(Rect2(x, y + 35, w, 5), b, b, Color(1.0, 0.85, 0.35) if f.st != 10 else Color(1.0, 1.0, 0.85, 0.6 + 0.4 * sin(last * 20.0)))
		if f.st == 10:
			txt(Vector2(x + w * 0.5, y + 66), "เสียหลัก รุมเลย", 22, Color(1.0, 0.88, 0.45), 1, ft)
		return

func _numbers() -> void:
	var cam: Camera3D = main.eye
	for q in nums:
		if cam.is_position_behind(q.at):
			continue
		var u: float = q.t / 0.85
		var up := 1.0 - pow(1.0 - minf(u * 1.6, 1.0), 3.0)
		var p := cam.unproject_position(q.at) + Vector2(q.dx * (0.4 + up), q.dy - 58.0 * up)
		var pop_ := 1.0 + 0.9 * maxf(0.0, 1.0 - q.t * 9.0)
		var a := clampf((1.0 - u) * 3.0, 0.0, 1.0)
		var z := int((40 if q.crit else (27 if not q.small else 18)) * pop_)
		if q.small: a *= 0.7
		var c: Color = Color(1.0, 0.80, 0.25) if q.crit else PALE
		if q.crit:
			txt(p + Vector2(2, -z * 0.9), "คริ", int(z * 0.42), Color(1.0, 0.45, 0.30, a), 1, ft, 6)
		txt(p, q.s, z, Color(c, a), 1, ft, 8)

## The count of blows.
func _count(s: Rect2) -> void:
	var b = main.battle
	if b.combo < 2:
		return
	var rk: Array = RANK[-1]
	for q in RANK:
		if b.combo >= q[0]:
			rk = q
			break
	var c: Color = rk[2]
	var o := Vector2(s.end.x - 336 if not main.prof.set_.left else s.end.x - 250, s.position.y + 196)
	var a := clampf(b.combo_t * 2.0, 0.0, 1.0)
	var z := int(64 * (1.0 + 0.35 * beat))
	txt(o, str(b.combo), z, Color(c.lerp(PALE, 0.35 + 0.5 * beat), a), 2, ft, 12)
	txt(o + Vector2(10, -4), "HIT", 26, Color(c, a), 0, ft, 8)
	if rk[1] != "":
		txt(o + Vector2(10, -34), rk[1], 34, Color(c.lerp(PALE, 0.3), a), 0, ft, 8)
	draw_rect(Rect2(o + Vector2(-130, 12), Vector2(200, 5)), Color(INK, 0.6 * a))
	draw_rect(Rect2(o + Vector2(-130, 12), Vector2(200 * clampf(b.combo_t / b.COMBO, 0, 1), 5)), Color(c, a))
	txt(o + Vector2(70, 40), "รวม %s" % money(roundi(b.combo_dmg)), 19, Color(PALE, 0.8 * a), 2, fb, 6)

func _got(s: Rect2) -> void:
	var y := s.position.y + 214.0
	if main.prof.set_.left: s.position.x += 330
	for q in feed_:
		var a := clampf(minf(q.t * 6.0, (3.6 - q.t) * 2.0), 0.0, 1.0)
		txt(Vector2(s.position.x + 8 - 30 * (1.0 - minf(q.t * 6.0, 1.0)), y), q.s, 19, Color(q.c, a), 0, fb, 6)
		y += 28
	y += 6
	for q in cards:
		var a := clampf(minf(q.t * 6.0, (4.5 - q.t) * 2.0), 0.0, 1.0)
		if a < 0.4:
			continue
		var t: Dictionary = q.it
		tile(t, Rect2(s.position.x + 8, y - 6, 54, 54))
		txt(Vector2(s.position.x + 72, y + 18), Pf.title(t), 20, Color(Pf.GCOL[t.g].lerp(PALE, 0.35), a), 0, fb, 6)
		txt(Vector2(s.position.x + 72, y + 42), "ได้ของใหม่ " + Pf.GNAME[t.g], 16, Color(PALE, 0.75 * a), 0, fb, 5)
		y += 62

func _lesson(s: Rect2) -> void:
	if not main.lesson.on(): return
	var q: Array = main.lesson.text()
	var m := Vector2(size.x * 0.5, s.position.y + 150)
	var w := 300.0
	draw_rect(Rect2(m - Vector2(w, 44), Vector2(w * 2, 100)), Color(INK, 0.86))
	draw_rect(Rect2(m - Vector2(w, 44), Vector2(w * 2, 100)), Color(1.0, 0.82, 0.40, 0.8), false, 2.0)
	txt(m + Vector2(0, 0 if q[1] != "" else 14), q[0], 30, Color(1.0, 0.90, 0.62), 1, ft)
	txt(m + Vector2(0, 36), q[1], 19, Color(PALE, 0.85), 1)
	box("skip", Rect2(m + Vector2(w - 92, 62), Vector2(92, 38)), "ข้าม", false, 18)
	var z := 1.0 + 0.12 * sin(last * 6.0)
	if q[2] == "stick": draw_arc(stick_home(), 112 * z, 0, TAU, 48, Color(1.0, 0.82, 0.40), 4.0, true)
	elif q[2] == "look":
		var x := size.x * 0.5 + 160.0 * sin(last * 1.6)
		draw_circle(Vector2(x, size.y * 0.55), 22, Color(1.0, 0.82, 0.40, 0.8), true, -1, true)
		draw_line(Vector2(size.x * 0.5 - 170, size.y * 0.55), Vector2(size.x * 0.5 + 170, size.y * 0.55), Color(1.0, 0.82, 0.40, 0.4), 4.0, true)
	elif keys.has(q[2]):
		var k: Vector3 = keys[q[2]]
		draw_arc(Vector2(k.x, k.y), k.z * 1.45 * z, 0, TAU, 48, Color(1.0, 0.82, 0.40), 5.0, true)

func _words() -> void:
	var y := size.y * 0.30
	for q in pops:
		var a := clampf(minf(q.t * 8.0, (1.5 - q.t) * 2.5), 0.0, 1.0)
		var z := int(38 * (1.0 + 0.5 * maxf(0.0, 1.0 - q.t * 6.0)))
		txt(Vector2(size.x * 0.5, y), q.s, z, Color(q.c.lerp(PALE, 0.25), a), 1, ft, 10)
		y += 46
	if ban.is_empty() or main.lesson.on():
		return
	var a := clampf(minf(ban.t * 3.0, (3.4 - ban.t) * 2.0), 0.0, 1.0)
	var m := Vector2(size.x * 0.5 + 40.0, size.y * 0.235)
	var w := 420.0 * (0.6 + 0.4 * a)
	var c0 := Color(INK, 0.0)
	var c1 := Color(INK, 0.80 * a)
	draw_polygon(PackedVector2Array([m + Vector2(-w, -52), m + Vector2(0, -52), m + Vector2(w, -52), m + Vector2(w, 50), m + Vector2(0, 50), m + Vector2(-w, 50)]), PackedColorArray([c0, c1, c0, c0, c1, c0]))
	for k in [-52, 50]:
		draw_polyline_colors(PackedVector2Array([m + Vector2(-w, k), m + Vector2(0, k), m + Vector2(w, k)]), PackedColorArray([Color(ban.c, 0), Color(ban.c, a), Color(ban.c, 0)]), 2.0, true)
	txt(m + Vector2(0, 6 if ban.b != "" else 16), ban.a, 42, Color(ban.c.lerp(PALE, 0.55), a), 1, ft, 10)
	if ban.b != "":
		txt(m + Vector2(0, 38), ban.b, 21, Color(PALE, 0.85 * a), 1, fb, 6)

func _stick() -> void:
	var t = main.touch
	var j: Vector2 = t.stick_at if t.stick_on else stick_home()
	var a := 1.0 if t.stick_on else 0.6
	draw_circle(j, 96, Color(INK, 0.34 * a), true, -1, true)
	draw_arc(j, 96, 0, TAU, 64, Color(PALE, 0.30 * a), 1.5, true)
	for i in 4:
		draw_arc(j, 96, i * PI / 2 - 0.16, i * PI / 2 + 0.16, 10, Color(PALE, 0.9 * a), 4.0, true)
	var k: Vector2 = j + t.stick * 60.0
	hexa(k, 44, Color(0.70, 0.72, 1.0), 1.0)
	hexl(k, 44, Color(PALE, a), 2.5)
	draw_circle(k, 5, Color(PALE, a), true, -1, true)

static func god_col(id: String) -> Color:
	for n in Sk.RELIC:
		if id in Sk.RELIC[n][2]: return Sk.GOD[Sk.RELIC[n][0]][1]
	return LIGHT

## Calls the servant or puts it away.
func _pet_key() -> void:
	var pf = main.prof
	var P: Dictionary = Pets.PET[pf.pet]
	var kc: Color = P.col[1].lerp(P.col[0], 0.45)
	var p := _round("pet")
	var c := Vector2(p.x, p.y)
	if pf.pet_out: hexa(c, p.z * (1.22 + 0.04 * sin(last * 3.0)), kc, 1.4)
	face("", c, p.z, kc if pf.pet_out else Color(0.5, 0.5, 0.6), pic("pet_" + pf.pet))
	if not pf.pet_out: draw_colored_polygon(hx(c, p.z), Color(INK, 0.45))
	txt(c + Vector2(0, p.z * 1.08 + 15), "เก็บ" if pf.pet_out else "เรียก" + P.short, 16, Color(PALE, 0.85), 1, fb, 4)

## The nano machine: calls its arms, then puts it on, then takes it off.
func _nano_key(h) -> void:
	var pf = main.prof
	var N: Dictionary = Pf.Nano.NANO[pf.nano]
	var kc: Color = N.col[1].lerp(N.col[0], 0.45)
	var p := _round("nano")
	var c := Vector2(p.x, p.y)
	if pf.nano_out: hexa(c, p.z * (1.20 + (0.06 * sin(last * 5.0) if h.suit else 0.0)), kc, 1.8 if h.suit else 1.0)
	face("", c, p.z, kc if pf.nano_out else Color(0.5, 0.5, 0.6), pic("nano_" + pf.nano))
	if not pf.nano_out: draw_colored_polygon(hx(c, p.z), Color(INK, 0.45))
	else:
		var full: float = N.ward * (0.75 if h.suit else 1.0) # the shield gathers itself
		hexl(c, p.z * 1.14, kc.lerp(PALE, 0.5), 3.5, 1.0 - clampf(h.wait.get("wall", 0.0) / full, 0.0, 1.0))
	txt(c + Vector2(0, p.z * 1.08 + 15), "ถอดหุ่น" if h.suit else ("สวมหุ่น" if pf.nano_out else "นาโน"), 16, Color(kc.lerp(PALE, 0.5), 0.95) if pf.nano_out else Color(PALE, 0.85), 1, fb, 4)

## The other weapon: one touch and it is in the hand.
func _arm_key(h) -> void:
	var pf = main.prof
	var c: String = pf.other()
	if c == pf.cls: return # bare hands in both places
	var t: Dictionary = pf.worn_in("weapon", c)
	var col: Color = Sk.CLASS[c].col
	var p := _round("arm")
	var at := Vector2(p.x, p.y)
	var ok: bool = main.battle.can_turn()
	var strike: bool = ok and h.entry_cd <= 0.0 and main.battle.combo_t > 0.0 # it would come in with a blow
	if strike: hexa(at, p.z * (1.22 + 0.05 * sin(last * 9.0)), col, 1.8)
	hexa(at, p.z * 1.08, col, 1.0 if ok else 0.3)
	hexl(at, p.z * 1.08, Color(PALE, 0.25), 2.0)
	hexl(at, p.z * 1.08, col.lerp(PALE, 0.45), 3.5, 1.0 - h.entry_cd / main.Battle.ENTRY)
	var x := pic(t.get("pic", ""))
	if x: draw_texture_rect(x, Rect2(at - Vector2.ONE * p.z * 0.74, Vector2.ONE * p.z * 1.48), false, Color(1, 1, 1, 1.0 if ok else 0.5))
	elif c == "fist": ic("fist", at, p.z * 0.66, Color(PALE, 1.0 if ok else 0.5))
	txt(at + Vector2(0, p.z * 1.08 + 14), "สลับ" + Sk.CLASS[c].name, 15, Color(PALE, 0.9), 1, fb, 4)

func _round(k: String) -> Vector3:
	var s := safe()
	var q: Array = LAY[k]
	keys[k] = Vector3(s.end.x - 96 + q[0] if not main.prof.set_.left else s.position.x + 96 - q[0], s.end.y - 96 + q[1], q[2])
	return keys[k]

func _keys(h, col: Color) -> void:
	var t = main.touch
	var ride: bool = main.me.riding
	var p := _round("attack")
	var c := Vector2(p.x, p.y)
	hexa(c, p.z * 1.12, col, 2.0 if t.holds("attack") else 1.35)
	hexl(c, p.z * 1.12, PALE, 3.5)
	hexl(c, p.z * 0.96, Color(col.lerp(PALE, 0.3), 0.55), 1.5)
	hexl(c, p.z * 1.26, Color(col, 0.40), 1.5)
	ic({"mage": "orb", "fist": "fist"}.get(h.cls, "sword"), c, p.z * 0.66, PALE)
	if not main.near.is_empty() and (h.calm > 2.0 or main.near.kind != "spot"): # what can be done here
		var q := Rect2(size.x * 0.5 - 130, size.y * 0.60, 260, 58)
		box("use", q, main.near.word, true, 25) # the place in the guild has kept its old name
	p = _round("dodge")
	c = Vector2(p.x, p.y)
	var can: bool = h.dash_n > 0
	hexa(c, p.z * 1.08, Color(0.75, 0.80, 1.0), 0.6 if can else 0.1)
	hexl(c, p.z * 1.08, Color(PALE, 0.35), 2.0)
	hexl(c, p.z * 1.08, PALE, 3.0, 1.0 if h.dash_n >= h.dashes else 1.0 - h.dash_cd / h.k.dash_cd)
	ic("dodge", c, p.z * 0.62, Color(PALE, 1.0 if can else 0.45))
	var most: int = maxi(h.dashes, h.dash_n)
	if most > 1:
		for d in most:
			draw_colored_polygon(hx(c + Vector2((d - (most - 1) * 0.5) * 18, p.z * 1.08 + 12), 6), Color(PALE, 1.0 if d < h.dash_n else 0.25))
	var sky := Color(0.45, 0.80, 1.0)
	var fl: Dictionary = main.flyer()
	var bt = main.battle.pet
	if bt: fl = {"beast": bt.beast}
	if ride or not fl.is_empty(): _fly_key(ride, sky, fl)
	if main.lesson.met("pet"):
		_pet_key()
		_nano_key(h)
	if not ride and main.lesson.met("arms"): _arm_key(h)
	if not ride and h.big: _hold_key(h, col)
	if not ride and h.last: _super_key(h)
	if not h.god.is_empty(): # there at any time, in the air too
		p = _round("god")
		c = Vector2(p.x, p.y)
		var dc: Color = Sk.GOD[h.god.of][1]
		var on: bool = h.god_t > 0.0
		if on: hexa(c, p.z * (1.26 + 0.05 * sin(last * 4.0)), dc, 1.6)
		hexa(c, p.z * 1.08, dc, 1.9 if on else 0.9)
		hexl(c, p.z * 1.08, dc.lerp(PALE, 0.4), 4.0)
		ic("god", c, p.z * 0.68, PALE)
		txt(c + Vector2(0, p.z * 1.08 + 15), "คืนร่าง" if on else "กลายร่าง", 16, Color(dc.lerp(PALE, 0.4), 0.95), 1, fb, 4)
	if ride: # skills need the ground; up and down take their place
		var low: bool = main.me.gallop
		for q in [["s1", "up", ("บินขึ้น" if main.place.world.ceiling() - main.me.position.y >= 7.0 else "กระโดด") if low else "ขึ้น"], ["s0", "down", "ลง"]]:
			if low and q[1] == "down": continue
			p = _round(q[0])
			keys.erase(q[0])
			keys[q[1]] = p
			c = Vector2(p.x, p.y)
			hexa(c, p.z * 1.10, sky, 1.8 if t.holds(q[1]) else 0.8)
			hexl(c, p.z * 1.10, sky.lerp(PALE, 0.35), 2.5)
			ic(q[1], c, p.z * 0.72, PALE)
			txt(c + Vector2(0, p.z * 1.10 + 15), q[2], 17, Color(PALE, 0.85), 1, fb, 4)
		if bt: # what it sits on has skills of its own
			for i in 2: _art("s%d" % (2 + i), "pet%d" % i, bt.kit[i], bt, bt.k.col)
		return
	var hand: Array = h.hand()
	for i in hand.size():
		_art("s%d" % i, "s%d" % i, hand[i], h, col)

func _fly_key(ride: bool, sky: Color, fl: Dictionary) -> void:
	var p := _round("fly")
	var c := Vector2(p.x, p.y)
	hexa(c, p.z * 1.08, sky, 1.8 if ride else 0.8)
	hexl(c, p.z * 1.08, sky.lerp(PALE, 0.5), 3.0)
	if ride or fl.is_empty(): ic("land" if ride else "fly", c, p.z * 0.68, PALE)
	elif fl.has("beast"): ic("saddle", c, p.z * 0.80, PALE)
	else: draw_texture_rect(pic(fl.item.pic), Rect2(c - Vector2.ONE * p.z * 0.72, Vector2.ONE * p.z * 1.44), false)
	txt(c + Vector2(0, p.z * 1.08 + 15), ("ลงจากหลัง" if main.me.gallop else ("กำลังลง" if main.me.landing else "ลงพื้น")) if ride else ("ขี่" if fl.has("beast") else "บิน" if fl.has("nano") else Flyer.KIND[fl.kind].name), 17, Color(PALE, 0.85), 1, fb, 4)
## The big key of the weapon.
func _hold_key(h, col: Color) -> void:
	var p := _round("hold")
	var c := Vector2(p.x, p.y)
	var meter: bool = h.cls in ["tank", "swift", "fist"]
	var fit: bool = h.hold_cd <= 0.0 and (not meter or h.guard >= 15.0)
	hexa(c, p.z * 1.08, col, (2.0 if h.hold else 1.0) if fit else 0.15)
	hexl(c, p.z * 1.08, Color(PALE, 0.3), 2.0)
	hexl(c, p.z * 1.08, (col.lerp(PALE, 0.5) if h.guard > 30.0 or not meter else Color(1.0, 0.45, 0.35)), 4.0, h.guard / 100.0 if meter else (main.battle.charge_of(h) if h.hold else 1.0))
	ic({"tank": "aegis" if h.shield else "riposte", "swift": "riposte", "mage": "nova", "great": "cleave", "fist": "f_guard"}[h.cls], c, p.z * 0.66, Color(PALE, 1.0 if fit else 0.4))
	txt(c + Vector2(0, p.z * 1.08 + 15), Sk.hold_of(h.cls, h.shield)[0], 17, Color(PALE, 0.85), 1, fb, 4)
## The finishing move.
func _super_key(h) -> void:
	var p := _round("super")
	var c := Vector2(p.x, p.y)
	var full: bool = h.super_m >= 100.0
	var gc := Color(1.0, 0.76, 0.28)
	if full: hexa(c, p.z * (1.24 + 0.06 * sin(last * 7.0)), gc, 1.6)
	hexa(c, p.z * 1.08, gc, 1.6 if full else 0.3)
	hexl(c, p.z * 1.08, Color(gc, 0.25), 2.0)
	hexl(c, p.z * 1.08, gc.lerp(PALE, 0.4 if full else 0.0), 4.0, h.super_m / 100.0)
	ic({"tank": "judge", "swift": "step", "mage": "meteor", "great": "split"}[h.cls], c, p.z * 0.66, Color(PALE, 1.0 if full else 0.45))
	txt(c + Vector2(0, p.z * 1.08 + 15), "ไม้ตาย" if full else "%d%%" % int(h.super_m), 16, Color(gc.lerp(PALE, 0.4), 0.95), 1, fb, 4)

## The key of a skill: where it lies, what it is called, whose it is.
func _art(where: String, name_: String, id: String, h, col: Color) -> void:
	var p := _round(where)
	if name_ != where:
		keys.erase(where)
		keys[name_] = p
	var c := Vector2(p.x, p.y)
	if id == "": # waits for a book or a better weapon
		draw_colored_polygon(hx(c, p.z * 0.98), Color(INK, 0.26))
		hexl(c, p.z * 0.98, Color(PALE, 0.42), 2.0)
		book_sign(c, p.z * 0.42, Color(PALE, 0.55), 2.2)
		return
	var left: float = h.cd.get(id, 0.0)
	var ok := left <= 0.0
	var sc: Color = SKILL_C.get(id, _glow(id) if id.begins_with("w_") else Pf.Nano.NANO[Pf.Nano.kind_of(id)].col[1].lerp(Pf.Nano.NANO[Pf.Nano.kind_of(id)].col[0], 0.4) if id.begins_with("n_") else (col if not id.begins_with("g_") else god_col(id)))
	hexa(c, p.z * 1.10, sc, 1.0 if ok else 0.15)
	ic(id, c, p.z * 0.78, Color(sc.lerp(PALE, 0.72), 1.0 if ok else 0.22))
	hexl(c, p.z * 1.10, Color(sc.lerp(PALE, 0.35), 0.95 if ok else 0.25), 2.5)
	if ok:
		hexl(c, p.z * 1.26, Color(sc, 0.35), 1.5)
	else:
		hexl(c, p.z * 1.10, sc.lerp(PALE, 0.4), 4.0, 1.0 - left / (Sk.SKILL[id].cd * (1.0 - h.swift)))
		txt(c + Vector2(0, p.z * 0.28), str(ceili(left)), int(p.z * 0.80), PALE, 1, ft, 6)
	var nz := 17
	while nz > 11 and fb.get_string_size(Sk.SKILL[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, nz).x > (112 if name_ == where else 92): nz -= 1
	txt(c + Vector2(0, p.z * 1.10 + 15), Sk.SKILL[id].name, nz, Color(PALE, 0.85 if ok else 0.45), 1, fb, 4)

static func _glow(id: String) -> Color:
	var c: Array = Lit.OF.get(id, Swarm.OF.get(id, [Color.WHITE, Color.WHITE]))
	return c[1].lerp(c[0], 0.5) if not id.begins_with("w_brush") else Color(0.86, 0.80, 0.68)
