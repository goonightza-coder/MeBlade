extends Control
## Everything drawn over the 3D view: bars, buttons, hints, menus.
const Fight = preload("res://scripts/fight.gd")
const R = preload("res://scripts/roster.gd")
const Gear = preload("res://scripts/gear.gd")
const Goals = preload("res://scripts/goals.gd")
const Pages = preload("res://scripts/pages.gd")
const Folk = preload("res://scripts/folk.gd")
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
var mark := []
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
## where the buttons sit, from the corner button: x, y, radius
const LAY := {"attack": [0, 0, 76], "dodge": [-158, -28, 52], "block": [-57, -149, 52], "s0": [-291, 23, 44], "s1": [-271, -96, 44], "s2": [-208, -194, 44], "s3": [-120, -257, 44], "super": [-10, -290, 46], "god": [-322, -208, 46]}
# people: whose page, which place, which leaf
var folk := Folk.new()
var who := 0
var g_slot := "weapon"
var g_leaf := 0
var g_god := false
var g_show := 0
var g_back := ""
var k_back := ""
var k_tab := "tank"
var k_leaf := 0
var k_sel := "bash"
var k_god := false
var draft := {}
var draft_i := 0
var m_body := false
var name_ed := LineEdit.new()
var film := VideoStreamPlayer.new()
var film_on := "" # the clip that is wanted in this picture
var film_at := Rect2()
var pics := {}
# shop and forge
var s_tab := "tank"
var s_item := ""
var p_back := ""
var wait_t := 0.0 # the dark screen at the start
var more := Pages.new()
var hits := [] # [msec, damage] of the last seconds, for the training ground

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	more.h = self
	folk.h = self
	name_ed.mouse_filter = MOUSE_FILTER_IGNORE
	name_ed.max_length = 12
	name_ed.flat = true
	name_ed.context_menu_enabled = false
	name_ed.add_theme_font_override("font", fb)
	name_ed.add_theme_font_size_override("font_size", 25)
	name_ed.add_theme_color_override("font_color", PALE)
	name_ed.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	name_ed.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	name_ed.visible = false
	name_ed.text_submitted.connect(func(_t): name_ed.unedit(); name_ed.release_focus())
	add_child(name_ed)
	film.expand = true
	film.loop = true
	film.volume_db = -80.0
	film.mouse_filter = MOUSE_FILTER_IGNORE
	film.visible = false
	add_child(film)

## The little films follow what the page asked for in its last drawing.
func _process(_dt: float) -> void:
	name_ed.visible = page == "make" and main.mode == main.M.MENU
	if main.mode != main.M.MENU:
		film_on = ""
	if film_on == "":
		if film.visible:
			film.stop()
			film.visible = false
		return
	var path := "res://assets/clip/%s.ogv" % film_on
	if film.get_meta("id", "") != film_on or not film.visible:
		film.set_meta("id", film_on)
		film.visible = ResourceLoader.exists(path)
		if film.visible:
			film.stream = load(path)
			film.play()
	film.position = film_at.position
	film.size = film_at.size

## A place on the page where a skill is shown being used.
func clip_box(id: String, r: Rect2, c: Color) -> void:
	draw_rect(r.grow(3), Color(c, 0.75))
	draw_rect(r, INK)
	ic(id, r.get_center(), minf(r.size.y * 0.25, 60.0), Color(c, 0.6))
	film_on = id
	film_at = r

func make(i: int) -> void:
	draft_i = mini(i, main.sv.heroes.size())
	if draft_i < main.sv.heroes.size():
		draft = main.sv.heroes[draft_i].duplicate(true)
	else:
		var w: String = ["aria", "kael", "lyra", "dorn"][draft_i]
		var sx: String = Folk.Figs.WHO[w][0]
		var c: String = ["swift", "tank", "mage", "great"][draft_i]
		draft = Gear.person(c, w, Folk.NAMES[sx][randi() % 8])
	page = "make"
	m_body = false
	name_ed.text = draft.name
	main.turn = 0.0
	main.dress(draft_i)

func name_box(r: Rect2) -> void:
	name_ed.position = r.position + Vector2(8, 0)
	name_ed.size = r.size - Vector2(12, 0)

func name_edit() -> void:
	name_ed.grab_focus()
	name_ed.edit()
	name_ed.caret_column = name_ed.text.length()

func name_text() -> String:
	return name_ed.text.strip_edges()

func set_name_(t: String) -> void:
	draft.name = t
	name_ed.text = t

func name_hide() -> void:
	name_ed.unedit()
	name_ed.release_focus()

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

## Shows which way two fingers sent the dash; dim when the dash was not ready.
func dash_mark(p: Vector2, v: Vector2, ok: bool) -> void:
	mark = [p, v, Time.get_ticks_msec(), ok]

func swipe_end(i: int) -> void:
	if streaks.has(i):
		streaks["e%d_%d" % [i, Time.get_ticks_msec()]] = streaks[i]
		streaks.erase(i)

func fresh() -> void:
	atk.clear()
	pops.clear()
	hits.clear()
	e_id = -1
	big_t = 0.0
	p_lag = 1.0

