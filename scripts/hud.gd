extends Control
## Everything drawn over the 3D view: bars, buttons, hints, menus.
const Fight = preload("res://scripts/fight.gd")
const GOLD := Color(0.93, 0.76, 0.46)
const INK := Color(0.055, 0.04, 0.055)
const PALE := Color(0.96, 0.92, 0.85)
var main: Node
var page := ""
var ft: Font = load("res://assets/fonts/chonburi_Chonburi-Regular.ttf")
var fb: Font = load("res://assets/fonts/trirong_Trirong-SemiBold.ttf")
var btn := {}
var pops := []
var streaks := {}
var msg := ""
var msg_t := 0.0
var big := ""
var big_t := 0.0
var big_c := GOLD
var p_lag := 1.0
var e_lag := 1.0
var red := 0.0
var atk := {}
var last := 0
var S := Rect2()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func hit(p: Vector2) -> String:
	for id in btn:
		var b = btn[id]
		if b is Rect2 and b.grow(6).has_point(p):
			return id
		if b is Vector3 and Vector2(b.x, b.y).distance_to(p) < b.z * 1.15:
			return id
	return ""

func toast(s: String) -> void:
	msg = s
	msg_t = 1.6

func shout(s: String, c := GOLD) -> void:
	big = s
	big_t = 0.9
	big_c = c

func swipe(i: int, p: Vector2) -> void:
	if not streaks.has(i):
		streaks[i] = []
	streaks[i].append([p, Time.get_ticks_msec()])

func swipe_end(i: int) -> void:
	if streaks.has(i):
		streaks["e%d_%d" % [i, Time.get_ticks_msec()]] = streaks[i]
		streaks.erase(i)

func on_ev(n: String, d: Dictionary) -> void:
	match n:
		"wind":
			atk = d
		"idle", "broken", "open", "win", "lose":
			atk = {}
			if n == "broken":
				shout("เสียหลัก!", Color(1.0, 0.62, 0.3))
		"parry":
			atk = {}
			shout("ปัดป้องสมบูรณ์แบบ" if d.perfect else "ปัดป้อง", GOLD if d.perfect else PALE)
		"dodged":
			atk = {}
			shout("หลบพ้น", PALE)
		"blocked":
			atk = {}
			if d.broke:
				shout("โล่หมดแรง", Color(1, 0.4, 0.3))
		"hurt":
			red = 1.0
			atk = {}
		"roar":
			shout("ผู้เฝ้าประตูคลั่งแล้ว", Color(1, 0.35, 0.2))
		"cast":
			shout({"heal": "แสงเยียวยา", "bolt": "สายฟ้าฟาด", "fire": "เพลิงผลาญ"}[d.kind], {"heal": Color(0.6, 1, 0.65), "bolt": Color(0.65, 0.82, 1), "fire": Color(1, 0.6, 0.3)}[d.kind])
		"ehit":
			var p: Vector2 = main.cam.unproject_position(main.foe.global_position + Vector3(0, 2.1, 0.2))
			pops.append({"p": p + Vector2(randf_range(-70, 70), randf_range(-30, 40)), "s": str(int(round(d.dmg))), "t": 0.0, "c": GOLD if d.kind != "slash" else PALE, "z": 44 if d.kind != "slash" else 30})

# ---------------------------------------------------------------- helpers
func txt(p: Vector2, s: String, z: int, c := PALE, al := 0, f: Font = null, ol := 6) -> void:
	if f == null:
		f = fb
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	if al == 1:
		p.x -= w * 0.5
	elif al == 2:
		p.x -= w
	if ol > 0:
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, ol, Color(INK, 0.75 * c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)

