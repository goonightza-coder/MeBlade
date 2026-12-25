extends "res://scripts/hud.gd"
## Draws design pictures of pages that do not exist yet. --page=make --out=/tmp/x.png
var P := ""
var tx := {}
const GOOD := Color(0.55, 0.95, 0.60)
const CL := {"tank": Color(0.45, 0.66, 1.0), "swift": Color(0.86, 0.45, 1.0), "mage": Color(0.38, 0.85, 1.0), "great": Color(1.0, 0.52, 0.25), "all": Color(0.93, 0.76, 0.46)}
const CN := {"tank": "แทงค์", "swift": "โจมตีเร็ว", "mage": "นักเวท", "great": "ดาบใหญ่", "all": "ทั่วไป"}
const BOOK := {
	"tank": [["bash", "กระแทกโล่", "ศัตรูตรงหน้ามึน"], ["charge", "พุ่งชน", "พุ่งเข้าชนตัวไกล"], ["disk", "ขว้างโล่", "เด้งไปโดนตัวถัดไป"], ["quake", "ทุบพื้น", "รอบตัวมึนทั้งหมด"], ["wall", "กำแพงแสง", "กันดาเมจทั้งทีม"], ["heal", "ฟื้นพลัง", "ฟื้นเลือดทั้งทีม"], ["judge", "ดาบพิพากษา", "ดาบแสงตกใส่ศัตรู", 1], ["rock", "ปราการหิน", "หินล้อมตัว ลดดาเมจ", 1], ["chain", "โซ่ดึง", "ดึงตัวไกลเข้ามา", 1], ["taunt", "ท้าทาย", "ศัตรูหันมาตีเรา", 1], ["thorn", "เกราะหนาม", "โดนตีแล้วสะท้อน", 1], ["banner", "ธงศึก", "ทั้งทีมตีแรงขึ้น", 1]],
	"swift": [["pierce", "พุ่งทะลุ", "ไปโผล่ด้านหลัง"], ["storm", "ฟันพายุ", "ฟันรอบตัว 4 ครั้ง"], ["knives", "มีดบิน", "ขว้างมีด 3 เล่ม"], ["clone", "ร่างเงา", "ล่อศัตรูแทนเรา"], ["poison", "ดาบพิษ", "ฟันแล้วติดพิษ"], ["vanish", "ล่องหน", "ครั้งถัดไปแรงมาก"], ["rain", "ฝนมีด", "มีดเงาตกทั้งวง", 1], ["disc", "วงจักรเงา", "จักรหมุนรอบตัว", 1], ["step", "ก้าวพริบตา", "ฟันทุกตัวรอบสนาม", 1], ["smoke", "ระเบิดควัน", "ศัตรูมองไม่เห็น", 1], ["drain", "ดูดเลือด", "ตีแล้วเลือดเพิ่ม", 1], ["mark", "หมายหัว", "เป้าโดนตีแรงขึ้น", 1]],
	"mage": [["fire", "เพลิง", "ลูกไฟระเบิด"], ["bolt", "สายฟ้า", "ผ่าตัวเดียวจนมึน"], ["ice", "น้ำแข็ง", "แช่แข็งเป็นกลุ่ม"], ["meteor", "อุกกาบาต", "ถล่มวงกว้าง"], ["barrier", "บาเรีย", "กันดาเมจตัวเอง"], ["heal", "ฟื้นพลัง", "ฟื้นเลือดทั้งทีม"], ["hole", "หลุมดำ", "ดูดศัตรูมารวมกัน", 1], ["tornado", "พายุหมุน", "หอบศัตรูลอยขึ้น", 1], ["ray", "ลำแสงดารา", "ยิงทะลุเป็นเส้น", 1], ["chainbolt", "สายฟ้าลูกโซ่", "กระโดดหลายตัว", 1], ["firewall", "กำแพงไฟ", "กั้นทางและเผา", 1], ["slow", "หยุดเวลา", "ศัตรูช้าลงทั้งสนาม", 1]],
	"great": [["sweep", "ฟันกวาด", "กวาดรอบตัว"], ["split", "ผ่าปฐพี", "ผ่าพื้น เสียหลัก"], ["leap", "กระโดดฟัน", "ฟันจากฟ้า"], ["wave", "คลื่นดาบ", "ทะลุทุกตัว"], ["rage", "คลั่ง", "ตีแรงขึ้น 7 วินาที"], ["shout", "คำราม", "รอบตัวมึน"], ["erupt", "ปะทุลาวา", "ลาวาพุ่งเป็นแนว", 1], ["spin", "หมุนดาบ", "หมุนฟันไม่หยุด", 1], ["stab", "แทงทะลวง", "ทะลุการ์ด", 1], ["blood", "เลือดแลกพลัง", "เสียเลือด ตีแรงมาก", 1], ["execute", "ฟันสังหาร", "เลือดน้อยยิ่งแรง", 1], ["pull", "วังวนดาบ", "ดูดศัตรูเข้าดาบ", 1]],
	"all": [["p_hp", "กายเหล็ก", "เลือดมากขึ้น", 1], ["p_crit", "ตาเหยี่ยว", "คริติคอลมากขึ้น", 1], ["p_regen", "ฟื้นตัว", "เลือดค่อยๆ เพิ่ม", 1], ["p_walk", "เท้าไว", "เดินเร็วขึ้น", 1], ["p_gold", "โชคทอง", "ได้เงินมากขึ้น", 1], ["p_cd", "สมาธิ", "สกิลพร้อมเร็วขึ้น", 1], ["p_res", "ผิวมังกร", "รับดาเมจน้อยลง", 1], ["p_dash", "พุ่งคู่", "หลบได้เพิ่ม 1 ครั้ง", 1]]}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--page="): P = a.trim_prefix("--page=")
	mouse_filter = MOUSE_FILTER_IGNORE; more.h = self; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var out := "/tmp/mock_%s.png"
	for p in P.split(","):
		P = p; queue_redraw()
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out % p)
	get_tree().quit()
