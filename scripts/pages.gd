extends RefCounted
## The pages that came with gold: shop, forge, tasks, settings and the admin page. Draws through the hud.
const R = preload("res://scripts/roster.gd")
const Gear = preload("res://scripts/gear.gd")
const Goals = preload("res://scripts/goals.gd")
const GOLD := Color(0.93, 0.76, 0.46)
const INK := Color(0.055, 0.04, 0.055)
const PALE := Color(0.96, 0.92, 0.85)
const GOOD := Color(0.55, 0.95, 0.60)
const BAD := Color(1.0, 0.45, 0.36)
var h # the hud
var glow: Texture2D = load("res://assets/tex/glow.png")

func coin(c: Vector2, r: float) -> void:
	h.draw_circle(c, r, Color(0.45, 0.24, 0.05), true, -1, true)
	h.draw_circle(c, r * 0.90, Color(1.0, 0.76, 0.28), true, -1, true)
	h.draw_circle(c, r * 0.68, Color(0.88, 0.56, 0.14), true, -1, true)
	h.draw_circle(c + Vector2(-r * 0.10, -r * 0.10), r * 0.56, Color(1.0, 0.82, 0.38), true, -1, true)
	h.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.42) * r, c + Vector2(0.17, 0.10) * r, c + Vector2(0, 0.44) * r, c + Vector2(-0.17, 0.10) * r]), Color(0.62, 0.34, 0.06))

## Gold with its coin; al 0 starts at p, 2 ends at p.
func gold(p: Vector2, n: int, z := 26, al := 2, c := Color(1.0, 0.85, 0.5)) -> void:
	var s: String = Gear.money(n)
	var w: float = h.fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var x := p.x if al == 0 else (p.x - w - z * 1.15 if al == 2 else p.x - (w + z * 1.15) * 0.5)
	coin(Vector2(x + z * 0.45, p.y - z * 0.34), z * 0.45)
	h.txt(Vector2(x + z * 1.12, p.y), s, z, c)

func head(t: String) -> void:
	var S: Rect2 = h.S
	h.veil(0.80)
	h.button("back", Rect2(S.position.x, S.position.y, 130, 54), "กลับ", false, 24)
	h.txt(Vector2(S.position.x + 152, S.position.y + 42), t, 42, GOLD, 0, h.ft, 8)
	gold(Vector2(S.end.x, S.position.y + 38), h.main.sv.gold, 30)

func box(r: Rect2, c := GOLD, a := 0.86) -> void:
	h.draw_rect(r, Color(INK, a))
	h.draw_rect(r.grow(-1), Color(c, 0.35), false, 2.0)

func light(c: Vector2, r: float, col: Color) -> void:
	h.draw_texture_rect(glow, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)

const TABS := [["tank", "แทงค์"], ["swift", "โจมตีเร็ว"], ["mage", "นักเวท"], ["great", "ดาบใหญ่"], ["outfit", "ชุดและโล่"], ["jewel", "แหวน สร้อย"], ["god", "ของเทพ"]]
var leaf := 0

static func tab_of(id: String) -> String:
	if Gear.RELIC.has(id):
		return "god"
	match Gear.ITEM[id][0]:
		"weapon": return Gear.ITEM[id][1]
		"outfit", "shield": return "outfit"
	return "jewel"

func tabs() -> void:
	var S: Rect2 = h.S
	var step := minf(64.0, (S.size.y - 76) / 7.0)
	for i in 7:
		var t: String = TABS[i][0]
		var c: Color = R.CLASS[t].col if i < 4 else (Color(1.0, 0.50, 0.32) if t == "god" else GOLD)
		var r := Rect2(S.position.x, S.position.y + 76 + i * step, 130, step - 8)
		var on: bool = t == h.s_tab
		h.btn["sh_" + t] = r
		h.draw_rect(r, Color(c.darkened(0.55), 0.95) if on else Color(INK, 0.80))
		h.draw_rect(r.grow(-1), Color(c, 1.0 if on else 0.4), false, 3.0 if on else 2.0)
		h.txt(Vector2(r.get_center().x, r.get_center().y + 7), TABS[i][1], 20, PALE if on else Color(PALE, 0.75), 1, h.fb, 0)
		h._dot(Vector2(r.end.x - 6, r.position.y + 6), h.main.sv.fresh.any(func(id): return tab_of(id) == t))