func on_ev(n: String, d: Dictionary) -> void:
	var mine: bool = d.hero == main.fight.me.id
	match n:
		"wind":
			atk[d.foe] = d
		"idle", "open", "follow":
			atk.erase(d.foe)
		"kill":
			atk.erase(d.foe)
			shout("ล้มแล้ว", GOLD)
		"broken":
			atk.erase(d.foe)
			if mine:
				shout("เสียหลัก!", Color(1.0, 0.62, 0.3))
		"win", "lose":
			atk.clear()
		"parry":
			atk.erase(d.foe)
			if mine:
				shout("ปัดป้องสมบูรณ์แบบ" if d.perfect else "ปัดป้อง", GOLD if d.perfect else PALE)
		"missed":
			atk.erase(d.foe)
			if mine:
				shout("หลบพ้น", PALE)
		"riposte":
			atk.erase(d.foe)
			if mine:
				shout("แทงสวน", GOLD)
		"rose":
			toast("หัวใจเมฆาพา%sลุกขึ้นอีกครั้ง" % main.fight.heroes[d.hero].name)
		"blocked":
			atk.erase(d.foe)
			if mine:
				shout("โล่แตก" if d.get("broke", false) else "กันสำเร็จ", Color(1, 0.4, 0.3) if d.get("broke", false) else Color(0.6, 0.78, 1.0))
		"hurt":
			atk.erase(d.foe)
			if mine:
				red = 1.0
		"roar":
			shout(main.fight.foes[d.foe].k.name + "คลั่งแล้ว", Color(1, 0.35, 0.2))
		"deflect":
			if mine:
				shout("ปัดกระสุนเวท", GOLD)
		"blink":
			if main.fight.foes[d.foe].tgt == main.fight.me:
				shout("ระวังหลัง!", Color(1.0, 0.45, 0.35))
		"super":
			if mine:
				shout("ไม้ตาย", GOLD)
		"skill":
			if mine:
				shout(R.SKILL[d.id].name, Folk.skill_col(d.id).lightened(0.15))
		"god":
			if d.on and mine:
				shout("กลายร่าง" + R.GOD[Gear.RELIC[Gear.relics(main.man(main.crew[d.hero]).worn)[0]][0]][0], GOLD)
			elif mine:
				toast("กลับสู่ร่างปกติ")
		"take":
			shout("สลับเป็น" + main.fight.me.name, main.fight.me.k.col.lightened(0.25))
			p_lag = main.fight.me.hp / main.fight.me.hp_max
		"down":
			toast("%sล้มลง จะลุกขึ้นเองใน %d วินาที" % [main.fight.heroes[d.hero].name, int(Fight.DOWN_T)])
		"up":
			toast("%sกลับมาสู้แล้ว" % main.fight.heroes[d.hero].name)
		"healed":
			var r: Node3D = main.men[d.hero].rig
			pops.append({"p": main.cam.unproject_position(r.global_position + Vector3(0, 1.9, 0)), "s": "+", "t": 0.0, "c": Color(0.55, 1.0, 0.6), "z": 44})
		"ehit":
			hits.append([Time.get_ticks_msec(), d.dmg])
			var r: Node3D = main.foes[d.foe].rig
			var at := r.global_position + Vector3(0, 1.6 * r.scale.x, 0)
			if main.cam.is_position_behind(at):
				return
			var p: Vector2 = main.cam.unproject_position(at)
			var strong: bool = not d.kind in ["slash", "burn", "venom", "orb", "shard"]
			var c := (GOLD if strong else PALE) if mine else Color(0.72, 0.74, 0.8, 0.8)
			if d.kind == "venom":
				c = Color(0.6, 1.0, 0.4)
			pops.append({"p": p + Vector2(randf_range(-60, 60), randf_range(-30, 40)), "s": str(int(round(d.dmg))) + (" จากด้านหลัง" if d.kind == "back" and mine else ""), "t": 0.0, "c": c, "z": (42 if strong else 30) if mine else 20})

func dps() -> float:
	var now := Time.get_ticks_msec()
	while not hits.is_empty() and now - hits[0][0] > 5000:
		hits.pop_front()
	var o := 0.0
	for q in hits:
		o += q[1]
	return o / 5.0

func missing() -> Array:
	return Gear.ITEM.keys().filter(func(i): return not main.sv.own.has(i))

## Left-handed players get the stick on the right and the buttons on the left.
func mir(p: Vector2) -> Vector2:
	return Vector2(size.x - p.x, p.y) if main.sv.left else p

func joy_home() -> Vector2:
	return mir(Vector2(S.position.x + 140, S.end.y - 136))