func T(f: String) -> Texture2D:
	if not tx.has(f):
		var i := Image.load_from_file(f); i.generate_mipmaps(); tx[f] = ImageTexture.create_from_image(i)
	return tx[f]
func back(f: String) -> void: draw_texture_rect(T(f), Rect2(Vector2.ZERO, size), false)
func panel(r: Rect2, c := GOLD, a := 0.86) -> void: draw_rect(r, Color(INK, a)); draw_rect(r.grow(-1), Color(c, 0.40), false, 2.0)
func sub(f: String, r: Rect2, src: Rect2) -> void: draw_texture_rect_region(T(f), r, src)
func face_(i: int, r: Rect2, on := false) -> void:
	var cx: float = [160, 890, 1650, 2375, 3135, 150, 900, 1650, 2380, 3120][i]; var y0: float = 0.0 if i < 5 else [80, 80, 100, 40, 90][i - 5]; var w := 380.0
	sub("/tmp/f%d.png" % (i / 5), r, Rect2(clampf(cx - w / 2, 0, 3400 - w), y0, w, w * r.size.y / r.size.x))
	draw_rect(r, GOLD if on else Color(PALE, 0.28), false, 4.0 if on else 1.5)
func title(s: String, note := "") -> void:
	button("back", Rect2(S.position.x, S.position.y, 118, 52), "กลับ", false, 23)
	txt(Vector2(S.position.x + 138, S.position.y + 41), s, 40, GOLD, 0, ft, 10)
	if note != "": txt(Vector2(S.position.x + 158 + ft.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, S.position.y + 38), note, 20, PALE)
func shade(l: float, r: float) -> void:
	if l > 0: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(l, 0), Vector2(l, size.y), Vector2(0, size.y)]), PackedColorArray([Color(INK, 0.9), Color(INK, 0), Color(INK, 0), Color(INK, 0.9)]))
	if r > 0: draw_polygon(PackedVector2Array([Vector2(size.x - r, 0), Vector2(size.x, 0), size, Vector2(size.x - r, size.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0.9), Color(INK, 0.9), Color(INK, 0)]))
func cicon(c: String, p: Vector2, r: float) -> void:
	draw_circle(p, r, Color(INK, 0.9), true, -1, true); draw_circle(p, r - 3, Color(CL[c].darkened(0.55), 1), true, -1, true); draw_arc(p, r, 0, TAU, 40, CL[c], 3, true)
	ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[c], p, r * 0.66, PALE)
func _draw() -> void:
	btn.clear(); S = Rect2(34, 20, size.x - 68, size.y - 40)
	call("p_" + P)

# ------------------------------------------------------------------ a person is made
func swatch(x: float, y: float, cols: Array, on: int) -> void:
	for i in cols.size():
		var c := Vector2(x + 20 + i * 43, y); draw_circle(c, 18, Color(INK, 0.9), true, -1, true); draw_circle(c, 15.5, cols[i], true, -1, true)
		if i == on: draw_arc(c, 20, 0, TAU, 32, GOLD, 3.5, true)
func slider(x: float, y: float, w: float, s: String, v: float, a := "", b := "") -> void:
	txt(Vector2(x, y), s, 20); txt(Vector2(x + 104, y - 1), a, 15, Color(PALE, 0.6)); txt(Vector2(x + w, y - 1), b, 15, Color(PALE, 0.6), 2)
	var x0 := x + 152; var x1 := x + w - 46; draw_line(Vector2(x0, y - 6), Vector2(x1, y - 6), Color(PALE, 0.25), 6, true); draw_line(Vector2(x0, y - 6), Vector2(lerpf(x0, x1, v), y - 6), GOLD, 6, true); draw_circle(Vector2(lerpf(x0, x1, v), y - 6), 12, PALE, true, -1, true); draw_arc(Vector2(lerpf(x0, x1, v), y - 6), 12, 0, TAU, 24, GOLD, 3, true)