func goods() -> Array:
	var rank := {"c": 0, "r": 1, "l": 2, "n": 3, "g": 4}
	var L := Gear.ITEM.keys().filter(func(i): return tab_of(i) == h.s_tab)
	var K: Array = Gear.ITEM.keys()
	L.sort_custom(func(a, b): return [Gear.SLOTS.keys().find(Gear.ITEM[a][0]), rank[Gear.tier(a)], K.find(a)] < [Gear.SLOTS.keys().find(Gear.ITEM[b][0]), rank[Gear.tier(b)], K.find(b)])
	return L

## Everything on the shelf, prices or strength below each.
var at := ""
var full_n := 12
func shelf(area: Rect2, forge: bool) -> void:
	var own: Dictionary = h.main.sv.own
	var L := goods()
	if h.s_item == "" or not h.s_item in L:
		h.s_item = L[0]
	var cols := 4 if L.size() > 6 else (3 if L.size() > 4 else 2)
	var full := cols * 3
	full_n = full
	var leaves := ceili(L.size() / float(full))
	if at != h.s_item:
		at = h.s_item
		leaf = L.find(at) / full
	leaf = clampi(leaf, 0, leaves - 1)
	if leaves > 1:
		area.size.y -= 50
		h.button("s_leaf", Rect2(area.position.x, area.end.y + 8, area.size.x, 42), "หน้า %d/%d  ถัดไป" % [leaf + 1, leaves], false, 20)
	L = L.slice(leaf * full, (leaf + 1) * full)
	var rows := 3 if L.size() > cols * 2 or leaves > 1 else ceili(L.size() / float(cols))
	var g := 12.0
	var w := (area.size.x - g * (cols - 1)) / cols
	var hh := minf((area.size.y - g * (rows - 1)) / rows, 214.0)
	for i in L.size():
		var id: String = L[i]
		var r := Rect2(area.position + Vector2((i % cols) * (w + g), (i / cols) * (hh + g)), Vector2(w, hh))
		var lvl: int = own.get(id, -1)
		if forge and h.main.forging.get("id", "") == id and not h.main.forging.rung:
			lvl = h.main.forging.was
		h.btn["si_" + id] = r
		if lvl >= 4:
			var s: Array = Gear.shine(lvl)
			light(r.get_center(), minf(w, hh) * 0.75, Color(s[0], 0.35))
		h.slot_box(id, r, lvl, worn_by(id) != "", id == h.s_item, "" if not forge else "ยังไม่มี")
		if lvl < 0 and not forge:
			h.draw_rect(Rect2(r.position.x + 3, r.end.y - 31, w - 6, 28), Color(INK, 0.78))
			gold(Vector2(r.get_center().x, r.end.y - 10), Gear.price(id), 20, 1)
		h._dot(Vector2(r.end.x - 9, r.end.y - 9), id in h.main.sv.fresh)

## The name of somebody who wears it.
func worn_by(id: String) -> String:
	for p in h.main.sv.heroes:
		if id in Gear.worn_list(p.worn):
			return p.name
	return ""