func joy_clamp(p: Vector2) -> Vector2:
	p = mir(p)
	return mir(Vector2(clampf(p.x, S.position.x + JOY_R, size.x * 0.42), clampf(p.y, size.y * 0.36, S.end.y - JOY_R + 14)))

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
func pl(c: Vector2, r: float, a: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in range(0, a.size(), 2): o.append(c + Vector2(a[i], a[i + 1]) * r)
	return o
func ic(id: String, c: Vector2, r: float, col: Color) -> void:
	if id.begins_with("g_"):
		gic(id.substr(2), c, r, col)
	else:
		ic2(id, c, r, col)
func gic(id: String, c: Vector2, r: float, col: Color) -> void:
	var ln := func(a: Array, w: float) -> void: draw_polyline(pl(c, r, a), col, r * w, true)
	match id:
		"storm":
			for i in 3: icon("bolt", c + Vector2(-0.42 + 0.42 * i, 0.10 * (1 - i % 2) - 0.05) * r, r * (0.62 if i != 1 else 0.86), col)
		"spear": ln.call([-0.62, 0.62, 0.30, -0.30], 0.11); draw_colored_polygon(pl(c, r, [0.70, -0.70, 0.46, -0.10, 0.10, -0.46]), col); ln.call([-0.10, 0.56, 0.12, 0.26, 0.20, 0.44, 0.48, 0.14], 0.08)
		"tide":
			for i in 3: ln.call([-0.66, -0.26 + 0.32 * i, -0.36, -0.42 + 0.32 * i, -0.02, -0.22 + 0.32 * i, 0.32, -0.42 + 0.32 * i, 0.66, -0.26 + 0.32 * i], 0.12)
		"dash": 
			for i in 4: ln.call([-0.50, 0.36 - 0.16 * i, 0.30 - 0.10 * i, 0.10 - 0.20 * i, 0.66 - 0.14 * i, -0.20 - 0.14 * i], 0.10)
		"sand": ic2("tornado", c, r, col)
		"sun":
			draw_arc(c, r * 0.34, 0, TAU, 32, col, r * 0.10, true); draw_circle(c, r * 0.14, col, true, -1, true)
			for i in 10: var u := Vector2.from_angle(i * TAU / 10); draw_line(c + u * r * 0.48, c + u * r * (0.76 if i % 2 else 0.62), col, r * 0.09, true)
		"scarab":
			draw_colored_polygon(pl(c, r, [0, -0.30, 0.26, -0.16, 0.32, 0.20, 0.0, 0.56, -0.32, 0.20, -0.26, -0.16]), col); draw_circle(c + Vector2(0, -0.44) * r, r * 0.15, col, true, -1, true)
			for g in [-1, 1]:
				for i in 3: ln.call([0.30 * g, -0.10 + 0.22 * i, 0.58 * g, -0.26 + 0.28 * i, 0.66 * g, -0.06 + 0.30 * i], 0.07)
		"gung":
			draw_colored_polygon(pl(c, r, [0, 0.72, -0.18, 0.20, 0, 0.02, 0.18, 0.20]), col); ln.call([0, 0.10, 0, -0.72], 0.10); ln.call([-0.30, -0.06, 0, 0.06, 0.30, -0.06], 0.09); ln.call([-0.56, 0.60, -0.30, 0.72], 0.08); ln.call([0.56, 0.60, 0.30, 0.72], 0.08)
		"raven": draw_colored_polygon(pl(c, r, [-0.74, -0.34, -0.34, -0.26, -0.08, 0.02, 0.0, -0.14, 0.12, 0.0, 0.36, -0.28, 0.74, -0.38, 0.48, 0.10, 0.18, 0.24, 0.10, 0.54, 0, 0.36, -0.10, 0.54, -0.16, 0.24, -0.46, 0.12]), col)
		"smash": ic0("quake", c, r, col)
		"roar": icon("bolt", c, r * 0.95, col); draw_arc(c, r * 0.72, -0.8, 0.8, 16, col, r * 0.09, true); draw_arc(c, r * 0.72, PI - 0.8, PI + 0.8, 16, col, r * 0.09, true)
		"whirl": 
			for i in 3: draw_arc(c, r * (0.22 + 0.22 * i), i * 1.3, i * 1.3 + 4.4, 26, col, r * 0.11, true)
		"scale":
			ln.call([0, -0.62, 0, 0.60], 0.09); ln.call([-0.56, -0.40, 0.56, -0.40], 0.09); ln.call([-0.28, 0.62, 0.28, 0.62], 0.10)
			for g in [-1, 1]: ln.call([0.54 * g - 0.22, 0.10, 0.54 * g, -0.38, 0.54 * g + 0.22, 0.10], 0.05); draw_arc(c + Vector2(0.54 * g, 0.08) * r, r * 0.23, 0, PI, 16, col, r * 0.10, true)
		"rune": ln.call([-0.16, -0.66, -0.16, 0.66], 0.13); ln.call([-0.16, -0.52, 0.36, -0.16, -0.16, 0.10], 0.11); ln.call([-0.16, 0.14, 0.34, 0.52], 0.11)
		"dead", "fear":
			ic2("execute", c, r * 0.92, col)
			if id == "fear": draw_arc(c, r * 0.80, -0.7, 0.7, 14, col, r * 0.08, true); draw_arc(c, r * 0.80, PI - 0.7, PI + 0.7, 14, col, r * 0.08, true)
		"reap": draw_arc(c + Vector2(0.06, 0.20) * r, r * 0.62, PI + 0.25, TAU - 0.25, 26, col, r * 0.17, true); ln.call([0.62, -0.02, 0.10, 0.70], 0.09)
		"ghost":
			draw_colored_polygon(pl(c, r, [0, -0.60, 0.30, -0.44, 0.36, -0.06, 0.30, 0.52, 0.12, 0.30, 0.0, 0.58, -0.14, 0.30, -0.32, 0.50, -0.36, -0.06, -0.30, -0.44]), col)
			for g in [-1, 1]: draw_circle(c + Vector2(0.14 * g, -0.20) * r, r * 0.09, INK, true, -1, true)
		_: ic2(id, c, r, col)
func ic2(id: String, c: Vector2, r: float, col: Color) -> void:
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
		"p_gold": more.coin(c, r * 0.62)
		"p_res": icon("aegis", c, r * 0.95, col); ln.call([-0.20, -0.06, 0, 0.14, 0.20, -0.06], 0.09); ln.call([-0.20, -0.26, 0, -0.06, 0.20, -0.26], 0.09)
		"p_dash":
			for i in 2: ln.call([-0.50 + i * 0.44, -0.42, -0.10 + i * 0.44, 0, -0.50 + i * 0.44, 0.42], 0.15)
		_: ic0(id, c, r, col)
func ic0(id: String, c: Vector2, r: float, col: Color) -> void:
	match id:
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
func skill(id: String, c: Vector2, r: float, col: Color, name_: String, left: float, k: float) -> void:
	btn[id] = Vector3(c.x, c.y, r)
	var ok := left <= 0.0
	draw_circle(c, r, Color(INK, 0.86), true, -1, true)
	draw_circle(c, r - 5, Color(col, 0.17 if ok else 0.05), true, -1, true)
	ic("sword" if id == "super" else id, c, r * 0.80, col if ok else Color(col, 0.30))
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
	txt(c + Vector2(0, r + 18), name_, 20 if r > 46.0 else 17, Color(PALE, 1.0 if ok else 0.6), 1)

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
	film_on = ""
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
		var lord: bool = R.boss(main.fight.stage)
		txt(Vector2(size.x * 0.5, size.y * 0.77), "ด่าน %d" % main.fight.stage if not lord else "บอส: " + main.fight.foes[0].k.name, 60, Color(GOLD if not lord else Color(1.0, 0.42, 0.28), a), 1, ft, 8)
		txt(Vector2(size.x * 0.5, size.y * 0.77 + 42), "%s   ศัตรู %d ตัว   ฝ่ายเรา %d คน" % [main.arena.THEME[main.arena.place].name, main.fight.foes.size(), main.fight.heroes.size()], 26, Color(PALE, a), 1)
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
	if wait_t > 0.0:
		wait_t -= minf(dt, 0.05)
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, clampf(wait_t * 3.0, 0.0, 1.0)))
		txt(size * 0.5, "MeBlade", 84, Color(GOLD, clampf(wait_t * 3.0, 0.0, 1.0)), 1, ft, 0)
	if msg_t > 0.0:
		var a := minf(1.0, msg_t * 2.5)
		var p := Vector2(size.x * 0.5, size.y * 0.80 if m != main.M.MENU else S.position.y + 38)
		var w := fb.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_rect(Rect2(p.x - w * 0.5 - 24, p.y - 34, w + 48, 50), Color(INK, 0.90 * a))
		draw_rect(Rect2(p.x - w * 0.5 - 24, p.y - 34, w + 48, 50), Color(GOLD, 0.6 * a), false, 2.0)
		txt(p, msg, 26, Color(PALE, a), 1)