func p_make() -> void:
	back("/tmp/bg_make.png"); shade(560, 560); title("สร้างตัวละคร", "ช่อง 1 จาก 4")
	var x := S.position.x; var W := 420.0; var y := S.position.y + 70
	panel(Rect2(x, y, W, S.end.y - y))
	button("f", Rect2(x + 14, y + 14, W / 2 - 20, 54), "หญิง", true, 25); button("m", Rect2(x + W / 2 + 6, y + 14, W / 2 - 20, 54), "ชาย", false, 25)
	txt(Vector2(x + 16, y + 102), "หน้าตาและทรงผม", 21, GOLD); txt(Vector2(x + W - 16, y + 102), "หญิง 5  ชาย 5", 16, Color(PALE, 0.6), 2)
	var z := (W - 28 - 4 * 8) / 5.0
	for i in 10: face_(i, Rect2(x + 14 + (i % 5) * (z + 8), y + 114 + (i / 5) * (z * 1.62 + 8), z, z * 1.62), i == 0)
	var y2 := y + 114 + 2 * (z * 1.62 + 8) + 22
	txt(Vector2(x + 16, y2 + 4), "สีผม", 20, GOLD); swatch(x + 78, y2 - 2, [Color(0.06, 0.05, 0.06), Color(0.30, 0.16, 0.09), Color(0.50, 0.11, 0.08), Color(0.80, 0.60, 0.32), Color(0.85, 0.87, 0.92), Color(0.20, 0.30, 0.62), Color(0.42, 0.20, 0.55)], 0)
	txt(Vector2(x + 16, y2 + 54), "สีตา", 20, GOLD); swatch(x + 78, y2 + 48, [Color(0.36, 0.19, 0.08), Color(0.12, 0.42, 0.60), Color(0.24, 0.48, 0.18), Color(0.45, 0.25, 0.75), Color(0.62, 0.12, 0.10), Color(0.72, 0.52, 0.12), Color(0.35, 0.38, 0.42)], 0)
	txt(Vector2(x + 16, y2 + 104), "สีผิว", 20, GOLD); swatch(x + 78, y2 + 98, [Color(0.93, 0.77, 0.69), Color(0.86, 0.67, 0.55), Color(0.76, 0.56, 0.42), Color(0.62, 0.42, 0.30), Color(0.46, 0.29, 0.20), Color(0.32, 0.19, 0.13)], 0)
	x = S.end.x - W; panel(Rect2(x, y, W, S.end.y - y - 86))
	txt(Vector2(x + 18, y + 38), "ชื่อ", 21, GOLD); draw_rect(Rect2(x + 66, y + 12, W - 82, 40), Color(PALE, 0.10)); draw_rect(Rect2(x + 66, y + 12, W - 82, 40), Color(GOLD, 0.6), false, 2.0); txt(Vector2(x + 80, y + 41), "อาเรีย", 25)
	txt(Vector2(x + 18, y + 90), "ปรับเอง", 21, GOLD)
	var i := 0
	for q in [["ตา", 0.80, "เล็ก", "โต"], ["หางตา", 0.55, "ตก", "ชี้"], ["คิ้ว", 0.60, "บาง", "หนา"], ["จมูก", 0.28, "แคบ", "กว้าง"], ["สันจมูก", 0.45, "ต่ำ", "สูง"], ["ปาก", 0.40, "เล็ก", "ใหญ่"], ["กราม", 0.22, "เรียว", "กว้าง"], ["กล้าม", 0.42, "น้อย", "มาก"], ["รูปร่าง", 0.30, "ผอม", "หนา"]]:
		slider(x + 18, y + 130 + i * 43, W - 36, q[0], q[1], q[2], q[3]); i += 1
	button("rnd", Rect2(x, S.end.y - 72, 130, 72), "สุ่ม", false, 26); button("ok", Rect2(x + 142, S.end.y - 72, W - 142, 72), "สร้างตัวละคร", true, 28)
	txt(Vector2(size.x * 0.5, S.end.y - 8), "ไม่ต้องเลือกคลาส คลาสมาจากอาวุธที่ใส่", 22, PALE, 1)

# ------------------------------------------------------------------ four of them
func p_four() -> void:
	back("/tmp/bg_four.png"); draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.62), Vector2(size.x, size.y * 0.62), size, Vector2(0, size.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0), Color(INK, 0.95), Color(INK, 0.95)]))
	draw_rect(Rect2(0, 0, size.x, 84), Color(INK, 0.55)); title("ตัวละครของฉัน", "4/4 คน   เลเวลและของใครของมัน")
	more.gold(Vector2(S.end.x, S.position.y + 38), 92180400, 28)
	var W := (S.size.x - 48) / 4.0; var i := 0
	for q in [["อาเรีย", "mage", 24, "ไม้เท้าราตรีดารา", 4120, 0.62], ["เคล", "tank", 21, "ดาบมังกรหยก + โล่", 3870, 0.35], ["ไลรา", "swift", 19, "มีดคู่จิ้งจอกเพลิง", 3410, 0.80], ["ดอร์น", "great", 22, "ดาบใหญ่อัสนี", 3990, 0.15]]:
		var r := Rect2(S.position.x + i * (W + 16), S.end.y - 178, W, 178); var c: Color = CL[q[1]]
		draw_rect(r, Color(INK, 0.86)); draw_rect(r.grow(-1), Color(c, 1.0 if i == 0 else 0.45), false, 4.0 if i == 0 else 2.0); draw_rect(Rect2(r.position, Vector2(W, 5)), c)
		txt(r.position + Vector2(16, 44), q[0], 33, PALE, 0, ft); txt(r.position + Vector2(W - 16, 42), "เลเวล %d" % q[2], 23, GOLD, 2)
		cicon(q[1], r.position + Vector2(36, 80), 20); txt(r.position + Vector2(66, 87), CN[q[1]], 23, c.lightened(0.3)); txt(r.position + Vector2(W - 16, 87), "พลังรวม %s" % Gear.money(q[4]), 19, PALE, 2)
		bar(Rect2(r.position + Vector2(16, 108), Vector2(W - 42, 7)), q[5], q[5], Color(0.45, 0.70, 1.0))
		if i == 0: draw_rect(Rect2(r.position + Vector2(12, 126), Vector2(W - 24, 42)), Color(c.darkened(0.5), 0.95)); txt(Vector2(r.get_center().x, r.position.y + 155), "ตัวที่เราเล่น", 22, PALE, 1)
		else:
			button("a%d" % i, Rect2(r.position + Vector2(12, 126), Vector2(W / 2 - 18, 42)), "เล่นตัวนี้", false, 20); button("b%d" % i, Rect2(r.position + Vector2(W / 2 + 6, 126), Vector2(W / 2 - 18, 42)), "ไปช่วยสู้", i != 3, 20)
		i += 1