func bar(r: Rect2, k: float, lag: float, c: Color, flip := false) -> void:
	var sk := 10.0
	var poly := func(a: float, b: float, g: float) -> PackedVector2Array:
		var x0 := r.position.x + r.size.x * a
		var x1 := r.position.x + r.size.x * b
		var q := sk * (-1.0 if flip else 1.0)
		return PackedVector2Array([Vector2(x0 - g + maxf(q, 0), r.position.y - g), Vector2(x1 + g + maxf(q, 0), r.position.y - g), Vector2(x1 + g + maxf(-q, 0), r.end.y + g), Vector2(x0 - g + maxf(-q, 0), r.end.y + g)])
	draw_colored_polygon(poly.call(0.0, 1.0, 3.0), Color(GOLD, 0.65))
	draw_colored_polygon(poly.call(0.0, 1.0, 1.0), Color(INK, 0.95))
	var a := 1.0 - k if flip else 0.0
	var b := 1.0 if flip else k
	if lag > k + 0.004:
		draw_colored_polygon(poly.call(1.0 - lag if flip else 0.0, 1.0 if flip else lag, -1.0), Color(1, 0.9, 0.75, 0.7))
	if k > 0.008:
		var pl: PackedVector2Array = poly.call(a, b, -1.0)
		draw_polygon(pl, PackedColorArray([c.lightened(0.28), c.lightened(0.28), c.darkened(0.25), c.darkened(0.25)]))

func disc(id: String, c: Vector2, r: float, k: float, col: Color, ready: bool) -> void:
	btn[id] = Vector3(c.x, c.y, r)
	draw_circle(c, r, Color(INK, 0.62), true, -1, true)
	draw_arc(c, r, 0, TAU, 48, Color(GOLD, 0.5), 2.0, true)
	if k > 0.0:
		draw_arc(c, r - 6, -PI / 2, -PI / 2 + TAU * k, 48, col if ready else Color(col, 0.7), 6.0, true)
	if ready:
		var g := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
		draw_circle(c, r - 10, Color(col, 0.22 + 0.2 * g), true, -1, true)
		draw_arc(c, r + 5 + 3 * g, 0, TAU, 48, Color(col, 0.8), 2.5, true)

func arrow(c: Vector2, v: Vector2, L: float, w: float, col: Color) -> void:
	var n := Vector2(-v.y, v.x)
	var tip := c + v * L * 0.5
	var nk := tip - v * w * 1.5
	var tl := c - v * L * 0.5
	for q in [[Color(INK, col.a * 0.8), 5.0], [col, 0.0]]:
		var g: float = q[1]
		draw_colored_polygon(PackedVector2Array([tip + v * g * 1.6, nk + n * (w + g * 1.6) - v * g, nk + n * (w * 0.34 + g) - v * g, tl + n * (0.5 + g), tl - n * (0.5 + g), nk - n * (w * 0.34 + g) - v * g, nk - n * (w + g * 1.6) - v * g]), q[0])

func button(id: String, r: Rect2, s: String, hot := false, z := 28) -> void:
	btn[id] = r
	var cut := 14.0
	var pl := func(g: float) -> PackedVector2Array:
		var q := r.grow(g)
		return PackedVector2Array([q.position + Vector2(cut, 0), Vector2(q.end.x - cut, q.position.y), Vector2(q.end.x, q.position.y + cut), Vector2(q.end.x, q.end.y - cut), q.end - Vector2(cut, 0), Vector2(q.position.x + cut, q.end.y), Vector2(q.position.x, q.end.y - cut), Vector2(q.position.x, q.position.y + cut)])
	draw_colored_polygon(pl.call(0.0), Color(0.44, 0.09, 0.08, 0.94) if hot else Color(INK, 0.80))
	var o: PackedVector2Array = pl.call(-4.0)
	o.append(o[0])
	draw_polyline(o, Color(GOLD, 0.95 if hot else 0.55), 2.0, true)
	txt(Vector2(r.get_center().x, r.get_center().y + z * 0.36), s, z, PALE if hot else GOLD, 1, fb, 0)

func veil(a: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, a))