func shop() -> void:
	var S: Rect2 = h.S
	var sv: Dictionary = h.main.sv
	head("ร้านค้า")
	tabs()
	var D := 330.0
	shelf(Rect2(S.position.x + 150, S.position.y + 76, S.size.x - 150 - D - 20, S.size.y - 76 - 80), false)
	var p := Rect2(S.end.x - D, S.position.y + 76, D, S.size.y - 76 - 80)
	box(p)
	var id: String = h.s_item
	var it: Array = Gear.ITEM[id]
	var tc: Color = h.Folk.item_col(id)
	var lvl: int = sv.own.get(id, -1)
	var c := Vector2(p.get_center().x, p.position.y + 92)
	light(c, 130, Color(tc, 0.30))
	h.draw_texture_rect(h.pic(id), Rect2(c - Vector2(76, 76), Vector2(152, 152)), false)
	h.txt(Vector2(c.x, p.position.y + 208), it[3], 27, tc, 1, h.ft)
	h.txt(Vector2(c.x, p.position.y + 236), "%s   %s" % [Gear.SLOTS[it[0]], Gear.TIER[it[2]][0]] + ("   +%d" % lvl if lvl > 0 else ""), 20, PALE, 1)
	var y := p.position.y + 274
	for s in Gear.lines(id, maxi(lvl, 0)):
		if s == Gear.PERK.get(it[5], ""):
			y = h.folk.fold(Vector2(p.position.x + 20, y), s, 17, D - 36, GOLD)
		else:
			h.txt(Vector2(c.x, y), s, 20, PALE, 1)
		y += 26
	if Gear.RELIC.has(id):
		h.folk.fold(Vector2(p.position.x + 20, y), "ร่างเทพ: " + Gear.RELIC[id][3], 16, D - 36, tc.lightened(0.25))
	var b := Rect2(p.position.x + 14, p.end.y - 76, D - 28, 62)
	if lvl < 0:
		h.button("buy", b, "", true)
		gold(b.get_center() + Vector2(24, 10), Gear.price(id), 28, 1, PALE)
		h.txt(Vector2(b.position.x + 24, b.get_center().y + 10), "ซื้อ", 27, PALE, 0, h.fb, 0)
	else:
		var by := worn_by(id)
		if by == "":
			h.button("wear_shop", Rect2(b.position, Vector2(b.size.x * 0.5 - 6, 62)), "สวมใส่", true, 25)
		else:
			h.txt(b.position + Vector2(b.size.x * 0.25, 38), "%s ใส่อยู่" % by, 17, GOOD, 1)
		h.button("to_forge", Rect2(b.position + Vector2(b.size.x * 0.5 + 6, 0), Vector2(b.size.x * 0.5 - 6, 62)), "ตีบวก", false, 25)
	var L: Array = h.missing()
	var sum := 0
	for i in L:
		sum += Gear.price(i)
	var y2 := S.end.y - 64
	var q := Rect2(S.position.x + 150, y2, 470, 64)
	if L.is_empty():
		h.txt(q.position + Vector2(0, 40), "มีครบทั้ง %d ชิ้นแล้ว" % Gear.ITEM.size(), 25, GOOD)
	else:
		h.button("buy_all", q, "", false)
		h.txt(q.position + Vector2(20, 41), "ซื้อที่ยังไม่มี %d ชิ้น" % L.size(), 24, GOLD, 0, h.fb, 0)
		gold(Vector2(q.end.x - 18, q.position.y + 41), sum, 24)
	q = Rect2(S.end.x - D, y2, D, 64)
	h.button("buy_lvl", q, "", false)
	h.txt(q.position + Vector2(18, 41), "%s เลเวล %d" % [h.main.man(h.who).name, h.main.man(h.who).lvl + 1], 22, GOLD, 0, h.fb, 0)
	gold(Vector2(q.end.x - 16, q.position.y + 41), Gear.level_cost(h.main.man(h.who).lvl), 22)

