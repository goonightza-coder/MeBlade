extends "res://scripts/ui/pages.gd"
## The pages about people: the crew, making somebody, the skill book, the settings with the save code, and the page of the master.
const NEW_NAMES := ["อคิน", "ธีรา", "ภูผา", "วายุ", "ลลิน", "เมฆา", "ศิลา", "รวินท์", "นภา", "กวิน", "ไอริน", "ตะวัน", "มาริน", "พายุ", "เรวัต", "อันนา"]
var mk := {} # somebody in the making
var mk_i := -1 # whose looks are changed, -1 for a new one
var line := "tank" # which part of the skill book is open
var look_at := "" # the skill that is looked at
var name_box: LineEdit
var clips := {}
var clip_t := 0.0

func _name_box() -> LineEdit:
	if name_box == null:
		name_box = LineEdit.new()
		name_box.max_length = 14
		name_box.add_theme_font_override("font", fb)
		name_box.add_theme_font_size_override("font_size", 24)
		name_box.context_menu_enabled = false
		for q in ["normal", "focus"]:
			var b := StyleBoxFlat.new()
			b.bg_color = Color.WHITE
			b.border_color = NAVY if q == "normal" else FILES[5][3]
			b.set_border_width_all(2 if q == "normal" else 3)
			b.content_margin_left = 12
			name_box.add_theme_stylebox_override(q, b)
		name_box.add_theme_color_override("font_color", NAVY)
		name_box.add_theme_color_override("caret_color", NAVY)
		name_box.text_changed.connect(func(s): mk.name = s)
		name_box.text_submitted.connect(func(_s): name_box.release_focus())
		add_child(name_box)
	return name_box

func press_more(k: String) -> bool:
	var pf = main.prof
	if name_box and k != "name": name_box.release_focus()
	if k.begins_with("one_"):
		sel = int(k.substr(4))
		one = true
	elif k == "all": one = false
	elif k.begins_with("sel_"):
		sel = int(k.substr(4))
		if page == "gear": pick = pf.worn_in("weapon", "", sel).get("id", 0)
	elif k == "flypick": fly_open = not fly_open
	elif k == "flyback": fly_open = false
	elif k.begins_with("fly_"):
		pf.crew[sel].fly = k.substr(4)
		main.keep()
		say_here("บินด้วย %s แล้ว" % Pf.title(pf.flyer(sel).item), GOOD)
	elif k == "asgod":
		as_god = not as_god
		as_nano = false
	elif k == "asnano": as_nano = not as_nano
	elif k == "near": booth_near = not booth_near
	elif k.begins_with("shelf_"):
		shelf = k.substr(6)
	elif k == "best":
		pf.arm_best(sel)
		main.changed()
		say_here("ใส่ของดีที่สุดที่ว่างอยู่แล้ว", GOOD)
	elif k.begins_with("play_"):
		sel = int(k.substr(5))
		if sel != pf.cur: _play_as(sel)
	elif k.begins_with("dress_"):
		sel = int(k.substr(6))
		open("gear")
		pick = pf.worn_in("weapon", "", sel).get("id", 0)
	elif k == "play":
		if sel != pf.cur: _play_as(sel)
	elif k == "bye":
		if pf.crew.size() < 2: say_here("ต้องมีอย่างน้อย 1 คน", BAD)
		elif sel == pf.cur: say_here("สลับไปเล่นคนอื่นก่อน", BAD)
		elif sure != k:
			sure = k
			say_here("%s จะหายไปถาวร ของที่ใส่จะกลับเข้ากระเป๋า กดอีกครั้ง" % pf.crew[sel].name, Color(1.0, 0.8, 0.4))
		else:
			sure = ""
			pf.dismiss(sel)
			sel = pf.cur
			main.changed()
	elif k == "add":
		mk = Pf.person("aria", "swift", "")
		mk_i = -1
		mk.name = NEW_NAMES[randi() % NEW_NAMES.size()]
		_open_make()
	elif k == "looks":
		mk = pf.crew[sel].duplicate(true)
		mk_i = sel
		_open_make()
	elif k == "made":
		if mk.name.strip_edges() == "": mk.name = People.NAMES[mk.who]
		mk.name = mk.name.strip_edges()
		if mk_i < 0:
			sel = maxi(pf.add_person(mk), 0)
		else:
			pf.crew[mk_i] = mk
			sel = mk_i
		main.changed()
		open("who")
		one = true
		say_here("%s พร้อมแล้ว" % pf.crew[sel].name, GOOD)
	elif k == "name":
		name_box.grab_focus()
		name_box.edit()
	elif k == "dice":
		mk.name = NEW_NAMES[randi() % NEW_NAMES.size()]
		name_box.text = mk.name
	elif k.begins_with("w_"):
		if page == "make":
			if mk.name in People.NAMES.values(): mk.name = People.NAMES[k.substr(2)]
			mk.who = k.substr(2)
			for q in ["hc", "iris", "skin"]: mk[q] = -1
			name_box.text = mk.name
		else: main.become(k.substr(2), pf.cls)
	elif k.begins_with("c_"):
		if page == "make":
			if mk_i < 0: # the first weapon, the coat that goes with it, and one more
				if mk.cut == mk.cls: mk.cut = k.substr(2)
				mk.cls = k.substr(2)
				mk.arms = [mk.cls, Pf.PAIR[mk.cls]]
			mk.fav = k.substr(2)
		else:
			pf.crew[sel].fav = k.substr(2)
			say_here("%s ถนัด%s แล้ว ชำนาญเร็วขึ้นครึ่งเท่า" % [pf.crew[sel].name, Sk.CLASS[k.substr(2)].name], GOOD)
			main.changed(false)
	elif k.begins_with("cut_"): mk.cut = k.substr(4)
	elif k.begins_with("arm_"): # whose keys one looks at
		arm_k = pf.arms(sel)[int(k.substr(4))]
		var id: String = pf.hand(sel, arm_k)[0]
		if id != "": _show_skill(id)
	elif k.begins_with("col_"):
		var a := k.split("_") # col_hc_3
		mk[a[1]] = int(a[2])
	elif k.begins_with("st_"):
		var a := k.split("_") # st_str_5
		if not pf.spend(a[1], int(a[2]), sel): say_here("ไม่มีแต้มเหลือ ได้เพิ่มเลเวลละ 3 แต้ม", BAD)
		main.changed()
	elif k == "auto":
		pf.spend_all(sel)
		main.changed()
	elif k == "unspend":
		var cost: int = 500 * pf.lv
		if pf.gold < cost: say_here("ทองไม่พอ", BAD)
		else:
			pf.gold -= cost
			for q in pf.crew[sel].st: pf.crew[sel].st[q] = 0
			main.changed()
			say_here("คืนแต้มทั้งหมดแล้ว", GOOD)
	# the skill book
	elif k.begins_with("line_"):
		line = k.substr(5)
		look_at = Sk.BOOK[line][0]
	elif k.begins_with("b_"):
		look_at = k.substr(2)
		clip_t = 0.0
	elif k.begins_with("l_"):
		var id := k.substr(2)
		_read(id, sel)
	elif k == "seek":
		pf.seek(look_at)
		say_here("บอสที่%sจะทิ้งเล่มนี้ อย่างช้าในครั้งที่ %d" % [main.place.name_of(Pf.Books.home(look_at)), Pf.Books.SURE] if pf.want != "" else "เลิกตามหาแล้ว", GOOD)
		main.keep()
	elif k.begins_with("put_"):
		if not pf.knows(look_at): say_here("ต้องหาหนังสือเล่มนี้มาเรียนก่อน", BAD)
		elif Sk.SKILL[look_at].what != "pas" and not Sk.fits(look_at, arm_k): say_here("สกิลหมัดใช้ตอนมือเปล่า ถอดอาวุธที่หน้าอุปกรณ์ก่อน" if not "fist" in pf.arms(sel) else "สกิลหมัดใช้ตอนมือเปล่า แตะแท็บมือเปล่าทางซ้ายก่อน", Color(1.0, 0.8, 0.4))
		elif Sk.SKILL[look_at].what != "pas" and int(k.substr(4)) < pf.arts(sel, arm_k).size(): say_here("ช่องนี้เป็นสกิลจากอาวุธ เปลี่ยนอาวุธเพื่อเปลี่ยนสกิล", Color(1.0, 0.8, 0.4))
		else:
			var at := int(k.substr(4))
			var off: bool = (pf.crew[sel].pas if Sk.SKILL[look_at].what == "pas" else pf.hand(sel, arm_k))[at] == look_at
			if off: pf.off_skill(look_at, sel, arm_k)
			else: pf.put_skill(look_at, at, sel, arm_k)
			main.changed()
			say_here(("ถอด %s แล้ว" if off else "ใส่ %s แล้ว") % Sk.SKILL[look_at].name, GOOD)
	elif k.begins_with("slot_"):
		var a := k.split("_")
		var id: String = (pf.hand(sel, arm_k) if a[1] == "k" else pf.crew[sel].pas)[int(a[2])]
		if id != "": _show_skill(id)
	# settings
	elif k == "left":
		pf.set_[k] = not pf.set_[k]
		main.settings()
		main.keep()
	elif k == "again":
		pf.taught.erase("start")
		close()
		if main.place.world.map_name != "metro": main.travel("metro")
		else: main.lesson.begin()
	elif k == "copy":
		DisplayServer.clipboard_set(pf.code())
		say_here("คัดลอกรหัสเซฟแล้ว วางเก็บไว้ในแชทหรือโน้ตได้เลย", GOOD)
	elif k == "paste":
		if sure != k:
			sure = k
			say_here("ข้อมูลปัจจุบันจะถูกแทนด้วยรหัสที่คัดลอกไว้ กดอีกครั้ง", Color(1.0, 0.8, 0.4))
		else:
			sure = ""
			if pf.take_code(DisplayServer.clipboard_get()):
				sel = pf.cur
				main.place.world.load_found(pf.found)
				main.muster(true)
				main.settings()
				main.keep()
				close()
				main.travel("metro")
			else: say_here("ไม่พบรหัสเซฟที่ใช้ได้ คัดลอกรหัสมาก่อนแล้วลองอีกครั้ง", BAD)
	elif k == "master": open("master")
	elif k.begins_with("m_"): _wish(k.substr(2))
	else: return false
	return true