func safe() -> Rect2:
	var full := Rect2(Vector2.ZERO, size).grow(-22)
	if OS.has_feature("mobile"):
		var w := Vector2(DisplayServer.window_get_size())
		var s := Rect2(DisplayServer.get_display_safe_area())
		if w.x > 0 and s.size.x > 0:
			var k := size / w
			full = full.intersection(Rect2(s.position * k, s.size * k).grow(-10))
	return full

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var now := Time.get_ticks_msec()
	var dt := clampf((now - last) * 0.001, 0.0, 0.1)
	last = now
	btn.clear()
	S = safe()
	msg_t -= dt
	big_t -= dt
	red = maxf(0.0, red - dt * 1.7)
	var m: int = main.mode
	if m == main.M.MENU:
		_menu()
	elif m == main.M.INTRO:
		_bars_letter()
		var a := smoothstep(0.4, 1.0, main.mt) * (1.0 - smoothstep(2.6, 3.2, main.mt))
		txt(Vector2(size.x * 0.5, size.y * 0.77), "ผู้เฝ้าประตูเมฆา", 54, Color(GOLD, a), 1, ft, 8)
		txt(Vector2(size.x * 0.5, size.y * 0.77 + 42), "เลเวล %d" % main.fight.elvl, 26, Color(PALE, a), 1)
	elif m == main.M.WIN or m == main.M.LOSE:
		if main.mt < 1.6:
			_bars_letter()
		else:
			_result(clampf((main.mt - 1.6) * 1.6, 0, 1))
	elif main.fight:
		_fight(dt)
		if m == main.M.PAUSE:
			btn.clear()
			veil(0.72)
			txt(Vector2(size.x * 0.5, size.y * 0.30), "พักการต่อสู้", 52, GOLD, 1, ft)
			var c := size.x * 0.5 - 170
			button("resume", Rect2(c, size.y * 0.40, 340, 68), "สู้ต่อ", true)
			button("again", Rect2(c, size.y * 0.40 + 84, 340, 68), "เริ่มดวลใหม่")
			button("menu", Rect2(c, size.y * 0.40 + 168, 340, 68), "กลับหน้าแรก")
	if msg_t > 0.0:
		txt(Vector2(size.x * 0.5, size.y * 0.80 if m != main.M.MENU else S.end.y - 6), msg, 26, Color(PALE, minf(1.0, msg_t * 2.5)), 1)

func _bars_letter() -> void:
	var h := size.y * 0.09
	draw_rect(Rect2(0, 0, size.x, h), INK)
	draw_rect(Rect2(0, size.y - h, size.x, h), INK)