func forge() -> void:
	var S: Rect2 = h.S
	var sv: Dictionary = h.main.sv
	var now := Time.get_ticks_msec() * 0.001
	head("ตีบวก")
	tabs()
	var D := minf(470.0, S.size.x * 0.40)
	shelf(Rect2(S.position.x + 150, S.position.y + 76, S.size.x - 150 - D - 20, S.size.y - 76), true)
	var p := Rect2(S.end.x - D, S.position.y + 76, D, S.size.y - 76)
	box(p)
	var id: String = h.s_item
	var it: Array = Gear.ITEM[id]
	var tc: Color = h.Folk.item_col(id)
	var fg: Dictionary = h.main.forging
	var busy: bool = fg.get("id", "") == id
	var up: int = sv.own.get(id, -1)
	if busy and not fg.rung:
		up = fg.was
	var c := Vector2(p.position.x + 104, p.position.y + 104)
	var s: Array = Gear.shine(up)
	var jolt := Vector2.ZERO
	var white := 0.0
	if busy:
		if not fg.rung: # three blows on the anvil
			var u := fmod(fg.t / 0.5 * 3.0, 1.0)
			jolt = Vector2(sin(fg.t * 90.0), cos(fg.t * 70.0)) * 6.0 * (1.0 - u)
			white = 0.7 * (1.0 - u)
		else:
			white = clampf(1.0 - (fg.t - 0.5) * 2.2, 0.0, 1.0)
	light(c, 128, Color(tc, 0.28))
	if up >= 4:
		light(c, 118 + 8 * sin(now * 3.0), Color(s[0], 0.55 + 0.15 * sin(now * 5.0)))
	if busy and fg.rung:
		light(c, 120 + 420 * (fg.t - 0.5), Color(GOLD if fg.ok else BAD, white))
	h.draw_texture_rect(h.pic(id), Rect2(c - Vector2(86, 86) + jolt, Vector2(172, 172)), false, Color.WHITE if up >= 0 else Color(0.28, 0.28, 0.34, 0.9))
	if white > 0.02:
		light(c + jolt, 90, Color(1.0, 0.85, 0.6, white))
		for i in 16:
			var a := i * 0.3927 + float(i % 3)
			var u := 1.0 - white
			var q0 := c + Vector2.from_angle(a) * (40 + 110 * u)
			h.draw_line(q0, q0 + Vector2.from_angle(a) * 22.0 * white, Color(1.0, 0.75, 0.35, white), 3.0, true)
	h.txt(Vector2(p.position.x + 214, p.position.y + 42), it[3], 29, tc, 0, h.ft)
	if up < 0:
		h.txt(Vector2(p.position.x + 214, p.position.y + 84), "ยังไม่มีชิ้นนี้", 23, PALE)
		h.button("buy", Rect2(p.position.x + 14, p.end.y - 78, D - 28, 64), "", true)
		h.txt(Vector2(p.position.x + 44, p.end.y - 36), "ซื้อก่อนตีบวก", 26, PALE, 0, h.fb, 0)
		gold(Vector2(p.end.x - 40, p.end.y - 36), Gear.price(id), 27, 2, PALE)
		return
	var top: bool = up >= Gear.MAX_UP
	h.txt(Vector2(p.position.x + 214, p.position.y + 112), "+%d" % up, 60, s[0].lightened(0.25) if up >= 4 else PALE, 0, h.ft, 8)
	if not top:
		h.arrow(Vector2(p.position.x + 340, p.position.y + 92), Vector2.RIGHT, 46, 13, PALE)
		h.txt(Vector2(p.position.x + 374, p.position.y + 112), "+%d" % (up + 1), 60, GOLD, 0, h.ft, 8)
	if busy and fg.rung:
		h.txt(Vector2(p.position.x + 214, p.position.y + 156), "สำเร็จ!" if fg.ok else ("พลาด ลดลง 1 ขั้น" if fg.now < fg.was else "พลาด ระดับเท่าเดิม"), 26, GOOD if fg.ok else BAD, 0, h.ft)
	elif top:
		h.txt(Vector2(p.position.x + 214, p.position.y + 156), "สูงสุดแล้ว", 26, GOLD, 0, h.ft)
	var y := p.position.y + 236
	for k in it[4]:
		var a: String = Gear.STAT[k] % Gear.num(Gear.value(it[4][k], up))
		h.txt(Vector2(p.position.x + 24, y), a, 24)
		if not top:
			h.txt(Vector2(p.end.x - 24, y), "→ %s%%" % Gear.num(Gear.value(it[4][k], up + 1)), 24, GOOD, 2)
		y += 34
	if it[5] != "":
		y = h.folk.fold(Vector2(p.position.x + 24, y), Gear.PERK[it[5]], 18, D - 44, GOLD)
		y += 32
	if top:
		h.txt(Vector2(p.get_center().x, p.end.y - 60), "ตีบวกเต็ม +10 แล้ว เลือกชิ้นอื่นได้เลย", 23, PALE, 1)
		return
	var bonus: int = sv.bad.get(id, 0) * 10
	if busy and not fg.rung and not fg.ok:
		bonus -= 10
	var ch: int = Gear.forge_chance(up, h.main.cheat("luck"), bonus)
	y = p.end.y - 232
	h.txt(Vector2(p.position.x + 24, y), "โอกาสสำเร็จ", 23)
	h.txt(Vector2(p.end.x - 24, y), "%d%%" % ch, 34, GOOD if ch >= 80 else (GOLD if ch >= 50 else BAD), 2, h.ft)
	h.bar(Rect2(p.position.x + 24, y + 14, D - 58, 10), ch / 100.0, ch / 100.0, GOOD.darkened(0.25) if ch >= 80 else (GOLD if ch >= 50 else BAD))
	var risk := "พลาดแล้วไม่เสียระดับ"
	if up >= Gear.FALL:
		risk = "พลาดแล้วไม่ลด เพราะเปิดกันลดขั้น" if sv.safe else "พลาดแล้วลดลง 1 ขั้น"
	h.txt(Vector2(p.position.x + 24, y + 52), risk + ("   ครั้งก่อนพลาด โอกาส +%d%%" % bonus if bonus > 0 else ""), 19, BAD if up >= Gear.FALL and not sv.safe else Color(PALE, 0.8))
	h.button("forge_safe", Rect2(p.position.x + 14, y + 72, D - 28, 54), "กันลดขั้น: %s   (ตั้งแต่ +%d จ่ายสองเท่า)" % ["เปิด" if sv.safe else "ปิด", Gear.FALL], sv.safe, 21)
	var b := Rect2(p.position.x + 14, p.end.y - 86, (D - 40) * 0.62, 72)
	h.button("forge_go", b, "", true)
	h.txt(Vector2(b.position.x + 22, b.get_center().y + 10), "ตีบวก", 28, PALE, 0, h.fb, 0)
	gold(Vector2(b.end.x - 18, b.get_center().y + 9), Gear.forge_cost(id, up, sv.safe and up >= Gear.FALL), 24, 2, PALE)
	h.button("forge_run", Rect2(b.end.x + 12, b.position.y, p.end.x - 14 - b.end.x - 12, 72), "หยุด" if h.main.forge_on else "ตีรัวถึง +10", h.main.forge_on, 23)

