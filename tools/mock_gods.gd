extends "res://tools/mock.gd"
## Design pictures of the gods' relics: change of shape, free mixing, skill slots with previews. --page=gods,change,relics,mix,slots,war,gfx
const GC := {"z": Color(1.0, 0.86, 0.48), "a": Color(1.0, 0.58, 0.22), "o": Color(0.50, 0.88, 1.0), "n": Color(0.45, 1.0, 0.60)}
const GN := {"z": "เทพกรีก", "a": "เทพอียิปต์", "o": "เทพนอร์ส", "n": "เนโครแมนเซอร์"}
const SK := {
	"storm": ["z", "พายุสายฟ้า", "ฟ้าผ่าทั้งสนาม มึนทุกตัว", "z1_12"], "spear": ["z", "หอกอัสนี", "ขว้างหอกทะลุเป็นแนว", "z2_04"], "tide": ["z", "คลื่นยักษ์", "ซัดศัตรูกระเด็น", ""], "whirl": ["z", "น้ำวน", "ดูดศัตรูจมลงกลางวง", ""], "dashg": ["z", "พริบตาเทพ", "หลบได้ 3 ครั้งติด", ""],
	"sand": ["a", "พายุทะเลทราย", "ดูดศัตรูเข้ากลาง ตาพร่า", "a1_16"], "sun": ["a", "ดวงตาสุริยะ", "เผาวงกว้างจากฟ้า", "a2_12"], "scale": ["a", "ชั่งหัวใจ", "เลือดน้อยกว่าครึ่ง โดนแรง 2 เท่า", ""], "scarab": ["a", "ด้วงคืนชีพ", "ตายแล้วฟื้น 1 ครั้ง", ""],
	"gung": ["o", "หอกไม่พลาดเป้า", "หอกยักษ์ตกใส่ตัวแรงสุด", "o2_14"], "raven": ["o", "ฝูงอีกา", "รุมจิกต่อเนื่อง 5 วินาที", "o1_12"], "rune": ["o", "อักษรรูนเยือกแข็ง", "แช่แข็งศัตรูในวง 3 วินาที", ""], "roar": ["o", "ฟ้าคำราม", "ค้อนเรียกฟ้าผ่ารอบตัว", ""], "smash": ["o", "ทุบสะเทือนฟ้า", "ทุบพื้น ล้มทั้งวง", ""],
	"dead": ["n", "ปลุกกองทัพกระดูก", "เรียกโครงกระดูก 5 ตัวมาสู้", "n1_14"], "reap": ["n", "เคียวเกี่ยววิญญาณ", "กวาดกว้าง ดูดเลือด", "n2_09"], "ghost": ["n", "วิญญาณล้อมตัว", "กันดาเมจแล้วพุ่งใส่ศัตรู", ""], "fear": ["n", "เสียงกรีดร้อง", "ศัตรูหนี 3 วินาที", ""]}
func gic(id: String, c: Vector2, r: float, col: Color) -> void:
	var ln := func(a: Array, w: float) -> void: draw_polyline(pl(c, r, a), col, r * w, true)
	match id:
		"storm":
			for i in 3: icon("bolt", c + Vector2(-0.42 + 0.42 * i, 0.10 * (1 - i % 2) - 0.05) * r, r * (0.62 if i != 1 else 0.86), col)
		"spear": ln.call([-0.62, 0.62, 0.30, -0.30], 0.11); draw_colored_polygon(pl(c, r, [0.70, -0.70, 0.46, -0.10, 0.10, -0.46]), col); ln.call([-0.10, 0.56, 0.12, 0.26, 0.20, 0.44, 0.48, 0.14], 0.08)
		"tide":
			for i in 3: ln.call([-0.66, -0.26 + 0.32 * i, -0.36, -0.42 + 0.32 * i, -0.02, -0.22 + 0.32 * i, 0.32, -0.42 + 0.32 * i, 0.66, -0.26 + 0.32 * i], 0.12)
		"dashg": 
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
		"smash": ic("quake", c, r, col)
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
func orb(id: String, c: Vector2, r: float, col: Color, name_ := "", z := 17) -> void:
	draw_circle(c, r, Color(INK, 0.92), true, -1, true); draw_circle(c, r - 4, Color(col, 0.20), true, -1, true); draw_arc(c, r - 1, 0, TAU, 48, col, 3, true); gic(id, c, r * 0.78, col)
	if name_ != "": txt(c + Vector2(0, r + z + 2), name_, z, PALE, 1)