func _fight(dt: float) -> void:
	var f: Fight = main.fight
	if red > 0.0 or f.p_hp < f.p_max * 0.28:
		var k := maxf(red, 0.35 + 0.2 * sin(last * 0.006) if f.p_hp < f.p_max * 0.28 else 0.0)
		for q in [[Vector2(0, 0), Vector2(size.x * 0.2, 0), Vector2(size.x * 0.2, size.y), Vector2(0, size.y)], [Vector2(size.x, 0), Vector2(size.x * 0.8, 0), Vector2(size.x * 0.8, size.y), Vector2(size.x, size.y)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([Color(0.65, 0.02, 0.02, 0.62 * k), Color(0.6, 0, 0, 0), Color(0.6, 0, 0, 0), Color(0.65, 0.02, 0.02, 0.62 * k)]))
	var pk := f.p_hp / f.p_max
	var ek := f.e_hp / f.e_max
	p_lag = pk if p_lag < pk else move_toward(p_lag, pk, dt * 0.45)
	e_lag = ek if e_lag < ek else move_toward(e_lag, ek, dt * 0.45)
	var w := minf(S.size.x * 0.36, 460.0)
	txt(S.position + Vector2(4, 24), "ทายาทรุ่นที่ %d" % main.sv.gen, 24)
	txt(S.position + Vector2(w, 24), "เลเวล %d" % f.plvl, 20, GOLD, 2)
	bar(Rect2(S.position + Vector2(0, 38), Vector2(w, 20)), pk, p_lag, Color(0.74, 0.12, 0.10))
	var ex := S.end.x - w - 72
	txt(Vector2(ex + w + 6, S.position.y + 24), "ผู้เฝ้าประตูเมฆา", 24, PALE, 2)
	txt(Vector2(ex + 6, S.position.y + 24), "เลเวล %d" % f.elvl, 20, GOLD)
	bar(Rect2(ex, S.position.y + 38, w, 20), ek, e_lag, Color(0.86, 0.42, 0.10), true)
	var ps := 0.0 if f.st == Fight.S.BROKEN else f.poise / 100.0
	bar(Rect2(ex + w * 0.35, S.position.y + 68, w * 0.65, 7), ps, ps, Color(0.85, 0.82, 0.72), true)
	btn["pause"] = Rect2(S.end.x - 54, S.position.y, 54, 54)
	for i in 2:
		draw_rect(Rect2(S.end.x - 38 + i * 15, S.position.y + 14, 7, 28), Color(PALE, 0.9))
	if main.mode == main.M.MAGIC:
		_magic()
		return
	# controls
	var y := S.end.y - 74
	var L := Vector2(S.position.x + 80, y)
	var R := Vector2(S.end.x - 80, y)
	disc("left", L, 66, 0, PALE, false)
	disc("right", R, 66, 0, PALE, false)
	for q in [[L, -1.0], [R, 1.0]]:
		for i in 2:
			var c: Vector2 = q[0] + Vector2(q[1] * (i * 20 - 14), 0)
			draw_polyline(PackedVector2Array([c + Vector2(-9 * q[1], -20), c + Vector2(9 * q[1], 0), c + Vector2(-9 * q[1], 20)]), PALE, 5.0, true)
	var B := Vector2(size.x * 0.5, S.end.y - 62)
	disc("block", B, 58, f.shield / 100.0, Color(0.72, 0.80, 0.92), f.blocking)
	var sh := PackedVector2Array([B + Vector2(-21, -22), B + Vector2(0, -28), B + Vector2(21, -22), B + Vector2(20, 5), B + Vector2(0, 30), B + Vector2(-20, 5), B + Vector2(-21, -22)])
	draw_colored_polygon(sh, Color(PALE, 0.25))
	draw_polyline(sh, PALE, 3.5, true)
	var U := Vector2(S.position.x + 58, S.end.y - 222)
	disc("super", U, 50, f.super_m / 100.0, Color(0.45, 0.72, 1.0), f.super_m >= 100.0)
	draw_line(U + Vector2(-15, 17), U + Vector2(19, -21), PALE, 5.0, true)
	draw_line(U + Vector2(-17, 3), U + Vector2(-1, 19), PALE, 4.5, true)
	var G := Vector2(S.end.x - 58, S.end.y - 222)
	disc("magic", G, 50, f.mana / 100.0, Color(0.80, 0.50, 1.0), f.mana >= 100.0)
	var st := PackedVector2Array()
	for i in 9:
		var a := -PI / 2 + i * PI / 4
		st.append(G + Vector2(cos(a), sin(a)) * (25.0 if i % 2 == 0 else 8.0))
	draw_colored_polygon(st.slice(0, 8), PALE)
	if f.super_m >= 100.0 and f.st == Fight.S.IDLE:
		main.teach("super")
	elif f.mana >= 100.0 and f.st == Fight.S.IDLE:
		main.teach("magic")
	_hint(f)
	# combo, shouts, numbers
	if f.chain >= 2:
		txt(Vector2(S.end.x - 20, size.y * 0.36), "%d" % f.chain, 66, GOLD, 2, ft, 8)
		txt(Vector2(S.end.x - 20, size.y * 0.36 + 30), "ฟันต่อเนื่อง", 22, PALE, 2)
	if big_t > 0.0:
		var k := clampf(big_t * 3.0, 0, 1)
		txt(Vector2(size.x * 0.5, size.y * 0.24 - (1.0 - k) * 14), big, int(46 + 14 * smoothstep(0.75, 0.9, big_t)), Color(big_c, k), 1, ft, 8)
	for p in pops.duplicate():
		p.t += dt
		if p.t > 0.8:
			pops.erase(p)
			continue
		txt(p.p + Vector2(0, -70 * sqrt(p.t)), p.s, int(p.z * (1.0 + 0.5 * exp(-p.t * 18.0))), Color(p.c, 1.0 - smoothstep(0.45, 0.8, p.t)), 1, ft, 6)
	_streaks()

func _hint(f: Fight) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.47)
	var left := f.tti()
	if not atk.is_empty() and left < 5.0 and f.parry_q == 0 and (main.sv.arrow or main.lesson != ""):
		var win: float = atk.window
		var a := smoothstep(win + 0.42, win + 0.18, left)
		if atk.heavy:
			var col := Color(1.0, 0.22, 0.14, a)
			var g := 0.5 + 0.5 * sin(last * 0.02)
			for s in [-1.0, 1.0]:
				arrow(c + Vector2(s * (150 + 12 * g), 0), Vector2(s, 0), 130, 34, col)
			draw_arc(c, 46, 0, TAU, 40, col, 6, true)
			draw_line(c + Vector2(-30, -30), c + Vector2(30, 30), col, 6, true)
		else:
			var v := Vector2(-atk.dir.x, atk.dir.y)
			var on := left <= win
			arrow(c + v * 24.0 * (1.0 - clampf(left / win, 0, 1)), v, 250, 44, Color(GOLD if on else PALE, a * (1.0 if on else 0.5)))
			if left > 0.0:
				draw_arc(c, 60 + 130 * clampf(left / (win + 0.3), 0, 1), 0, TAU, 64, Color(PALE, a * 0.65), 3.0, true)
	var s := ""
	match main.lesson:
		"parry": s = "ปัดตามลูกศร สวนทางดาบศัตรู เพื่อปัดป้อง"
		"heavy": s = "ท่าสีแดงปัดป้องไม่ได้ กดปุ่มหลบซ้ายหรือขวา"
		"open":
			if f.st in [Fight.S.OPEN, Fight.S.BROKEN]:
				s = "ศัตรูเปิดช่องแล้ว ปัดฟันสลับทิศให้ต่อเนื่อง"
		"super": s = "ท่าไม้ตายพร้อม กดปุ่มดาบทางซ้าย"
		"magic": s = "เวทพร้อม กดปุ่มดาวทางขวา แล้ววาดสัญลักษณ์"
	if s != "":
		var z := 30
		var w := fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
		var y := size.y * 0.705
		draw_rect(Rect2(size.x * 0.5 - w * 0.5 - 26, y - 38, w + 52, 58), Color(INK, 0.80))
		draw_rect(Rect2(size.x * 0.5 - w * 0.5 - 26, y - 38, 5, 58), GOLD)
		txt(Vector2(size.x * 0.5, y), s, z, PALE, 1, fb, 0)

