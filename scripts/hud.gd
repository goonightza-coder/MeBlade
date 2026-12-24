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
var e_id := -1
var red := 0.0
var atk := {}
var last := 0
var S := Rect2()
const JOY_R := 96.0
const SK := [["bolt", "สายฟ้า", Color(0.55, 0.78, 1.0)], ["fire", "เพลิง", Color(1.0, 0.52, 0.22)], ["wave", "คลื่นดาบ", Color(0.45, 0.95, 0.95)], ["thrust", "พุ่งแทง", Color(1.0, 0.82, 0.42)], ["aegis", "เกราะแสง", Color(0.95, 0.90, 0.65)], ["heal", "ฟื้นพลัง", Color(0.52, 0.95, 0.55)]]
const SPOT := [[156, 173], [156, 220], [156, 267], [276, 176], [276, 204], [276, 232]]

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
			atk[d.foe] = d
		"idle", "open", "kill":
			atk.erase(d.foe)
			if n == "kill":
				shout("ล้มแล้ว", GOLD)
		"broken":
			atk.erase(d.foe)
			shout("เสียหลัก!", Color(1.0, 0.62, 0.3))
		"win", "lose":
			atk.clear()
		"parry":
			atk.erase(d.foe)
			shout("ปัดป้องสมบูรณ์แบบ" if d.perfect else "ปัดป้อง", GOLD if d.perfect else PALE)
		"missed":
			atk.erase(d.foe)
			if d.near:
				shout("หลบพ้น", PALE)
		"blocked":
			atk.erase(d.foe)
		"hurt":
			red = 1.0
			atk.erase(d.foe)
		"roar":
			shout("ผู้เฝ้าประตูคลั่งแล้ว", Color(1, 0.35, 0.2))
		"super":
			shout("ไม้ตาย", Color(0.55, 0.80, 1.0))
		"skill":
			for q in SK:
				if q[0] == d.id:
					shout(q[1], q[2])
		"ehit":
			var r: Node3D = main.foes[d.foe]
			var p: Vector2 = main.cam.unproject_position(r.global_position + Vector3(0, 1.6 * r.scale.x, 0))
			var strong: bool = d.kind != "slash" and d.kind != "burn"
			pops.append({"p": p + Vector2(randf_range(-60, 60), randf_range(-30, 40)), "s": str(int(round(d.dmg))) + (" จากด้านหลัง" if d.kind == "back" else ""), "t": 0.0, "c": GOLD if strong else PALE, "z": 42 if strong else 30})

func joy_home() -> Vector2:
	return Vector2(S.position.x + 140, S.end.y - 136)

func joy_clamp(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, S.position.x + JOY_R, size.x * 0.42), clampf(p.y, size.y * 0.36, S.end.y - JOY_R + 14))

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