func goals() -> void:
	var S: Rect2 = h.S
	var sv: Dictionary = h.main.sv
	head("ภารกิจ")
	var w := (S.size.x - 24) * 0.5
	for g in 2:
		var x := S.position.x + g * (w + 24)
		h.txt(Vector2(x + 4, S.position.y + 98), "ประจำวัน   ขึ้นใหม่ทุกเที่ยงคืน" if g == 0 else "สะสม   ทำได้เรื่อยๆ", 24, GOLD)
		var K: Array = Goals.DAY.keys() if g == 0 else Goals.LIFE.keys()
		var hh := (S.end.y - S.position.y - 112 - 8 * (K.size() - 1)) / K.size()
		hh = minf(hh, 88.0)
		for i in K.size():
			var k: String = K[i]
			var q: Array = Goals.day(sv, k) if g == 0 else Goals.life(sv, k)
			var r := Rect2(x, S.position.y + 112 + i * (hh + 8), w, hh)
			box(r, GOOD if q[2] else GOLD)
			var name_: String = Goals.DAY[k][1] % Goals.DAY[k][0] if g == 0 else "%s %d" % [Goals.LIFE[k][0], q[1]]
			var pay: int = Goals.DAY[k][2] if g == 0 else Goals.PAY[mini(sv.prize.get(k, 0), 2)]
			h.txt(r.position + Vector2(16, hh * 0.5 - 4), name_, 23)
			h.bar(Rect2(r.position + Vector2(18, hh * 0.5 + 12), Vector2(w * 0.46, 9)), q[0] / float(q[1]), q[0] / float(q[1]), GOOD.darkened(0.2) if q[2] or q[3] else Color(0.45, 0.70, 1.0))
			h.txt(r.position + Vector2(w * 0.46 + 42, hh * 0.5 + 22), "%d/%d" % [q[0], q[1]], 18, Color(PALE, 0.8))
			var b := Rect2(r.end.x - 190, r.position.y + 8, 180, hh - 16)
			if q[2]:
				h.button("goal_%s_%s" % ["d" if g == 0 else "l", k], b, "", true)
				gold(b.get_center() + Vector2(18, 9), pay, 23, 1, PALE)
				h.txt(Vector2(b.position.x + 12, b.get_center().y + 8), "รับ", 21, PALE, 0, h.fb, 0)
			elif q[3]:
				h.txt(Vector2(b.end.x - 10, b.get_center().y + 8), "รับแล้ว", 22, GOOD, 2)
			else:
				gold(Vector2(b.end.x - 10, b.get_center().y + 8), pay, 22)