# ------------------------------------------------------------------ the weapon makes the class
func p_cls() -> void:
	back("/tmp/bg_cls.png"); title("คนเดียวกัน เปลี่ยนคลาสตามอาวุธ")
	var X := [0.115, 0.375, 0.610, 0.880]; var i := 0
	for q in [["tank", "ดาบ + โล่", "sword_r"], ["swift", "มีดคู่", "dagger_r"], ["mage", "ไม้เท้า", "staff_r"], ["great", "ดาบใหญ่", "great_r"]]:
		var W := (S.size.x - 48) / 4.0; var r := Rect2(S.position.x + i * (W + 16), S.end.y - 92, W, 92); panel(r, CL[q[0]], 0.80)
		draw_texture_rect(T("/tmp/ic_%s.png" % q[2]), Rect2(r.position + Vector2(8, 6), Vector2(80, 80)), false)
		if q[0] == "tank": draw_texture_rect(T("/tmp/ic_shield_r.png"), Rect2(r.position + Vector2(62, 6), Vector2(80, 80)), false)
		txt(r.position + Vector2(150, 38), q[1], 24); draw_polyline(PackedVector2Array([r.position + Vector2(152, 64), r.position + Vector2(162, 72), r.position + Vector2(152, 80)]), GOLD, 3, true); txt(r.position + Vector2(174, 80), CN[q[0]], 29, CL[q[0]].lightened(0.25), 0, ft); i += 1

# ------------------------------------------------------------------ dressing up, attributes
func slot(r: Rect2, name_: String, tex: String, tier: String, up: int, sk := true) -> void:
	var c: Color = {"c": Color(0.80, 0.83, 0.88), "r": Color(0.47, 0.69, 1.0), "l": Color(1.0, 0.75, 0.35), "n": Color(0.80, 0.45, 1.0), "": Color(PALE, 0.3)}[tier]
	draw_rect(r, Color(INK, 0.86)); draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(c, 0.03), Color(c, 0.03), Color(c, 0.30), Color(c, 0.30)]))
	if tex != "":
		var t := T(tex); var z := r.size.x - 10
		if tex.contains("bg_"): sub(tex, r.grow(-4), Rect2(1990, 200, 460, 460))
		else: draw_texture_rect(t, Rect2(r.get_center() - Vector2(z, z) / 2, Vector2(z, z)), false)
	draw_rect(r.grow(-1), Color(c, 0.9), false, 2.5)
	if up > 0: txt(Vector2(r.end.x - 7, r.position.y + 21), "+%d" % up, 18, GOLD, 2, ft)
	if sk and tex != "": draw_circle(r.position + Vector2(14, 14), 10, Color(0.42, 0.10, 0.62), true, -1, true); draw_arc(r.position + Vector2(14, 14), 10, 0, TAU, 20, Color(0.85, 0.6, 1.0), 2, true); ic("nova", r.position + Vector2(14, 14), 8, PALE)
	txt(Vector2(r.get_center().x, r.end.y + 17), name_, 16, PALE, 1)