func _bars_letter() -> void:
	var h := size.y * 0.09
	draw_rect(Rect2(0, 0, size.x, h), INK)
	draw_rect(Rect2(0, size.y - h, size.x, h), INK)

func _fight(dt: float) -> void:
	var f: Fight = main.fight
	var me: Fight.Hero = f.me
	if red > 0.0 or me.hp < me.hp_max * 0.28:
		var k := maxf(red, 0.35 + 0.2 * sin(last * 0.006) if me.hp < me.hp_max * 0.28 else 0.0)
		for q in [[Vector2(0, 0), Vector2(size.x * 0.2, 0), Vector2(size.x * 0.2, size.y), Vector2(0, size.y)], [Vector2(size.x, 0), Vector2(size.x * 0.8, 0), Vector2(size.x * 0.8, size.y), Vector2(size.x, size.y)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([Color(0.65, 0.02, 0.02, 0.62 * k), Color(0.6, 0, 0, 0), Color(0.6, 0, 0, 0), Color(0.65, 0.02, 0.02, 0.62 * k)]))
	var g: Fight.Foe = f.target(me, 9.5)
	var pk := me.hp / me.hp_max
	p_lag = pk if p_lag < pk else move_toward(p_lag, pk, dt * 0.45)
	var w := minf(S.size.x * 0.34, 440.0)
	txt(S.position + Vector2(4, 24), "%s เลเวล %d" % [me.name, me.lvl], 24)
	txt(S.position + Vector2(w, 24), me.k.name, 20, me.k.col.lightened(0.3), 2)
	bar(Rect2(S.position + Vector2(0, 38), Vector2(w, 20)), pk, p_lag, Color(0.74, 0.12, 0.10))
	if me.cls == "tank":
		bar(Rect2(S.position + Vector2(0, 68), Vector2(w * 0.5, 9)), me.shield / 100.0, me.shield / 100.0, Color(0.40, 0.62, 1.0))
		txt(S.position + Vector2(w * 0.5 + 18, 79), "แรงโล่", 17)
	# how many dashes are ready
	var dx := S.position.x + w - 26.0
	for i in range(me.dashes - 1, -1, -1):
		var full: bool = i < me.dash_n
		var c := Vector2(dx, S.position.y + 74)
		draw_circle(c, 13, Color(INK, 0.8), true, -1, true)
		draw_arc(c, 12, -PI / 2, -PI / 2 + TAU * (1.0 if full else (1.0 - me.dash_cd / me.k.dash_cd if i == me.dash_n else 0.0)), 28, PALE if full else Color(PALE, 0.55), 3, true)
		for j in 2:
			draw_polyline(PackedVector2Array([c + Vector2(-5 + j * 5, -4), c + Vector2(-1 + j * 5, 0), c + Vector2(-5 + j * 5, 4)]), Color(PALE, 1.0 if full else 0.35), 2.0, true)
		dx -= 32.0
	txt(Vector2(dx + 10, S.position.y + 81), "พุ่ง", 17, PALE, 2)
	_team(f, S.position + Vector2(32, 122))
	if g:
		var ek: float = g.hp / g.hp_max
		if g.id != e_id:
			e_id = g.id
			e_lag = ek
		e_lag = ek if e_lag < ek else move_toward(e_lag, ek, dt * 0.45)
		var ex := S.end.x - w - 72
		txt(Vector2(ex + w + 6, S.position.y + 24), g.k.name, 24, PALE, 2)
		txt(Vector2(ex + 6, S.position.y + 24), ("ด่าน %d   เหลือ %d ตัว" % [f.stage, f.alive().size()]) if main.drill.is_empty() else "ห้องซ้อม", 20, GOLD)
		bar(Rect2(ex, S.position.y + 38, w, 20), ek, e_lag, g.k.col, true)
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
	# the big button is held: shield, counter stance, or strength gathered for one blow
	var z: float = [0.84, 1.0, 1.16][main.sv.bsize]
	var A := mir(Vector2(S.end.x - 92 * z, S.end.y - 92 * z))
	var col: Color = me.k.col
	var tank := me.cls == "tank"
	var pool: bool = tank or me.cls == "swift" # these run on breath, the others charge up
	var ok: bool = me.shield > (0.0 if tank else 25.0) if pool else me.hold_cd <= 0.0
	var L: Dictionary = LAY
	var place := func(k: String) -> Array:
		var q: Array = L[k]
		return [A + Vector2(-q[0] if main.sv.left else q[0], q[1]) * z, q[2] * z]
	# plain attack: one tap one cut, held down it goes on
	if L.has("attack"):
		var p: Array = place.call("attack")
		var down: bool = main.touches.values().any(func(q): return q.get("role", "") == "attack")
		btn["attack"] = Vector3(p[0].x, p[0].y, p[1])
		draw_circle(p[0], p[1], Color(INK, 0.80), true, -1, true)
		draw_circle(p[0], p[1] - 7 * z, Color(0.44, 0.09, 0.08, 1.0 if down else 0.85), true, -1, true)
		draw_arc(p[0], p[1], 0, TAU, 64, GOLD, 5, true)
		ic("orb" if me.cls == "mage" else "sword", p[0] + Vector2(0, -7) * z, p[1] * 0.70, PALE)
		txt(p[0] + Vector2(0, p[1] * 0.76), "โจมตี", int(20 * z), PALE, 1)
		p = place.call("dodge")
		var can: bool = me.dash_n > 0
		btn["dodge"] = Vector3(p[0].x, p[0].y, p[1])
		draw_circle(p[0], p[1], Color(INK, 0.84), true, -1, true)
		draw_circle(p[0], p[1] - 5, Color(0.16, 0.40, 0.34, 0.95 if can else 0.4), true, -1, true)
		draw_arc(p[0], p[1] - 1, -PI / 2, -PI / 2 + TAU * (1.0 if me.dash_n >= me.dashes else 1.0 - me.dash_cd / me.k.dash_cd), 48, Color(0.62, 0.95, 0.82), 4, true)
		ic("dodge", p[0] + Vector2(0, -6) * z, p[1] * 0.62, Color(PALE, 1.0 if can else 0.45))
		txt(p[0] + Vector2(0, p[1] * 0.70), "หลบ" + (" %d" % me.dash_n if me.dashes > 1 else ""), int(18 * z), PALE, 1)
	var H: Array = place.call("block")
	var c: Vector2 = H[0]
	var hr: float = H[1]
	btn["block"] = Vector3(c.x, c.y, hr)
	if me.blocking:
		draw_circle(c, hr * 1.2 + 6.0 * me.charge, Color(col, 0.30), true, -1, true)
	draw_circle(c, hr, Color(INK, 0.80), true, -1, true)
	draw_circle(c, hr * 0.90, Color(col.darkened(0.35 if me.blocking else 0.6), 0.92 if ok else 0.5), true, -1, true)
	draw_arc(c, hr, -PI / 2, -PI / 2 + TAU * (me.shield / 100.0 if pool else (me.charge if me.blocking else 1.0 - clampf(me.hold_cd / 0.9, 0.0, 1.0))), 64, GOLD if me.charge >= 1.0 else col.lightened(0.2), 5, true)
	ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[me.cls], c + Vector2(0, -0.11) * hr, hr * 0.70, Color(PALE, 1.0 if ok or me.blocking else 0.5))
	txt(c + Vector2(0, hr * 0.72), me.k.hold, int(clampf(hr * 0.27, 16.0, 24.0)), PALE, 1)
	for i in me.skills.size():
		var id: String = me.skills[i]
		var full_cd: float = R.SKILL[id].cd * (1.0 - me.haste)
		var p: Array = place.call("s%d" % i)
		skill(id, p[0], p[1], Folk.skill_col(id), R.SKILL[id].name, me.cd[id], minf(me.cd[id] / full_cd, 1.0))
	var up: Array = place.call("super")
	var full := me.super_m >= 100.0
	if full:
		draw_circle(up[0], up[1] + 4 * sin(last * 0.007), Color(GOLD, 0.30), true, -1, true)
	skill("super", up[0], up[1], GOLD, "ไม้ตาย", 0.0 if full else 1.0, 1.0 - me.super_m / 100.0)
	if me.relic:
		var q: Array = place.call("god")
		var gc := folk.item_col(Gear.relics(main.man(main.crew[me.id]).worn)[0])
		var on := me.god_t > 0.0
		var rdy := me.god_m >= 100.0 and not on
		var k := me.god_t / R.GOD_T if on else me.god_m / 100.0
		btn["god"] = Vector3(q[0].x, q[0].y, q[1])
		if rdy or on:
			draw_circle(q[0], q[1] + 7 + 4 * sin(last * 0.007), Color(gc, 0.30), true, -1, true)
		draw_circle(q[0], q[1], Color(INK, 0.86), true, -1, true)
		draw_circle(q[0], q[1] - 5, Color(gc, 0.35 if rdy or on else 0.08), true, -1, true)
		draw_arc(q[0], q[1] - 1, -PI / 2, -PI / 2 + TAU * k, 48, gc, 5, true)
		ic("god", q[0] + Vector2(0, -3), q[1] * 0.72, gc.lightened(0.3) if rdy or on else Color(gc, 0.45))
		if on:
			txt(q[0] + Vector2(0, 10), str(ceili(me.god_t)), int(30 * z), PALE, 1, ft, 8)
		txt(q[0] + Vector2(0, q[1] + 18), "ร่างเทพ", 17, Color(PALE, 1.0 if rdy or on else 0.6), 1)
		if rdy and g:
			main.teach("god")
	if full and g and g.st == Fight.S.IDLE:
		main.teach("super")
	elif f.stat.time > 5.0 and g and (g.tti() < 9.0 or not pool):
		main.teach("block")
	elif f.stat.time > 9.0 and f.stat.skill == 0:
		main.teach("skill")
	elif f.stat.time > 18.0 and f.heroes.size() > 1:
		main.teach("take")
	_hint(f)
	if not main.drill.is_empty():
		more.drill()
	if me.chain >= 2:
		var cp := Vector2(size.x * 0.66, size.y * 0.30)
		txt(cp, "%d" % me.chain, 66, GOLD, 1, ft, 8)
		txt(cp + Vector2(0, 30), "ฟันต่อเนื่อง", 22, PALE, 1)
	if big_t > 0.0:
		var k := clampf(big_t * 3.0, 0, 1)
		txt(Vector2(size.x * 0.5, size.y * (0.22 if main.drill.is_empty() else 0.31) - (1.0 - k) * 14), big, int(46 + 14 * smoothstep(0.75, 0.9, big_t)), Color(big_c, k), 1, ft, 8)
	for p in pops.duplicate():
		p.t += dt
		if p.t > 0.8:
			pops.erase(p)
			continue
		txt(p.p + Vector2(0, -70 * sqrt(p.t)), p.s, int(p.z * (1.0 + 0.5 * exp(-p.t * 18.0))), Color(p.c, 1.0 - smoothstep(0.45, 0.8, p.t)), 1, ft, 6)
	_streaks()