func grad(r: Rect2, c: Color, k := 0.30) -> void:
	draw_rect(r, Color(INK, 0.92)); draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(c, 0.03), Color(c, 0.03), Color(c, k), Color(c, k)]))
func foot(r: Rect2, h: float, a := 0.95) -> void:
	draw_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y - h), Vector2(r.end.x, r.end.y - h), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0), Color(INK, a), Color(INK, a)]))
func dark() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(0.060, 0.045, 0.065))
func relic(id: String, r: Rect2, c: Color, up := 0, tag := "") -> void:
	grad(r, c, 0.42)
	if id != "": var z := minf(r.size.x, r.size.y) - 6; draw_texture_rect(T("/tmp/ic_%s.png" % id), Rect2(r.get_center() - Vector2(z, z) / 2, Vector2(z, z)), false)
	draw_rect(r.grow(-1), c, false, 3.0)
	if up > 0: txt(Vector2(r.end.x - 6, r.position.y + 21), "+%d" % up, 18, GOLD, 2, ft)
	if tag != "": txt(Vector2(r.get_center().x, r.end.y + 17), tag, 15, PALE, 1)
func play(r: Rect2, k: float, c: Color) -> void:
	draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(122, 28)), Color(INK, 0.80)); txt(r.position + Vector2(71, 30), "ตัวอย่างสกิล", 17, c, 1)
	foot(r, 46, 0.85); var y := r.end.y - 18; draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 14, y - 9), Vector2(r.position.x + 30, y), Vector2(r.position.x + 14, y + 9)]), PALE)
	var x0 := r.position.x + 44; var x1 := r.end.x - 92; draw_line(Vector2(x0, y), Vector2(x1, y), Color(PALE, 0.3), 5, true); draw_line(Vector2(x0, y), Vector2(lerpf(x0, x1, k), y), c, 5, true); draw_circle(Vector2(lerpf(x0, x1, k), y), 8, PALE, true, -1, true); txt(Vector2(r.end.x - 12, y + 6), "เล่นวนเอง", 15, Color(PALE, 0.8), 2)
	draw_rect(r, Color(c, 0.8), false, 2.5)

# ------------------------------------------------------------------ four bodies
func p_gods() -> void:
	dark(); txt(Vector2(S.position.x, S.position.y + 34), "อาวุธเทพ กดแล้วกลายร่าง", 36, GOLD, 0, ft); txt(Vector2(S.end.x, S.position.y + 32), "ใส่ได้ทุกตัวละคร ได้เกราะและสกิลของเทพองค์นั้น", 20, PALE, 2)
	var W := (S.size.x - 36) / 4.0; var i := 0
	for q in [["z", "ซุส", "spear_z", "หอกสายฟ้าซุส", "เกราะเทพโอลิมปัส ปีกสายฟ้า", ["storm", "spear"], 0], ["a", "อนูบิส", "khopesh", "ดาบเคียวอนูบิส", "เกราะสุสานทอง ปีกฟาโรห์", ["sand", "scale"], 1], ["o", "โอดิน", "gungnir", "หอกกุงเนียร์", "เกราะราชาแห่งเหนือ ปีกอีกา", ["gung", "rune"], 3], ["n", "เจ้าแห่งความตาย", "scythe", "เคียวเก็บวิญญาณ", "ชุดซี่โครง ปีกกระดูก", ["dead", "reap"], 2]]:
		var c: Color = GC[q[0]]; var x := S.position.x + i * (W + 12); var r := Rect2(x, S.position.y + 52, W, 400); sub("/tmp/gp_%s.png" % q[0], r, Rect2(10, 24, 980, 980 * r.size.y / r.size.x)); foot(r, 90); draw_rect(r, Color(c, 0.8), false, 2.5)
		draw_rect(Rect2(x + 10, r.position.y + 10, 108, 28), Color(INK, 0.75)); txt(Vector2(x + 64, r.position.y + 30), GN[q[0]] if q[0] != "n" else "เนโครฯ", 17, c, 1)
		var b := Rect2(r.end.x - 84, r.end.y - 160, 74, 98); sub("/tmp/set%d.png" % q[6], b, Rect2(250, 90, 500, 500 * 98 / 74.0)); draw_rect(b, Color(PALE, 0.6), false, 2.0); txt(Vector2(b.get_center().x, b.end.y + 17), "ก่อนกลายร่าง", 13, PALE, 1)
		txt(Vector2(x + 14, r.end.y - 14), "ร่าง" + q[1], 31, c.lightened(0.3), 0, ft)
		var p := Rect2(x, r.end.y + 8, W, 220); grad(p, c, 0.16); draw_rect(p.grow(-1), Color(c, 0.4), false, 1.5); draw_texture_rect(T("/tmp/ic_%s.png" % q[2]), Rect2(p.position + Vector2(4, 2), Vector2(78, 78)), false); txt(p.position + Vector2(90, 34), q[3], 23, Color(1.0, 0.90, 0.70)); txt(p.position + Vector2(90, 62), q[4], 16, Color(PALE, 0.8)); var k := 0
		for s in q[5]:
			var y := p.position.y + 86 + k * 66; orb(s, Vector2(x + 40, y + 28), 26, c); txt(Vector2(x + 78, y + 25), SK[s][1], 21); txt(Vector2(x + 78, y + 48), SK[s][2], 16, Color(PALE, 0.75)); k += 1
		i += 1

