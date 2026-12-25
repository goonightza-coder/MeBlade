extends RefCounted
## The pages about people: the four, making one, what they wear, which skill lies under which finger. Draws through the hud.
const R = preload("res://scripts/roster.gd")
const Gear = preload("res://scripts/gear.gd")
const Figs = preload("res://scripts/figs.gd")
const GOLD := Color(0.93, 0.76, 0.46)
const INK := Color(0.055, 0.04, 0.055)
const PALE := Color(0.96, 0.92, 0.85)
const GOOD := Color(0.55, 0.95, 0.60)
const BAD := Color(1.0, 0.50, 0.40)
const LINE := {"tank": "แทงค์", "swift": "โจมตีเร็ว", "mage": "นักเวท", "great": "ดาบใหญ่", "god": "ของเทพ", "all": "ติดตัว"}
const NAMES := {"f": ["อาเรีย", "ไลรา", "มีรา", "เซเรน", "นาเดีย", "ฟิโอนา", "อิซลา", "รูนา"], "m": ["เคล", "ดอร์น", "ไคโร", "เอเดน", "ธอร์เวน", "ราฟาเอล", "ซีออน", "ลูคาน"]}
const SLIDE := {"eye": ["ตา", "เล็ก", "โต"], "tilt": ["หางตา", "ตก", "ชี้"], "brow": ["คิ้ว", "ต่ำ", "สูง"], "nose": ["จมูก", "แคบ", "กว้าง"], "bridge": ["สันจมูก", "ต่ำ", "สูง"], "mouth": ["ปาก", "เล็ก", "ใหญ่"], "jaw": ["คาง", "เรียว", "กว้าง"], "tall": ["ส่วนสูง", "เตี้ย", "สูง"], "wide": ["รูปร่าง", "เพรียว", "หนา"]}
var h # the hud
var track := {} # slider -> [x0, x1]
var faces := {}

func sv() -> Dictionary: return h.main.sv
func man(i: int) -> Dictionary: return h.main.man(i)
static func col_of(line: String) -> Color:
	return R.CLASS[line].col if R.CLASS.has(line) else (Color(1.0, 0.50, 0.32) if line == "god" else GOLD)
static func skill_col(id: String) -> Color:
	if id.begins_with("g_"):
		return R.GOD[Gear.RELIC[Gear.lender(id)][0]][1]
	return col_of(R.line(id)).lightened(0.12)
static func item_col(id: String) -> Color:
	return R.GOD[Gear.RELIC[id][0]][1] if Gear.RELIC.has(id) else Gear.TIER[Gear.tier(id)][1]

func face_pic(who: String) -> Texture2D:
	if not faces.has(who):
		faces[who] = load("res://assets/icons/face_%s.png" % who)
	return faces[who]

func badge(c: String, p: Vector2, r: float) -> void:
	h.draw_circle(p, r, Color(INK, 0.9), true, -1, true)
	h.draw_circle(p, r - 3, R.CLASS[c].col.darkened(0.55), true, -1, true)
	h.draw_arc(p, r, 0, TAU, 40, R.CLASS[c].col, 3, true)
	h.ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[c], p, r * 0.66, PALE)

func orb(id: String, c: Vector2, r: float, on := true) -> void:
	var col := skill_col(id)
	h.draw_circle(c, r, Color(INK, 0.92), true, -1, true)
	h.draw_circle(c, r - 4, Color(col, 0.20 if on else 0.05), true, -1, true)
	h.draw_arc(c, r - 1, 0, TAU, 48, Color(col, 1.0 if on else 0.35), 3, true)
	h.ic(id, c, r * 0.76, Color(col, 1.0 if on else 0.4))

func grad(r: Rect2, c: Color, k := 0.30) -> void:
	h.draw_rect(r, Color(INK, 0.92))
	h.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(c, 0.03), Color(c, 0.03), Color(c, k), Color(c, k)]))

## Whose page it is: the pictures of everyone, a tap changes the person.
func heads(x: float, y: float, z: float, down := true) -> void:
	for i in sv().heroes.size():
		var r := Rect2(x + (0.0 if down else i * (z + 8)), y + (i * (z + 8) if down else 0.0), z, z)
		h.btn["wh_%d" % i] = r
		h.draw_rect(r, Color(INK, 0.9))
		h.draw_texture_rect(face_pic(man(i).who), r.grow(-2), false, Color.WHITE if i == h.who else Color(0.6, 0.6, 0.62))
		h.draw_rect(r.grow(-1), GOLD if i == h.who else Color(PALE, 0.25), false, 4.0 if i == h.who else 1.5)
		h.draw_rect(Rect2(r.position.x, r.end.y - 20, z, 20), Color(INK, 0.72))
		h.txt(Vector2(r.get_center().x, r.end.y - 5), man(i).name, 14, PALE, 1, h.fb, 0)

# ---------------------------------------------------------------- the four
func card(i: int) -> Rect2:
	var w := minf(350.0, (h.S.size.x - 48) / 4.0)
	return Rect2(h.size.x * 0.5 + (i - 2) * (w + 16) + 8, h.S.end.y - 268, w, 184)

func card_x(i: int) -> float:
	h.S = h.safe()
	return card(i).get_center().x