## Reads a skill book and says where the skill went.
func _read(id: String, i: int) -> void:
	var pf = main.prof
	var at: int = pf.learn_skill(id, i)
	if at == -2: return
	main.changed()
	main.show_.play("win", -8.0, 1.3)
	var where := "ใส่ช่อง %d ให้แล้ว" % (at + 1) if at >= 0 else "ช่องเต็ม เลือกช่องเองได้ในหน้าสกิล"
	if page == "": main.hud.say("เรียน %s แล้ว  %s" % [Sk.SKILL[id].name, where])
	else: say_here("เรียน %s แล้ว  %s" % [Sk.SKILL[id].name, where], GOOD)

func _play_as(i: int) -> void:
	if main.me.riding: say_here("ลงพื้นก่อนถึงเปลี่ยนตัวละครได้", BAD)
	elif not main.battle.me.alive(): say_here("ลุกขึ้นก่อนถึงเปลี่ยนตัวละครได้", BAD)
	elif main.battle.me.calm < 4.0: say_here("เปลี่ยนตัวละครระหว่างสู้ไม่ได้", BAD)
	else:
		main.prof.cur = i
		main.changed()
		say_here("เล่นเป็น %s แล้ว" % main.prof.crew[i].name, GOOD)

func _open_make() -> void:
	open("make")
	_name_box().text = mk.name

func slide(k: String, p: Vector2, by: Vector2) -> void:
	if k == "spin_":
		booth.turn += by.x * 0.012
		return
	var r: Rect2 = keys.get(k, Rect2())
	if r.size.x <= 0.0: return
	var v := clampf((p.x - r.position.x - 14.0) / (r.size.x - 28.0) * 2.0 - 1.0, -1.0, 1.0)
	if absf(v) < 0.08: v = 0.0
	v = snappedf(v, 0.05)
	var n := k.substr(3)
	if n in ["tall", "wide"]: mk[n] = v
	else: mk.m[n] = v