func p_dress() -> void:
	back("/tmp/bg_dress.png"); shade(330, 0); var X := size.x * 0.535
	draw_polygon(PackedVector2Array([Vector2(X - 90, 0), Vector2(X, 0), Vector2(X, size.y), Vector2(X - 90, size.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0.90), Color(INK, 0.90), Color(INK, 0)])); draw_rect(Rect2(X, 0, size.x - X, size.y), Color(INK, 0.90))
	title("อาเรีย"); cicon("mage", Vector2(S.position.x + 298, S.position.y + 28), 22); txt(Vector2(S.position.x + 330, S.position.y + 38), "นักเวท", 26, CL.mage.lightened(0.3))
	var z := 92.0; var L := S.position.x + 10; var Rr := X - 120
	var a := [["หมวก", "/tmp/bg_sets.png", "n", 5], ["ชุด", "/tmp/bg_sets.png", "n", 7], ["ต่างหู", "/tmp/ic_ear1.png", "n", 3], ["สร้อย", "/tmp/ic_neck8.png", "n", 6], ["กำไล", "/tmp/ic_brace1.png", "n", 2]]
	for i in 5:
		var r := Rect2(L, S.position.y + 74 + i * 120, z, z)
		if i == 0: slot(r, a[i][0], "", "n", a[i][3]); sub("/tmp/bg_sets.png", r.grow(-4), Rect2(2030, 180, 260, 260)); slot_fin(r, 5)
		elif i == 1: slot(r, a[i][0], "", "n", a[i][3]); sub("/tmp/bg_sets.png", r.grow(-4), Rect2(1940, 330, 440, 440)); slot_fin(r, 7)
		else: slot(r, a[i][0], a[i][1], a[i][2], a[i][3])
	var b := [["อาวุธ", "/tmp/ic_staff_n.png", "n", 8], ["มือซ้าย", "", "", 0], ["แหวน 1", "/tmp/ic_ring10.png", "n", 4], ["แหวน 2", "/tmp/ic_ring4.png", "r", 6, false]]
	for i in 4: slot(Rect2(Rr - 14, S.position.y + 74 + i * 120, z, z), b[i][0], b[i][1], b[i][2], b[i][3], b[i].size() < 5)
	var gr := Rect2(Rr - 14, S.position.y + 74 + 120, z, z); txt(gr.get_center() + Vector2(0, 2), "ใส่โล่ได้", 14, Color(PALE, 0.55), 1); txt(gr.get_center() + Vector2(0, 20), "เมื่อถือดาบ", 14, Color(PALE, 0.55), 1)
	button("best", Rect2(Rr - 58, S.end.y - 78, 150, 56), "ใส่ชุดแรงสุด", false, 19)
	# right side
	var x := X + 12; var W := S.end.x - x
	txt(Vector2(x, S.position.y + 38), "เลเวล 24", 32, GOLD, 0, ft); bar(Rect2(x + 164, S.position.y + 18, W - 330, 12), 0.62, 0.62, Color(0.45, 0.70, 1.0)); txt(Vector2(x + W, S.position.y + 34), "พลังรวม 4,120", 21, PALE, 2); txt(Vector2(x + 164, S.position.y + 50), "ประสบการณ์ 775/1,250", 15, Color(PALE, 0.7))
	var y := S.position.y + 72; txt(Vector2(x, y + 18), "ค่าสถานะ", 22, GOLD); txt(Vector2(x + W, y + 18), "แต้มเหลือ 3", 21, GOOD, 2)
	var i := 0
	for q in [["พลัง", 18, 4, "ตีหนัก"], ["กาย", 26, 9, "เลือด ป้องกัน"], ["ว่องไว", 22, 6, "เดิน คริติคอล"], ["ปัญญา", 41, 18, "แรงสกิล คูลดาวน์"], ["โชค", 13, 5, "ของตก เงิน"]]:
		var r := Rect2(x, y + 32 + i * 40, W, 36); draw_rect(r, Color(PALE, 0.05 if i % 2 else 0.09)); txt(r.position + Vector2(12, 26), q[0], 22); txt(r.position + Vector2(112, 25), q[3], 16, Color(PALE, 0.6))
		txt(r.position + Vector2(W - 156, 27), str(q[1]), 25, PALE, 2, ft); txt(r.position + Vector2(W - 144, 26), "+%d จากของ" % q[2], 17, GOOD); button("s%d" % i, Rect2(r.end.x - 40, r.position.y + 2, 36, 32), "+", true, 24); i += 1
	y += 32 + 5 * 40 + 14; i = 0
	for q in [["เลือด", "1,840"], ["โจมตี", "412"], ["แรงสกิล", "+68%"], ["ป้องกัน", "22%"], ["คริติคอล", "14%"], ["คูลดาวน์", "-26%"]]:
		var c := Vector2(x + (i % 3) * W / 3.0, y + (i / 3) * 36); txt(c + Vector2(4, 22), q[0], 18, Color(PALE, 0.75)); txt(c + Vector2(W / 3.0 - 18, 23), q[1], 22, PALE, 2, ft); i += 1
	y += 84; txt(Vector2(x, y + 18), "สกิลที่ติดมากับของ", 22, GOLD); i = 0
	for q in [["/tmp/ic_staff_n.png", "ดาวตก", "โจมตีครบ 5 ครั้ง ดาวตกใส่ศัตรู", "ไม้เท้าราตรีดารา"], ["/tmp/ic_ring10.png", "ประจุอัสนี", "คริติคอลแล้วฟ้าผ่าตัวข้างๆ", "แหวนแก่นอัสนี"], ["/tmp/ic_neck8.png", "แสงดารา", "ใช้ไม้ตายแล้วฟื้นเลือด 15%", "สร้อยสายดารา"], ["/tmp/ic_brace1.png", "วงโคจร", "ดาวหมุนรอบตัว กันกระสุน 1 ครั้ง", "กำไลดาราล้อม"], ["/tmp/ic_ear1.png", "ลมหายใจหยก", "ฟื้นเลือด 1% ทุก 3 วินาที", "ต่างหูหยก"]]:
		var r := Rect2(x, y + 28 + i * 46, W, 43); draw_rect(r, Color(0.42, 0.16, 0.62, 0.20)); draw_texture_rect(T(q[0]), Rect2(r.position + Vector2(4, 0), Vector2(43, 43)), false)
		txt(r.position + Vector2(60, 30), q[1], 21, Color(0.88, 0.70, 1.0)); txt(r.position + Vector2(190, 29), q[2], 18); i += 1
	txt(Vector2(x + W, y + 18), "ถอดของแล้วสกิลหาย", 16, Color(PALE, 0.6), 2)