func icon(id: String, c: Vector2, r: float, col: Color) -> void:
	var P := func(a: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in range(0, a.size(), 2): o.append(c + Vector2(a[i], a[i + 1]) * r)
		return o
	match id:
		"bolt": draw_colored_polygon(P.call([0.15, -0.62, -0.38, 0.10, -0.04, 0.10, -0.18, 0.62, 0.38, -0.12, 0.05, -0.12]), col)
		"fire":
			draw_colored_polygon(P.call([0.02, -0.66, 0.20, -0.30, 0.42, -0.02, 0.44, 0.28, 0.24, 0.54, 0.0, 0.62, -0.26, 0.54, -0.44, 0.26, -0.38, -0.04, -0.22, -0.20, -0.12, 0.02, -0.02, -0.26]), col)
			draw_colored_polygon(P.call([0.02, 0.02, 0.17, 0.28, 0.12, 0.48, -0.10, 0.50, -0.18, 0.30]), Color(INK, 0.75))
		"wave":
			for i in 3: draw_arc(c + Vector2(-0.42 + i * 0.24, 0) * r, r * (0.36 + i * 0.12), -1.05, 1.05, 24, Color(col, 0.5 + 0.25 * i), r * (0.07 + 0.03 * i), true)
		"thrust":
			draw_colored_polygon(P.call([0.62, -0.62, 0.50, -0.18, -0.12, 0.34, -0.34, 0.12, 0.18, -0.50]), col)
			draw_line(c + Vector2(-0.42, -0.06) * r, c + Vector2(0.06, 0.42) * r, col, r * 0.11, true)
			draw_line(c + Vector2(-0.24, 0.24) * r, c + Vector2(-0.52, 0.52) * r, col, r * 0.13, true)
		"aegis":
			draw_colored_polygon(P.call([0, -0.62, 0.50, -0.42, 0.46, 0.12, 0, 0.64, -0.46, 0.12, -0.50, -0.42]), col)
			draw_colored_polygon(P.call([0, -0.40, 0.30, -0.27, 0.27, 0.06, 0, 0.38, -0.27, 0.06, -0.30, -0.27]), Color(INK, 0.7))
		"heal":
			draw_rect(Rect2(c + Vector2(-0.15, -0.52) * r, Vector2(0.30, 1.04) * r), col)
			draw_rect(Rect2(c + Vector2(-0.52, -0.15) * r, Vector2(1.04, 0.30) * r), col)
		"sword":
			draw_colored_polygon(P.call([0.56, -0.60, 0.50, -0.32, -0.16, 0.32, -0.32, 0.16, 0.32, -0.50]), col)
			draw_line(c + Vector2(-0.44, 0.02) * r, c + Vector2(-0.02, 0.44) * r, col, r * 0.10, true)
			draw_line(c + Vector2(-0.26, 0.26) * r, c + Vector2(-0.52, 0.52) * r, col, r * 0.13, true)
func skill(id: String, c: Vector2, r: float, col: Color, name_: String, left: float, k: float) -> void:
	btn[id] = Vector3(c.x, c.y, r)
	var ok := left <= 0.0
	draw_circle(c, r, Color(INK, 0.86), true, -1, true)
	draw_circle(c, r - 5, Color(col, 0.17 if ok else 0.05), true, -1, true)
	icon("sword" if id == "super" else id, c, r * 0.80, col if ok else Color(col, 0.30))
	if ok:
		draw_arc(c, r - 1, 0, TAU, 48, col, 3, true)
		draw_arc(c, r + 5, 0, TAU, 48, Color(col, 0.35), 3, true)
	else:
		if k > 0.004:
			var p := PackedVector2Array([c])
			for j in 33:
				p.append(c + Vector2.from_angle(-PI / 2 + TAU * (1.0 - k) + TAU * k * j / 32.0) * (r - 4))
			draw_colored_polygon(p, Color(0, 0, 0, 0.55))
		draw_arc(c, r - 2, -PI / 2, -PI / 2 + TAU * (1.0 - k), 48, col, 4, true)
		if id != "super":
			txt(c + Vector2(0, r * 0.28), str(ceili(left)), int(r * 0.80), PALE, 1, ft, 8)
	txt(c + Vector2(0, r + 20), name_, 20, Color(PALE, 1.0 if ok else 0.6), 1)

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
		var a := smoothstep(0.4, 1.0, main.mt) * (1.0 - smoothstep(2.0, 2.5, main.mt))
		txt(Vector2(size.x * 0.5, size.y * 0.77), "ด่าน %d" % main.fight.stage, 60, Color(GOLD, a), 1, ft, 8)
		txt(Vector2(size.x * 0.5, size.y * 0.77 + 42), "ศัตรู %d คน" % main.fight.foes.size(), 26, Color(PALE, a), 1)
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
			button("again", Rect2(c, size.y * 0.40 + 84, 340, 68), "เริ่มด่านใหม่")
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
	var g: Fight.Foe = f.target(9.0)
	var pk := f.p_hp / f.p_max
	p_lag = pk if p_lag < pk else move_toward(p_lag, pk, dt * 0.45)
	var w := minf(S.size.x * 0.34, 440.0)
	txt(S.position + Vector2(4, 24), "ทายาทรุ่นที่ %d" % main.sv.gen, 24)
	txt(S.position + Vector2(w, 24), "เลเวล %d" % f.plvl, 20, GOLD, 2)
	bar(Rect2(S.position + Vector2(0, 38), Vector2(w, 20)), pk, p_lag, Color(0.74, 0.12, 0.10))
	if g:
		var ek: float = g.hp / g.hp_max
		if g.id != e_id:
			e_id = g.id
			e_lag = ek
		e_lag = ek if e_lag < ek else move_toward(e_lag, ek, dt * 0.45)
		var ex := S.end.x - w - 72
		txt(Vector2(ex + w + 6, S.position.y + 24), g.k.name, 24, PALE, 2)
		txt(Vector2(ex + 6, S.position.y + 24), "ด่าน %d" % f.stage, 20, GOLD)
		var c := Color(0.86, 0.42, 0.10) if g.kind == "guard" else Color(0.30, 0.58, 0.92)
		bar(Rect2(ex, S.position.y + 38, w, 20), ek, e_lag, c, true)
		var ps: float = 0.0 if g.st == Fight.S.BROKEN else g.poise / 100.0
		bar(Rect2(ex + w * 0.35, S.position.y + 68, w * 0.65, 7), ps, ps, Color(0.85, 0.82, 0.72), true)
	btn["pause"] = Rect2(S.end.x - 54, S.position.y, 54, 54)
	for i in 2:
		draw_rect(Rect2(S.end.x - 38 + i * 15, S.position.y + 14, 7, 28), Color(PALE, 0.9))
	for q in f.foes:
		if q.alive() and q != g:
			_tag(q)
	# stick
	var J: Vector2 = main.joy_at if main.joy_on else joy_home()
	var ja := 1.0 if main.joy_on else 0.65
	draw_circle(J, JOY_R, Color(INK, 0.42 * ja), true, -1, true)
	draw_arc(J, JOY_R, 0, TAU, 64, Color(GOLD, 0.65 * ja), 2.5, true)
	for i in 4:
		var u := Vector2.from_angle(i * PI / 2)
		var n := u.orthogonal()
		draw_polyline(PackedVector2Array([J + u * 72 + n * 10, J + u * 84, J + u * 72 - n * 10]), Color(PALE, 0.5 * ja), 3.0, true)
	var K: Vector2 = J + main.joy * (JOY_R - 34)
	draw_circle(K, 42, Color(PALE, 0.32 * ja), true, -1, true)
	draw_arc(K, 42, 0, TAU, 48, Color(PALE, ja), 3, true)
	# dash and skills
	var A := Vector2(S.end.x - 92, S.end.y - 92)
	var dk := f.dash_cd / Fight.DASH_CD
	btn["dash"] = Vector3(A.x, A.y, 76)
	draw_circle(A, 76, Color(INK, 0.78), true, -1, true)
	draw_circle(A, 68, Color(0.50, 0.10, 0.08, 0.85 if dk <= 0.0 else 0.35), true, -1, true)
	draw_arc(A, 76, -PI / 2, -PI / 2 + TAU * (1.0 - dk), 64, GOLD, 4, true)
	var aim: Vector2 = main.joy.normalized() if main.joy.length() > 0.2 else Vector2(0, 1)
	for i in 3:
		var c := A + Vector2(0, -8) + aim * (i * 17 - 17)
		var n := aim.orthogonal()
		draw_polyline(PackedVector2Array([c - aim * 8 + n * 20, c + aim * 9, c - aim * 8 - n * 20]), Color(PALE, (0.45 + 0.27 * i) * (1.0 if dk <= 0.0 else 0.5)), 6.0, true)
	txt(A + Vector2(0, 56), "พุ่งหลบ", 19, PALE, 1)
	for i in 6:
		var q: Array = SK[i]
		skill(q[0], A + Vector2.from_angle(deg_to_rad(SPOT[i][1])) * SPOT[i][0], 44, q[2], q[1], f.cd[q[0]], f.cd[q[0]] / Fight.SKILL[q[0]])
	var U := A + Vector2.from_angle(deg_to_rad(260.0)) * 276.0
	var full := f.super_m >= 100.0
	if full:
		draw_circle(U, 54 + 4 * sin(last * 0.007), Color(0.45, 0.72, 1.0, 0.28), true, -1, true)
	skill("super", U, 46, Color(0.50, 0.76, 1.0), "ไม้ตาย", 0.0 if full else 1.0, 1.0 - f.super_m / 100.0)
	if full and g and g.st == Fight.S.IDLE:
		main.teach("super")
	elif f.stat.time > 9.0 and f.stat.skill == 0:
		main.teach("skill")
	_hint(f)
	if f.chain >= 2:
		var cp := Vector2(size.x * 0.66, size.y * 0.30)
		txt(cp, "%d" % f.chain, 66, GOLD, 1, ft, 8)
		txt(cp + Vector2(0, 30), "ฟันต่อเนื่อง", 22, PALE, 1)
	if big_t > 0.0:
		var k := clampf(big_t * 3.0, 0, 1)
		txt(Vector2(size.x * 0.5, size.y * 0.22 - (1.0 - k) * 14), big, int(46 + 14 * smoothstep(0.75, 0.9, big_t)), Color(big_c, k), 1, ft, 8)
	for p in pops.duplicate():
		p.t += dt
		if p.t > 0.8:
			pops.erase(p)
			continue
		txt(p.p + Vector2(0, -70 * sqrt(p.t)), p.s, int(p.z * (1.0 + 0.5 * exp(-p.t * 18.0))), Color(p.c, 1.0 - smoothstep(0.45, 0.8, p.t)), 1, ft, 6)
	_streaks()

func _spot(f: Fight.Foe, h: float) -> Vector2:
	var at := Vector3(f.pos.x, h * main.SCALE[f.kind], f.pos.y)
	if main.cam.is_position_behind(at):
		return Vector2(-999, -999)
	return main.cam.unproject_position(at)

func _tag(f: Fight.Foe) -> void:
	var p := _spot(f, 2.25)
	if p.x < -900.0 or p.x < 30.0 or p.x > size.x - 30.0:
		return
	p.y = maxf(p.y, S.position.y + 110)
	txt(p, f.k.name, 20, PALE, 1)
	var k := f.hp / f.hp_max
	bar(Rect2(p.x - 58, p.y + 9, 116, 7), k, k, Color(0.86, 0.42, 0.10) if f.kind == "guard" else Color(0.30, 0.58, 0.92))

func _hint(f: Fight) -> void:
	for id in atk:
		var g: Fight.Foe = f.foes[id]
		var d: Dictionary = atk[id]
		var left := g.tti()
		if left > 5.0 or g.parry_q > 0 or not (main.sv.arrow or main.lesson != ""):
			continue
		if g.pos.distance_to(f.pos) > f.reach(g) + 1.0:
			continue
		var c := _spot(g, 1.25)
		if c.x < -900.0:
			continue
		var win: float = d.window
		var al := smoothstep(win + 0.42, win + 0.18, left)
		if d.heavy:
			var col := Color(1.0, 0.24, 0.15, al)
			draw_arc(c, 44, 0, TAU, 40, col, 6, true)
			draw_line(c + Vector2(-29, -29), c + Vector2(29, 29), col, 6, true)
			txt(c + Vector2(0, -60), "หลบ!", 34, col, 1, ft)
		else:
			var v := Vector2(-d.dir.x, d.dir.y)
			var on := left <= win
			arrow(c + v * 22.0 * (1.0 - clampf(left / win, 0, 1)), v, 210, 38, Color(GOLD if on else PALE, al * (1.0 if on else 0.5)))
			if left > 0.0:
				draw_arc(c, 50 + 110 * clampf(left / (win + 0.3), 0, 1), 0, TAU, 64, Color(PALE, al * 0.65), 3.0, true)
	var s := ""
	match main.lesson:
		"move": s = "ลากนิ้วซ้ายเพื่อเดิน เข้าใกล้ศัตรูแล้วสู้ได้เลย"
		"parry": s = "ปัดจอตามลูกศร สวนทางดาบศัตรู เพื่อปัดป้อง"
		"red": s = "ท่าแดงปัดป้องไม่ได้ เอียงจอยแล้วกดพุ่งหลบ"
		"open": s = "ศัตรูเปิดช่องแล้ว ปัดฟันสลับทิศให้ต่อเนื่อง"
		"super": s = "ไม้ตายเต็มแล้ว กดปุ่มไม้ตายตอนศัตรูอยู่ใกล้"
		"skill": s = "กดปุ่มสกิลได้ทุกเมื่อที่ปุ่มสว่าง"
	if s != "":
		var z := 28
		var w := fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
		var y := size.y * 0.735
		var x := size.x * 0.46
		draw_rect(Rect2(x - w * 0.5 - 26, y - 37, w + 52, 56), Color(INK, 0.84))
		draw_rect(Rect2(x - w * 0.5 - 26, y - 37, 5, 56), GOLD)
		txt(Vector2(x, y), s, z, PALE, 1, fb, 0)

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
	button("play", Rect2(x, size.y * 0.52, 360, 82), "เริ่มด่าน %d" % sv.foe, true, 30)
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
	for q in [["เดิน", "ลากนิ้วซ้ายเป็นจอย เข้าใกล้ศัตรูแล้วสู้ได้เลย"], ["หลบ", "เดินให้พ้นวงระยะดาบบนพื้น หรือกดพุ่งไปตามทิศจอย"], ["ปัดป้อง", "ปัดจอสวนทางดาบ ยิ่งใกล้โดนตัวยิ่งได้ผลมาก"], ["ท่าแดง", "ปัดป้องไม่ได้ ต้องเดินหรือพุ่งหลบเท่านั้น"], ["โจมตี", "ปัดฟันตอนศัตรูเปิดช่อง หรืออ้อมไปฟันด้านหลัง"], ["สกิล", "กดได้เมื่อปุ่มสว่าง แล้วรอเวลาคูลดาวน์"], ["ไม้ตาย", "ปัดป้อง หลบ และฟันให้เต็ม ทำให้ศัตรูรอบตัวเสียหลัก"]]:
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
	txt(Vector2(c, y + 48), "ลานวิหารเงียบลง แต่ศัตรูด่านต่อไปแข็งแกร่งกว่าเดิม" if r.won else "ทายาทรุ่นที่ %d รับดาบเล่มนี้พร้อมประสบการณ์ทั้งหมด" % main.sv.gen, 26, PALE, 1)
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
	button("again", Rect2(c - 350, y + 334, 400, 76), "เริ่มด่าน %d" % main.sv.foe, true, 28)
	button("menu", Rect2(c + 70, y + 334, 280, 76), "กลับหน้าแรก", false, 26)