# ---------------------------------------------------------------- the crew
const CARD := KIND_INK
static func rank_of(lv: int) -> String: return ["E", "D", "C", "B", "A", "S"][clampi(lv / 10, 0, 5)]
## Four licences side by side, or one of them closely.
func _who() -> void:
	var pf = main.prof
	sel = clampi(sel, 0, pf.crew.size() - 1)
	if one:
		_one()
		return
	var a := head("")
	var g := 16.0
	var cw := (a.size.x - 3 * g) / 4.0
	for i in Pf.CREW:
		var r := Rect2(a.position + Vector2(i * (cw + g), 0), Vector2(cw, a.size.y - 4))
		if i >= pf.crew.size():
			var next: bool = i == pf.crew.size()
			draw_rect(r, Color(NAVY, 0.04))
			draw_rect(r, Color(NAVY, 0.40 if next else 0.16), false, 2.0)
			if next:
				keys["add"] = r
				var c := r.get_center() - Vector2(0, 26)
				draw_line(c - Vector2(24, 0), c + Vector2(24, 0), accent, 7.0)
				draw_line(c - Vector2(0, 24), c + Vector2(0, 24), accent, 7.0)
				ink(c + Vector2(0, 66), "สร้างตัวละคร", 24, NAVY, 1, true)
			continue
		var p: Dictionary = pf.crew[i]
		var col: Color = CARD[Sk.ALL.find(p.cls)]
		sheet(r)
		draw_rect(Rect2(r.position, Vector2(cw, 42)), NAVY)
		ink(r.position + Vector2(12, 29), "ฮันเตอร์ระดับ " + rank_of(pf.lv), 18, PAPER, 0, true)
		ink(Vector2(r.end.x - 12, r.position.y + 29), "กำลังเล่น" if i == pf.cur else "พักอยู่", 16, Color(1.0, 0.86, 0.45) if i == pf.cur else Color(PAPER, 0.88), 2)
		var ph := Rect2(r.position + Vector2(10, 52), Vector2(cw - 20, r.size.y - 52 - 226))
		poly([ph.position, Vector2(ph.end.x, ph.position.y), ph.end, Vector2(ph.position.x, ph.end.y)], [PAPER.lerp(col, 0.30), PAPER.lerp(col, 0.30), PAPER.lerp(col, 0.85), PAPER.lerp(col, 0.85)])
		var t: Texture2D = booth.bust_of(main.look_of(i))
		if t: cover(t, ph)
		else: face_i(i, ph.get_center(), 46, col)
		draw_rect(ph, NAVY, false, 2.5)
		keys["sel_%d" % i] = Rect2(r.position, Vector2(cw, ph.end.y - r.position.y))
		if i != pf.cur: box("play_%d" % i, Rect2(ph.end - Vector2(116, 48), Vector2(108, 40)), "เล่นตัวนี้", true, 18)
		var y := ph.end.y + 34
		ink(Vector2(r.position.x + 12, y), p.name, 32, NAVY, 0, true, cw - 118)
		for j in 2: # what he carries, the one in the hand first
			var c: String = [p.cls, pf.other(i)][j]
			var wt: Dictionary = pf.worn_in("weapon", c, i)
			var wr := Rect2(r.end.x - 12 - 44 * (2 - j), y - 28, 40, 40)
			if not wt.is_empty(): tile(wt, wr, false)
			elif c == "fist": sign_("fist", wr.get_center(), 15, CARD[4])
			draw_rect(wr, CARD[Sk.ALL.find(c)], false, 3.0 if j == 0 else 1.5)
		var st: Dictionary = pf.stats("", i)
		var whole: String = pf.whole(i)
		var rows := [["พลังต่อสู้", money(pf.fight_power(i))], ["เลือด", money(int(st.hp))], ["เซ็ต", Pf.Sets.SET[whole].name if whole != "" else "ไม่ครบ"]]
		for j in 3:
			var yy := y + 31 + j * 29
			ink(Vector2(r.position.x + 12, yy), rows[j][0], 17, Color(NAVY, 0.70))
			ink(Vector2(r.end.x - 12, yy + 1), rows[j][1], 20, STAMP if j == 0 else NAVY, 2, true, cw - 100)
			rule(Vector2(r.position.x + 12, yy + 8), Vector2(r.end.x - 12, yy + 8))
		var bw := (cw - 28) * 0.5
		var pts: int = pf.points(i)
		box("one_%d" % i, Rect2(r.position + Vector2(10, r.size.y - 56), Vector2(bw, 46)), "อัปค่า %d" % pts if pts > 0 else "ดูค่าพลัง", pts > 0, 19)
		box("dress_%d" % i, Rect2(r.position + Vector2(18 + bw, r.size.y - 56), Vector2(bw, 46)), "อุปกรณ์", false, 19)
		if i == sel: draw_rect(r.grow(2), accent, false, 5.0)

func _one() -> void:
	var pf = main.prof
	var a := head("")
	var p: Dictionary = pf.crew[sel]
	var col: Color = CARD[Sk.ALL.find(p.cls)]
	var B := Rect2(a.position, Vector2(clampf(a.size.x * 0.30, 330, 430), a.size.y - 128))
	poly([B.position, Vector2(B.end.x, B.position.y), B.end, Vector2(B.position.x, B.end.y)], [PAPER.lerp(col, 0.25), PAPER.lerp(col, 0.25), PAPER.lerp(col, 0.75), PAPER.lerp(col, 0.75)])
	keys["spin_"] = B
	var tex: Texture2D = booth.stand(main.look_of(sel))
	var h := B.size.y - 4
	draw_texture_rect(tex, Rect2(B.get_center().x - h * 0.355, B.position.y + 2, h * 0.71, h), false)
	draw_rect(B, NAVY, false, 3.0)
	box("all", Rect2(B.position + Vector2(10, 10), Vector2(112, 40)), "‹ ทุกคน", false, 19)
	ink(B.position + Vector2(14, B.size.y - 16), p.name, 32, PAPER, 0, true)
	ink(B.end - Vector2(14, 18), "ระดับ " + rank_of(pf.lv), 20, PAPER, 2, true)
	var y := B.end.y + 12
	var hw := (B.size.x - 10) * 0.5
	box("play", Rect2(B.position.x, y, hw, 52), "กำลังเล่น" if sel == pf.cur else "เล่นตัวนี้", sel != pf.cur, 21, sel == pf.cur)
	box("dress_%d" % sel, Rect2(B.position.x + hw + 10, y, hw, 52), "อุปกรณ์", false, 21)
	box("looks", Rect2(B.position.x, y + 60, hw, 52), "แต่งหน้าตา", false, 21)
	box("bye", Rect2(B.position.x + hw + 10, y + 60, hw, 52), "ลบตัวละคร", sure == "bye", 21, sel == pf.cur)
	# skill at arms, gifts, numbers
	var M := Rect2(B.end.x + 20, a.position.y, (a.end.x - B.end.x - 40) * 0.58, a.size.y)
	var w := (M.size.x - 4 * 8) / 5.0
	for i in 5:
		var c: String = Sk.ALL[i]
		var r := Rect2(M.position + Vector2(i * (w + 8), 0), Vector2(w, 68))
		var on: bool = c in p.arms
		keys["c_" + c] = r
		draw_rect(r, PAPER.lerp(CARD[i], 0.26) if on else Color(1, 1, 1, 0.80))
		draw_rect(r, Color(CARD[i], 1.0 if on else 0.45), false, 3.5 if c == p.cls else 1.5)
		sign_({"tank": "sword", "swift": "riposte", "mage": "nova", "great": "cleave", "fist": "fist"}[c], r.position + Vector2(19, 21), 13, CARD[i].darkened(0.12))
		ink(r.position + Vector2(37, 27), Sk.CLASS[c].name, 17, NAVY, 0, on, w - 42)
		ink(r.position + Vector2(8, 49), "ขั้น %d" % pf.mast_lv(c, sel), 15, Color(NAVY, 0.85))
		if c == p.fav: ink(Vector2(r.end.x - 7, r.position.y + 49), "ถนัด", 15, STAMP, 2, true)
		bar(Rect2(r.position + Vector2(8, 56), Vector2(w - 16, 6)), pf.mast_part(c, sel), 0.0, CARD[i])
	ink(M.position + Vector2(0, 86), "ใช้อาวุธไหนบ่อย ยิ่งชำนาญ ยิ่งตีแรง  แตะเพื่อเลือกอาวุธถนัด (ชำนาญเร็วขึ้นครึ่งเท่า)", 14, Color(NAVY, 0.68), 0, false, M.size.x)
	var o := M.position + Vector2(0, 118)
	ink(o, "ค่าสถานะ", 24, NAVY, 0, true)
	ink(Vector2(M.end.x, o.y), "แต้มเหลือ %d" % pf.points(sel), 21, STAMP if pf.points(sel) > 0 else Color(NAVY, 0.6), 2, true)
	var i := 0
	var step := (a.end.y - 58 - o.y - 14) / Pf.ATTR.size()
	for k in Pf.ATTR:
		var at := o + Vector2(0, 14 + i * step)
		rule(at, Vector2(M.end.x, at.y))
		ink(at + Vector2(0, step * 0.5), Pf.ATTR[k][0], 22, NAVY, 0, true)
		ink(at + Vector2(0, step * 0.5 + 22), Pf.ATTR[k][1], 15, Color(NAVY, 0.68), 0, false, M.size.x - 220)
		ink(Vector2(M.end.x - 154, at.y + step * 0.5 + 11), str(p.st[k]), 28, NAVY, 2, true)
		var ok: bool = pf.points(sel) > 0
		var bh := minf(48.0, step - 12)
		box("st_%s_1" % k, Rect2(M.end.x - 138, at.y + (step - bh) * 0.5, 64, bh), "+1", ok, 21, not ok)
		box("st_%s_10" % k, Rect2(M.end.x - 66, at.y + (step - bh) * 0.5, 66, bh), "+10", ok, 21, not ok)
		i += 1
	box("auto", Rect2(M.position.x, a.end.y - 50, M.size.x * 0.56 - 5, 50), "แจกแต้มให้เลย", pf.points(sel) > 0, 20, pf.points(sel) <= 0)
	box("unspend", Rect2(M.position.x + M.size.x * 0.56 + 5, a.end.y - 50, M.size.x * 0.44 - 5, 50), "คืนแต้ม %s" % money(500 * pf.lv), false, 18)
	var N := Rect2(M.end.x + 20, a.position.y, a.end.x - M.end.x - 20, a.size.y)
	rule(Vector2(N.position.x - 10, a.position.y), Vector2(N.position.x - 10, a.end.y))
	ink(N.position + Vector2(0, 24), "พลังต่อสู้", 20, Color(NAVY, 0.72))
	ink(N.position + Vector2(0, 66), money(pf.fight_power(sel)), 42, STAMP, 0, true, N.size.x)
	var st: Dictionary = pf.stats("", sel)
	i = 0
	var rows := [["เลเวล", "%d" % pf.lv], ["EXP", "%s/%s" % [money(pf.exp), money(pf.need())]], ["โจมตี", "%.1f" % st.atk], ["เลือด", money(int(st.hp))], ["ป้องกัน", "%.1f%%" % st.def], ["คริติคอล", "%.1f%%" % st.crit], ["พลังสกิล", "+%.0f%%" % st.pow], ["ลดคูลดาวน์", "%.1f%%" % st.cd], ["เดินเร็ว", "+%.0f%%" % st.walk], ["ปราบแล้ว", "%s ตัว" % money(pf.kills)]]
	step = (a.size.y - 84) / rows.size()
	for q in rows:
		var yy := N.position.y + 84 + i * step
		rule(Vector2(N.position.x, yy), Vector2(N.end.x, yy))
		ink(Vector2(N.position.x, yy + step * 0.5 + 7), q[0], 18, Color(NAVY, 0.72))
		ink(Vector2(N.end.x, yy + step * 0.5 + 7), q[1], 20, NAVY, 2, true, N.size.x - 96)
		i += 1