func slot_fin(r: Rect2, up: int) -> void:
	draw_rect(r.grow(-1), Color(0.80, 0.45, 1.0, 0.9), false, 2.5); txt(Vector2(r.end.x - 7, r.position.y + 21), "+%d" % up, 18, GOLD, 2, ft)

# ------------------------------------------------------------------ the skill book
func p_book() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.055, 0.075)); draw_polygon(PackedVector2Array([Vector2(size.x * 0.3, 0), Vector2(size.x, 0), size, Vector2(size.x * 0.3, size.y)]), PackedColorArray([Color(0.05, 0.12, 0.17, 0), Color(0.05, 0.16, 0.22), Color(0.05, 0.12, 0.17), Color(0.05, 0.12, 0.17, 0)]))
	title("สมุดสกิล", "อาเรีย  นักเวท"); more.gold(Vector2(S.end.x, S.position.y + 38), 92180400, 26); var i := 0
	for c in ["tank", "swift", "mage", "great", "all"]:
		var r := Rect2(S.position.x, S.position.y + 72 + i * 72, 128, 62); var on: bool = c == "mage"; draw_rect(r, Color(CL[c].darkened(0.6), 0.95) if on else Color(INK, 0.8)); draw_rect(r.grow(-1), Color(CL[c], 1.0 if on else 0.4), false, 3.0 if on else 2.0)
		txt(Vector2(r.get_center().x, r.position.y + 29), CN[c], 21, PALE if on else Color(PALE, 0.7), 1); txt(Vector2(r.get_center().x, r.position.y + 50), {"tank": "1/12", "swift": "0/12", "mage": "8/12", "great": "2/12", "all": "3/8"}[c], 15, Color(PALE, 0.6), 1); i += 1
	var X := S.position.x + 146; var D := 392.0; var W := (S.size.x - 146 - D - 18 - 3 * 10) / 4.0; var H := 134.0; i = 0
	var lv := [5, 4, 3, 4, 2, 3, 2, 1, 0, 0, 0, 0]; var eq := [0, 2, 3, 6]
	for q in BOOK.mage:
		var r := Rect2(X + (i % 4) * (W + 10), S.position.y + 72 + (i / 4) * (H + 10), W, H); var known: bool = lv[i] > 0; var col: Color = CL.mage.lightened(0.15) if known else Color(0.55, 0.55, 0.60)
		draw_rect(r, Color(CL.mage.darkened(0.80), 0.95) if known else Color(INK, 0.9)); draw_rect(r.grow(-1), GOLD if i == 6 else Color(col, 0.45), false, 4.0 if i == 6 else 1.5)
		var c := r.position + Vector2(38, 40); draw_circle(c, 28, Color(INK, 0.9), true, -1, true); draw_circle(c, 25, Color(col, 0.18), true, -1, true); draw_arc(c, 27, 0, TAU, 40, col, 2.5, true); ic2(q[0], c, 21, col)
		txt(r.position + Vector2(74, 36), q[1], 21, PALE if known else Color(PALE, 0.65)); txt(r.position + Vector2(12, 90), q[2], 16, Color(PALE, 0.75 if known else 0.5))
		for k in 5: draw_circle(r.position + Vector2(80 + k * 15, 54), 5, GOLD if k < lv[i] else Color(PALE, 0.18), true, -1, true)
		if known: txt(r.position + Vector2(12, 120), "ใส่อยู่" if i in eq else "เรียนแล้ว", 16, GOOD if i in eq else Color(PALE, 0.6))
		else: txt(r.position + Vector2(12, 120), ["", "", "", "", "", "", "", "", "มีตำราแล้ว เรียนได้", "ตำรา 3/5 หน้า", "เลเวล 28", "ได้จากบอสด่าน 20"][i], 16, GOLD if i == 8 else Color(1.0, 0.6, 0.45))
		if q.size() > 3: draw_rect(Rect2(r.end.x - 48, r.position.y + 6, 42, 20), Color(0.42, 0.09, 0.08)); txt(Vector2(r.end.x - 27, r.position.y + 21), "ใหม่", 14, PALE, 1, fb, 0)
		i += 1
	var y := S.position.y + 72 + 3 * (H + 10) + 14
	txt(Vector2(S.position.x, y + 24), "ใส่ตัวละคร", 21, GOLD); txt(Vector2(S.position.x, y + 50), "4 สกิล + ไม้ตาย", 16, Color(PALE, 0.7))
	for k in 5:
		var c := Vector2(X + 52 + k * 122, y + 50); var idn: String = BOOK.mage[eq[k]][0] if k < 4 else "sword"; var col: Color = CL.mage.lightened(0.15) if k < 4 else GOLD
		draw_circle(c, 44, Color(INK, 0.95), true, -1, true); draw_circle(c, 39, Color(col, 0.17), true, -1, true); draw_arc(c, 43, 0, TAU, 48, col, 3, true); ic2(idn, c, 34, col); txt(c + Vector2(0, 66), BOOK.mage[eq[k]][1] if k < 4 else "ไม้ตาย", 18, PALE, 1)
	txt(Vector2(X + 52 + 5 * 122 - 30, y + 46), "แตะสกิลแล้วแตะช่อง", 18, Color(PALE, 0.7)); txt(Vector2(X + 52 + 5 * 122 - 30, y + 70), "เพื่อสลับ", 18, Color(PALE, 0.7))
	var p := Rect2(S.end.x - D, S.position.y + 72, D, S.size.y - 72); panel(p, CL.mage)
	sub("/tmp/nw_hole_20.jpg", Rect2(p.position + Vector2(8, 8), Vector2(D - 16, 214)), Rect2(330, 60, 640, 366)); txt(p.position + Vector2(18, 262), "หลุมดำ", 36, CL.mage.lightened(0.3), 0, ft); txt(Vector2(p.end.x - 18, p.position.y + 260), "ขั้น 2/5", 21, GOLD, 2)
	txt(p.position + Vector2(18, 298), "ดูดศัตรูในวง 4 เมตรมารวมกัน", 20); txt(p.position + Vector2(18, 326), "แล้วระเบิด ใช้คู่กับอุกกาบาตได้ดี", 20); i = 0
	for q in [["ดาเมจ", "x3.4", "x4.0"], ["ระยะดูด", "4.0 ม.", "4.4 ม."], ["คูลดาวน์", "20 วิ", "18 วิ"]]:
		var yy := p.position.y + 368 + i * 34; txt(Vector2(p.position.x + 18, yy), q[0], 20, Color(PALE, 0.75)); txt(Vector2(p.position.x + 210, yy), q[1], 21, PALE, 1); txt(Vector2(p.end.x - 18, yy), "→ " + q[2], 21, GOOD, 2); i += 1
	txt(p.position + Vector2(18, 488), "ใช้ตำราหลุมดำ 2 เล่ม  มี 3 เล่ม", 19, GOLD); button("up", Rect2(p.position + Vector2(12, p.size.y - 82), Vector2(D - 24, 68)), "", true); txt(p.position + Vector2(34, p.size.y - 38), "เพิ่มขั้น", 27, PALE, 0, fb, 0); more.gold(p.position + Vector2(D - 32, p.size.y - 39), 60000, 26, 2, PALE)