func _way(deg: float) -> Vector2:
	var v := Vector2.from_angle(deg_to_rad(deg))
	return Vector2(-v.x, v.y) if main.sv.left else v

func _chev(c0: Vector2, s: float, a: float, to := Vector2.ZERO) -> void:
	var aim: Vector2 = to if to != Vector2.ZERO else (main.joy.normalized() if main.joy.length() > 0.2 else Vector2(0, 1))
	var n := aim.orthogonal()
	for i in 3:
		var c := c0 + aim * (i * 17 - 17) * s
		draw_polyline(PackedVector2Array([c + (-aim * 8 + n * 20) * s, c + aim * 9 * s, c + (-aim * 8 - n * 20) * s]), Color(PALE, (0.45 + 0.27 * i) * a), 6.0 * s, true)

## Companions under the life bar: tap one to play as them.
func _team(f: Fight, at: Vector2) -> void:
	if f.heroes.size() < 2:
		return
	var i := 0
	for h in f.heroes:
		if h == f.me:
			continue
		var c := at + Vector2(i * 88, 0)
		var up: bool = h.alive()
		btn["take_%d" % h.id] = Vector3(c.x, c.y, 32)
		draw_circle(c, 32, Color(INK, 0.82), true, -1, true)
		draw_arc(c, 31, -PI / 2, -PI / 2 + TAU * (h.hp / h.hp_max if up else 1.0 - h.down_t / Fight.DOWN_T), 40, h.k.col if up else Color(PALE, 0.5), 5, true)
		ic({"tank": "aegis", "swift": "thrust", "mage": "bolt", "great": "sword"}[h.cls], c, 25, h.k.col.lightened(0.2) if up else Color(PALE, 0.3))
		if not up:
			txt(c + Vector2(0, 9), str(ceili(h.down_t)), 26, PALE, 1, ft, 6)
		txt(c + Vector2(0, 51), h.name, 16, Color(PALE, 1.0 if up else 0.6), 1)
		i += 1
	for h in f.heroes: # small bars over their heads
		if h != f.me and h.alive():
			var w := Vector3(h.pos.x, 2.15, h.pos.y)
			if not main.cam.is_position_behind(w):
				var p: Vector2 = main.cam.unproject_position(w)
				bar(Rect2(p.x - 32, p.y, 64, 5), h.hp / h.hp_max, h.hp / h.hp_max, h.k.col)