# ---------------------------------------------------------------- somebody new
func _make() -> void:
	var a := head("")
	var L := Rect2(a.position, Vector2(388, a.size.y - 4))
	pane(L)
	txt(L.position + Vector2(14, 30), "หน้าตา", 22, LIGHT, 0, ft)
	var n := 0
	for w in People.WHO:
		var c := L.position + Vector2(44 + (n % 5) * 75, 74 + (n / 5) * 78)
		keys["w_" + w] = Vector3(c.x, c.y, 34)
		face(w, c, 32, Sk.CLASS[mk.cls].col if w == mk.who else Color(0.55, 0.60, 0.74))
		if w == mk.who: hexl(c, 40, PALE, 3.0)
		n += 1
	var y := L.position.y + 218
	for q in [["hc", "สีผม", People.HAIRS.map(func(h): return h[1])], ["iris", "สีตา", People.EYES], ["skin", "สีผิว", People.SKINS]]:
		txt(Vector2(L.position.x + 14, y + 20), q[1], 18, Color(PALE, 0.75))
		var m: int = q[2].size() + 1
		for i in m:
			var c := Vector2(L.position.x + 88 + i * 31, y + 14)
			keys["col_%s_%d" % [q[0], i - 1]] = Vector3(c.x, c.y, 14)
			if i == 0:
				draw_arc(c, 11, 0, TAU, 20, Color(NAVY, 0.6), 2.0, true)
				draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), Color(NAVY, 0.6), 2.0, true)
			else:
				draw_circle(c, 12, q[2][i - 1], true, -1, true)
				draw_arc(c, 12, 0, TAU, 24, Color(NAVY, 0.35), 1.2, true)
			if mk[q[0]] == i - 1: draw_arc(c, 15, 0, TAU, 24, NAVY, 3.0, true)
		y += 42
	y += 2
	for q in People.FACE.keys() + ["tall", "wide"]:
		var v: float = mk[q] if q in ["tall", "wide"] else mk.m.get(q, 0.0)
		txt(Vector2(L.position.x + 14, y + 22), People.FACE.get(q, {"tall": "ตัวสูง", "wide": "ตัวหนา"}.get(q, "")), 18, Color(PALE, 0.8))
		var r := Rect2(L.position.x + 118, y, 256, 34)
		keys["sl_" + q] = r
		draw_line(Vector2(r.position.x + 14, r.get_center().y), Vector2(r.end.x - 14, r.get_center().y), Color(NAVY, 0.18), 5.0, true)
		draw_line(Vector2(r.get_center().x, r.get_center().y - 7), Vector2(r.get_center().x, r.get_center().y + 7), Color(NAVY, 0.4), 2.0)
		var x: float = r.position.x + 14 + (v + 1.0) * 0.5 * (r.size.x - 28)
		draw_line(Vector2(r.get_center().x, r.get_center().y), Vector2(x, r.get_center().y), accent, 5.0, true)
		draw_circle(Vector2(x, r.get_center().y), 13, accent, true, -1, true)
		draw_circle(Vector2(x, r.get_center().y), 7, PAPER, true, -1, true)
		y += 36
	var q := {"who": mk.who, "cls": mk.cls, "cut": mk.cut, "arm": "r", "coat": "r", "shield": "", "me": {"hc": mk.hc, "iris": mk.iris, "skin": mk.skin, "tall": mk.tall, "wide": mk.wide, "m": mk.m}}
	var w := (a.end.x - L.end.x - 24 - 270) / 2.0
	var B := Rect2(L.end.x + 12, a.position.y, w * 2.0, a.size.y - 4)
	var bc: Color = CARD[Sk.ALL.find(mk.cls)]
	poly([B.position, Vector2(B.end.x, B.position.y), B.end, Vector2(B.position.x, B.end.y)], [PAPER.lerp(bc, 0.25), PAPER.lerp(bc, 0.25), PAPER.lerp(bc, 0.75), PAPER.lerp(bc, 0.75)])
	draw_rect(B, NAVY, false, 3.0)
	keys["spin_"] = B
	var face_: bool = _grab.begins_with("sl_") and not _grab in ["sl_tall", "sl_wide"] or booth_near
	var tex: Texture2D = booth.stand(q, {}, not face_, face_)
	var h := B.size.y - 8
	var bw := h * 440.0 / 620.0
	if face_: draw_texture_rect_region(tex, B.grow(-3), Rect2(0, 40, 440, 440.0 * (B.size.y - 6) / (B.size.x - 6)))
	else: draw_texture_rect(tex, Rect2(B.get_center().x - bw * 0.5, B.position.y + 4, bw, h), false)
	box("near", Rect2(B.position.x + 10, B.end.y - 52, 130, 42), "ดูทั้งตัว" if booth_near else "ดูหน้าใกล้ๆ", false, 18)
	txt(Vector2(B.end.x - 12, B.end.y - 20), "ลากเพื่อหมุน", 16, PALE, 2)
	var R := Rect2(B.end.x + 12, a.position.y, 270, a.size.y - 4)
	pane(R)
	txt(R.position + Vector2(14, 32), "ชื่อ", 20, Color(PALE, 0.75))
	keys["name"] = Rect2(R.position + Vector2(12, 42), Vector2(R.size.x - 24, 48))
	name_box.position = R.position + Vector2(12, 42)
	name_box.size = Vector2(R.size.x - 24, 48)
	box("dice", Rect2(R.position + Vector2(12, 98), Vector2(R.size.x - 24, 40)), "สุ่มชื่อ", false, 18)
	var i := 0
	ink(R.position + Vector2(14, 160), "อาวุธถนัด", 18, NAVY, 0, true)
	for c in Sk.ORDER:
		var r := Rect2(R.position + Vector2(12, 170 + i * 58), Vector2(R.size.x - 24, 52))
		var cc: Color = CARD[i]
		keys["c_" + c] = r
		fill(r, cc, 0.50 if c == mk.fav else 0.12)
		edge(r, Color(cc, 1.0 if c == mk.fav else 0.4), 4.0 if c == mk.fav else 1.5)
		ic({"tank": "sword", "swift": "riposte", "mage": "nova", "great": "cleave"}[c], r.position + Vector2(28, 26), 16, cc.lerp(PALE, 0.5))
		txt(r.position + Vector2(54, 24), Sk.CLASS[c].name, 19)
		txt(r.position + Vector2(54, 43), {"tank": "ปัดแล้วสวน ใส่โล่ได้", "swift": "ฟันไว หลบได้ 2 ครั้ง", "mage": "ยิงไกล สกิลวงกว้าง", "great": "ช้าแต่หนัก ฟันกว้าง"}[c], 14, Color(PALE, 0.65))
		i += 1
	ink(R.position + Vector2(14, 424), "ทรงชุด", 18, NAVY, 0, true)
	ink(Vector2(R.end.x - 14, R.position.y + 424), "ใช้กับอาวุธไหนก็ได้", 14, Color(NAVY, 0.65), 2)
	var cw := (R.size.x - 24 - 3 * 6) / 4.0
	for j in 4:
		var c: String = Sk.ORDER[j]
		var r := Rect2(R.position + Vector2(12 + j * (cw + 6), 432), Vector2(cw, minf(cw, R.size.y - 432 - 74)))
		keys["cut_" + c] = r
		draw_rect(r, PAPER.lerp(accent, 0.30 if c == mk.cut else 0.06))
		var cp := pic("coat_%s_r" % c)
		if cp: cover(cp, r.grow(-3))
		draw_rect(r, accent if c == mk.cut else Color(NAVY, 0.35), false, 4.0 if c == mk.cut else 1.5)
	box("made", Rect2(R.position.x + 12, R.end.y - 66, R.size.x - 24, 54), "เสร็จแล้ว" if mk_i >= 0 else "สร้างเลย", true, 25)