func team() -> void:
	var S: Rect2 = h.S
	var s: Dictionary = sv()
	var size: Vector2 = h.size
	h.draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.45), Vector2(size.x, size.y * 0.45), size, Vector2(0, size.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0), Color(INK, 0.96), Color(INK, 0.96)]))
	h.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 120), Vector2(0, 120)]), PackedColorArray([Color(INK, 0.75), Color(INK, 0.75), Color(INK, 0), Color(INK, 0)]))
	var lord: bool = R.boss(s.stage)
	h.txt(Vector2(size.x * 0.5, S.position.y + 38), ("ด่าน %d" % s.stage) + ("  บอส" if lord else ""), 42, Color(1.0, 0.45, 0.30) if lord else GOLD, 1, h.ft, 10)
	var sx := size.x * 0.5
	for q in [["stage_dn5", -314, "-5"], ["stage_dn", -246, "-"], ["stage_up", 192, "+"], ["stage_up5", 260, "+5"]]:
		if (s.stage > 1) if q[1] < 0 else (s.stage < s.foe):
			h.button(q[0], Rect2(sx + q[1], S.position.y - 2, 54, 50), q[2], false, 26)
	h.txt(Vector2(size.x * 0.5, S.position.y + 68), "%s   เปิดถึงด่าน %d" % [h.main.arena.THEME[R.place(s.stage)].name, s.foe], 21, PALE, 1)
	h.button("back", Rect2(S.position.x, S.position.y, 130, 54), "กลับ", false, 24)
	h.button("skills", Rect2(S.end.x - 150, S.position.y, 150, 54), "สกิล", false, 23)
	h.button("gear", Rect2(S.end.x - 312, S.position.y, 150, 54), "อุปกรณ์", false, 23)
	h._dot(Vector2(S.end.x - 168, S.position.y + 8), not s.fresh.is_empty())
	for i in 4:
		var r := card(i)
		if i >= s.heroes.size():
			h.draw_rect(r, Color(INK, 0.72))
			h.draw_rect(r.grow(-1), Color(GOLD, 0.25), false, 2.0)
			if i == s.heroes.size():
				h.txt(Vector2(r.get_center().x, r.position.y + 70), "ช่องว่าง", 24, Color(PALE, 0.6), 1)
				h.button("make_%d" % i, Rect2(r.position + Vector2(20, 96), Vector2(r.size.x - 40, 60)), "สร้างตัวละคร", true, 24)
			continue
		var p := man(i)
		var c: String = Gear.cls(p.worn)
		var k: Color = R.CLASS[c].col
		var lead: bool = s.lead == i
		var go: bool = i in s.mates
		h.draw_rect(r, Color(INK, 0.84))
		h.draw_rect(r.grow(-1), Color(k, 1.0 if lead else (0.8 if go else 0.3)), false, 4.0 if lead else 2.0)
		h.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(k, 1.0 if lead or go else 0.4))
		h.txt(r.position + Vector2(16, 42), p.name, 29, PALE, 0, h.ft, 0)
		h.txt(Vector2(r.end.x - 14, r.position.y + 40), "เลเวล %d" % p.lvl, 21, GOLD, 2, h.fb, 0)
		badge(c, r.position + Vector2(34, 72), 18)
		h.txt(r.position + Vector2(60, 79), R.CLASS[c].name, 21, k.lightened(0.3), 0, h.fb, 0)
		h.txt(Vector2(r.end.x - 14, r.position.y + 78), "พลังรวม %s" % Gear.money(Gear.power(p, s.own, s.book)), 18, PALE, 2, h.fb, 0)
		var x: float = float(p.xp) / h.main.need(p.lvl)
		h.bar(Rect2(r.position + Vector2(16, 97), Vector2(r.size.x - 40, 7)), x, x, Color(0.45, 0.70, 1.0))
		var q := Rect2(r.position.x + 10, r.end.y - 60, r.size.x - 80, 50)
		if lead:
			h.draw_rect(q, Color(k.darkened(0.45), 0.9))
			h.txt(q.get_center() + Vector2(0, 8), "ตัวที่เราเล่น", 22, PALE, 1, h.fb, 0)
		else:
			h.button("lead_%d" % i, Rect2(q.position, Vector2(q.size.x * 0.5 - 4, 50)), "เล่นตัวนี้", false, 19)
			h.button("mate_%d" % i, Rect2(q.position + Vector2(q.size.x * 0.5 + 4, 0), Vector2(q.size.x * 0.5 - 4, 50)), "ไปด้วย" if go else "พาไปช่วย", go, 19)
		h.button("edit_%d" % i, Rect2(r.end.x - 62, r.end.y - 60, 52, 50), "แก้", false, 19)
	var y := S.end.y - 66
	var x := card(0).position.x
	h.txt(Vector2(x, y + 42), "จำนวนศัตรู", 25, PALE)
	for n in range(1, 6):
		h.button("crowd_%d" % n, Rect2(x + 146 + (n - 1) * 70, y, 60, 62), str(n), s.crowd == n, 30)
	h.button("diff", Rect2(x + 146 + 5 * 70 + 14, y, 230, 62), "ความยาก: " + ["ง่าย", "ปกติ", "ยาก"][s.diff], false, 23)
	var e := card(3).end.x
	var gx := x + 146 + 5 * 70 + 14 + 230 + 18
	h.button("go", Rect2(maxf(gx, e - 360), y - 4, e - maxf(gx, e - 360), 70), "เริ่มสู้", true, 30)

# ---------------------------------------------------------------- making a person
func sex() -> String: return Figs.WHO[h.draft.who][0]

func swatches(x: float, y: float, name_: String, key: String, cols: Array, on: int) -> void:
	h.txt(Vector2(x, y + 7), name_, 20, GOLD)
	for i in cols.size():
		var c := Vector2(x + 82 + i * 45, y)
		h.btn["%s%d" % [key, i]] = Vector3(c.x, c.y, 22)
		h.draw_circle(c, 18, Color(INK, 0.9), true, -1, true)
		h.draw_circle(c, 15.5, cols[i], true, -1, true)
		if i == on:
			h.draw_arc(c, 20.5, 0, TAU, 32, GOLD, 3.5, true)