func _spot(f: Fight.Foe, h: float) -> Vector2:
	var at := Vector3(f.pos.x, h * f.k.size, f.pos.y)
	if main.cam.is_position_behind(at):
		return Vector2(-999, -999)
	return main.cam.unproject_position(at)

func _tag(f: Fight.Foe) -> void:
	var p := _spot(f, 2.25)
	if p.x < -900.0 or p.x < 30.0 or p.x > size.x - 30.0:
		return
	p.y = maxf(p.y, S.position.y + 110)
	# keeps clear of the portraits and the buttons
	var n: int = main.fight.heroes.size() - 1
	if n > 0 and p.y < S.position.y + 220:
		p.x = maxf(p.x, S.position.x + 88 * n + 90)
	if mir(p).x > S.end.x - 380 and p.y > S.end.y - 440:
		return
	txt(p, f.k.name, 20, PALE, 1)
	var k := f.hp / f.hp_max
	bar(Rect2(p.x - 58, p.y + 9, 116, 7), k, k, f.k.col)

func _hint(f: Fight) -> void:
	for id in atk:
		var g: Fight.Foe = f.foes[id]
		var d: Dictionary = atk[id]
		var left := g.tti()
		if left > 5.0 or g.parry_q > 0 or not (main.sv.arrow or main.lesson != ""):
			continue
		if g.tgt != f.me and not f.in_blade(g):
			continue
		if g.pos.distance_to(f.me.pos) > f.reach(g) + 1.0:
			continue
		var c := _spot(g, 1.25)
		if c.x < -900.0:
			continue
		var win: float = d.window
		var al := smoothstep(win + 0.42, win + 0.18, left)
		if d.heavy or f.me.cls == "mage":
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
		"move": s = "ลากนิ้วบนวงจอยเพื่อเดิน เข้าใกล้ศัตรูแล้วสู้ได้เลย"
		"parry": s = "ลาก 1 นิ้วตามลูกศร สวนทางดาบศัตรู เพื่อปัดป้อง"
		"red": s = "ท่านี้ปัดป้องไม่ได้ ลาก 2 นิ้วกลางจอไปทางที่จะหลบ"
		"open": s = "ศัตรูเปิดช่องแล้ว ปัดฟันสลับทิศให้ต่อเนื่อง"
		"super": s = "ไม้ตายเต็มแล้ว กดปุ่มไม้ตายตอนศัตรูอยู่ใกล้"
		"skill": s = "กดปุ่มสกิลได้ทุกเมื่อที่ปุ่มสว่าง"
		"god": s = "พลังเทพเต็มแล้ว กดปุ่มร่างเทพ สกิลจะเปลี่ยนไป 20 วินาที"
		"block": s = "ปุ่ม%s: " % f.me.k.hold + f.me.k.hold_txt
		"take": s = "แตะรูปเพื่อนใต้แถบเลือด เพื่อสลับไปเล่นตัวนั้น"
	if s != "":
		var z := 28
		var w := fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
		var y := size.y * 0.735
		var x := size.x * 0.46
		draw_rect(Rect2(x - w * 0.5 - 26, y - 37, w + 52, 56), Color(INK, 0.84))
		draw_rect(Rect2(x - w * 0.5 - 26, y - 37, 5, 56), GOLD)
		txt(Vector2(x, y), s, z, PALE, 1, fb, 0)