func _streaks() -> void:
	for id in streaks.keys():
		var a: Array = streaks[id]
		while not a.is_empty() and last - a[0][1] > 150:
			a.pop_front()
		if a.is_empty():
			if id is String:
				streaks.erase(id)
			continue
		for i in range(1, a.size()):
			var k := float(i) / a.size()
			draw_line(a[i - 1][0], a[i][0], Color(0.75, 0.88, 1.0, 0.7 * k), 2.0 + 9.0 * k, true)

func _magic() -> void:
	veil(0.50)
	btn.clear()
	var y := size.y * 0.80
	txt(Vector2(size.x * 0.5, size.y * 0.20), "วาดสัญลักษณ์เวท", 44, GOLD, 1, ft)
	draw_rect(Rect2(size.x * 0.5 - 200, size.y * 0.235, 400 * clampf(1.0 - main.mt / 4.0, 0, 1), 4), GOLD)
	for q in [[-300.0, "ขีดตรง: สายฟ้า", Color(0.65, 0.82, 1), 0], [0.0, "วงกลม: ฟื้นพลัง", Color(0.6, 1, 0.65), 1], [300.0, "ตัววี: เพลิง", Color(1, 0.6, 0.3), 2]]:
		var c := Vector2(size.x * 0.5 + q[0], y)
		if q[3] == 0:
			draw_line(c + Vector2(0, -34), c + Vector2(0, 34), q[2], 7, true)
		elif q[3] == 1:
			draw_arc(c, 32, 0, TAU, 40, q[2], 7, true)
		else:
			draw_polyline(PackedVector2Array([c + Vector2(-32, -30), c + Vector2(0, 32), c + Vector2(32, -30)]), q[2], 7, true)
		txt(c + Vector2(0, 74), q[1], 25, PALE, 1)
	var p: PackedVector2Array = main.draw_pts
	if p.size() > 1:
		draw_polyline(p, Color(0.8, 0.55, 1.0, 0.45), 24, true)
		draw_polyline(p, Color(0.96, 0.9, 1.0), 8, true)