func make() -> void:
	var S: Rect2 = h.S
	var d: Dictionary = h.draft
	var M = h.main
	if not sv().heroes.is_empty():
		h.button("back", Rect2(S.position.x, S.position.y, 130, 54), "กลับ", false, 24)
	h.txt(Vector2(S.position.x + 152, S.position.y + 42), "สร้างตัวละคร" if h.draft_i >= sv().heroes.size() else "แก้หน้าตา", 40, GOLD, 0, h.ft, 10)
	h.txt(Vector2(S.position.x + 172 + h.ft.get_string_size("สร้างตัวละคร", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, S.position.y + 38), "ช่อง %d จาก 4" % (h.draft_i + 1), 20, PALE)
	var W := 424.0
	var x := S.position.x
	var y := S.position.y + 70
	h.more.box(Rect2(x, y, W, S.end.y - y))
	h.button("msex_f", Rect2(x + 14, y + 14, W / 2 - 20, 54), "หญิง", sex() == "f", 25)
	h.button("msex_m", Rect2(x + W / 2 + 6, y + 14, W / 2 - 20, 54), "ชาย", sex() == "m", 25)
	h.txt(Vector2(x + 16, y + 100), "หน้าตาและทรงผม", 21, GOLD)
	var L := Figs.WHO.keys().filter(func(w): return Figs.WHO[w][0] == sex())
	var z := (W - 28 - 4 * 8) / 5.0
	for i in L.size():
		var r := Rect2(x + 14 + i * (z + 8), y + 112, z, z * 1.55)
		h.btn["mf_" + L[i]] = r
		h.draw_rect(r, Color(0.05, 0.10, 0.22))
		var t := face_pic(L[i])
		h.draw_texture_rect_region(t, r, Rect2(t.get_width() * 0.177, 0, t.get_width() * 0.645, t.get_height()))
		h.draw_rect(r, GOLD if d.who == L[i] else Color(PALE, 0.28), false, 4.0 if d.who == L[i] else 1.5)
	var y2 := y + 112 + z * 1.55 + 34
	swatches(x + 16, y2, "สีผม", "mh_", M.HAIR.map(func(q): return q[1].lerp(q[0], 0.35).lightened(0.05)), d.hc)
	swatches(x + 16, y2 + 50, "สีตา", "mi_", M.IRIS, d.iris)
	swatches(x + 16, y2 + 100, "สีผิว", "ms_", M.SKIN.map(func(q): return q.lightened(0.08)), d.skin)
	h.txt(Vector2(x + 16, y2 + 152), "อาวุธแรก เปลี่ยนทีหลังได้เสมอ" if h.draft_i >= sv().heroes.size() else "คลาสมาจากอาวุธที่ใส่", 19, GOLD)
	if h.draft_i >= sv().heroes.size():
		var bw := (W - 28 - 24) / 4.0
		for i in 4:
			var c: String = R.ORDER[i]
			var r := Rect2(x + 14 + i * (bw + 8), y2 + 164, bw, minf(92.0, S.end.y - y2 - 176))
			var on: bool = Gear.cls(d.worn) == c
			h.btn["mc_" + c] = r
			h.draw_rect(r, Color(R.CLASS[c].col.darkened(0.6), 0.95) if on else Color(INK, 0.9))
			h.draw_rect(r.grow(-1), Color(R.CLASS[c].col, 1.0 if on else 0.35), false, 3.0 if on else 1.5)
			h.draw_texture_rect(h.pic(c + "_w_c"), Rect2(r.get_center() - Vector2(32, 42), Vector2(64, 64)), false)
			h.txt(Vector2(r.get_center().x, r.end.y - 8), R.CLASS[c].name, 16, PALE, 1, h.fb, 0)
	x = S.end.x - W
	h.more.box(Rect2(x, y, W, S.end.y - y - 86))
	h.txt(Vector2(x + 18, y + 40), "ชื่อ", 21, GOLD)
	var nr := Rect2(x + 66, y + 12, W - 150, 44)
	h.btn["m_name"] = nr
	h.draw_rect(nr, Color(PALE, 0.10))
	h.draw_rect(nr, Color(GOLD, 0.6), false, 2.0)
	h.name_box(nr)
	h.button("m_dice", Rect2(nr.end.x + 8, y + 12, 62, 44), "สุ่ม", false, 19)
	h.txt(Vector2(x + 18, y + 88), "ปรับเอง  ลากที่ปุ่มกลม", 20, GOLD)
	var i := 0
	var step := minf(46.0, (S.end.y - y - 86 - 104) / 9.0)
	for k in M.SLIDES:
		var q: Array = SLIDE[k]
		var yy := y + 122 + i * step
		var v: float = d[k] if k in ["tall", "wide"] else d.m.get(k, 0.0)
		h.txt(Vector2(x + 18, yy + 6), q[0], 20)
		h.txt(Vector2(x + 112, yy + 5), q[1], 15, Color(PALE, 0.6))
		h.txt(Vector2(x + W - 16, yy + 5), q[2], 15, Color(PALE, 0.6), 2)
		var x0 := x + 164
		var x1 := x + W - 70
		track[k] = [x0, x1]
		h.btn["sl_" + k] = Rect2(x0 - 22, yy - step * 0.5, x1 - x0 + 44, step)
		var kx := lerpf(x0, x1, (v + 1.0) * 0.5)
		h.draw_line(Vector2(x0, yy), Vector2(x1, yy), Color(PALE, 0.25), 6, true)
		h.draw_line(Vector2((x0 + x1) * 0.5, yy), Vector2(kx, yy), GOLD, 6, true)
		h.draw_circle(Vector2(kx, yy), 13, PALE, true, -1, true)
		h.draw_arc(Vector2(kx, yy), 13, 0, TAU, 24, GOLD, 3, true)
		i += 1
	h.button("m_body", Rect2(h.size.x * 0.5 - 100, S.end.y - 58, 200, 54), "ดูใกล้" if h.m_body else "ดูเต็มตัว", false, 22)
	h.button("m_rnd", Rect2(x, S.end.y - 72, 130, 72), "สุ่มหน้า", false, 24)
	h.button("m_ok", Rect2(x + 142, S.end.y - 72, W - 142, 72), "สร้างตัวละคร" if h.draft_i >= sv().heroes.size() else "บันทึก", true, 28)

## A finger on a slider.
func slide(k: String, px: float, done: bool) -> void:
	var t: Array = track.get(k, [0.0, 1.0])
	var v := clampf((px - t[0]) / (t[1] - t[0]), 0.0, 1.0) * 2.0 - 1.0
	if absf(v) < 0.07:
		v = 0.0
	v = snappedf(v, 0.02)
	if k in ["tall", "wide"]:
		h.draft[k] = v
	else:
		h.draft.m[k] = v
	h.main.dress(h.draft_i)
	if done:
		h.main.play("tap", -10.0)

func dice() -> void:
	var d: Dictionary = h.draft
	for k in h.main.SLIDES:
		var v := snappedf(clampf(randfn(0.0, 0.42), -1.0, 1.0), 0.02)
		if k in ["tall", "wide"]:
			d[k] = v
		else:
			d.m[k] = v
	var L := Figs.WHO.keys().filter(func(w): return Figs.WHO[w][0] == sex())
	d.who = L[randi() % L.size()]
	d.hc = randi_range(-1, 6)
	d.iris = randi_range(-1, 6)
	d.skin = randi_range(-1, 5)

# ---------------------------------------------------------------- what they wear
const LEAF := 12
func leaf_of(id: String) -> int:
	return shelf(Gear.ITEM[id][0]).find(id) / LEAF

## Things for one place: what one has first, the best on top.
func shelf(slot: String) -> Array:
	var rank := {"g": 0, "n": 1, "l": 2, "r": 3, "c": 4}
	var L := Gear.of(slot)
	var own: Dictionary = sv().own
	L.sort_custom(func(a, b):
		var x := [0 if own.has(a) else 1, rank[Gear.tier(a)], Gear.ITEM.keys().find(a)]
		var y := [0 if own.has(b) else 1, rank[Gear.tier(b)], Gear.ITEM.keys().find(b)]
		return x < y)
	return L

func gear() -> void:
	var S: Rect2 = h.S
	var s: Dictionary = sv()
	var size: Vector2 = h.size
	var p := man(h.who)
	var worn: Dictionary = p.worn
	var c: String = Gear.cls(worn)
	var X := size.x * 0.52
	var W := S.end.x - X
	h.draw_polygon(PackedVector2Array([Vector2(X - 90, 0), Vector2(X - 14, 0), Vector2(X - 14, size.y), Vector2(X - 90, size.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0.90), Color(INK, 0.90), Color(INK, 0)]))
	h.draw_rect(Rect2(X - 14, 0, size.x - X + 14, size.y), Color(INK, 0.90))
	h.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(300, 0), Vector2(300, size.y), Vector2(0, size.y)]), PackedColorArray([Color(INK, 0.82), Color(INK, 0), Color(INK, 0), Color(INK, 0.82)]))
	h.button("back", Rect2(S.position.x, S.position.y, 110, 50), "กลับ", false, 23)
	badge(c, Vector2(S.position.x + 142, S.position.y + 26), 21)
	h.txt(Vector2(S.position.x + 172, S.position.y + 36), p.name, 30, GOLD, 0, h.ft, 8)
	h.txt(Vector2(S.position.x + 184 + h.ft.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x, S.position.y + 34), "%s เลเวล %d" % [R.CLASS[c].name, p.lvl], 19, PALE)
	heads(S.position.x, S.position.y + 66, 62)
	# attributes
	var y := S.position.y + 66 + 4 * 70 + 14
	var sum := Gear.sum(p, s.own, s.book)
	h.txt(Vector2(S.position.x, y + 16), "ค่าสถานะ", 20, GOLD)
	if p.pts > 0:
		h.txt(Vector2(S.position.x + 336, y + 16), "แต้มเหลือ %d" % p.pts, 19, GOOD, 2)
	var step := minf(41.0, (S.end.y - y - 86) / 5.0)
	var i := 0
	for a in Gear.ATTR:
		var r := Rect2(S.position.x, y + 26 + i * step, 336, step - 4)
		h.draw_rect(r, Color(INK, 0.72))
		h.txt(r.position + Vector2(8, step * 0.5 + 5), Gear.ATTR[a][0], 19)
		h.txt(r.position + Vector2(70, step * 0.5 + 4), Gear.ATTR[a][1], 15, Color(PALE, 0.75))
		h.txt(Vector2(r.end.x - 46, r.position.y + step * 0.5 + 6), str(p.st[a]), 22, PALE, 2, h.ft)
		if p.pts > 0:
			h.button("at_" + a, Rect2(r.end.x - 40, r.position.y + 2, 38, step - 8), "+", true, 22)
		i += 1
	if p.pts > 0:
		h.button("at_auto", Rect2(S.position.x, S.end.y - 48, 142, 46), "แจกให้อัตโนมัติ", false, 16)
	h.button("at_zero", Rect2(S.position.x + 150, S.end.y - 48, 142, 46), "เริ่มแจกใหม่", false, 16)
	h.txt(Vector2(X - 104, S.position.y + 34), "พลังรวม %s" % Gear.money(Gear.power(p, s.own, s.book)), 20, GOLD, 2)
	# the shape of the god things
	var rel := Gear.relics(worn)
	var bx := S.position.x + 352
	if not rel.is_empty() or (h.main.trial != "" and Gear.RELIC.has(h.main.trial)):
		h.button("g_shape", Rect2(bx, S.end.y - 58, 208, 56), "ดูร่างปกติ" if h.g_god else "ลองกลายร่าง", not h.g_god, 22)
	if h.g_god and rel.size() > 0:
		for j in rel.size():
			h.txt(Vector2(bx, S.position.y + 78 + j * 24), "%s: %s" % [Gear.ITEM[rel[j]][3], Gear.RELIC[rel[j]][3]], 16, item_col(rel[j]))
	# the places
	var tabs := Gear.slots(worn)
	var tw := (W - (tabs.size() - 1) * 6.0) / tabs.size()
	for j in tabs.size():
		var t: String = tabs[j]
		var r := Rect2(X + j * (tw + 6), S.position.y, tw, 50)
		h.button("gs_" + t, r, Gear.SLOTS[t], t == h.g_slot, 21)
		h._dot(Vector2(r.end.x - 6, r.position.y + 6), s.fresh.any(func(id): return Gear.ITEM[id][0] == t))
	var L := shelf(h.g_slot)
	var have := Gear.worn_list(worn)
	var leaves := ceili(L.size() / float(LEAF))
	h.g_leaf = clampi(h.g_leaf, 0, leaves - 1)
	var cols := 6
	var g := 8.0
	var bw := (W - (cols - 1) * g) / cols
	var bh := minf(bw, 104.0)
	y = S.position.y + 60
	for j in mini(LEAF, L.size() - h.g_leaf * LEAF):
		var id: String = L[h.g_leaf * LEAF + j]
		var r := Rect2(X + (j % cols) * (bw + g), y + (j / cols) * (bh + g), bw, bh)
		h.btn["gi_" + id] = r
		h.slot_box(id, r, s.own.get(id, -1), id in have, id == h.main.trial)
		h._dot(Vector2(r.end.x - 8, r.end.y - 8), id in s.fresh)
	y += (2 if L.size() > cols else 1) * (bh + g)
	if leaves > 1:
		h.button("g_leaf", Rect2(S.end.x - 170, y, 170, 36), "หน้า %d/%d  ถัดไป" % [h.g_leaf + 1, leaves], false, 17)
	# the one in hand, or the one worn
	var id: String = h.main.trial
	if id == "":
		var w = worn.get(h.g_slot, "")
		id = w if w is String else (w[0] if w[0] != "" else w[1])
	if id == "":
		h.txt(Vector2(X + W * 0.5, y + 90), "แตะเพื่อดู%s" % Gear.SLOTS[h.g_slot] + ("   ใส่ได้ 2 วง" if h.g_slot == "ring" else ""), 24, PALE, 1)
		return
	var it: Array = Gear.ITEM[id]
	var lvl: int = s.own.get(id, -1)
	var tc := item_col(id)
	h.txt(Vector2(X, y + 32), it[3] + ("  +%d" % lvl if lvl > 0 else ""), 29, tc, 0, h.ft)
	h.txt(Vector2(X, y + 56), Gear.TIER[it[2]][0] + ("  " + R.GOD[Gear.RELIC[id][0]][0] if Gear.RELIC.has(id) else "") + ("  ใส่แล้วเป็น" + R.CLASS[it[1]].name if it[1] != "" else ""), 17, Color(tc, 0.9))
	y += 64
	var ln := Gear.lines(id, maxi(lvl, 0))
	if Gear.RELIC.has(id):
		ln = ["   ".join(ln)]
	var low := y
	for j in ln.size():
		h.txt(Vector2(X, y + 22 + j * 25), ln[j], 19, PALE if j < it[4].size() or Gear.RELIC.has(id) else GOLD)
		low = y + 22 + j * 25
	if h.main.trial != "" and not id in have:
		var old := ""
		var w = worn.get(h.g_slot, "")
		old = w if w is String else (w[0] if not "" in w else "")
		var cy := y + 22
		for q in Gear.diff(id, maxi(lvl, 0), old, s.own.get(old, 0)):
			var up: bool = q[1] > 0.0
			h.txt(Vector2(S.end.x, cy), ("+" if up else "-") + "%s%% " % Gear.num(absf(q[1])) + {"atk": "โจมตี", "hp": "เลือด", "def": "ป้องกัน", "crit": "คริติคอล", "cd": "ลดคูลดาวน์", "walk": "เดินเร็ว", "pow": "แรงสกิล"}[q[0]], 18, GOOD if up else BAD, 2)
			cy += 23
		low = maxf(low, cy - 23)
	y = low + 14
	# a thing of the gods shows what it does
	if Gear.RELIC.has(id):
		var sk: Array = Gear.RELIC[id][2]
		h.g_show = clampi(h.g_show, 0, sk.size() - 1)
		var cur: String = sk[h.g_show]
		var room := S.end.y - 74 - y
		var vh := clampf(room - 32, 90.0, W * 0.44)
		var vw := minf(vh * 16.0 / 9.0, W * 0.60)
		vh = vw * 9.0 / 16.0
		h.clip_box(cur, Rect2(X, y, vw, vh), tc)
		var tx := X + vw + 14
		h.txt(Vector2(tx, y + 14), "ร่างเทพได้", 15, Color(PALE, 0.7))
		fold(Vector2(tx, y + 35), Gear.RELIC[id][3], 16, S.end.x - tx, tc.lightened(0.25))
		for j in sk.size():
			var r := Rect2(tx, y + 62 + j * 50, S.end.x - tx, 46)
			h.btn["gv_%d" % j] = r
			h.draw_rect(r, Color(tc, 0.20 if j == h.g_show else 0.05))
			h.draw_rect(r.grow(-1), Color(tc, 0.9 if j == h.g_show else 0.3), false, 2.0)
			orb(sk[j], r.position + Vector2(24, 23), 19)
			h.txt(r.position + Vector2(50, 29), R.SKILL[sk[j]].name, 18)
		h.txt(Vector2(X, y + vh + 22), "%s: %s" % [R.SKILL[cur].name, R.SKILL[cur].txt], 17, PALE)
	var b := S.end.y - 62
	if lvl < 0:
		var bb := Rect2(S.end.x - 250, b, 250, 60)
		h.button("buy_here", bb, "", true)
		h.txt(bb.position + Vector2(18, 39), "ซื้อ", 25, PALE, 0, h.fb, 0)
		h.more.gold(Vector2(bb.end.x - 18, bb.position.y + 39), Gear.price(id), 24, 2, PALE)
	else:
		h.button("forge", Rect2(X, b, 150, 60), "ตีบวก", false, 24)
		if Gear.RELIC.has(id) or not rel.is_empty():
			h.button("skills", Rect2(X + 160, b, 170, 60), "ตั้งช่องสกิล", false, 21)
		var on: bool = id in have
		var fixed: bool = on and h.g_slot in ["weapon", "outfit", "shield"]
		if h.main.trial != "" and not fixed:
			h.button("wear", Rect2(S.end.x - 200, b, 200, 60), "ถอด" if on else "สวมใส่", not on, 26)
		elif on:
			h.txt(Vector2(S.end.x, b + 38), "ใส่อยู่", 23, GOOD, 2)