# ------------------------------------------------------------------ the moment
func num(c: Vector2, n: int, col: Color) -> void: draw_circle(c, 19, Color(INK, 0.9), true, -1, true); draw_arc(c, 18, 0, TAU, 32, col, 3, true); txt(c + Vector2(0, 9), str(n), 25, col, 1, ft)
func p_change() -> void:
	dark(); var W := (size.x - 4 * 8) / 3.0; var i := 0
	for q in [["t0_10", "กดปุ่มร่างเทพ", "ตอนปกติหน้าตาเป็นชุดเดิม เกจเต็มแล้วกดได้"], ["t1_07", "ฟ้าผ่าลงตัว", "ศัตรูรอบตัวกระเด็น เราไม่โดนตีช่วงนี้"], ["t2_08", "เป็นร่างซุส 20 วินาที", "เกราะ ปีก และสกิลเปลี่ยนเป็นของเทพ"]]:
		var r := Rect2(8 + i * (W + 8), 8, W, 384); sub("/tmp/gd_%s.jpg" % q[0], r, Rect2(170, 0, 940, 940 * r.size.y / r.size.x)); foot(r, 110); draw_rect(r, Color(GC.z, 0.8), false, 2.5); num(r.position + Vector2(34, r.size.y - 48), i + 1, GC.z); txt(r.position + Vector2(64, r.size.y - 42), q[1], 28, Color(1.0, 0.92, 0.70), 0, ft); txt(r.position + Vector2(64, r.size.y - 14), q[2], 17); i += 1
	i = 0
	for q in [["t_a_09", "ร่างอนูบิส", "a"], ["t_o_09", "ร่างโอดิน", "o"], ["t_n_09", "ร่างเจ้าแห่งความตาย", "n"]]:
		var r := Rect2(8 + i * (W + 8), 400, W, 312); sub("/tmp/gd_%s.jpg" % q[0], r, Rect2(90, 0, 1100, 1100 * r.size.y / r.size.x)); foot(r, 80); draw_rect(r, Color(GC[q[2]], 0.8), false, 2.5); txt(r.position + Vector2(18, r.size.y - 18), q[1], 28, GC[q[2]].lightened(0.35), 0, ft); i += 1