func settings() -> void:
	var S: Rect2 = h.S
	var sv: Dictionary = h.main.sv
	h.veil(0.45)
	h.button("back", Rect2(S.position.x, S.position.y, 130, 54), "กลับ", false, 24)
	h.txt(Vector2(S.position.x + 152, S.position.y + 42), "ตั้งค่า", 42, GOLD, 0, h.ft, 8)
	var w := (S.size.x - 20) * 0.5
	var i := 0
	for q in [["sound", "เสียงต่อสู้"], ["music", "ดนตรี"], ["vib", "สั่น"], ["hq", "ภาพคมชัด"], ["fxl", "เอฟเฟคสกิลเต็มที่"], ["arrow", "ลูกศรช่วยปัดป้อง"], ["left", "ถนัดซ้าย (สลับข้างปุ่ม)"]]:
		h.button(q[0], Rect2(S.position.x, S.position.y + 78 + i * 74, w, 64), "%s: %s" % [q[1], "เปิด" if sv[q[0]] else "ปิด"], sv[q[0]], 25)
		i += 1
	var x := S.position.x + w + 20
	h.button("bsize", Rect2(x, S.position.y + 78, w, 64), "ขนาดปุ่มต่อสู้: " + ["เล็ก", "ปกติ", "ใหญ่"][sv.bsize], false, 25)
	h.txt(Vector2(x + 4, S.position.y + 178), "รหัสเซฟ ใช้เก็บสำรองหรือย้ายเครื่อง", 21, GOLD)
	h.button("copy", Rect2(x, S.position.y + 190, w * 0.5 - 6, 64), "คัดลอกรหัส", false, 24)
	h.button("paste", Rect2(x + w * 0.5 + 6, S.position.y + 190, w * 0.5 - 6, 64), "นำเซฟเข้า", false, 24)
	if h.main.undo != "":
		h.button("unpaste", Rect2(x, S.position.y + 264, w, 56), "ย้อนกลับไปเซฟก่อนหน้า", false, 22)
	h.button("replay", Rect2(x, S.position.y + 374, w * 0.5 - 6, 64), "เปิดบทสอนใหม่", false, 24)
	h.button("credits", Rect2(x + w * 0.5 + 6, S.position.y + 374, w * 0.5 - 6, 64), "เครดิต", false, 24)
	h.button("admin", Rect2(x, S.position.y + 78 + 5 * 74, w, 64), "แอดมิน (รุ่นทดลอง)", true, 26)
	h.txt(Vector2(x + 4, S.position.y + 78 + 6 * 74 + 26), "ภาพกระตุก: ปิดภาพคมชัดหรือเอฟเฟคเต็มที่", 20, Color(PALE, 0.8))