var booth_near := false

# ---------------------------------------------------------------- the skill book
func _show_skill(id: String) -> void:
	look_at = id
	clip_t = 0.0
	for g in Sk.BOOK:
		if id in Sk.BOOK[g]: line = g

func _skill() -> void:
	var pf = main.prof
	var a := head("")
	var p: Dictionary = pf.crew[sel]
	if not arm_k in p.arms: arm_k = p.cls
	if look_at == "":
		var L0: Array = pf.hand(sel, arm_k).filter(func(q): return q != "") + pf.books.keys() + Sk.BOOK[arm_k]
		_show_skill(L0[0])
	var tight := a.size.x < 1300.0
	# what is used now
	var L := Rect2(a.position, Vector2(252 if tight else 290, a.size.y))
	heads(L.position + Vector2(4, 0))
	for i in 2:
		var r := Rect2(L.position + Vector2(i * (L.size.x + 6) * 0.5, 50), Vector2((L.size.x - 6) * 0.5, 31))
		keys["arm_%d" % i] = r
		chip(r, Sk.CLASS[p.arms[i]].name, CARD[Sk.ALL.find(p.arms[i])], arm_k == p.arms[i], 17)
	var H: Array = pf.hand(sel, arm_k)
	var arts: int = pf.arts(sel, arm_k).size() # these the weapon brings
	for i in 4:
		var r := Rect2(L.position + Vector2(0, 86 + i * 78), Vector2(L.size.x, 71))
		var on: bool = H[i] == look_at and H[i] != ""
		keys["slot_k_%d" % i] = r
		sheet(r)
		var ph := Rect2(r.position, Vector2(104, 71))
		if H[i] == "": draw_rect(ph, Color(NAVY, 0.07))
		else: still(H[i], ph)
		draw_rect(Rect2(r.position, Vector2(22, 22)), NAVY)
		ink(r.position + Vector2(11, 17), str(i + 1), 16, PAPER, 1, true)
		if H[i] == "": book_sign(ph.get_center() + Vector2(4, 2), 17, Color(NAVY, 0.30))
		ink(r.position + Vector2(114, 29), Sk.SKILL[H[i]].name if H[i] != "" else "ช่องว่าง", 19, NAVY if H[i] != "" else Color(NAVY, 0.55), 0, true, r.size.x - 120)
		ink(r.position + Vector2(114, 54), "มากับอาวุธ" if i < arts else ("จากหนังสือ" if H[i] != "" else "หาหนังสือมาเติม"), 15, GRADE_INK[2] if i < arts else accent, 0, false, r.size.x - 120)
		if on: draw_rect(r.grow(1), accent, false, 4.0)
	ink(L.position + Vector2(0, 422), "สกิลติดตัว", 19, NAVY, 0, true)
	var pw := (L.size.x - 16) / 3.0
	for i in 3: _cell("slot_p_%d" % i, Rect2(L.position + Vector2(i * (pw + 8), 432), Vector2(pw, 70)), p.pas[i], LEAF, p.pas[i] == look_at and look_at != "", str(i + 1), 0.76)
	var god: Dictionary = pf.god_of(sel)
	if god.is_empty():
		ink(L.position + Vector2(0, 528), "ร่างเทพ", 19, Color(NAVY, 0.62), 0, true)
		ink(L.position + Vector2(0, 552), "ใส่ของเทพ จะได้สกิลตอนกลายร่าง", 15, Color(NAVY, 0.66), 0, false, L.size.x)
	else:
		var gc: Color = Sk.GOD[god.of][1]
		ink(L.position + Vector2(0, 526), "ร่าง" + Sk.GOD[god.of][0], 18, ink_of(gc), 0, true)
		var gw: float = (L.size.x - (god.skills.size() - 1) * 5) / god.skills.size()
		for i in god.skills.size(): _cell("b_" + god.skills[i], Rect2(L.position + Vector2(i * (gw + 5), 534), Vector2(gw, L.size.y - 536)), god.skills[i], gc, god.skills[i] == look_at, "", 0.62)
	# the book
	var R := Rect2(a.end.x - (330 if tight else 372), a.position.y, 330 if tight else 372, a.size.y)
	var M := Rect2(L.end.x + 18, a.position.y, R.position.x - L.end.x - 36, a.size.y)
	for x in [L.end.x + 9, R.position.x - 9]: rule(Vector2(x, a.position.y), Vector2(x, a.end.y))
	var groups := {"tank": "ดาบเดี่ยว", "swift": "มีดคู่", "mage": "ไม้เท้า", "great": "ดาบใหญ่", "fist": "หมัด", "all": "ติดตัว"}
	var gw := (M.size.x - 5 * 6) / 6.0
	var x := M.position.x
	for g in groups:
		var r := Rect2(x, M.position.y, gw, 42)
		keys["line_" + g] = r
		chip(r, groups[g], accent, line == g, 18)
		x += gw + 6
	var L2: Array = Sk.BOOK[line]
	ink(M.position + Vector2(2, 70), "ตู้หนังสือ", 22, NAVY, 0, true)
	ink(Vector2(M.end.x, M.position.y + 69), "เรียนแล้ว %d จาก %d เล่ม" % [pf.known.size(), Pf.Books.all().size()], 17, Color(NAVY, 0.72), 2)
	var cw := M.size.x / 4.0
	var ch := (M.size.y - 82) / 3.0
	for i in 3: # the boards
		var y := M.position.y + 82 + (i + 1) * ch - 10
		draw_rect(Rect2(M.position.x, y, M.size.x, 9), Color(0.60, 0.44, 0.33))
		draw_rect(Rect2(M.position.x, y, M.size.x, 3), Color(0.74, 0.58, 0.45))
	for i in L2.size():
		var id: String = L2[i]
		var kn: bool = pf.knows(id)
		var n: int = pf.copies(id)
		var bh := ch - 20
		var bw := minf(cw - 22, bh * 0.76)
		var r := Rect2(M.position + Vector2((i % 4) * cw + (cw - bw) * 0.5, 82 + (i / 4) * ch + 10), Vector2(bw, bh))
		keys["b_" + id] = r.grow(6)
		tome(r, id, Sk.SKILL[id].name, 2 if kn else (1 if n > 0 else 0), "" if kn or n > 0 else Pf.Books.SHORT[Pf.Books.home(id)])
		if id == look_at: draw_rect(r.grow(5), accent, false, 4.0)
		if kn: # its level lies at the foot
			var lr := Rect2(r.end.x - 34, r.end.y - 20, 34, 20)
			draw_rect(lr, NAVY)
			ink(lr.get_center() + Vector2(0, 5), "Lv.%d" % pf.skill_lv(id), 13, PAPER, 1, true)
		elif n > 0:
			var lr := Rect2(r.position + Vector2(0, bh * 0.06), Vector2(bw * 0.62, 22))
			draw_rect(lr, STAMP)
			ink(lr.get_center() + Vector2(0, 5), "อ่านได้", 14, PAPER, 1, true)
		if kn and n > 0:
			var up: bool = pf.can_raise(id)
			draw_circle(Vector2(r.end.x - 2, r.position.y + 4), 14, STAMP if up else Color(NAVY, 0.75), true, -1, true)
			ink(Vector2(r.end.x - 2, r.position.y + 9), "+%d" % n, 14, PAPER, 1, true)
		if pf.want == id:
			draw_circle(Vector2(r.position.x + 2, r.position.y + 4), 13, Color(0.90, 0.56, 0.05), true, -1, true)
			sign_("mark", Vector2(r.position.x + 2, r.position.y + 4), 8, PAPER)
	# the one that is looked at
	var id := look_at
	var s: Dictionary = Sk.SKILL[id]
	var holy: bool = id.begins_with("g_")
	var own: bool = id.begins_with("w_") # only a weapon can bring it
	var pas: bool = s.what == "pas"
	var V := Rect2(R.position, Vector2(R.size.x, R.size.x * 9.0 / 16.0))
	draw_rect(V, PAPER.lerp(accent, 0.18))
	_clip(id, V, accent)
	draw_rect(V, NAVY, false, 3.0)
	var y := V.end.y
	ink(Vector2(R.position.x, y + 38), s.name, 30, NAVY, 0, true, R.size.x - 80)
	if not holy: ink(Vector2(R.end.x, y + 37), "Lv.%d" % (pf.skill_lv(id) if not own else pf.art_lv(sel, arm_k)), 25, STAMP, 2, true)
	y += 44 + para(Rect2(R.position.x, y + 48, R.size.x, 60), s.txt + ("  ใช้ตอนมือเปล่าเท่านั้น" if not Sk.fits(id, "") else ""), 18, NAVY)
	if not pas: ink(Vector2(R.position.x, y + 24), "คูลดาวน์ %d วิ" % int(s.cd) + ("   แรง %d%%" % roundi(s.dmg * 100.0 * s.get("hits", 1) * s.get("count", 1)) if s.has("dmg") else ""), 17, Color(NAVY, 0.72))
	rule(Vector2(R.position.x, y + 38), Vector2(R.end.x, y + 38))
	y += 68
	if holy:
		ink(Vector2(R.position.x, y), "ใช้ได้ตอนอยู่ในร่างเทพ", 19, accent, 0, true)
		return
	if own:
		ink(Vector2(R.position.x, y), "ท่าเฉพาะอาวุธ เล่มอื่นไม่มี", 20, GRADE_INK[2], 0, true)
		ink(Vector2(R.position.x, y + 28), "ตีบวกอาวุธทุก 3 ขั้น สกิลแรงขึ้น", 17, Color(NAVY, 0.75))
		var from := ""
		for q in Pf.Sets.SET:
			if Pf.Sets.SET[q].six.has(id): from = q
		if from != "":
			ink(Vector2(R.position.x, y + 66), "ครบเซ็ต %s" % Pf.Sets.SET[from].name, 20, NAVY, 0, true, R.size.x)
			para(Rect2(R.position.x, y + 74, R.size.x, 90), Pf.Sets.SET[from].txt, 17, Color(NAVY, 0.88))
		return
	var kn: bool = pf.knows(id)
	var n_: int = pf.copies(id)
	var B := Pf.Books
	var full: bool = kn and pf.skill_lv(id) >= B.MAX
	var act := Rect2(R.position.x, R.end.y - (126 if kn else 58), R.size.x, 54)
	if not full: # where it is found
		var seek: bool = pf.want == id
		ink(Vector2(R.position.x, y - 2), "หาเล่มนี้ได้ที่", 17, Color(NAVY, 0.75))
		box("seek", Rect2(R.end.x - 150, y - 22, 150, 30), "กำลังตามหา %d/%d" % [pf.want_n, B.SURE] if seek else "ตามหาเล่มนี้", seek, 15)
		var hm := B.home(id)
		var rows := [[hm, "บอส" + (Sk.FOE[Sk.DUN[hm].boss].name if hm != "castle" else "ทั้ง 5 ชั้นของปราสาท"), "ล้มอีกไม่เกิน %d ครั้ง ได้แน่นอน" % (B.SURE - pf.want_n) if seek else "ทิ้งหนังสือทุกครั้งที่ล้ม"], [B.chest(id), "หีบใน" + main.place.name_of(B.chest(id)), "โอกาสน้อย"]]
		var rh := minf(52.0, (act.position.y - 10 - (y + 16)) * 0.5 - 5)
		for q in 2:
			var r := Rect2(R.position.x, y + 16 + q * (rh + 5), R.size.x, rh)
			draw_rect(r, PAPER.lerp(accent, 0.08))
			draw_rect(r, Color(NAVY, 0.18), false, 1.5)
			var t := view(rows[q][0])
			var ph := Rect2(r.position + Vector2(4, 4), Vector2((rh - 8) * 1.7, rh - 8))
			if t: cover(t, ph)
			else: draw_rect(ph, PAPER.lerp(Sk.DUN[rows[q][0]].col, 0.5))
			ink(Vector2(ph.end.x + 10, r.position.y + rh * 0.42), rows[q][1], 17, NAVY, 0, true, r.end.x - ph.end.x - 16)
			ink(Vector2(ph.end.x + 10, r.position.y + rh * 0.82), rows[q][2], 14, LEAF if q == 0 else Color(NAVY, 0.68), 0, false, r.end.x - ph.end.x - 16)
	if not kn:
		if n_ > 0: box("l_" + id, act, "เรียนเลย", true, 25)
		else: box("", act, "ยังไม่มีหนังสือเล่มนี้", false, 19, true)
		return
	var need: int = B.need(pf.skill_lv(id))
	if full: box("", act, "เต็มขั้นแล้ว", false, 21, true)
	elif pf.can_raise(id): box("t_" + id, act, "ใช้เล่มซ้ำ %d เล่ม  อัปเป็น Lv.%d" % [need, pf.skill_lv(id) + 1], true, 20)
	else: box("", act, "เล่มซ้ำ %d/%d  อัปเป็น Lv.%d" % [n_, need, pf.skill_lv(id) + 1], false, 19, true)
	var n := 3 if pas else 4
	var have: Array = p.pas if pas else H
	var bw := (R.size.x - (n - 1) * 8) / n
	for i in n:
		box("put_%d" % i, Rect2(R.position.x + i * (bw + 8), R.end.y - 54, bw, 54), ("ถอดออก" if have[i] == id else "ช่อง %d" % (i + 1)) if pas or i >= arts else "อาวุธ", have[i] == id, 19, not pas and i < arts)