# ------------------------------------------------------------------ twelve relics
func p_relics() -> void:
	dark(); txt(Vector2(S.position.x, S.position.y + 34), "ของเทพ 12 ชิ้น", 36, GOLD, 0, ft); txt(Vector2(S.position.x + 292, S.position.y + 32), "แต่ละชิ้นให้ส่วนหนึ่งของร่างและสกิล ใส่ข้ามเทพได้หมด", 20)
	var W := (S.size.x - 36) / 4.0; var i := 0
	for g in [["z", [["spear_z", "หอกสายฟ้าซุส", "อาวุธ คู่โล่อินทรี", "เกราะทั้งตัว", "storm", "spear"], ["trident", "ตรีศูลโพไซดอน", "อาวุธ", "เกราะทั้งตัว", "tide", "whirl"], ["brace_hermes", "กำไลปีกเฮอร์มีส", "กำไล", "ปีกที่แขน", "dashg"]]], ["a", [["khopesh", "ดาบเคียวอนูบิส", "อาวุธคู่", "เกราะทั้งตัว", "sand", "scale"], ["neck_ra", "สร้อยเนตรรา", "สร้อย", "มงกุฎสุริยะ", "sun"], ["ring_scarab", "แหวนด้วงทอง", "แหวน", "ปีกฟาโรห์", "scarab"]]], ["o", [["gungnir", "หอกกุงเนียร์", "อาวุธสองมือ", "เกราะทั้งตัว", "gung", "rune"], ["hammer", "ค้อนธอร์", "อาวุธ", "เกราะทั้งตัว", "smash", "roar"], ["ring_raven", "แหวนอีกาโอดิน", "แหวน", "ปีกอีกา", "raven"]]], ["n", [["scythe", "เคียวเก็บวิญญาณ", "อาวุธสองมือ", "เกราะทั้งตัว", "dead", "reap"], ["neck_skull", "สร้อยหัวกะโหลก", "สร้อย", "มงกุฎกระดูก", "fear"], ["ear_soul", "ต่างหูตะเกียงวิญญาณ", "ต่างหู", "วิญญาณลอยรอบตัว", "ghost"]]]]:
		var c: Color = GC[g[0]]; var x := S.position.x + i * (W + 12); draw_rect(Rect2(x, S.position.y + 52, W, 40), Color(c.darkened(0.70), 0.95)); draw_rect(Rect2(x, S.position.y + 90, W, 3), c); txt(Vector2(x + W / 2, S.position.y + 81), GN[g[0]], 24, c.lightened(0.3), 1, ft); var k := 0
		for q in g[1]:
			var r := Rect2(x, S.position.y + 100 + k * 195, W, 187); grad(r, c, 0.20); draw_rect(r.grow(-1), Color(c, 0.45), false, 1.5); draw_texture_rect(T("/tmp/ic_%s.png" % q[0]), Rect2(r.position + Vector2(4, 6), Vector2(150, 150)), false)
			if q[0] == "spear_z": draw_texture_rect(T("/tmp/ic_shield_z.png"), Rect2(r.position + Vector2(74, 78), Vector2(84, 84)), false)
			txt(r.position + Vector2(164, 36), q[1], 21, Color(1.0, 0.90, 0.70)); txt(r.position + Vector2(164, 60), q[2], 15, Color(PALE, 0.65)); txt(r.position + Vector2(164, 86), "ร่าง: " + q[3], 16, c.lightened(0.25)); 
			if q.size() > 5:
				for j in 2: orb(q[4 + j], r.position + Vector2(180, 116 + j * 42), 17, c); txt(r.position + Vector2(204, 122 + j * 42), SK[q[4 + j]][1], 17)
			else: orb(q[4], r.position + Vector2(186, 122), 22, c); txt(r.position + Vector2(216, 128), SK[q[4]][1], 18); txt(r.position + Vector2(164, 172), SK[q[4]][2], 14, Color(PALE, 0.75))
			k += 1
		i += 1