## Thai has no spaces to break at: breaks where the line is full.
func fold(at: Vector2, s: String, z: int, w: float, c: Color, gap := 1.35) -> float:
	var line := ""
	var y := at.y
	var i := 0
	while i < s.length():
		var part := s[i]
		i += 1
		while i < s.length() and s.unicode_at(i) in [0x0E31, 0x0E34, 0x0E35, 0x0E36, 0x0E37, 0x0E38, 0x0E39, 0x0E47, 0x0E48, 0x0E49, 0x0E4A, 0x0E4B, 0x0E4C, 0x0E33]: # marks stay with their letter
			part += s[i]
			i += 1
		if h.fb.get_string_size(line + part, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w and line != "":
			var cutat := line.rfind(" ")
			var rest := ""
			if cutat > line.length() * 0.45:
				rest = line.substr(cutat + 1)
				line = line.left(cutat)
			h.txt(Vector2(at.x, y), line, z, c)
			y += z * gap
			line = rest
		line += part
	h.txt(Vector2(at.x, y), line, z, c)
	return y

# ---------------------------------------------------------------- the book and the buttons
func pool_of(p: Dictionary) -> Array:
	if h.k_tab == "god":
		var mine := Gear.lent(p.worn)
		var L := mine.duplicate()
		for id in Gear.RELIC:
			for sk in Gear.RELIC[id][2]:
				if not sk in L:
					L.append(sk)
		return L
	return R.BOOK[h.k_tab]

func skills() -> void:
	var S: Rect2 = h.S
	var s: Dictionary = sv()
	var p := man(h.who)
	h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(0.060, 0.045, 0.065))
	h.button("back", Rect2(S.position.x, S.position.y, 110, 50), "กลับ", false, 23)
	h.txt(Vector2(S.position.x + 128, S.position.y + 40), "สมุดสกิล", 38, GOLD, 0, h.ft, 8)
	heads(S.position.x + 318, S.position.y - 6, 58, false)
	h.more.gold(Vector2(S.end.x, S.position.y + 34), s.gold, 25)
	var y0 := S.position.y + 64
	# lines
	var x := S.position.x
	var K := ["tank", "swift", "mage", "great", "god", "all"]
	var tw := 78.0
	for i in 6:
		var r := Rect2(x + i * (tw + 5), y0, tw, 40)
		var on: bool = h.k_tab == K[i]
		var c := col_of(K[i])
		h.btn["kt_" + K[i]] = r
		h.draw_rect(r, Color(c.darkened(0.6), 0.95) if on else Color(INK, 0.9))
		h.draw_rect(r.grow(-1), Color(c, 1.0 if on else 0.4), false, 3.0 if on else 1.5)
		h.txt(r.get_center() + Vector2(0, 6), LINE[K[i]], 17, PALE if on else Color(PALE, 0.75), 1, h.fb, 0)
	var L := pool_of(p)
	var LW := 6 * (tw + 5) - 5
	var leaves := ceili(L.size() / 12.0)
	h.k_leaf = clampi(h.k_leaf, 0, leaves - 1)
	var rows := 6
	var rh := (S.end.y - y0 - 48 - (44 if leaves > 1 else 0) - (rows - 1) * 6) / rows
	var lent := Gear.lent(p.worn)
	if not h.k_sel in L and not R.SKILL.has(h.k_sel):
		h.k_sel = L[0]
	var set_: Array = p.gkit if h.k_god else p.kit
	for i in mini(12, L.size() - h.k_leaf * 12):
		var id: String = L[h.k_leaf * 12 + i]
		var r := Rect2(x + (i % 2) * (LW + 6) / 2.0, y0 + 48 + (i / 2) * (rh + 6), (LW - 6) / 2.0, rh)
		var know: bool = id in lent if id.begins_with("g_") else s.book.has(id)
		var c := skill_col(id)
		h.btn["ks_" + id] = r
		grad(r, c, 0.20 if know else 0.05)
		h.draw_rect(r.grow(-1), PALE if id == h.k_sel else Color(c, 0.5 if know else 0.2), false, 3.5 if id == h.k_sel else 1.5)
		orb(id, r.position + Vector2(33, rh * 0.5), 25, know)
		h.txt(r.position + Vector2(66, rh * 0.5 - 4), R.SKILL[id].name, 19, PALE if know else Color(PALE, 0.55), 0, h.fb, 0)
		if id.begins_with("g_"):
			h.txt(r.position + Vector2(66, rh * 0.5 + 18), Gear.ITEM[Gear.lender(id)][3], 15, Color(c, 0.9 if know else 0.5), 0, h.fb, 0)
		else:
			for j in R.TOP:
				h.draw_circle(r.position + Vector2(72 + j * 15, rh * 0.5 + 14), 5, GOLD if j < s.book.get(id, 0) else Color(PALE, 0.18), true, -1, true)
		var at: int = (p.pas if R.passive(id) else set_).find(id)
		if at >= 0:
			var q := Vector2(r.end.x - 17, r.position.y + 17)
			h.draw_circle(q, 12, GOOD, true, -1, true)
			h.txt(q + Vector2(0, 6), str(at + 1), 17, INK, 1, h.ft, 0)
	if leaves > 1:
		h.button("k_leaf", Rect2(x, S.end.y - 38, LW, 38), "หน้า %d/%d  ถัดไป" % [h.k_leaf + 1, leaves], false, 18)
	# how it looks
	x += LW + 14
	var RW := 366.0
	var id: String = h.k_sel
	var c := skill_col(id)
	var god := id.begins_with("g_")
	var pas := R.passive(id)
	var know: bool = id in lent if god else s.book.has(id)
	var W := S.end.x - RW - 14 - x
	var vh := minf(W * 9.0 / 16.0, S.size.y - 64 - 262)
	var v := Rect2(x, y0, vh * 16.0 / 9.0, vh)
	v.position.x = x + (W - v.size.x) * 0.5
	if pas:
		grad(Rect2(x, y0, W, vh), c, 0.25)
		orb(id, Rect2(x, y0, W, vh).get_center(), minf(vh * 0.32, 90.0))
		h.txt(Vector2(x + W * 0.5, y0 + vh - 18), "ได้ผลตลอดเวลา ไม่ต้องกด", 18, PALE, 1)
	else:
		h.clip_box(id, v, c)
	var y := y0 + vh
	var lvl: int = s.book.get(id, 0) if not god else 1 + mini(4, int(s.own.get(Gear.lender(id), 0) * 0.45))
	h.txt(Vector2(x, y + 40), R.SKILL[id].name, 31, c.lightened(0.35), 0, h.ft)
	h.txt(Vector2(x + W, y + 36), "จาก" + Gear.ITEM[Gear.lender(id)][3] if god else ("ขั้น %d/%d" % [lvl, R.TOP] if know else "ยังไม่ได้เรียน"), 18, c if god else GOLD, 2)
	fold(Vector2(x, y + 68), R.SKILL[id].txt, 19, W, PALE)
	# numbers now and one step on
	var now := R.trained(id, maxi(1, lvl))
	var nx := R.trained(id, lvl + 1)
	var N := []
	if now.has("dmg"):
		N.append(["ดาเมจ", "x%.1f" % (now.dmg * now.get("hits", 1)), "x%.1f" % (nx.dmg * nx.get("hits", 1))])
	if now.has("cd"):
		N.append(["คูลดาวน์", "%.0f วิ" % now.cd, "%.0f วิ" % nx.cd])
	if now.has("r") and now.r < 9.0:
		N.append(["ระยะ", "%.1f ม." % now.r, ""])
	elif now.has("len"):
		N.append(["ระยะ", "%.0f ม." % now.len, ""])
	if pas:
		N.append(["ตอนนี้", "+%s" % Gear.num(now.stat[1] * maxi(1, lvl)), "+%s" % Gear.num(now.stat[1] * (lvl + 1))])
	for i in N.size():
		var r := Rect2(x + i * (W + 8) / N.size(), y + 98, (W + 8) / N.size() - 8, 50)
		h.draw_rect(r, Color(PALE, 0.07))
		h.txt(r.position + Vector2(10, 19), N[i][0], 14, Color(PALE, 0.7))
		h.txt(r.position + Vector2(10, 43), N[i][1], 21)
		if N[i][2] != "" and N[i][1] != N[i][2] and lvl < R.TOP and not god and know:
			h.txt(Vector2(r.end.x - 8, r.position.y + 42), N[i][2], 17, GOOD, 2)
	var b := S.end.y - 62
	if god:
		h.txt(Vector2(x, b - 12), "ใช้ได้เมื่อใส่ %s และอยู่ในร่างเทพ" % Gear.ITEM[Gear.lender(id)][3] if not know else "ตีบวกของชิ้นนี้ สกิลก็แรงขึ้นด้วย", 17, GOLD)
		if not know:
			h.button("k_relic", Rect2(x, b, 250, 60), "ไปดูของชิ้นนี้", true, 22)
	elif lvl < R.TOP:
		var need := R.skill_need(id, lvl)
		var q := Rect2(x, b, 270, 60)
		if p.lvl < need:
			h.txt(Vector2(x, b + 38), "ต้องเลเวล %d ก่อน%s" % [need, "เพิ่มขั้น" if know else "เรียน"], 20, BAD)
		else:
			h.button("k_learn", q, "", true)
			h.txt(q.position + Vector2(18, 39), "เพิ่มขั้น" if know else "เรียน", 23, PALE, 0, h.fb, 0)
			h.more.gold(Vector2(q.end.x - 16, q.position.y + 39), R.skill_cost(id, lvl), 22, 2, PALE)
	else:
		h.txt(Vector2(x, b + 38), "ขั้นสูงสุดแล้ว", 21, GOLD)
	if know and not pas:
		h.button("k_try", Rect2(x + W - 190, b, 190, 60), "ลองในห้องซ้อม", false, 20)
	# as it lies under the thumb
	x = S.end.x - RW
	var box := Rect2(x, y0, RW, S.end.y - y0)
	h.more.box(box)
	for i in 2:
		h.button("kset_%d" % i, Rect2(x + 8 + i * (RW - 8) / 2.0, y0 + 8, (RW - 8) / 2.0 - 8, 46), ["ร่างปกติ", "ร่างเทพ"][i], h.k_god == (i == 1), 21)
	var note := "แตะช่องเพื่อวาง %s" % R.SKILL[id].name if know else "เลือกสกิลที่เรียนแล้ว"
	if h.k_god and lent.is_empty():
		note = "ใส่ของเทพก่อน ถึงจะกลายร่างได้"
	elif god and not h.k_god:
		note = "สกิลเทพวางได้ในร่างเทพ"
	h.txt(Vector2(box.get_center().x, y0 + 82), note, 16, Color(PALE, 0.85), 1)
	var A := Vector2(box.end.x - 80, box.end.y - 224)
	h.draw_circle(A, 62, Color(INK, 0.9), true, -1, true)
	h.draw_circle(A, 53, Color(0.44, 0.09, 0.08, 0.6), true, -1, true)
	h.draw_arc(A, 61, 0, TAU, 60, Color(GOLD, 0.6), 4, true)
	h.ic("sword", A, 40, Color(PALE, 0.7))
	var P := [Vector2(-228, 26), Vector2(-212, -90), Vector2(-130, -172), Vector2(-18, -200)]
	for i in 4:
		var q: Vector2 = A + P[i]
		var sid: String = set_[i]
		var fit: bool = know and not pas and (h.k_god or not god)
		if sid != "":
			orb(sid, q, 42)
			h.txt(q + Vector2(0, 60), R.SKILL[sid].name, 16, PALE, 1)
		else:
			h.draw_circle(q, 42, Color(INK, 0.9), true, -1, true)
			h.draw_arc(q, 41, 0, TAU, 40, Color(PALE, 0.35), 2, true)
			h.txt(q + Vector2(0, 6), "ว่าง", 16, Color(PALE, 0.5), 1)
		if fit and sid != id:
			h.draw_arc(q, 47, 0, TAU, 40, Color(PALE, 0.5 + 0.4 * sin(Time.get_ticks_msec() * 0.006)), 2.5, true)
		h.btn["kl_%d" % i] = Vector3(q.x, q.y, 48)
		h.draw_circle(q + Vector2(-32, -30), 13, Color(INK, 0.95), true, -1, true)
		h.draw_arc(q + Vector2(-32, -30), 12, 0, TAU, 24, GOLD, 2, true)
		h.txt(q + Vector2(-32, -24), str(i + 1), 17, GOLD, 1, h.ft, 0)
	var yp := box.end.y - 96
	h.txt(Vector2(x + 14, yp - 4), "ติดตัว 2 อย่าง", 17, GOLD)
	for i in 2:
		var r := Rect2(x + 12 + i * (RW - 16) / 2.0, yp + 6, (RW - 16) / 2.0 - 8, 78)
		var sid: String = p.pas[i]
		h.btn["kp_%d" % i] = r
		h.draw_rect(r, Color(PALE, 0.05))
		h.draw_rect(r.grow(-1), Color(GOLD if not (pas and know) else PALE, 0.4 if not (pas and know) else 0.9), false, 2.0)
		if sid != "":
			orb(sid, r.position + Vector2(36, 39), 26)
			h.txt(r.position + Vector2(70, 45), R.SKILL[sid].name, 19)
		else:
			h.txt(r.get_center() + Vector2(0, 6), "ว่าง", 17, Color(PALE, 0.5), 1)