## One picture out of the clip of a skill, or its sign on a tinted field.
func still(id: String, r: Rect2) -> void:
	var t := film(id)
	if t == null:
		draw_rect(r, PAPER.lerp(accent, 0.20))
		sign_(id, r.get_center(), minf(r.size.x, r.size.y) * 0.32, accent.darkened(0.15))
		return
	var w := t.get_size() / Vector2(4, 3)
	var k := maxf(r.size.x / w.x, r.size.y / w.y)
	draw_texture_rect_region(t, r, Rect2(Vector2(1, 1) * w + (w - r.size / k) * 0.5, r.size / k))
func film(id: String) -> Texture2D:
	if not clips.has(id): clips[id] = load("res://assets/clips/%s.jpg" % id) if ResourceLoader.exists("res://assets/clips/%s.jpg" % id) else null
	return clips[id]

func _cell(k: String, r: Rect2, id: String, col: Color, on: bool, tag := "", k_ := 1.0) -> void:
	keys[k] = r
	fill(r, col, 0.40 if on else 0.18)
	edge(r, NAVY if on else Color(col, 0.6), 3.0 if on else 1.5)
	if id == "":
		ink(r.get_center() + Vector2(0, 7), "ว่าง", int(20 * k_), Color(NAVY, 0.55), 1)
		return
	var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.38)
	ic(id, c, minf(r.size.x, r.size.y) * 0.25, col)
	ink(Vector2(c.x, r.end.y - 10 * k_), Sk.SKILL[id].name, int(20 * k_), NAVY, 1, false, r.size.x - 4)
	if tag != "": ink(r.position + Vector2(5, 15), tag, 13, Color(NAVY, 0.75), 0, true)