# ------------------------------------------------------------------ all skills on one sheet
func p_all() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.055, 0.075)); txt(Vector2(S.position.x, S.position.y + 34), "สกิลทั้งหมด 55 แบบ", 36, GOLD, 0, ft); txt(Vector2(S.position.x + 372, S.position.y + 32), "สีทองคือของใหม่ 32 แบบ  สกิลสายไหนใช้ได้เมื่อถืออาวุธสายนั้น", 19)
	var W := (S.size.x - 4 * 12) / 5.0; var n := 0
	for c in ["tank", "swift", "mage", "great", "all"]:
		var x := S.position.x + n * (W + 12); var y := S.position.y + 52; draw_rect(Rect2(x, y, W, 40), Color(CL[c].darkened(0.55), 0.95)); txt(Vector2(x + W / 2, y + 28), CN[c] + (" ติดตัว" if c == "all" else ""), 23, PALE, 1, ft, 0); var i := 0
		for q in BOOK[c]:
			var r := Rect2(x, y + 45 + i * 48.6, W, 45); var fresh: bool = q.size() > 3; var col: Color = GOLD if fresh else CL[c].lightened(0.15); draw_rect(r, Color(PALE, 0.055)); draw_rect(Rect2(r.position, Vector2(3, 45)), col)
			var p := r.position + Vector2(29, 22.5); draw_circle(p, 19, Color(INK, 0.9), true, -1, true); draw_circle(p, 17, Color(col, 0.16), true, -1, true); ic2(q[0], p, 15.5, col); txt(r.position + Vector2(56, 20), q[1], 18, PALE, 0, fb, 0); txt(r.position + Vector2(56, 38), q[2], 14, Color(PALE, 0.65), 0, fb, 0); i += 1
		n += 1
	txt(Vector2(S.end.x - W + 4, S.position.y + 52 + 45 + 8 * 48.6 + 32), "ติดตัวใส่ได้ 2 อย่าง", 19, GOLD); txt(Vector2(S.end.x - W + 4, S.position.y + 52 + 45 + 8 * 48.6 + 58), "ใช้ได้ทุกสาย", 17, Color(PALE, 0.75))