# ---------------------------------------------------------------- taps
func press(id: String) -> bool:
	var M = h.main
	var s: Dictionary = sv()
	if id.begins_with("make_"):
		h.make(int(id.trim_prefix("make_")))
	elif id.begins_with("edit_"):
		h.make(int(id.trim_prefix("edit_")))
	elif id.begins_with("mf_"):
		h.draft.who = id.trim_prefix("mf_")
		M.dress(h.draft_i)
	elif id.begins_with("msex_"):
		var x := id.trim_prefix("msex_")
		if sex() != x:
			h.draft.who = Figs.WHO.keys().filter(func(w): return Figs.WHO[w][0] == x)[0]
			if h.draft.name in NAMES["f" if x == "m" else "m"]:
				h.set_name_(NAMES[x][randi() % NAMES[x].size()])
			M.dress(h.draft_i)
	elif id.begins_with("mh_") or id.begins_with("mi_") or id.begins_with("ms_"):
		var k: String = {"mh": "hc", "mi": "iris", "ms": "skin"}[id.left(2)]
		var v := int(id.substr(3))
		h.draft[k] = -1 if h.draft[k] == v else v
		M.dress(h.draft_i)
	elif id.begins_with("mc_"):
		var c := id.trim_prefix("mc_")
		h.draft.worn = Gear.start_worn(c)
		h.draft.kit = R.CLASS[c].pick.duplicate()
		M.dress(h.draft_i)
	elif id.begins_with("at_"):
		var p := man(h.who)
		match id:
			"at_auto":
				var L := Gear.attr_auto(Gear.cls(p.worn))
				var n := 0
				while p.pts > 0:
					p.st[L[n % L.size()]] += 1
					p.pts -= 1
					n += 1
			"at_zero":
				for a in p.st:
					p.pts += p.st[a]
					p.st[a] = 0
			_:
				if p.pts > 0:
					p.pts -= 1
					p.st[id.trim_prefix("at_")] += 1
	elif id.begins_with("gv_"):
		h.g_show = int(id.trim_prefix("gv_"))
	elif id.begins_with("kt_"):
		h.k_tab = id.trim_prefix("kt_")
		h.k_leaf = 0
		h.k_sel = pool_of(man(h.who))[0]
		if h.k_tab == "god":
			h.k_god = true
	elif id.begins_with("ks_"):
		h.k_sel = id.trim_prefix("ks_")
	elif id.begins_with("kset_"):
		h.k_god = id == "kset_1"
	elif id.begins_with("kl_") or id.begins_with("kp_"):
		_place(int(id.substr(3)), id.begins_with("kp_"))
	else:
		match id:
			"m_name": h.name_edit()
			"m_dice": h.set_name_(NAMES[sex()][randi() % 8])
			"m_body": h.m_body = not h.m_body
			"m_rnd":
				dice()
				M.dress(h.draft_i)
			"m_ok":
				var d: Dictionary = h.draft
				d.name = h.name_text()
				if d.name == "":
					d.name = NAMES[sex()][randi() % 8]
				if h.draft_i >= s.heroes.size():
					s.heroes.append(d)
					h.draft_i = s.heroes.size() - 1
					if s.heroes.size() > 1 and s.mates.size() < 3:
						s.mates.append(h.draft_i)
				else:
					s.heroes[h.draft_i] = d
				h.page = "team"
				h.name_hide()
				M._crowd()
				M.turn = 0.0
				M.play("win", -6.0, 1.4)
				M._greet(h.draft_i)
			"g_leaf": h.g_leaf = (h.g_leaf + 1) % ceili(shelf(h.g_slot).size() / float(LEAF))
			"g_shape":
				h.g_god = not h.g_god
				M.dress(h.who)
				if h.g_god:
					var w: Dictionary = man(h.who).worn
					var rel := Gear.relics(w)
					var who_: String = Gear.RELIC[M.trial if Gear.RELIC.has(M.trial) else rel[0]][0]
					M.fx.ascend(who_, M.show["h%d" % h.who].rig)
					M.play("thunder", -4.0)
					M._greet(h.who)
			"k_leaf": h.k_leaf = (h.k_leaf + 1) % ceili(pool_of(man(h.who)).size() / 12.0)
			"k_learn":
				var k: String = h.k_sel
				var lvl: int = s.book.get(k, 0)
				if lvl < R.TOP and man(h.who).lvl >= R.skill_need(k, lvl) and M.pay(R.skill_cost(k, lvl)):
					s.book[k] = lvl + 1
					M.play("forge_ok", -3.0, 1.2)
					h.toast(("เรียน %s แล้ว แตะช่องเพื่อวาง" if lvl == 0 else "%s ขั้น " + str(lvl + 1)) % R.SKILL[k].name)
			"k_relic":
				var it := Gear.lender(h.k_sel)
				h.page = "gear"
				h.g_back = "skills"
				h.g_slot = Gear.ITEM[it][0]
				h.g_leaf = leaf_of(it)
				M._try(it)
			"k_try":
				var k: String = h.k_sel
				var p := man(h.who)
				if k.begins_with("g_"):
					if not k in p.gkit:
						h.k_god = true
						_place(0, false)
				elif not k in p.kit:
					h.k_god = false
					_place(0, false)
				if s.lead != h.who:
					s.mates.erase(h.who)
					s.lead = h.who
				h.page = ""
				M.drill = {"foe": "frost", "n": 3, "calm": true, "free": true}
				M.start_stage()
			_:
				return false
	return true

## Puts the chosen skill into a place, or takes out what lies there. The same skill never lies in two places.
func _place(i: int, pas: bool) -> void:
	var p := man(h.who)
	var id: String = h.k_sel
	var L: Array = p.pas if pas else (p.gkit if h.k_god else p.kit)
	var know: bool = id in Gear.lent(p.worn) if id.begins_with("g_") else sv().book.has(id)
	if L[i] == id:
		L[i] = ""
		return
	if not know or R.passive(id) != pas:
		if L[i] != "":
			h.k_sel = L[i]
		else:
			h.toast("สกิลติดตัววางช่องล่าง" if R.passive(id) else ("เรียนสกิลนี้ก่อน" if not id.begins_with("g_") else "ใส่ของเทพชิ้นนั้นก่อน"))
		return
	if id.begins_with("g_") and not h.k_god:
		h.toast("สกิลเทพวางได้ในร่างเทพ")
		return
	var was := L.find(id)
	if was >= 0:
		L[was] = L[i]
	L[i] = id
	h.main.play("clang2", -12.0, 1.5)