## What the skill looks like: twelve pictures one after the other.
func _clip(id: String, r: Rect2, col: Color) -> void:
	clip_t += get_process_delta_time()
	var t := film(id)
	if t == null:
		ic(id, r.get_center(), 52, col.lerp(PALE, 0.4))
		return
	var i := mini(int(fmod(clip_t, 1.9) * 9.0), 11)
	var w := t.get_size() / Vector2(4, 3)
	draw_texture_rect_region(t, r, Rect2(Vector2(i % 4, i / 4) * w, w))
	draw_rect(r, Color(col, 0.5), false, 1.5)

# ---------------------------------------------------------------- settings
func _options() -> void:
	var q: Dictionary = main.prof.set_
	var a := head("")
	var L := [["quality", "ความสวยของภาพ"], ["fps", "ความลื่น (30 ประหยัดแบต)"], ["music", "เสียงเพลง"], ["sound", "เสียงเอฟเฟกต์"], ["look", "ความไวกล้อง"], ["shake", "กล้องสั่น"], ["left", "ถนัดซ้าย (สลับข้างปุ่ม)"]]
	for i in L.size():
		var y := a.position.y + i * 66
		var k: String = L[i][0]
		pane(Rect2(a.position.x, y + 2, 640, 56))
		txt(Vector2(a.position.x + 18, y + 38), L[i][1], 22)
		var x := a.position.x + 300
		match k:
			"quality":
				for j in 3: box("set_quality_%d" % j, Rect2(x + j * 112, y + 7, 106, 46), ["เบา", "กลาง", "สวย"][j], int(q.quality) == j, 21)
			"fps":
				for j in 2: box("set_fps_%d" % [30, 60][j], Rect2(x + j * 168, y + 7, 162, 46), ["30 เฟรม", "60 เฟรม"][j], int(q.fps) == [30, 60][j], 21)
			"left":
				box(k, Rect2(x, y + 7, 330, 46), "เปิดอยู่" if q[k] else "ปิดอยู่", q[k], 21)
			_:
				box("set_%s_-" % k, Rect2(x, y + 7, 78, 46), "−", false, 28)
				txt(Vector2(x + 165, y + 40), "%d%%" % roundi(q[k] * 100.0), 25, PALE, 1, ft)
				box("set_%s_+" % k, Rect2(x + 252, y + 7, 78, 46), "+", false, 28)
	txt(a.position + Vector2(4, 492), "ถ้าเครื่องร้อนหรือกระตุก เลือก \"เบา\" หรือ 30 เฟรม", 18, Color(PALE, 0.6))
	var R := Rect2(a.position.x + 656, a.position.y, a.size.x - 656, a.size.y - 4)
	var bw := (R.size.x - 10) / 2.0
	txt(R.position + Vector2(2, 24), "เก็บข้อมูลเกม", 22, LIGHT, 0, ft)
	box("copy", Rect2(R.position + Vector2(0, 36), Vector2(bw, 50)), "คัดลอกรหัสเซฟ", true, 21)
	box("paste", Rect2(R.position + Vector2(bw + 10, 36), Vector2(bw, 50)), "วางรหัสเซฟ", sure == "paste", 21)
	txt(R.position + Vector2(2, 108), "คัดลอกเก็บไว้ก่อนลบแอพหรือเปลี่ยนเครื่อง แล้ววางเพื่อเล่นต่อ", 15, Color(PALE, 0.6))
	box("again", Rect2(R.position + Vector2(0, 122), Vector2(bw, 46)), "ดูบทสอนอีกครั้ง", false, 20)
	box("wipe", Rect2(R.position + Vector2(bw + 10, 122), Vector2(bw, 46)), "เริ่มใหม่ทั้งหมด", sure == "wipe", 20)
	if Pf.trial: box("master", Rect2(R.position + Vector2(0, 176), Vector2(R.size.x, 46)), "หน้าแอดมิน (รุ่นทดลอง)", false, 20)
	var o := R.position + Vector2(2, 258 if Pf.trial else 206)
	txt(o, "วิธีเล่น", 22, LIGHT, 0, ft)
	var H := ["กดโจมตีค้างไว้เพื่อฟันต่อเนื่อง", "สกิลได้จากหนังสือสกิล และอาวุธเกรดหายากขึ้นไป", "ลากกลางจอเพื่อหมุนกล้อง  หลบด้วยปุ่มหลบ", "ปุ่มใหญ่ของอาวุธ: " + Sk.HOLD[main.battle.me.cls][1], "หลบทันพอดี เวลาจะช้าลง ฟันแรงขึ้น", "ครบทุก 15 ฮิตจะมีฟ้าผ่าช่วย", "ตีบอสจนเสียหลัก แล้วรุมได้เต็มที่", "ไม้ตายมากับอาวุธเกรดตำนานขึ้นไป เกจเต็มจากการตี", "ร่างเทพกดเปลี่ยนไปกลับได้ตลอด", "กดสลับอาวุธกลางคอมโบ อาวุธใหม่ฟาดต่อทันที"]
	for i in H.size(): txt(o + Vector2(0, 32 + i * 32), "• " + H[i], 17, Color(PALE, 0.8))