# ------------------------------------------------------------------ new things to wear
func p_items() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.055, 0.075)); txt(Vector2(S.position.x, S.position.y + 34), "ชุด อาวุธ เครื่องประดับใหม่", 36, GOLD, 0, ft); txt(Vector2(S.end.x, S.position.y + 32), "ระดับเทพ  ทุกชิ้นมีสกิลติดมา", 21, Color(0.85, 0.65, 1.0), 2)
	var W := (S.size.x - 3 * 12) / 4.0; var i := 0
	for q in [["มังกรหยก", "tank"], ["จิ้งจอกเพลิง", "swift"], ["ราตรีดารา", "mage"], ["อัสนีบาต", "great"]]:
		var r := Rect2(S.position.x + i * (W + 12), S.position.y + 52, W, 322); sub("/tmp/set%d.png" % i, r, Rect2(0, 0, 1000, 1000 * r.size.y / r.size.x)); draw_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y - 70), Vector2(r.end.x, r.end.y - 70), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(INK, 0), Color(INK, 0), Color(INK, 0.95), Color(INK, 0.95)])); draw_rect(r, Color(CL[q[1]], 0.7), false, 2.5)
		txt(Vector2(r.position.x + 14, r.end.y - 14), "ชุด" + q[0], 27, Color(1.0, 0.86, 0.6), 0, ft); txt(Vector2(r.end.x - 12, r.end.y - 14), CN[q[1]], 19, CL[q[1]].lightened(0.3), 2); i += 1
	var L := [["sword_n", "ดาบมังกรหยก", "ฟันแล้วมังกรพุ่ง"], ["shield_n", "โล่เกล็ดมังกร", "กันแล้วเกล็ดกระจาย"], ["dagger_n", "มีดจิ้งจอกเพลิง", "ฟันติดไฟซ้อนได้"], ["staff_n", "ไม้เท้าราตรีดารา", "ครบ 5 ครั้งดาวตก"], ["great_n", "ดาบใหญ่อัสนี", "ฟันหนักแล้วฟ้าผ่า"], ["ring9", "แหวนมังกรหยก", "เลือดน้อยได้เกราะ"], ["ring10", "แหวนแก่นอัสนี", "คริแล้วฟ้าผ่าต่อ"], ["neck7", "สร้อยหน้ากากจิ้งจอก", "หลบแล้วติดไฟ"], ["neck8", "สร้อยสายดารา", "ไม้ตายฟื้นเลือด"], ["ear1", "ต่างหูหยก", "ฟื้นเลือดช้าๆ"], ["ear2", "ต่างหูสายฟ้า", "พุ่งแล้วช็อตศัตรู"], ["brace1", "กำไลดาราล้อม", "ดาวกันกระสุน"]]
	var z := (S.size.x - 11 * 8) / 12.0; W = (S.size.x - 5 * 10) / 6.0; i = 0
	for q in L:
		var r := Rect2(S.position.x + (i % 6) * (W + 10), S.position.y + 386 + (i / 6) * 148, W, 140); var c := Color(0.80, 0.45, 1.0); draw_rect(r, Color(INK, 0.9)); draw_polygon(PackedVector2Array([r.position, r.position + Vector2(W, 0), r.end, r.position + Vector2(0, 140)]), PackedColorArray([Color(c, 0.03), Color(c, 0.03), Color(c, 0.30), Color(c, 0.30)])); draw_rect(r.grow(-1), Color(c, 0.5), false, 1.5)
		draw_texture_rect(T("/tmp/ic_%s.png" % q[0]), Rect2(r.position + Vector2(W / 2 - 57, -5), Vector2(114, 114)), false); txt(Vector2(r.get_center().x, r.position.y + 114), q[1], 18, Color(1.0, 0.86, 0.6), 1); txt(Vector2(r.get_center().x, r.position.y + 133), q[2], 15, Color(0.88, 0.72, 1.0), 1); i += 1

func p_fx() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.035, 0.05)); var W := (size.x - 4 * 8) / 3.0; var H := (size.y - 4 * 8) / 3.0; var i := 0
	for q in [["judge_16", "ดาบพิพากษา", "tank"], ["rain_15", "ฝนมีด", "swift"], ["disc_10", "วงจักรเงา", "swift"], ["hole_20", "หลุมดำ", "mage"], ["tornado_14", "พายุหมุน", "mage"], ["chainbolt_06", "สายฟ้าลูกโซ่", "mage"], ["firewall_14", "กำแพงไฟ", "mage"], ["erupt_13", "ปะทุลาวา", "great"], ["spin_10", "หมุนดาบ", "great"]]:
		var r := Rect2(8 + (i % 3) * (W + 8), 8 + (i / 3) * (H + 8), W, H); var h := 1280.0 * H / W; sub("/tmp/nw_%s.jpg" % q[0], r, Rect2(0, clampf((720 - h) * 0.62, 0, 200), 1280, h)); txt(r.position + Vector2(14, 34), q[1], 28, CL[q[2]].lightened(0.35), 0, ft, 10); txt(r.position + Vector2(14, 58), CN[q[2]], 17, PALE); i += 1

# ------------------------------------------------------------------ icons that are new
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
		_: ic(id, c, r, col)
