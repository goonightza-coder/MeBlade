extends Control
## What the screen is drawn with: words, bars, six-cornered keys and the small pictures on them (from MeBlade).
const INK := Color(0.030, 0.026, 0.070)
const PALE := Color(0.95, 0.96, 1.0)
const LIGHT := Color(0.68, 0.66, 1.0)
var ft: Font = load("res://assets/fonts/Kanit-SemiBoldItalic.ttf")
var fb: Font = load("res://assets/fonts/Kanit-Medium.ttf")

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
	draw_colored_polygon(poly.call(0.0, 1.0, 2.0), Color(INK, 0.70))
	var ln_: PackedVector2Array = poly.call(0.0, 1.0, 2.0); ln_.append(ln_[0]); draw_polyline(ln_, Color(PALE, 0.35), 1.2, true)
	var a := 1.0 - k if flip else 0.0
	var b := 1.0 if flip else k
	if lag > k + 0.004:
		draw_colored_polygon(poly.call(1.0 - lag if flip else 0.0, 1.0 if flip else lag, -1.0), Color(1, 0.9, 0.75, 0.7))
	if k > 0.008:
		var pl: PackedVector2Array = poly.call(a, b, -1.0)
		draw_polygon(pl, PackedColorArray([c.darkened(0.30), c.lightened(0.25), c.lightened(0.25), c.darkened(0.30)]))

func hx(c: Vector2, r: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 6: o.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 6.0) * r)
	return o

func hexa(c: Vector2, r: float, col: Color, on := 1.0) -> void: # dark glass with a glow of its colour from below
	var p := hx(c, r); var q := PackedColorArray()
	for v in p: q.append(Color(INK.lerp(col, 0.10 + 0.40 * clampf((v.y - c.y) / r, 0.0, 1.0) * on), 0.86))
	draw_polygon(p, q)

func hexl(c: Vector2, r: float, col: Color, w := 2.0, k := 1.0) -> void: # its edge, or a part of it
	var p := hx(c, r); p.append(p[0])
	if k <= 0.0: return
	var o := PackedVector2Array([p[0]]); var left := k * 6.0
	for i in 6:
		if left <= 0.0: break
		o.append(p[i].lerp(p[i + 1], minf(left, 1.0))); left -= 1.0
	if k >= 1.0: o.append(p[1])
	draw_polyline(o, col, w, true)