func _streaks() -> void:
	if not mark.is_empty():
		var u := (last - int(mark[2])) / 380.0
		if u > 1.0:
			mark = []
		else:
			_chev(mark[0] + mark[1] * (30.0 + 90.0 * sqrt(maxf(u, 0.0))), 1.9, (1.0 - u) * (1.0 if mark[3] else 0.35), mark[1])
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
	var x := S.position.x + 44
	if page in ["team", "make", "gear", "skills"]:
		folk.call(page)
		return
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.62, 0), Vector2(size.x * 0.62, size.y), Vector2(0, size.y)]), PackedColorArray([Color(INK, 0.88), Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.88)]))
	if page in ["shop", "forge", "goals", "settings", "admin"]:
		veil(0.62)
		more.call(page)
		return
	if page != "":
		veil(0.62)
		call("_page_" + page, x)
		button("back", Rect2(S.end.x - 220, S.end.y - 78, 200, 64), "กลับ", true)
		return
	txt(Vector2(x, size.y * 0.29), "MeBlade", 104, GOLD, 0, ft, 10)
	txt(Vector2(x + 4, size.y * 0.29 + 48), "ดาบเหนือเมฆ", 34, PALE, 0, ft)
	var sv: Dictionary = main.sv
	txt(Vector2(x + 4, size.y * 0.29 + 98), "%s เลเวล %d   ชนะ %d ครั้ง" % [main.man(sv.lead).name, main.man(sv.lead).lvl, sv.wins], 23, Color(PALE, 0.85))
	more.gold(Vector2(x + 4, size.y * 0.29 + 134), sv.gold, 28, 0)
	var y := size.y * 0.52
	button("play", Rect2(x, y, 524, 84), "จัดทีมเข้าด่าน %d" % sv.stage, true, 32)
	var i := 0
	for q in [["gear", "อุปกรณ์"], ["skills", "สมุดสกิล"], ["shop", "ร้านค้า"], ["forge", "ตีบวก"], ["goals", "ภารกิจ"], ["drill", "ห้องซ้อม"]]:
		button(q[0], Rect2(x + (i % 3) * 178, y + 96 + (i / 3) * 72, 168, 62), q[1], false, 25)
		i += 1
	_dot(Vector2(x + 162, y + 102), not sv.fresh.is_empty())
	_dot(Vector2(x + 162 + 178, y + 174), Goals.any(sv))
	button("settings", Rect2(x, y + 240, 168, 50), "ตั้งค่า", false, 22)
	button("help", Rect2(x + 178, y + 240, 168, 50), "วิธีเล่น", false, 22)

func _dot(c: Vector2, on: bool) -> void:
	if on:
		draw_circle(c, 9, Color(0.90, 0.22, 0.16), true, -1, true)
		draw_arc(c, 9, 0, TAU, 24, PALE, 2, true)

func pic(id: String) -> Texture2D:
	if not pics.has(id):
		pics[id] = load("res://assets/icons/%s.png" % id)
	return pics[id]

## One square with a picture: rarity on the rim, how strong it has grown, whether it is worn.
func slot_box(id: String, r: Rect2, lvl: int, worn: bool, on: bool, none := "ยังไม่มี") -> void:
	var c: Color = Folk.item_col(id)
	var own := lvl >= 0
	var god := Gear.RELIC.has(id)
	var few := r.size.x < 130.0
	draw_rect(r, Color(INK, 0.90))
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(c, 0.12 if god else 0.04), Color(c, 0.12 if god else 0.04), Color(c, 0.45 if god and own else (0.30 if own else 0.08)), Color(c, 0.45 if god and own else (0.30 if own else 0.08))]))
	var z := minf(r.size.x, r.size.y) - (8.0 if few else 14.0)
	draw_texture_rect(pic(id), Rect2(r.get_center() - Vector2(z, z) * 0.5, Vector2(z, z)), false, Color.WHITE if own else (Color(0.34, 0.34, 0.40, 0.9) if none != "" else Color(0.62, 0.62, 0.68, 0.95)))
	draw_rect(r.grow(-1), PALE if on else Color(c, 0.60 if own else 0.25), false, 4.0 if on else 2.0)
	if own and lvl > 0:
		txt(Vector2(r.end.x - 8, r.position.y + 22), "+%d" % lvl, 17 if few else 21, Gear.shine(lvl)[0].lightened(0.35) if lvl >= 4 else GOLD, 2, ft, 6)
	if not own and none != "":
		txt(Vector2(r.get_center().x, r.end.y - 9), none, 13 if few else 17, Color(PALE, 0.8), 1)
	if worn:
		var q := Rect2(r.position.x + 4, r.position.y + 4, 40 if few else 46, 20 if few else 24)
		draw_rect(q, Color(0.16, 0.40, 0.22, 0.95))
		txt(q.position + Vector2(q.size.x * 0.5, 15 if few else 18), "ใส่อยู่", 13 if few else 15, PALE, 1, fb, 0)

func _page_help(x: float) -> void:
	txt(Vector2(x, S.position.y + 66), "วิธีเล่น", 52, GOLD, 0, ft)
	var i := 0
	for q in [["เดิน", "ลากนิ้วบนวงจอย เข้าใกล้ศัตรูแล้วสู้ได้เลย"], ["โจมตี", "กดปุ่มโจมตีมุมขวาล่าง กดค้างฟันต่อเนื่อง หรือลาก 1 นิ้วกลางจอ"], ["หลบ", "กดปุ่มหลบ พุ่งไปทางที่ดันจอย หรือลาก 2 นิ้วกลางจอ"], ["ปัดป้อง", "ลาก 1 นิ้วสวนทางดาบ ยิ่งใกล้โดนตัวยิ่งได้ผลมาก (นักเวททำไม่ได้)"], ["ปุ่มกัน", "กดค้าง: แทงค์ยกโล่ โจมตีเร็วตั้งท่าสวน นักเวทชาร์จเวท ดาบใหญ่ง้างดาบ"], ["คลาส", "มาจากอาวุธที่ถือ เปลี่ยนอาวุธก็เปลี่ยนคลาส ชุดและสกิลใช้ข้ามสายได้"], ["สกิล", "เรียนในสมุดสกิล แล้ววาง 4 ช่อง กับสกิลติดตัวอีก 2 ช่อง"], ["ร่างเทพ", "ใส่ของเทพ สู้จนพลังเต็มแล้วกด ได้เกราะและสกิลของเทพ 20 วินาที"], ["เลเวล", "ขึ้นเลเวลได้ 3 แต้ม แจกค่าสถานะได้ในหน้าอุปกรณ์"], ["เพื่อน", "สู้เองอัตโนมัติ แตะรูปใต้แถบเลือดเพื่อสลับไปเล่นตัวนั้น"]]:
		var y := S.position.y + 116 + i * 49
		txt(Vector2(x, y), q[0], 27, GOLD)
		txt(Vector2(x + 140, y), q[1], 24, PALE)
		i += 1