func admin() -> void:
	var S: Rect2 = h.S
	var sv: Dictionary = h.main.sv
	head("แอดมิน")
	h.txt(Vector2(S.position.x + 330, S.position.y + 40), "%s เลเวล %d   ปลดล็อกถึงด่าน %d   มีของ %d/%d" % [h.main.man(sv.lead).name, h.main.man(sv.lead).lvl, sv.foe, sv.own.size(), Gear.ITEM.size()], 22)
	var m = h.main
	var yn := func(k: String) -> String: return "เปิด" if m.cheat(k) else "ปิด"
	var rows := [
		["เงิน", ["gold1", "+1 ล้าน"], ["gold2", "+100 ล้าน"], ["gold0", "เหลือ 0"]],
		["เลเวลทุกตัว", ["lv-1", "-1"], ["lv+1", "+1"], ["lv+10", "+10"]],
		["ด่าน", ["st-1", "-1"], ["st+1", "+1"], ["st+5", "+5"]],
		["ของ", ["all", "ปลดล็อกทุกชิ้น"], ["max", "ทุกชิ้น +10"], ["plain", "ทุกชิ้นกลับเป็น +0"], ["book", "สกิลทุกอย่างขั้นสูงสุด"]],
		["ต่อสู้", ["god", "อมตะ: " + yn.call("god")], ["one", "ตีทีเดียวล้ม: " + yn.call("one")], ["cd", "สกิลไม่ต้องรอ: " + yn.call("cd")], ["sup", "ไม้ตายเต็มตลอด: " + yn.call("sup")]],
		["ศัตรู", ["foe_hp", "เลือดศัตรู x" + String.num(m.cheat("foe_hp"))], ["foe_dmg", "แรงศัตรู x" + String.num(m.cheat("foe_dmg"))], ["speed", "ความเร็วเกม x" + String.num(m.cheat("speed"))]],
		["โชค", ["luck", "โอกาสตีบวก +%d%%" % m.cheat("luck")], ["drop", "ของจากหีบ: " + ["ปกติ", "ดีขึ้น", "ตำนานเสมอ"][m.cheat("drop")]]],
		["ล้างค่า", ["off", "ปิดทุกค่าพิเศษ"], ["goals", "เริ่มภารกิจใหม่"], ["wipe", "ล้างเซฟทั้งหมด"]],
	]
	var hh := (S.size.y - 76 - 8 * (rows.size() - 1)) / rows.size()
	for i in rows.size():
		var y := S.position.y + 76 + i * (hh + 8)
		h.txt(Vector2(S.position.x + 6, y + hh * 0.5 + 9), rows[i][0], 25, GOLD)
		var n: int = rows[i].size() - 1
		var w := (S.size.x - 116 - 10 * (n - 1)) / n
		for j in n:
			var q: Array = rows[i][j + 1]
			var hot: bool = m.CHEAT.has(q[0]) and m.cheat(q[0]) != m.CHEAT[q[0]][0]
			h.button("ad_" + q[0], Rect2(S.position.x + 116 + j * (w + 10), y, w, hh), q[1], hot, 23)

## On top of the training ground.
func drill() -> void:
	var S: Rect2 = h.S
	var d: Dictionary = h.main.drill
	var w := 176.0
	var x := S.get_center().x - (w * 4 + 24) * 0.5
	if h.main.fight.heroes.size() > 1:
		x += 60.0
	var y := S.position.y + 92
	var i := 0
	for q in [["dr_foe", R.FOE[d.foe].name], ["dr_n", "หุ่นซ้อม %d ตัว" % d.n], ["dr_calm", "ศัตรูตีกลับ: " + ("ปิด" if d.calm else "เปิด")], ["dr_free", "สกิลไม่ต้องรอ: " + ("เปิด" if d.free else "ปิด")]]:
		h.button(q[0], Rect2(x + i * (w + 8), y, w, 44), q[1], (q[0] == "dr_calm" and not d.calm) or (q[0] == "dr_free" and d.free), 17)
		i += 1
	h.txt(Vector2(S.get_center().x - 18, S.position.y + 56), "ดาเมจ/วิ %s" % Gear.money(int(h.dps())), 22, GOLD, 1)