# ---------------------------------------------------------------- the page of the master
const TOGGLES := [["god", "อมตะ"], ["one", "ตีทีเดียวตาย"], ["cd", "สกิลไม่มีคูลดาวน์"], ["meter", "เกจเต็มตลอด"]]
const STEPS := {"foe_hp": ["เลือดศัตรู", [0.25, 0.5, 1.0, 2.0, 4.0]], "foe_dmg": ["ความแรงศัตรู", [0.0, 0.5, 1.0, 2.0]]}
const WISHES := [["gold", "ทอง +1,000,000"], ["stone", "หิน +500"], ["drink", "ยา +20"], ["lv1", "เลเวล +1"], ["lv10", "เลเวล +10"], ["book", "หนังสือสกิลครบ 61 เล่ม"], ["maxs", "สกิลทุกตัวเลเวล 10"], ["relic", "ของเทพครบ 12 ชิ้น"], ["coat", "ชุดเซ็ตของอาวุธที่ถือ"], ["pets", "ผู้รับใช้ครบ 9 ตัว"], ["tome", "สุ่มหนังสือใหม่ 1 เล่ม"], ["open", "ปลดล็อกทุกด่าน"], ["chest", "หีบทุกใบกลับมา"], ["calm", "ล้างของธรรมดา"]]
func _master() -> void:
	var a := head("หน้าแอดมิน")
	var c: Dictionary = main.prof.cheat
	var w := (a.size.x - 3 * 10) / 4.0
	for i in TOGGLES.size():
		var on: bool = c.get(TOGGLES[i][0], false)
		box("m_t_" + TOGGLES[i][0], Rect2(a.position + Vector2(i * (w + 10), 42), Vector2(w, 56)), TOGGLES[i][1] + ("  เปิด" if on else "  ปิด"), on, 21)
	var i := 0
	for k in STEPS:
		box("m_s_" + k, Rect2(a.position + Vector2(i * (w * 2 + 20), 108), Vector2(w * 2 + 10, 56)), "%s  ×%s" % [STEPS[k][0], str(c.get(k, 1.0))], c.get(k, 1.0) != 1.0, 21)
		i += 1
	var w5 := (a.size.x - 4 * 10) / 5.0
	for j in WISHES.size():
		box("m_" + WISHES[j][0], Rect2(a.position + Vector2((j % 5) * (w5 + 10), 184 + (j / 5) * 72), Vector2(w5, 62)), WISHES[j][1], false, 20)
	txt(a.position + Vector2(2, 430), "ไปด่านไหนก็ได้ทันที", 22, LIGHT, 0, ft)
	i = 0
	var all: Array = ["metro"] + Sk.PATH
	w = (a.size.x - (all.size() - 1) * 8) / all.size()
	for d in all:
		var r := Rect2(a.position + Vector2(i * (w + 8), 442), Vector2(w, 56))
		box("m_go_" + d, r, "", false, 18)
		var n: String = main.place.name_of(d)
		var z := 18
		while z > 9 and fb.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w - 8: z -= 1
		txt(r.get_center() + Vector2(0, 6), n, z, PALE, 1, fb, 0)
		i += 1
	txt(a.position + Vector2(2, 530), "หน้านี้มีเฉพาะรุ่นทดลอง ไม่มีในรุ่นที่จะลง Play Store", 17, Color(PALE, 0.5))

func _wish(k: String) -> void:
	var pf = main.prof
	if not Pf.trial: return
	if k.begins_with("t_"):
		pf.cheat[k.substr(2)] = not pf.cheat.get(k.substr(2), false)
	elif k.begins_with("s_"):
		var L: Array = STEPS[k.substr(2)][1]
		pf.cheat[k.substr(2)] = L[(L.find(pf.cheat.get(k.substr(2), 1.0)) + 1) % L.size()]
	elif k.begins_with("go_"):
		close()
		main.travel(k.substr(3))
		return
	else:
		match k:
			"gold": pf.gold += 1000000
			"stone": pf.stones += 500
			"drink": pf.potions += 20
			"lv1", "lv10":
				for i in (1 if k == "lv1" else 10):
					if pf.lv < Pf.MAX_LV: pf.learn(pf.need() - pf.exp)
			"book":
				for g in Sk.BOOK:
					for id in Sk.BOOK[g]:
						if not pf.knows(id): pf.known.append(id)
			"maxs":
				for g in Sk.BOOK:
					for id in Sk.BOOK[g]: pf.skill[id] = 10
			"relic":
				for n in Sk.RELIC: pf.add(Pf.holy(n, pf.lv))
			"coat":
				for q in Pf.Sets.SET:
					if pf.crew[sel].cls in Pf.Sets.SET[q].of:
						for x in Pf.Sets.slots(q, pf.crew[sel].cls): pf.add(Pf.piece(q, x, pf.lv, pf.crew[sel].cls))
			"tome":
				var r := RandomNumberGenerator.new()
				r.randomize()
				main.found_book(Pf.Books.pick(pf, Pf.Books.all(), r))
			"pets":
				for q in Pf.Pets.ORDER: pf.add_pet(q)
			"open":
				for d in Sk.PATH:
					if d != "throne" and not pf.cleared.has(d): pf.cleared[d] = 1
				pf.castle = Sk.LORDS.size() - 1
			"chest":
				pf.found = {}
				main.place.world.load_found({})
			"calm":
				for t in pf.items.duplicate():
					if t.g == 0 and pf.owner_of(t) < 0: pf.items.erase(t)
	main.changed()
	say_here("เรียบร้อย", GOOD)