func _page_credits(x: float) -> void:
	txt(Vector2(x, S.position.y + 66), "เครดิต", 52, GOLD, 0, ft)
	var i := 0
	for s in ["ตัวละคร ฉาก ภาพ และเสียง สร้างขึ้นใหม่สำหรับเกมนี้", "ท่าทาง: Universal Animation Library 1 และ 2 โดย Quaternius (CC0)", "โครงร่างกายพื้นฐาน: MakeHuman (CC0)", "สร้างด้วย Godot Engine (สัญญาอนุญาต MIT)", "Copyright (c) 2014-present Godot Engine contributors", "Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur", "ฟอนต์ Chonburi และ Trirong โดย Cadson Demak (OFL 1.1)"]:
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
	var y := size.y * 0.155
	txt(Vector2(c, y), "ชัยชนะ" if r.won else "ดาบหลุดมือ", 76, GOLD if r.won else Color(0.95, 0.42, 0.32), 1, ft, 10)
	txt(Vector2(c, y + 48), "สนามเงียบลงแล้ว แต่ศัตรูด่านต่อไปแข็งแกร่งกว่าเดิม" if r.won else "ลองเปลี่ยนสกิลหรือของที่ใส่ แล้วสู้ใหม่อีกครั้ง", 26, PALE, 1)
	var st: Dictionary = r.stat
	var i := 0
	for q in [["ปัดป้อง", str(st.parry)], ["สมบูรณ์แบบ", str(st.perfect)], ["หลบ", str(st.dodge)], ["ฟันต่อเนื่อง", str(st.best)], ["เวลา", "%d:%02d" % [int(st.time) / 60, int(st.time) % 60]]]:
		var x := c + (i - 2) * 170.0
		txt(Vector2(x, y + 142), q[1], 46, PALE, 1, ft)
		txt(Vector2(x, y + 176), q[0], 22, GOLD, 1)
		i += 1
	var lead: Dictionary = main.man(main.sv.lead)
	var k: float = float(lead.xp) / main.need(lead.lvl)
	var f: String = r.get("find", "")
	var bx := c - 250 if f == "" else c - 390
	txt(Vector2(bx, y + 246), "%s เลเวล %d" % [lead.name, lead.lvl], 24)
	var bw := 500.0 if f == "" else 370.0
	txt(Vector2(bx + bw, y + 246), "+%d ประสบการณ์" % r.xp, 19, GOLD, 2)
	bar(Rect2(bx, y + 262, bw, 14), k, k, Color(0.45, 0.70, 1.0))
	more.gold(Vector2(bx, y + 316), r.gold, 28, 0)
	txt(Vector2(bx + bw, y + 314), "มีอยู่ %s" % Gear.money(main.sv.gold), 20, Color(PALE, 0.75), 2)
	if r.up > 0:
		txt(Vector2(bx + bw * 0.5, y + 352), "เลเวลเพิ่ม ได้แต้มสถานะ แจกได้ในหน้าอุปกรณ์", 23, Color(0.65, 0.85, 1.0), 1)
	if r.get("page", "") != "":
		txt(Vector2(c, y + 380), "ได้หน้าสมุดสกิล: %s" % R.SKILL[r.page].name, 22, GOLD, 1)
	if f != "":
		var it: Array = Gear.ITEM[f]
		var tc: Color = Folk.item_col(f)
		var u := clampf((main.mt - 2.3) * 2.6, 0.0, 1.0)
		if u > 0.0:
			var m := 1.0 + 0.5 * pow(1.0 - u, 3.0)
			var q := Rect2(Vector2(c + 85, y + 289) - Vector2(76, 76) * m, Vector2(152, 152) * m)
			draw_circle(q.get_center(), 150.0 * u, Color(tc, 0.10 * u), true, -1, true)
			btn["found"] = Rect2(q.position, Vector2(c + 400 - q.position.x, q.size.y))
			slot_box(f, q, main.sv.own.get(f, 0), false, true)
			txt(Vector2(c + 180, y + 242), "ได้ของใหม่" if r.spare == 0 else "มีแล้ว ขายได้ %s" % Gear.money(r.spare), 21, PALE)
			txt(Vector2(c + 180, y + 278), it[3], 31, tc, 0, ft)
			var ln: Array = Gear.lines(f, main.sv.own.get(f, 0))
			txt(Vector2(c + 180, y + 312), ln[0], 21, PALE)
			txt(Vector2(c + 180, y + 344), "แตะเพื่อดูและสวมใส่", 19, GOLD)
	if not r.won:
		var q := Rect2(c - 390, y + 384, 788, 60)
		button("revive", q, "", true)
		txt(q.position + Vector2(26, 40), "ฟื้นทั้งทีม สู้ต่อจากเดิม", 26, PALE, 0, fb, 0)
		more.gold(Vector2(q.end.x - 26, q.position.y + 40), main.revive_cost(), 26, 2, PALE)
		y += 54
	button("again", Rect2(c - 390, y + 404, 340, 76), "เริ่มด่าน %d" % main.sv.stage if r.won else "สู้อีกครั้ง", r.won, 28)
	button("team", Rect2(c - 36, y + 404, 210, 76), "จัดทีม", false, 26)
	button("menu", Rect2(c + 188, y + 404, 210, 76), "หน้าแรก", false, 26)