# ------------------------------------------------------------------ mixing on the equipment page
func p_mix() -> void:
	back("/tmp/bg_mix.png"); shade(330, 0); var X := size.x * 0.565
	draw_polygon(PackedVector2Array([Vector2(X - 60, 0), Vector2(X, 0), Vector2(X, size.y), Vector2(X - 60, size.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0.92), Color(INK, 0.92), Color(INK, 0)])); draw_rect(Rect2(X, 0, size.x - X, size.y), Color(INK, 0.92))
	title("อุปกรณ์", "อาเรีย  ร่างผสม 4 เทพ"); var z := 88.0; var L := S.position.x + 8; var R0 := X - 142
	var a := [["neck_ra", "a", 6, "สร้อยเนตรรา", "ได้มงกุฎสุริยะ"], ["ring_raven", "o", 4, "แหวนอีกาโอดิน", "ได้ปีกอีกา"], ["brace_hermes", "z", 3, "กำไลเฮอร์มีส", "ได้ปีกที่แขน"], ["scythe", "n", 8, "เคียวเก็บวิญญาณ", "ได้ชุดซี่โครง"]]
	var to := [Vector2(478, 205), Vector2(372, 250), Vector2(392, 402), Vector2(478, 400)]
	for i in 4:
		var r := Rect2(L, S.position.y + 78 + i * 150, z, z); var c: Color = GC[a[i][1]]
		var p := Vector2(r.end.x + 6, r.get_center().y); draw_polyline(PackedVector2Array([p, p + Vector2(34, 0), to[i]]), Color(INK, 0.75), 5, true); draw_polyline(PackedVector2Array([p, p + Vector2(34, 0), to[i]]), c, 2.5, true); draw_circle(to[i], 8, Color(INK, 0.9), true, -1, true); draw_circle(to[i], 5.5, c, true, -1, true)
		relic(a[i][0], r, c, a[i][2]); txt(Vector2(L - 2, r.end.y + 20), a[i][3], 17); txt(Vector2(L - 2, r.end.y + 40), a[i][4], 15, c)
		if i == 0: draw_rect(r.grow(4), PALE, false, 3.0)
	for q in [["แหวน 2", "/tmp/ic_ring10.png", 4], ["ต่างหู", "/tmp/ic_ear1.png", 3], ["ชุด", "", 7]]:
		var i: int = {"แหวน 2": 0, "ต่างหู": 1, "ชุด": 2}[q[0]]; var r := Rect2(R0 + 24, S.position.y + 78 + i * 122, 80, 80); slot(r, q[0], q[1], "n", q[2])
		if q[1] == "": sub("/tmp/bg_sets.png", r.grow(-4), Rect2(1940, 330, 440, 440)); slot_fin(r, 7)
	txt(Vector2(R0 + 64, S.position.y + 78 + 3 * 122 + 12), "ของธรรมดา", 15, Color(PALE, 0.85), 1); txt(Vector2(R0 + 64, S.position.y + 78 + 3 * 122 + 32), "ใส่ร่วมได้", 15, Color(PALE, 0.85), 1)
	button("try", Rect2(X - 420, S.end.y - 62, 190, 60), "ลองกลายร่าง", true, 23); button("off", Rect2(X - 218, S.end.y - 62, 160, 60), "ดูร่างปกติ", false, 21)
	# what it does
	var x := X + 10; var W := S.end.x - x; var c: Color = GC.a; relic("neck_ra", Rect2(x, S.position.y, 84, 84), c); txt(Vector2(x + 98, S.position.y + 34), "สร้อยเนตรรา +6", 29, Color(1.0, 0.90, 0.70), 0, ft); txt(Vector2(x + 98, S.position.y + 62), "เทพอียิปต์  ของระดับเทพ", 17, c); txt(Vector2(x + 98, S.position.y + 84), "ปัญญา +18  แรงสกิล +24%", 17, GOOD)
	var v := Rect2(x, S.position.y + 98, W, 316); sub("/tmp/gd_a2_12.jpg", v, Rect2(20, 0, 1240, 1240 * v.size.y / v.size.x)); play(v, 0.44, c)
	var y := v.end.y + 12; orb("sun", Vector2(x + 34, y + 34), 31, c); txt(Vector2(x + 78, y + 28), "ดวงตาสุริยะ", 27, c.lightened(0.35), 0, ft); txt(Vector2(x + 78, y + 54), "ดวงอาทิตย์เปิดเหนือสนาม เผาทุกตัวในวง 5 เมตร นาน 3 วินาที", 17)
	y += 70; var i := 0
	for q in [["ดาเมจ", "x6.2"], ["คูลดาวน์", "24 วิ"], ["ใช้ได้", "ในร่างเทพ"]]: var r := Rect2(x + i * (W + 8) / 3.0, y, (W + 8) / 3.0 - 8, 48); draw_rect(r, Color(PALE, 0.07)); txt(r.position + Vector2(12, 31), q[0], 17, Color(PALE, 0.7)); txt(Vector2(r.end.x - 12, r.position.y + 32), q[1], 21, PALE, 2); i += 1
	y += 58; draw_rect(Rect2(x, y, W, 46), Color(c, 0.12)); txt(Vector2(x + 14, y + 30), "ในร่างเทพ: มงกุฎสุริยะ ดาเมจไฟเพิ่ม 30%", 18, c.lightened(0.35))
	button("set", Rect2(x, S.end.y - 62, W * 0.60, 60), "ตั้งช่องสกิล", true, 25); button("up", Rect2(x + W * 0.60 + 10, S.end.y - 62, W * 0.40 - 10, 60), "ตีบวก", false, 23)