func _menu() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.62, 0), Vector2(size.x * 0.62, size.y), Vector2(0, size.y)]), PackedColorArray([Color(INK, 0.88), Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.88)]))
	var x := S.position.x + 44
	if page != "":
		veil(0.62)
		call("_page_" + page, x)
		button("back", Rect2(S.end.x - 220, S.end.y - 78, 200, 64), "กลับ", true)
		return
	txt(Vector2(x, size.y * 0.29), "MeBlade", 104, GOLD, 0, ft, 10)
	txt(Vector2(x + 4, size.y * 0.29 + 48), "ดาบเหนือเมฆ", 34, PALE, 0, ft)
	var sv: Dictionary = main.sv
	txt(Vector2(x + 4, size.y * 0.29 + 98), "ทายาทรุ่นที่ %d   เลเวล %d   ชนะ %d ครั้ง" % [sv.gen, sv.lvl, sv.wins], 23, Color(PALE, 0.85))
	button("play", Rect2(x, size.y * 0.52, 360, 82), "ดวลกับศัตรูเลเวล %d" % sv.foe, true, 30)
	button("diff", Rect2(x, size.y * 0.52 + 98, 360, 60), "ความยาก: " + ["ง่าย", "ปกติ", "ยาก"][sv.diff], false, 25)
	button("help", Rect2(x, size.y * 0.52 + 172, 174, 60), "วิธีเล่น", false, 25)
	button("settings", Rect2(x + 186, size.y * 0.52 + 172, 174, 60), "ตั้งค่า", false, 25)

func _page_settings(x: float) -> void:
	txt(Vector2(x, S.position.y + 66), "ตั้งค่า", 52, GOLD, 0, ft)
	var i := 0
	for q in [["arrow", "ลูกศรช่วยปัดป้อง"], ["sound", "เสียงต่อสู้"], ["music", "ดนตรี"], ["vib", "สั่น"], ["hq", "ภาพคมชัด (ปิดเพื่อประหยัดแบต)"]]:
		button(q[0], Rect2(x, S.position.y + 104 + i * 78, 620, 64), "%s: %s" % [q[1], "เปิด" if main.sv[q[0]] else "ปิด"], main.sv[q[0]], 26)
		i += 1
	button("replay", Rect2(x, S.position.y + 104 + i * 78, 300, 64), "เปิดบทสอนใหม่", false, 25)
	button("credits", Rect2(x + 320, S.position.y + 104 + i * 78, 300, 64), "เครดิต", false, 25)