func pl(c: Vector2, r: float, a: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in range(0, a.size(), 2): o.append(c + Vector2(a[i], a[i + 1]) * r)
	return o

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

## The picture of a skill or a key.
static var _signs := {} # the painted pictures of the weapon skills
func ic(id: String, c: Vector2, r: float, col: Color) -> void:
	if id.begins_with("w_") or id.begins_with("sv_") or id.begins_with("n_"):
		if not _signs.has(id): _signs[id] = load("res://assets/icons/sk_%s.png" % id) if ResourceLoader.exists("res://assets/icons/sk_%s.png" % id) else null
		if _signs[id]:
			draw_texture_rect(_signs[id], Rect2(c - Vector2.ONE * r * 1.25, Vector2.ONE * r * 2.5), false, Color(1, 1, 1, col.a))
			return
	if G_ICON.has(id):
		for i in 12:
			var u := Vector2.from_angle(i * PI / 6)
			draw_line(c + u * r * 0.98, c + u * r * (1.20 if i % 3 == 0 else 1.08), Color(col, 0.75 * col.a), r * 0.07, true)
		ic(G_ICON[id], c, r * 0.86, col)
		return
	var D := Color(INK, 0.85); var ln := func(a: Array, w: float, k := col) -> void: draw_polyline(pl(c, r, a), k, r * w, true)
	var pg := func(a: Array, k := col) -> void: draw_colored_polygon(pl(c, r, a), k)
	var ci := func(x: float, y: float, q: float, k := col) -> void: draw_circle(c + Vector2(x, y) * r, r * q, k, true, -1, true)
	var ar := func(x: float, y: float, q: float, a: float, b: float, w: float, k := col) -> void: draw_arc(c + Vector2(x, y) * r, r * q, a, b, 28, k, r * w, true)
	match id:
		"judge":
			for q in [[-0.44, 0.10], [0.0, 0.34], [0.44, 0.10]]: pg.call([q[0], q[1] + 0.30, q[0] - 0.10, q[1] + 0.08, q[0] - 0.08, q[1] - 0.52, q[0] + 0.08, q[1] - 0.52, q[0] + 0.10, q[1] + 0.08]); ln.call([q[0] - 0.20, q[1] - 0.54, q[0] + 0.20, q[1] - 0.54], 0.09); ln.call([q[0], q[1] - 0.54, q[0], q[1] - 0.78], 0.09)
		"rock": pg.call([-0.66, 0.50, -0.50, -0.10, -0.30, 0.10, -0.12, -0.60, 0.16, -0.66, 0.30, 0.04, 0.46, -0.20, 0.66, 0.50]); ln.call([-0.06, -0.50, 0.02, 0.0, -0.10, 0.44], 0.06, D)
		"chain":
			for i in 3: ar.call(-0.42 + i * 0.30, 0.42 - i * 0.30, 0.20, 0, TAU, 0.10)
			ln.call([0.30, -0.30, 0.62, -0.62], 0.12); ln.call([0.30, -0.62, 0.62, -0.62, 0.62, -0.30], 0.10)
		"taunt": ar.call(0, 0, 0.58, 0, TAU, 0.09); pg.call([-0.10, -0.44, 0.10, -0.44, 0.06, 0.14, -0.06, 0.14]); ci.call(0, 0.32, 0.10)
		"thorn":
			icon("aegis", c, r * 0.72, col)
			for i in 6: var a := i * TAU / 6 + 0.52; draw_line(c + Vector2.from_angle(a) * r * 0.52, c + Vector2.from_angle(a) * r * 0.86, col, r * 0.11, true)
		"banner": ln.call([-0.40, -0.70, -0.40, 0.70], 0.10); pg.call([-0.36, -0.62, 0.56, -0.50, 0.30, -0.20, 0.56, 0.10, -0.36, 0.0])
		"rain":
			for q in [[-0.46, -0.1], [-0.14, 0.24], [0.18, -0.14], [0.50, 0.20]]: pg.call([q[0] - 0.02, q[1] + 0.36, q[0] - 0.10, q[1] - 0.02, q[0] + 0.02, q[1] - 0.46, q[0] + 0.10, q[1] - 0.02])
		"disc":
			ar.call(0, 0, 0.26, 0, TAU, 0.10)
			for i in 3: var a := i * TAU / 3; draw_arc(c, r * 0.56, a, a + 1.5, 20, col, r * 0.14, true); draw_line(c + Vector2.from_angle(a + 1.5) * r * 0.56, c + Vector2.from_angle(a + 1.9) * r * 0.80, col, r * 0.12, true)
		"step":
			for i in 3: ln.call([-0.62 + i * 0.36, 0.40 - i * 0.06, -0.36 + i * 0.36, -0.36 - i * 0.06], 0.07 + 0.03 * i, Color(col, 0.4 + 0.3 * i))
			icon("bolt", c + Vector2(0.44, 0.0) * r, r * 0.62, col)
		"smoke": ci.call(-0.32, 0.14, 0.26); ci.call(0.02, -0.12, 0.34); ci.call(0.36, 0.12, 0.27); ci.call(0.02, 0.24, 0.28); ln.call([-0.6, 0.58, 0.6, 0.58], 0.08, Color(col, 0.6))
		"drain", "blood":
			pg.call([0, -0.66, 0.22, -0.22, 0.38, 0.12, 0.28, 0.44, 0, 0.58, -0.28, 0.44, -0.38, 0.12, -0.22, -0.22])
			if id == "drain": ln.call([-0.20, 0.16, 0.0, -0.06, 0.20, 0.16], 0.10, D); ln.call([0.0, -0.04, 0.0, 0.36], 0.10, D)
			else: icon("sword", c + Vector2(0.02, 0.14) * r, r * 0.44, D)
		"mark":
			ar.call(0, 0, 0.44, 0, TAU, 0.09); ci.call(0, 0, 0.13)
			for i in 4: var u := Vector2.from_angle(i * PI / 2); draw_line(c + u * r * 0.32, c + u * r * 0.70, col, r * 0.09, true)
		"hole":
			for i in 2: ar.call(0, 0, 0.64 - 0.14 * i, i * PI + 0.2, i * PI + 3.6, 0.11, Color(col, 1.0 - 0.3 * i))
			ci.call(0, 0, 0.30, Color(0, 0, 0)); ar.call(0, 0, 0.30, 0, TAU, 0.07)
		"tornado":
			for i in 5: var w := 0.62 - i * 0.12; ln.call([-w + 0.05 * i, -0.56 + i * 0.27, w + 0.05 * i, -0.50 + i * 0.27], 0.12, Color(col, 1.0 - 0.1 * i))
		"ray": pg.call([-0.66, 0.42, -0.42, 0.66, 0.70, -0.52, 0.52, -0.70]); ln.call([-0.5, 0.0, 0.1, -0.6], 0.06, Color(col, 0.6)); ln.call([0.0, 0.5, 0.6, -0.1], 0.06, Color(col, 0.6))
		"chainbolt":
			ln.call([-0.66, -0.30, -0.36, 0.06, -0.24, -0.20, 0.06, 0.20, 0.18, -0.10, 0.60, 0.30], 0.11)
			for q in [[-0.66, -0.30], [0.0, 0.10], [0.62, 0.32]]: ci.call(q[0], q[1], 0.14)
		"firewall":
			for i in 3: icon("fire", c + Vector2(-0.42 + i * 0.42, 0.04 - 0.10 * (i % 2)) * r, r * 0.62, col)
		"slow", "p_cd":
			ar.call(0, 0, 0.56, 0, TAU, 0.10); ln.call([0, -0.36, 0, 0.02, 0.26, 0.18], 0.10)
			if id == "p_cd": ln.call([-0.30, -0.72, 0.30, -0.72], 0.10)
		"erupt": pg.call([-0.66, 0.60, -0.26, 0.04, 0.26, 0.04, 0.66, 0.60]); icon("fire", c + Vector2(0, -0.30) * r, r * 0.72, col)
		"spin":
			for i in 2: ar.call(0, 0, 0.58, i * PI, i * PI + 2.3, 0.12)
			icon("sword", c, r * 0.72, col)
		"stab": icon("thrust", c, r * 0.95, col); ln.call([0.30, 0.55, 0.55, 0.30], 0.08, Color(col, 0.6))
		"execute": pg.call([-0.40, -0.10, -0.34, -0.50, 0.0, -0.66, 0.34, -0.50, 0.40, -0.10, 0.22, 0.14, 0.22, 0.38, -0.22, 0.38, -0.22, 0.14]); ci.call(-0.16, -0.16, 0.11, D); ci.call(0.16, -0.16, 0.11, D); ln.call([-0.56, 0.62, 0.56, 0.62], 0.10)
		"pull":
			for i in 4: var a := i * PI / 2 + 0.4; var u := Vector2.from_angle(a); draw_line(c + u * r * 0.74, c + u * r * 0.34, col, r * 0.10, true); draw_line(c + u * r * 0.34, c + u.rotated(0.45) * r * 0.54, col, r * 0.10, true)
			ci.call(0, 0, 0.16)
		"p_hp": pg.call([0, 0.60, -0.58, 0.02, -0.54, -0.36, -0.28, -0.52, 0, -0.28, 0.28, -0.52, 0.54, -0.36, 0.58, 0.02])
		"p_crit": ln.call([-0.66, 0, -0.30, -0.34, 0.30, -0.34, 0.66, 0, 0.30, 0.34, -0.30, 0.34, -0.66, 0], 0.09); ci.call(0, 0, 0.20)
		"p_regen": icon("heal", c, r * 0.62, col); ar.call(0, 0, 0.70, -0.6, 4.4, 0.08)
		"p_walk": pg.call([-0.52, -0.50, -0.10, -0.50, -0.04, 0.10, 0.52, 0.26, 0.56, 0.50, -0.52, 0.50]); ln.call([0.10, -0.40, 0.60, -0.40], 0.07); ln.call([0.16, -0.16, 0.56, -0.16], 0.07)
		"p_res": icon("aegis", c, r * 0.95, col); ln.call([-0.20, -0.06, 0, 0.14, 0.20, -0.06], 0.09); ln.call([-0.20, -0.26, 0, -0.06, 0.20, -0.26], 0.09)
		"p_dash":
			for i in 2: ln.call([-0.50 + i * 0.44, -0.42, -0.10 + i * 0.44, 0, -0.50 + i * 0.44, 0.42], 0.15)
		"fist": # seen from the front: four fingers and the thumb across them
			for i in 4: pg.call([-0.60 + i * 0.30, -0.42 + 0.05 * absf(i - 1.4), -0.34 + i * 0.30, -0.42 + 0.05 * absf(i - 1.4), -0.34 + i * 0.30, 0.10, -0.60 + i * 0.30, 0.10])
			pg.call([-0.60, 0.17, 0.10, 0.17, 0.26, 0.30, 0.14, 0.42, -0.50, 0.42]); pg.call([0.34, 0.16, 0.56, 0.16, 0.46, 0.60, -0.40, 0.60, -0.46, 0.49, 0.18, 0.49])
		"f_guard":
			for sg in [-1.0, 1.0]: ln.call([0.16 * sg, -0.44, 0.40 * sg, 0.56], 0.20); ci.call(0.16 * sg, -0.44, 0.19)
			ln.call([-0.66, -0.36, -0.50, -0.60], 0.08); ln.call([0.66, -0.36, 0.50, -0.60], 0.08)
		"f_hundred":
			ic("fist", c + Vector2(0.24, 0.20) * r, r * 0.66, col); ic("fist", c + Vector2(-0.34, -0.10) * r, r * 0.46, Color(col, 0.65)); ic("fist", c + Vector2(0.10, -0.50) * r, r * 0.36, Color(col, 0.45))
		"f_sky":
			ic("fist", c + Vector2(0, -0.22) * r, r * 0.70, col)
			for i in 3: ln.call([-0.34 + i * 0.34, 0.36, -0.34 + i * 0.34, 0.70 - 0.12 * absf(i - 1)], 0.10, Color(col, 0.7))
		"f_wind":
			pg.call([-0.40, 0.56, -0.44, 0.02, 0.24, 0.02, 0.20, 0.56])
			for i in 4: ln.call([-0.37 + i * 0.18, 0.06, -0.37 + i * 0.18, -0.52 + 0.07 * absf(i - 1.4)], 0.14)
			ln.call([-0.40, 0.36, -0.66, -0.04], 0.14)
			for i in 2: ar.call(0.16, 0.0, 0.34 + 0.20 * i, -0.8, 0.8, 0.08, Color(col, 0.8 - 0.3 * i))
		"f_moon": ar.call(0, 0, 0.60, -2.6, 1.2, 0.13); pg.call([-0.22, -0.52, 0.0, -0.52, 0.04, 0.10, 0.44, 0.22, 0.46, 0.42, -0.24, 0.42])
		"f_quake":
			pg.call([-0.24, -0.66, 0.0, -0.66, 0.02, -0.10, 0.40, 0.02, 0.42, 0.20, -0.26, 0.20])
			for i in 2: ln.call([-0.40 - 0.18 * i, 0.38 + 0.20 * i, -0.12, 0.32 + 0.20 * i, 0.10, 0.42 + 0.20 * i, 0.40 + 0.18 * i, 0.34 + 0.20 * i], 0.10, Color(col, 1.0 - 0.35 * i))
		"f_soar":
			ln.call([-0.20, 0.10, 0.36, -0.30, 0.20, 0.44], 0.22); ci.call(0.36, -0.30, 0.15)
			for i in 3: ln.call([-0.70, -0.36 + i * 0.30, -0.34, -0.36 + i * 0.30], 0.08, Color(col, 0.7))
		_: ic0(id, c, r, col)

## the skills of the gods borrow the picture of a kindred one and get rays around it
const G_ICON := {"g_storm": "bolt", "g_spear": "thrust", "g_tide": "wave", "g_whirl": "hole", "g_dash": "p_dash", "g_sand": "tornado", "g_scale": "execute", "g_sun": "nova", "g_scarab": "heal", "g_gung": "judge", "g_rune": "ice", "g_smash": "quake", "g_roar": "shout", "g_raven": "rain", "g_dead": "clone", "g_reap": "cleave", "g_fear": "taunt", "g_ghost": "orb"}
func ic0(id: String, c: Vector2, r: float, col: Color) -> void:
	match id:
		"saddle": # somebody on the back of a beast
			draw_colored_polygon(pl(c, r, [-0.66, 0.10, -0.40, -0.08, 0.20, -0.06, 0.42, -0.44, 0.62, -0.52, 0.72, -0.24, 0.52, -0.16, 0.40, 0.20, 0.10, 0.26, -0.40, 0.24]), col)
			for q in [[-0.44, 0.20, -0.62, 0.66], [-0.32, 0.22, -0.20, 0.62], [0.16, 0.22, 0.02, 0.62], [0.32, 0.18, 0.56, 0.56]]: draw_line(c + Vector2(q[0], q[1]) * r, c + Vector2(q[2], q[3]) * r, col, r * 0.12, true)
			draw_circle(c + Vector2(-0.04, -0.62) * r, r * 0.15, col, true, -1, true)
			draw_polyline(pl(c, r, [-0.08, -0.44, -0.12, -0.10, 0.10, 0.14]), col, r * 0.15, true)
			draw_line(c + Vector2(-0.04, -0.36) * r, c + Vector2(0.28, -0.22) * r, col, r * 0.10, true)
		"fly": # a blade with two gusts of wind under it
			draw_colored_polygon(pl(c, r, [-0.70, 0.02, -0.34, -0.12, 0.62, -0.26, 0.76, -0.20, 0.64, -0.10, -0.30, 0.10]), col)
			draw_polyline(pl(c, r, [-0.40, -0.26, -0.28, 0.24]), col, r * 0.10, true)
			for i in 2: draw_polyline(pl(c, r, [-0.44 + 0.20 * i, 0.42 + 0.20 * i, 0.0 + 0.16 * i, 0.32 + 0.20 * i, 0.46 + 0.12 * i, 0.40 + 0.20 * i]), Color(col, 0.75 - 0.25 * i), r * 0.09, true)
		"land":
			draw_polyline(pl(c, r, [0, -0.62, 0, 0.20]), col, r * 0.14, true)
			draw_colored_polygon(pl(c, r, [0, 0.46, -0.32, 0.06, 0.32, 0.06]), col)
			draw_line(c + Vector2(-0.5, 0.62) * r, c + Vector2(0.5, 0.62) * r, col, r * 0.10, true)
		"up", "down":
			var g := -1.0 if id == "up" else 1.0
			for i in 2: draw_polyline(pl(c, r, [-0.44, g * (-0.16 + 0.34 * i), 0, g * (0.22 + 0.34 * i) , 0.44, g * (-0.16 + 0.34 * i)]), Color(col, 1.0 - 0.35 * i), r * 0.14, true)
		"orb":
			draw_circle(c, r * 0.34, col, true, -1, true)
			for i in 2: draw_arc(c, r * (0.50 + 0.16 * i), i * PI + 0.3, i * PI + 3.4, 24, Color(col, 0.9 - 0.3 * i), r * 0.08, true)
		"dodge":
			draw_circle(c + Vector2(0.16, -0.42) * r, r * 0.17, col, true, -1, true)
			draw_polyline(pl(c, r, [0.12, -0.18, -0.06, 0.16, 0.22, 0.34, 0.12, 0.66]), col, r * 0.15, true)
			draw_polyline(pl(c, r, [-0.06, 0.16, -0.34, 0.46]), col, r * 0.14, true)
			draw_polyline(pl(c, r, [0.10, -0.14, 0.44, 0.02]), col, r * 0.11, true)
			for i in 3: draw_line(c + Vector2(-0.72 + 0.08 * i, -0.30 + i * 0.22) * r, c + Vector2(-0.34 + 0.02 * i, -0.30 + i * 0.22) * r, Color(col, 0.7), r * 0.07, true)
		"bash":
			icon("aegis", c + Vector2(-0.14, 0) * r, r * 0.82, col)
			for i in 3: draw_line(c + Vector2.from_angle(-0.6 + i * 0.6) * r * 0.48, c + Vector2.from_angle(-0.6 + i * 0.6) * r * 0.72, col, r * 0.1, true)
		"charge":
			for i in 3: draw_polyline(pl(c, r, [-0.46 + i * 0.32, -0.42, -0.10 + i * 0.32, 0, -0.46 + i * 0.32, 0.42]), Color(col, 0.45 + i * 0.27), r * 0.13, true)
		"disk":
			draw_circle(c + Vector2(0.14, 0) * r, r * 0.40, col, true, -1, true); draw_circle(c + Vector2(0.14, 0) * r, r * 0.17, Color(INK, 0.8), true, -1, true)
			for i in 3: draw_line(c + Vector2(-0.66 + 0.06 * absf(i - 1), -0.26 + i * 0.26) * r, c + Vector2(-0.34, -0.26 + i * 0.26) * r, col, r * 0.08, true)
		"quake", "split":
			draw_polyline(pl(c, r, [-0.60, 0.28, -0.28, 0.12, -0.10, 0.34, 0.12, 0.10, 0.32, 0.32, 0.62, 0.16]), col, r * 0.11, true)
			draw_colored_polygon(pl(c, r, [0, 0.02, -0.26, -0.30, -0.10, -0.30, -0.10, -0.64, 0.10, -0.64, 0.10, -0.30, 0.26, -0.30]), col)
			draw_line(c + Vector2(-0.4, 0.54) * r, c + Vector2(0.4, 0.54) * r, Color(col, 0.6), r * 0.08, true)
		"storm", "sweep":
			for i in 3: draw_arc(c, r * (0.56 - i * 0.16), i * 2.1, i * 2.1 + 4.2, 24, Color(col, 1.0 - i * 0.2), r * 0.10, true)
		"knives":
			for i in 3:
				var a := -0.5 + i * 0.5; var u := Vector2.from_angle(-PI / 2 + a); var n := u.orthogonal(); var o := c + Vector2(0, 0.52) * r
				draw_colored_polygon(PackedVector2Array([o + u * r * 1.12, o + u * r * 0.55 + n * r * 0.10, o + u * r * 0.55 - n * r * 0.10]), col); draw_line(o + u * r * 0.32, o + u * r * 0.52, col, r * 0.08, true)
		"clone":
			for q in [[0.22, 0.45], [-0.14, 1.0]]:
				var o: Vector2 = c + Vector2(q[0], 0) * r; draw_circle(o + Vector2(0, -0.32) * r, r * 0.19, Color(col, q[1]), true, -1, true); draw_colored_polygon(pl(o, r, [-0.32, 0.54, -0.22, -0.02, 0, -0.10, 0.22, -0.02, 0.32, 0.54]), Color(col, q[1]))
		"poison":
			draw_colored_polygon(pl(c, r, [0, -0.62, 0.24, -0.16, 0.36, 0.14, 0.28, 0.42, 0, 0.56, -0.28, 0.42, -0.36, 0.14, -0.24, -0.16]), col); draw_circle(c + Vector2(-0.10, 0.20) * r, r * 0.09, Color(INK, 0.8), true, -1, true); draw_circle(c + Vector2(0.12, 0.08) * r, r * 0.07, Color(INK, 0.8), true, -1, true); draw_circle(c + Vector2(0.06, 0.34) * r, r * 0.06, Color(INK, 0.8), true, -1, true)
		"vanish":
			draw_arc(c + Vector2(0, 0.24) * r, r * 0.64, -2.6, -0.54, 24, col, r * 0.09, true); draw_arc(c + Vector2(0, -0.24) * r, r * 0.64, 0.54, 2.6, 24, col, r * 0.09, true); draw_circle(c, r * 0.18, col, true, -1, true); draw_line(c + Vector2(-0.46, 0.5) * r, c + Vector2(0.46, -0.5) * r, col, r * 0.11, true)
		"ice":
			for i in 3:
				var u := Vector2.from_angle(PI / 2 + i * PI / 3); draw_line(c - u * r * 0.60, c + u * r * 0.60, col, r * 0.09, true)
				for s in [-1.0, 1.0]:
					for t in [-0.6, 0.6]: draw_line(c + u * s * r * 0.36, c + u * s * r * 0.36 + (u * s).rotated(t) * r * 0.2, col, r * 0.07, true)
		"meteor":
			draw_circle(c + Vector2(-0.18, 0.22) * r, r * 0.32, col, true, -1, true)
			for i in 3: draw_line(c + Vector2(-0.02 + i * 0.13 - 0.1, -0.06 + i * 0.13) * r, c + Vector2(0.34 + i * 0.13, -0.60 + i * 0.16) * r, Color(col, 0.75), r * 0.11, true)
		"leap":
			draw_arc(c + Vector2(0, 0.30) * r, r * 0.52, PI + 0.1, TAU - 0.5, 24, col, r * 0.11, true); draw_colored_polygon(pl(c, r, [0.28, 0.04, 0.70, -0.02, 0.50, 0.42]), col); draw_line(c + Vector2(-0.5, 0.56) * r, c + Vector2(0.5, 0.56) * r, Color(col, 0.6), r * 0.08, true)
		"rage":
			icon("fire", c, r, col)
			for s in [-1.0, 1.0]: draw_line(c + Vector2(0.10 * s, 0.14) * r, c + Vector2(0.30 * s, 0.02) * r, Color(INK, 0.9), r * 0.1, true)
		"shout":
			draw_colored_polygon(pl(c, r, [-0.56, -0.16, -0.30, -0.16, 0.02, -0.46, 0.02, 0.46, -0.30, 0.16, -0.56, 0.16]), col)
			for i in 2: draw_arc(c + Vector2(0.05, 0) * r, r * (0.28 + i * 0.24), -0.8, 0.8, 16, col, r * 0.09, true)
		"warp":
			for i in 2: draw_arc(c, r * (0.58 - i * 0.24), 0.5 + i * PI, 0.5 + i * PI + 4.6, 32, col, r * 0.10, true)
			draw_circle(c, r * 0.12, col, true, -1, true)
		"wall", "barrier": icon("aegis", c, r, col)
		"riposte":
			for sg in [-1.0, 1.0]:
				draw_colored_polygon(pl(c, r, [0.50 * sg, -0.62, 0.42 * sg, -0.30, -0.22 * sg, 0.36, -0.36 * sg, 0.24, 0.24 * sg, -0.48]), col)
				draw_line(c + Vector2(-0.48 * sg, 0.10) * r, c + Vector2(-0.10 * sg, 0.48) * r, col, r * 0.10, true)
				draw_line(c + Vector2(-0.30 * sg, 0.30) * r, c + Vector2(-0.50 * sg, 0.54) * r, col, r * 0.13, true)
		"nova":
			draw_circle(c, r * 0.24, col, true, -1, true)
			for i in 8:
				var u := Vector2.from_angle(i * PI / 4); draw_line(c + u * r * 0.36, c + u * r * (0.66 if i % 2 == 0 else 0.52), col, r * 0.09, true)
		"cleave":
			draw_arc(c + Vector2(0.10, 0.22) * r, r * 0.60, -3.0, -0.35, 28, Color(col, 0.55), r * 0.20, true)
			icon("sword", c + Vector2(-0.06, 0.08) * r, r * 0.95, col)
		"pierce": icon("thrust", c, r, col)
		"god":
			for i in 9:
				var u := Vector2.from_angle(PI + i * PI / 8)
				draw_line(c + Vector2(0, 0.20) * r + u * r * 0.52, c + Vector2(0, 0.20) * r + u * r * (0.86 if i % 2 == 0 else 0.70), col, r * 0.09, true)
			draw_colored_polygon(pl(c, r, [-0.40, 0.56, -0.48, -0.10, -0.22, 0.16, 0, -0.26, 0.22, 0.16, 0.48, -0.10, 0.40, 0.56]), col)
		_: icon(id, c, r, col)