# ------------------------------------------------------------------ which skill goes where
func p_slots() -> void:
	dark(); title("ตั้งช่องสกิล", "อาเรีย  เลือกได้ทุกสาย"); var y0 := S.position.y + 72; var x := S.position.x; var W := 452.0; var i := 0
	for q in ["ทั้งหมด", "ของเทพ", "สมุดสกิล", "ติดตัว"]: var r := Rect2(x + i * 114, y0, 108, 40); draw_rect(r, Color(GOLD.darkened(0.6), 0.95) if i == 0 else Color(INK, 0.9)); draw_rect(r.grow(-1), Color(GOLD, 1.0 if i == 0 else 0.4), false, 2.0); txt(r.get_center() + Vector2(0, 7), q, 18, PALE, 1); i += 1
	i = 0
	for q in [["dead", "n", "เคียวเก็บวิญญาณ", 1], ["reap", "n", "เคียวเก็บวิญญาณ", 4], ["sun", "a", "สร้อยเนตรรา", 3], ["raven", "o", "แหวนอีกาโอดิน", 2], ["dashg", "z", "กำไลเฮอร์มีส", 0], ["hole", "mage", "สมุดนักเวท", 0], ["bash", "tank", "สมุดแทงค์", 0], ["storm2", "swift", "สมุดโจมตีเร็ว", 0], ["erupt", "great", "สมุดดาบใหญ่", 0], ["meteor", "mage", "สมุดนักเวท", 0]]:
		var r := Rect2(x + (i % 2) * 228, y0 + 50 + (i / 2) * 112, 222, 105); var c: Color = GC.get(q[1], CL.get(q[1], PALE)); var nm: String = SK[q[0]][1] if SK.has(q[0]) else {"hole": "หลุมดำ", "bash": "กระแทกโล่", "storm2": "ฟันพายุ", "erupt": "ปะทุลาวา", "meteor": "อุกกาบาต"}[q[0]]
		grad(r, c, 0.18); draw_rect(r.grow(-1), PALE if i == 0 else Color(c, 0.45), false, 3.5 if i == 0 else 1.5)
		var p := r.position + Vector2(38, 40)
		if SK.has(q[0]): orb(q[0], p, 28, c)
		else: draw_circle(p, 28, Color(INK, 0.92), true, -1, true); draw_circle(p, 24, Color(c, 0.2), true, -1, true); draw_arc(p, 27, 0, TAU, 40, c, 3, true); ic2("storm" if q[0] == "storm2" else q[0], p, 21, c)
		var two := nm.length() > 14; txt(r.position + Vector2(74, 34 if two else 46), "ปลุกกองทัพ" if two and i == 0 else nm if not two else "เคียวเกี่ยว", 20)
		if two: txt(r.position + Vector2(74, 58), "กระดูก" if i == 0 else "วิญญาณ", 20)
		txt(r.position + Vector2(12, 92), "จาก" + q[2], 14, Color(c.lightened(0.3), 0.9))
		if q[3] > 0: draw_circle(r.position + Vector2(r.size.x - 20, 20), 13, GOOD, true, -1, true); txt(r.position + Vector2(r.size.x - 20, 26), str(q[3]), 18, INK, 1, ft, 0)
		i += 1
	# preview
	x += W + 16; var c: Color = GC.n; var v := Rect2(x, y0, 560, 330); sub("/tmp/gd_n1_14.jpg", v, Rect2(30, 0, 1220, 1220 * v.size.y / v.size.x)); play(v, 0.62, c); var y := v.end.y
	txt(Vector2(x, y + 42), "ปลุกกองทัพกระดูก", 33, c.lightened(0.35), 0, ft); txt(Vector2(v.end.x, y + 38), "จากเคียวเก็บวิญญาณ", 17, c, 2); txt(Vector2(x, y + 74), "เรียกโครงกระดูก 5 ตัวขึ้นจากพื้น ช่วยสู้ 12 วินาที", 19); txt(Vector2(x, y + 100), "ตัวที่ตายจะระเบิดใส่ศัตรูใกล้ๆ", 19); i = 0
	for q in [["ดาเมจต่อตัว", "x0.8"], ["อยู่นาน", "12 วิ"], ["คูลดาวน์", "28 วิ"]]: var r := Rect2(x + i * 189, y + 118, 182, 50); draw_rect(r, Color(PALE, 0.07)); txt(r.position + Vector2(10, 32), q[0], 16, Color(PALE, 0.7)); txt(Vector2(r.end.x - 10, r.position.y + 33), q[1], 21, PALE, 2); i += 1
	txt(Vector2(x, y + 200), "คอมโบแนะนำ", 18, GOLD); txt(Vector2(x + 112, y + 200), "ฝูงอีกาตรึงศัตรู > กองทัพกระดูกรุม > ดวงตาสุริยะปิดท้าย", 17); button("put", Rect2(x, S.end.y - 62, 270, 60), "ใส่ช่อง 1", true, 25); button("cl", Rect2(x + 282, S.end.y - 62, 278, 60), "ลองใช้ในห้องซ้อม", false, 21)
	# the buttons as they lie under the thumb
	x += 576; W = S.end.x - x; var p := Rect2(x, y0, W, S.end.y - y0); panel(p); var k := 0
	for q in ["ร่างปกติ", "ร่างเทพ"]: var r := Rect2(x + 8 + k * (W - 8) / 2.0, y0 + 8, (W - 8) / 2.0 - 8, 48); draw_rect(r, Color(0.44, 0.09, 0.08, 0.95) if k == 1 else Color(INK, 0.9)); draw_rect(r.grow(-1), Color(GOLD, 1.0 if k == 1 else 0.4), false, 2.5); txt(r.get_center() + Vector2(0, 8), q, 22, PALE if k == 1 else Color(PALE, 0.6), 1); k += 1
	txt(Vector2(p.get_center().x, y0 + 86), "แตะสกิลซ้าย แล้วแตะช่อง", 18, Color(PALE, 0.8), 1); var A := Vector2(p.end.x - 86, p.end.y - 138)
	draw_circle(A, 70, Color(INK, 0.9), true, -1, true); draw_circle(A, 60, Color(0.44, 0.09, 0.08, 0.6), true, -1, true); draw_arc(A, 69, 0, TAU, 60, Color(GOLD, 0.6), 4, true); ic("sword", A, 44, Color(PALE, 0.7)); txt(A + Vector2(0, 54), "โจมตี", 17, Color(PALE, 0.7), 1)
	k = 0
	for q in [["dead", "n", Vector2(-292, 34)], ["raven", "o", Vector2(-282, -98)], ["sun", "a", Vector2(-196, -204)], ["reap", "n", Vector2(-70, -258)]]:
		var cc: Vector2 = A + q[2] * Vector2(0.98, 1.0); var gc: Color = GC[q[1]]
		if k == 0: draw_arc(cc, 56, 0, TAU, 48, PALE, 4, true)
		orb(q[0], cc, 46, gc); draw_circle(cc + Vector2(-36, -34), 14, Color(INK, 0.95), true, -1, true); draw_arc(cc + Vector2(-36, -34), 13, 0, TAU, 24, GOLD, 2, true); txt(cc + Vector2(-36, -27), str(k + 1), 19, GOLD, 1, ft, 0); txt(cc + Vector2(0, 78 if k == 0 else 66), ["กองทัพกระดูก", "ฝูงอีกา", "ดวงตาสุริยะ", "เคียวเกี่ยว"][k], 17, PALE, 1); k += 1
	var d := A + Vector2(-156, -20); draw_circle(d, 48, Color(INK, 0.9), true, -1, true); draw_circle(d, 40, Color(0.16, 0.40, 0.34, 0.6), true, -1, true); draw_arc(d, 47, 0, TAU, 48, Color(0.62, 0.95, 0.82, 0.6), 3, true); ic("dodge", d, 30, Color(PALE, 0.7)); txt(d + Vector2(0, 66), "หลบ", 16, Color(PALE, 0.7), 1)
	var e := A + Vector2(-72, -138); draw_circle(e, 46, Color(INK, 0.92), true, -1, true); draw_circle(e, 40, Color(GOLD, 0.25), true, -1, true); draw_arc(e, 45, 0, TAU, 48, GOLD, 4, true); wingic(e, 32, GOLD); txt(e + Vector2(0, 64), "ร่างเทพ", 17, GOLD, 1)