func _page_help(x: float) -> void:
	txt(Vector2(x, S.position.y + 66), "วิธีเล่น", 52, GOLD, 0, ft)
	var i := 0
	for q in [["ปัดป้อง", "ปัดจอสวนทางดาบศัตรู ยิ่งใกล้โดนตัวยิ่งได้ผลมาก"], ["หลบ", "ปุ่มมุมซ้ายและขวา ใช้กับท่าสีแดงที่ปัดป้องไม่ได้"], ["โล่", "กดค้างที่ปุ่มกลางล่าง โล่มีแรงจำกัดและฟื้นช้า"], ["โจมตี", "ปัดฟันตอนศัตรูเปิดช่อง สลับทิศเพื่อเพิ่มความแรง"], ["เสียหลัก", "ปัดป้องหรือหลบจนแถบขาวหมด ศัตรูจะคุกเข่า"], ["ไม้ตาย", "ปุ่มดาบ ทำให้ศัตรูเสียหลักทันที"], ["เวท", "ปุ่มดาว แล้ววาดขีดตรง วงกลม หรือตัววี"]]:
		var y := S.position.y + 124 + i * 62
		txt(Vector2(x, y), q[0], 28, GOLD)
		txt(Vector2(x + 150, y), q[1], 26, PALE)
		i += 1

func _page_credits(x: float) -> void:
	txt(Vector2(x, S.position.y + 66), "เครดิต", 52, GOLD, 0, ft)
	var i := 0
	for s in ["ตัวละคร ฉาก ภาพ และเสียง สร้างขึ้นใหม่สำหรับเกมนี้", "สร้างด้วย Godot Engine (สัญญาอนุญาต MIT)", "Copyright (c) 2014-present Godot Engine contributors", "Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur", "ฟอนต์ Chonburi และ Trirong โดย Cadson Demak (OFL 1.1)"]:
		txt(Vector2(x, S.position.y + 130 + i * 48), s, 25)
		i += 1

func _result(a: float) -> void:
	var r: Dictionary = main.result
	if r.is_empty():
		return
	veil(0.60 * a)
	if a < 0.5:
		return
	var c := size.x * 0.5
	var y := size.y * 0.20
	txt(Vector2(c, y), "ชัยชนะ" if r.won else "ดาบหลุดมือ", 76, GOLD if r.won else Color(0.95, 0.42, 0.32), 1, ft, 10)
	txt(Vector2(c, y + 48), "ประตูเมฆาเปิดออก แต่ผู้เฝ้าคนถัดไปแข็งแกร่งกว่า" if r.won else "ทายาทรุ่นที่ %d รับดาบเล่มนี้พร้อมประสบการณ์ทั้งหมด" % main.sv.gen, 26, PALE, 1)
	var st: Dictionary = r.stat
	var i := 0
	for q in [["ปัดป้อง", str(st.parry)], ["สมบูรณ์แบบ", str(st.perfect)], ["หลบ", str(st.dodge)], ["ฟันต่อเนื่อง", str(st.best)], ["เวลา", "%d:%02d" % [int(st.time) / 60, int(st.time) % 60]]]:
		var x := c + (i - 2) * 170.0
		txt(Vector2(x, y + 142), q[1], 46, PALE, 1, ft)
		txt(Vector2(x, y + 176), q[0], 22, GOLD, 1)
		i += 1
	var k: float = float(main.sv.xp) / main.need()
	txt(Vector2(c - 250, y + 238), "เลเวล %d" % main.sv.lvl, 26)
	txt(Vector2(c + 250, y + 238), "+%d ประสบการณ์" % r.xp, 24, GOLD, 2)
	bar(Rect2(c - 250, y + 252, 500, 14), k, k, Color(0.45, 0.70, 1.0))
	if r.up > 0:
		txt(Vector2(c, y + 304), "เลเวลเพิ่ม พลังชีวิตและพลังโจมตีสูงขึ้น", 26, Color(0.65, 0.85, 1.0), 1)
	button("again", Rect2(c - 350, y + 334, 400, 76), "ดวลกับศัตรูเลเวล %d" % main.sv.foe, true, 28)
	button("menu", Rect2(c + 70, y + 334, 280, 76), "กลับหน้าแรก", false, 26)