func wingic(c: Vector2, r: float, col: Color) -> void:
	for g in [-1, 1]:
		for i in 4: var a := deg_to_rad(18 + 27 * i); var u := Vector2(g * sin(a), -cos(a)); var s := c + Vector2(g * 0.14, 0.30 - 0.04 * i) * r; draw_line(s, s + u * r * (0.98 - 0.14 * i), col, r * 0.13, true)
	draw_circle(c + Vector2(0, 0.10) * r, r * 0.20, col, true, -1, true)

# ------------------------------------------------------------------ in a fight
func p_war() -> void:
	back("/tmp/gd_x0_wide.png"); foot(Rect2(Vector2.ZERO, size), 260, 0.55)
	draw_circle(Vector2(S.position.x + 44, S.position.y + 46), 42, Color(INK, 0.9), true, -1, true); draw_arc(Vector2(S.position.x + 44, S.position.y + 46), 42, 0, TAU, 48, GOLD, 4, true); wingic(Vector2(S.position.x + 44, S.position.y + 46), 30, GOLD)
	txt(Vector2(S.position.x + 100, S.position.y + 28), "อาเรีย  เลเวล 24", 21); bar(Rect2(S.position.x + 102, S.position.y + 40, 320, 18), 0.82, 0.86, Color(0.86, 0.20, 0.16)); txt(Vector2(S.position.x + 102, S.position.y + 88), "ร่างเทพเหลือ 14 วินาที", 18, GOLD); bar(Rect2(S.position.x + 102, S.position.y + 96, 260, 9), 0.70, 0.70, GOLD)
	var m := Vector2(size.x * 0.5, S.position.y + 40); var n := 0
	for q in [["n", "เกราะเนโคร"], ["a", "มงกุฎรา"], ["o", "ปีกอีกา"], ["z", "ปีกเฮอร์มีส"]]: var r := Rect2(m.x - 258 + n * 130, m.y - 26, 122, 36); draw_rect(r, Color(INK, 0.78)); draw_rect(r.grow(-1), Color(GC[q[0]], 0.8), false, 2.0); txt(r.get_center() + Vector2(0, 7), q[1], 17, GC[q[0]].lightened(0.3), 1); n += 1
	button("pause", Rect2(S.end.x - 56, S.position.y, 56, 50), "II", false, 22)
	var J := Vector2(S.position.x + 130, S.end.y - 118); draw_circle(J, 92, Color(INK, 0.40), true, -1, true); draw_arc(J, 92, 0, TAU, 64, Color(PALE, 0.45), 3, true); draw_circle(J + Vector2(22, -34), 38, Color(PALE, 0.55), true, -1, true)
	var A := Vector2(S.end.x - 92, S.end.y - 92)
	draw_circle(A, 76, Color(INK, 0.80), true, -1, true); draw_circle(A - Vector2(0, 7), 68, Color(0.44, 0.09, 0.08, 0.9), true, -1, true); draw_arc(A, 76, 0, TAU, 64, GOLD, 5, true); gic("reap", A - Vector2(0, 8), 50, PALE); txt(A + Vector2(0, 58), "โจมตี", 20, PALE, 1)
	var d := A + Vector2(-158, -28); draw_circle(d, 52, Color(INK, 0.84), true, -1, true); draw_circle(d - Vector2(0, 5), 45, Color(0.16, 0.40, 0.34, 0.95), true, -1, true); draw_arc(d, 51, 0, TAU, 48, Color(0.62, 0.95, 0.82), 4, true); ic("dodge", d - Vector2(0, 6), 32, PALE); txt(d + Vector2(0, 37), "หลบ 3", 18, PALE, 1); n = 0
	for q in [["dead", "n", Vector2(-291, 23), 0.0, "กองทัพกระดูก"], ["raven", "o", Vector2(-284, -100), 0.72, "ฝูงอีกา"], ["sun", "a", Vector2(-208, -200), 0.0, "ดวงตาสุริยะ"], ["reap", "n", Vector2(-96, -262), 0.0, "เคียวเกี่ยว"]]:
		var c: Vector2 = A + q[2]; var gc: Color = GC[q[1]]; orb(q[0], c, 46, gc if q[3] == 0.0 else Color(gc, 0.45), q[4], 16)
		if q[3] > 0.0: var pp := PackedVector2Array([c]); (func(): for j in 33: pp.append(c + Vector2.from_angle(-PI / 2 + TAU * (1.0 - q[3]) + TAU * q[3] * j / 32.0) * 42)).call(); draw_colored_polygon(pp, Color(0, 0, 0, 0.55)); txt(c + Vector2(0, 13), "13", 36, PALE, 1, ft, 8)
	var e := A + Vector2(-70, -142); draw_circle(e, 54, Color(GOLD, 0.25), true, -1, true); draw_circle(e, 48, Color(INK, 0.92), true, -1, true); draw_circle(e, 42, Color(GOLD, 0.30), true, -1, true); draw_arc(e, 47, -PI / 2, -PI / 2 + TAU * 0.70, 48, GOLD, 6, true); wingic(e - Vector2(0, 4), 32, Color(1.0, 0.92, 0.7)); txt(e + Vector2(0, 38), "14", 21, GOLD, 1, ft)

# ------------------------------------------------------------------ the skills
func p_gfx() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.035, 0.05)); var W := (size.x - 5 * 8) / 4.0; var H := (size.y - 3 * 8) / 2.0; var i := 0
	for id in ["storm", "sand", "gung", "dead", "spear", "sun", "raven", "reap"]:
		var q: Array = SK[id]; var c: Color = GC[q[0]]; var r := Rect2(8 + (i % 4) * (W + 8), 8 + (i / 4) * (H + 8), W, H); var w := 720.0 * W / H; sub("/tmp/gd_%s.jpg" % q[3], r, Rect2({"spear": 90, "reap": 230}.get(id, 215), 0, w, 720)); foot(r, 96); draw_rect(r, Color(c, 0.7), false, 2.5)
		orb(id, r.position + Vector2(36, H - 40), 26, c); txt(r.position + Vector2(74, H - 42), q[1], 24, c.lightened(0.35), 0, ft); txt(r.position + Vector2(74, H - 16), q[2], 16); draw_rect(Rect2(r.position + Vector2(8, 8), Vector2(116, 27)), Color(INK, 0.72)); txt(r.position + Vector2(66, 27), GN[q[0]] if q[0] != "n" else "เนโครฯ", 16, c, 1); i += 1
