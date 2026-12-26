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
		name_box.text_changed.connect(func(s): mk.name = s)
		name_box.text_submitted.connect(func(_s): name_box.release_focus())
		add_child(name_box)
	return name_box

func press_more(k: String) -> bool:
	var pf = main.prof
	if name_box and k != "name": name_box.release_focus()
	if k.begins_with("sel_"):
		sel = int(k.substr(4))
		if page == "gear": pick = pf.worn_in("weapon", "", sel).get("id", 0)
	elif k == "flypick": fly_open = not fly_open
	elif k == "flyback": fly_open = false
	elif k.begins_with("fly_"):
		pf.crew[sel].fly = k.substr(4)
		main.keep()
		say_here("บินด้วย %s แล้ว" % Pf.title(pf.flyer(sel).item), GOOD)
	elif k == "asgod": as_god = not as_god
	elif k == "near": booth_near = not booth_near
	elif k.begins_with("shelf_"):
		shelf = k.substr(6)
	elif k == "best":
		pf.arm_best(sel)
		main.changed()
		say_here("ใส่ของดีที่สุดที่ว่างอยู่แล้ว", GOOD)
	elif k == "play":
		if sel != pf.cur: _play_as(sel)
	elif k == "along":
		if sel in pf.team: pf.team.erase(sel)
		elif sel != pf.cur: pf.team.append(sel)
		main.changed()
	elif k == "bye":
		if pf.crew.size() < 2: say_here("ต้องมีอย่างน้อย 1 คน", BAD)
		elif sel == pf.cur: say_here("สลับไปเล่นคนอื่นก่อน", BAD)
		elif sure != k:
			sure = k
			say_here("%s จะออกจากทีมถาวร ของที่ใส่จะกลับเข้ากระเป๋า กดอีกครั้ง" % pf.crew[sel].name, Color(1.0, 0.8, 0.4))
		else:
			sure = ""
			for h in main.battle.heroes.duplicate(): # the numbers of the others move up
				if h.who == sel:
					main.battle.leave(h)
					main.show_.forget(h)
				elif h.who > sel: h.who -= 1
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
			var had: String = pf.crew[mk_i].cls
			pf.crew[mk_i] = mk
			sel = mk_i
			if had != mk.cls: pf.arm_best(sel)
		main.changed()
		open("who")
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
		if page == "make": mk.cls = k.substr(2)
		else:
			pf.crew[sel].cls = k.substr(2)
			if pf.worn_in("weapon", "", sel).is_empty() or (k == "c_tank" and pf.worn_in("shield", "", sel).is_empty()): pf.arm_best(sel)
			main.changed()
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
		if pf.learn_skill(id): say_here("เรียน %s แล้ว เลือกช่องที่จะใส่ได้เลย" % Sk.SKILL[id].name, GOOD)
		else: say_here("ทองไม่พอ", BAD)
		main.keep()
	elif k.begins_with("put_"):
		if not pf.knows(look_at): say_here("ต้องเรียนก่อน", BAD)
		elif Sk.SKILL[look_at].what != "pas" and int(k.substr(4)) < pf.arts(sel).size(): say_here("ช่องนี้เป็นสกิลจากอาวุธ เปลี่ยนอาวุธเพื่อเปลี่ยนสกิล", Color(1.0, 0.8, 0.4))
		else:
			pf.put_skill(look_at, int(k.substr(4)), sel)
			main.changed()
			say_here("ใส่ %s แล้ว" % Sk.SKILL[look_at].name, GOOD)
	elif k.begins_with("slot_"):
		var a := k.split("_")
		var id: String = (pf.hand(sel) if a[1] == "k" else pf.crew[sel].pas)[int(a[2])]
		if id != "": _show_skill(id)
	# settings
	elif k == "left" or k == "swipe":
		pf.set_[k] = not pf.set_[k]
		main.settings()
		main.keep()
	elif k.begins_with("mates_"):
		pf.set_.mates = int(k.substr(6))
		main.changed()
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
				for h in main.battle.heroes.duplicate():
					if h != main.battle.me:
						main.battle.leave(h)
						main.show_.forget(h)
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

func _play_as(i: int) -> void:
	for h in main.battle.heroes:
		if h.who == i and h != main.battle.me and h.alive() and not main.me.riding:
			main.swap(h)
			main.muster()
			return
	var pf = main.prof
	pf.team = pf.team.filter(func(j): return j != i)
	pf.cur = i
	main.changed()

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
func _who() -> void:
	var pf = main.prof
	sel = clampi(sel, 0, pf.crew.size() - 1)
	var a := head("")
	for i in Pf.CREW:
		var r := Rect2(a.position + Vector2(0, i * 152), Vector2(276, 142))
		if i >= pf.crew.size():
			if i == pf.crew.size(): keys["add"] = r
			draw_rect(r, Color(INK, 0.6))
			draw_rect(r, Color(LIGHT, 0.35 if i == pf.crew.size() else 0.12), false, 1.5)
			if i == pf.crew.size(): txt(r.get_center() + Vector2(0, 8), "+ สร้างตัวละคร", 23, LIGHT, 1)
			continue
		var p: Dictionary = pf.crew[i]
		var cc: Color = Sk.CLASS[p.cls].col
		keys["sel_%d" % i] = r
		draw_rect(r, Color(INK.lerp(cc, 0.30 if i == sel else 0.06), 0.90))
		draw_rect(r, Color(cc.lerp(PALE, 0.35), 1.0 if i == sel else 0.35), false, 2.5 if i == sel else 1.5)
		face_i(i, r.position + Vector2(56, 60), 42, cc)
		txt(r.position + Vector2(112, 38), p.name, 24, PALE, 0, ft)
		txt(r.position + Vector2(112, 64), Sk.CLASS[p.cls].name, 18, cc.lerp(PALE, 0.4))
		txt(r.position + Vector2(112, 90), "พลัง %s" % money(pf.fight_power(i)), 18, Color(1.0, 0.82, 0.40), 0, ft)
		txt(r.position + Vector2(14, 128), "กำลังเล่น" if i == pf.cur else ("ไปด้วยกัน" if i in pf.team else "พักอยู่"), 17, GOOD if i == pf.cur else (LIGHT if i in pf.team else Color(PALE, 0.45)))
		if pf.points(i) > 0: txt(r.position + Vector2(262, 128), "แต้มเหลือ %d" % pf.points(i), 17, Color(1.0, 0.55, 0.45), 2)
	var p: Dictionary = pf.crew[sel]
	var B := Rect2(a.position + Vector2(288, 0), Vector2(320, 462))
	draw_rect(B, Color(INK.lerp(Sk.CLASS[p.cls].col, 0.14), 0.75))
	keys["spin_"] = B
	draw_texture_rect(booth.stand(main.look_of(sel)), B.grow(-4), false)
	txt(B.position + Vector2(14, 34), p.name, 28, PALE, 0, ft)
	var y := B.end.y + 8
	box("play", Rect2(B.position.x, y, 156, 52), "กำลังเล่น" if sel == pf.cur else "เล่นตัวนี้", sel != pf.cur, 21, sel == pf.cur)
	box("along", Rect2(B.position.x + 164, y, 156, 52), "ให้พัก" if sel in pf.team else "พาไปด้วย", false, 21, sel == pf.cur)
	box("looks", Rect2(B.position.x, y + 60, 156, 52), "แต่งหน้าตา", false, 21)
	box("bye", Rect2(B.position.x + 164, y + 60, 156, 52), "แยกทาง", sure == "bye", 21, sel == pf.cur)
	# class, gifts, numbers
	var R := Rect2(B.end.x + 12, a.position.y, a.end.x - B.end.x - 12, a.size.y - 4)
	pane(R)
	var w := (R.size.x - 24 - 3 * 8) / 4.0
	for i in 4:
		var c: String = Sk.ORDER[i]
		var r := Rect2(R.position + Vector2(12 + i * (w + 8), 12), Vector2(w, 64))
		var cc: Color = Sk.CLASS[c].col
		keys["c_" + c] = r
		draw_rect(r, Color(INK.lerp(cc, 0.42 if c == p.cls else 0.08), 0.9))
		draw_rect(r, Color(cc.lerp(PALE, 0.3), 1.0 if c == p.cls else 0.35), false, 2.5 if c == p.cls else 1.5)
		ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[c], r.position + Vector2(w * 0.5, 24), 17, cc.lerp(PALE, 0.5))
		txt(r.position + Vector2(w * 0.5, 56), Sk.CLASS[c].name, 16, PALE, 1, fb, 3)
	var o := R.position + Vector2(16, 108)
	txt(o, "ค่าสถานะ", 22, LIGHT, 0, ft)
	txt(Vector2(R.end.x - 16, o.y), "แต้มเหลือ %d" % pf.points(sel), 20, Color(1.0, 0.82, 0.4) if pf.points(sel) > 0 else Color(PALE, 0.5), 2, ft)
	var i := 0
	for k in Pf.ATTR:
		var at := o + Vector2(0, 40 + i * 54)
		txt(at, Pf.ATTR[k][0], 21)
		txt(at + Vector2(0, 19), Pf.ATTR[k][1], 14, Color(PALE, 0.55))
		txt(Vector2(R.end.x - 156, at.y + 6), str(p.st[k]), 26, PALE, 2, ft)
		var ok: bool = pf.points(sel) > 0
		box("st_%s_1" % k, Rect2(R.end.x - 140, at.y - 22, 58, 44), "+1", ok, 20, not ok)
		box("st_%s_10" % k, Rect2(R.end.x - 74, at.y - 22, 58, 44), "+10", ok, 20, not ok)
		i += 1
	y = o.y + 40 + 5 * 54 - 8
	box("auto", Rect2(R.position.x + 12, y, (R.size.x - 32) * 0.56, 42), "แจกแต้มให้เลย", pf.points(sel) > 0, 18, pf.points(sel) <= 0)
	box("unspend", Rect2(R.position.x + 20 + (R.size.x - 32) * 0.56, y, (R.size.x - 32) * 0.44, 42), "คืนแต้ม %s" % money(500 * pf.lv), false, 16)
	var st: Dictionary = pf.stats("", sel)
	i = 0
	for q in [["เลเวลทีม", "%d" % pf.lv], ["EXP", "%d/%d" % [pf.exp, pf.need()]], ["โจมตี", "%.1f" % st.atk], ["เลือด", "%d" % st.hp], ["ป้องกัน", "%.1f%%" % st.def], ["คริติคอล", "%.1f%%" % st.crit], ["พลังสกิล", "+%.0f%%" % st.pow], ["ลดคูลดาวน์", "%.1f%%" % st.cd], ["เดินเร็ว", "+%.0f%%" % st.walk], ["ปราบแล้ว", "%d ตัว" % pf.kills]]:
		var at := Vector2(R.position.x + 16 + (i % 2) * (R.size.x * 0.5 - 4), y + 70 + (i / 2) * 26)
		txt(at, q[0], 16, Color(PALE, 0.6))
		txt(at + Vector2(R.size.x * 0.5 - 32, 0), q[1], 18, PALE, 2, ft)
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
		face(w, c, 32, Sk.CLASS[mk.cls].col if w == mk.who else Color(0.45, 0.45, 0.70))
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
				draw_arc(c, 11, 0, TAU, 20, Color(PALE, 0.6), 2.0, true)
				draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), Color(PALE, 0.6), 2.0, true)
			else: draw_circle(c, 12, q[2][i - 1], true, -1, true)
			if mk[q[0]] == i - 1: draw_arc(c, 15, 0, TAU, 24, PALE, 2.5, true)
		y += 42
	y += 2
	for q in People.FACE.keys() + ["tall", "wide"]:
		var v: float = mk[q] if q in ["tall", "wide"] else mk.m.get(q, 0.0)
		txt(Vector2(L.position.x + 14, y + 22), People.FACE.get(q, {"tall": "ตัวสูง", "wide": "ตัวหนา"}.get(q, "")), 18, Color(PALE, 0.8))
		var r := Rect2(L.position.x + 118, y, 256, 34)
		keys["sl_" + q] = r
		draw_line(Vector2(r.position.x + 14, r.get_center().y), Vector2(r.end.x - 14, r.get_center().y), Color(PALE, 0.25), 5.0, true)
		draw_line(Vector2(r.get_center().x, r.get_center().y - 7), Vector2(r.get_center().x, r.get_center().y + 7), Color(PALE, 0.4), 2.0)
		var x: float = r.position.x + 14 + (v + 1.0) * 0.5 * (r.size.x - 28)
		draw_line(Vector2(r.get_center().x, r.get_center().y), Vector2(x, r.get_center().y), LIGHT, 5.0, true)
		draw_circle(Vector2(x, r.get_center().y), 13, PALE, true, -1, true)
		y += 36
	var q := {"who": mk.who, "cls": mk.cls, "arm": "r", "coat": "r", "shield": "r" if mk.cls == "tank" else "", "me": {"hc": mk.hc, "iris": mk.iris, "skin": mk.skin, "tall": mk.tall, "wide": mk.wide, "m": mk.m}}
	var w := (a.end.x - L.end.x - 24 - 270) / 2.0
	var B := Rect2(L.end.x + 12, a.position.y, w * 2.0, a.size.y - 4)
	draw_rect(B, Color(INK.lerp(Sk.CLASS[mk.cls].col, 0.14), 0.75))
	keys["spin_"] = B
	var face_: bool = _grab.begins_with("sl_") and not _grab in ["sl_tall", "sl_wide"] or booth_near
	var tex: Texture2D = booth.stand(q, {}, not face_, face_)
	var h := B.size.y - 8
	var bw := h * 440.0 / 620.0
	draw_texture_rect(tex, Rect2(B.get_center().x - bw * 0.5, B.position.y + 4, bw, h), false)
	box("near", Rect2(B.position.x + 10, B.end.y - 52, 130, 42), "ดูทั้งตัว" if booth_near else "ดูหน้าใกล้ๆ", false, 18)
	txt(Vector2(B.end.x - 12, B.end.y - 20), "ลากเพื่อหมุน", 16, Color(PALE, 0.5), 2)
	var R := Rect2(B.end.x + 12, a.position.y, 270, a.size.y - 4)
	pane(R)
	txt(R.position + Vector2(14, 32), "ชื่อ", 20, Color(PALE, 0.75))
	keys["name"] = Rect2(R.position + Vector2(12, 42), Vector2(R.size.x - 24, 48))
	name_box.position = R.position + Vector2(12, 42)
	name_box.size = Vector2(R.size.x - 24, 48)
	box("dice", Rect2(R.position + Vector2(12, 98), Vector2(R.size.x - 24, 40)), "สุ่มชื่อ", false, 18)
	var i := 0
	for c in Sk.ORDER:
		var r := Rect2(R.position + Vector2(12, 154 + i * 82), Vector2(R.size.x - 24, 74))
		var cc: Color = Sk.CLASS[c].col
		keys["c_" + c] = r
		draw_rect(r, Color(INK.lerp(cc, 0.40 if c == mk.cls else 0.08), 0.9))
		draw_rect(r, Color(cc.lerp(PALE, 0.3), 1.0 if c == mk.cls else 0.35), false, 2.5 if c == mk.cls else 1.5)
		ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[c], r.position + Vector2(34, 37), 21, cc.lerp(PALE, 0.5))
		txt(r.position + Vector2(66, 32), Sk.CLASS[c].name, 21)
		txt(r.position + Vector2(66, 56), {"tank": "ถึก มีโล่ กันแล้วสวน", "swift": "มีดคู่ ฟันไว หลบได้ 2 ครั้ง", "mage": "ยิงไกล สกิลวงกว้าง", "great": "ช้าแต่หนัก ฟันกว้าง"}[c], 15, Color(PALE, 0.65))
		i += 1
	box("made", Rect2(R.position.x + 12, R.end.y - 66, R.size.x - 24, 54), "เสร็จแล้ว" if mk_i >= 0 else "เข้าทีม", true, 25)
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
	if look_at == "": _show_skill(pf.hand(sel)[0])
	var p: Dictionary = pf.crew[sel]
	var L := Rect2(a.position, Vector2(232, a.size.y - 4))
	pane(L)
	heads(L.position + Vector2(6, 6))
	txt(L.position + Vector2(14, 84), "ช่องสกิล", 20, LIGHT, 0, ft)
	var cc: Color = Sk.CLASS[p.cls].col
	for i in 4:
		var id: String = pf.hand(sel)[i]
		var held: bool = i < pf.arts(sel).size() # the weapon brings it
		_cell("slot_k_%d" % i, Rect2(L.position + Vector2(12 + (i % 2) * 106, 96 + (i / 2) * 112), Vector2(100, 104)), id, Color(1.0, 0.80, 0.42) if held else cc, id == look_at, "อาวุธ" if held else str(i + 1))
	txt(L.position + Vector2(14, 350), "สกิลติดตัว", 20, LIGHT, 0, ft)
	for i in 3:
		_cell("slot_p_%d" % i, Rect2(L.position + Vector2(10 + i * 72, 362), Vector2(68, 84)), p.pas[i], Color(0.55, 0.95, 0.75), p.pas[i] == look_at and look_at != "", str(i + 1), 0.72)
	var god: Dictionary = pf.god_of(sel)
	if god.is_empty():
		txt(L.position + Vector2(14, 486), "ร่างเทพ", 20, Color(PALE, 0.5), 0, ft)
		txt(L.position + Vector2(14, 514), "ใส่ของเทพสักชิ้น", 16, Color(PALE, 0.5))
		txt(L.position + Vector2(14, 536), "จะได้สกิลเทพตอนกลายร่าง", 16, Color(PALE, 0.5))
	else:
		var gc: Color = Sk.GOD[god.of][1]
		txt(L.position + Vector2(14, 476), "ร่าง" + Sk.GOD[god.of][0], 19, gc.lerp(PALE, 0.3), 0, ft)
		for i in god.skills.size():
			_cell("b_" + god.skills[i], Rect2(L.position + Vector2(10 + i * 54, 488), Vector2(51, 74)), god.skills[i], gc, god.skills[i] == look_at, "", 0.58)
	# the book
	var R := Rect2(a.end.x - 356, a.position.y, 356, a.size.y - 4)
	var M := Rect2(L.end.x + 12, a.position.y, R.position.x - L.end.x - 24, a.size.y - 4)
	var groups := {"tank": "แทงค์", "swift": "เร็ว", "mage": "เวท", "great": "ดาบใหญ่", "all": "ติดตัว"}
	var gw := (M.size.x - 4 * 6) / 5.0
	var x := M.position.x
	for g in groups:
		box("line_" + g, Rect2(x, M.position.y, gw, 42), groups[g], line == g, 19)
		x += gw + 6
	var L2: Array = Sk.BOOK[line]
	var col: Color = Sk.CLASS[line].col if line != "all" else Color(0.55, 0.95, 0.75)
	var cw := (M.size.x - 3 * 8) / 4.0
	var ch := (M.size.y - 52 - 2 * 8) / 3.0
	for i in L2.size():
		var id: String = L2[i]
		var r := Rect2(M.position + Vector2((i % 4) * (cw + 8), 52 + (i / 4) * (ch + 8)), Vector2(cw, ch))
		_cell("b_" + id, r, id, col, id == look_at, "Lv.%d" % pf.skill_lv(id) if pf.knows(id) else "")
		if not pf.knows(id):
			draw_rect(r, Color(INK, 0.55))
			txt(r.position + Vector2(cw - 8, 20), "ยังไม่ได้เรียน", 14, Color(1.0, 0.80, 0.45), 2)
	# the one that is looked at
	pane(R)
	var id := look_at
	var s: Dictionary = Sk.SKILL[id]
	var holy: bool = id.begins_with("g_")
	var own: bool = id.begins_with("w_") # only a weapon can bring it
	var pas: bool = s.what == "pas"
	if holy: col = Sk.GOD[god.of][1] if not god.is_empty() else LIGHT
	var V := Rect2(R.position + Vector2(12, 12), Vector2(332, 187))
	draw_rect(V, Color(0, 0, 0, 0.6))
	_clip(id, V, col)
	txt(R.position + Vector2(14, 236), s.name, 28, PALE, 0, ft)
	if own: col = Color(1.0, 0.80, 0.42)
	if not holy: txt(Vector2(R.end.x - 14, R.position.y + 236), "Lv.%d" % (pf.skill_lv(id) if not own else pf.art_lv(sel)), 25, Color(1.0, 0.82, 0.40), 2, ft)
	var z := 19
	while z > 13 and fb.get_string_size(s.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > 330: z -= 1
	txt(R.position + Vector2(14, 266), s.txt, z, Color(PALE, 0.85))
	if not pas: txt(R.position + Vector2(14, 292), "คูลดาวน์ %d วิ" % int(s.cd) + ("   แรง %d%%" % roundi(s.dmg * 100.0 * s.get("hits", 1) * s.get("count", 1)) if s.has("dmg") else ""), 17, Color(PALE, 0.55))
	if holy:
		txt(R.position + Vector2(14, 330), "ใช้ได้ตอนอยู่ในร่างเทพ", 18, col.lerp(PALE, 0.4))
		return
	if own:
		txt(R.position + Vector2(14, 330), "ท่าเฉพาะอาวุธ เล่มอื่นไม่มี", 19, col, 0, ft)
		txt(R.position + Vector2(14, 356), "ตีบวกอาวุธทุก 3 ขั้น สกิลแรงขึ้น", 17, Color(PALE, 0.7))
		var from := ""
		for q in Pf.Sets.SET:
			if Pf.Sets.SET[q].six.has(id): from = q
		if from != "":
			txt(R.position + Vector2(14, 396), "ครบเซ็ต %s" % Pf.Sets.SET[from].name, 19, Color(Pf.Sets.SET[from].col[4]).lerp(PALE, 0.3), 0, ft)
			para(Rect2(R.position + Vector2(14, 402), Vector2(R.size.x - 28, 90)), Pf.Sets.SET[from].txt, 17, Color(PALE, 0.85))
		return
	var y := R.position.y + 318
	if not pf.knows(id):
		box("l_" + id, Rect2(R.position.x + 12, y, R.size.x - 24, 54), "เรียน  %s ทอง" % money(pf.learn_cost(id)), true, 24, pf.gold < pf.learn_cost(id))
		return
	for q in 10: draw_rect(Rect2(R.position.x + 14 + q * 33, y - 8, 29, 9), col if q < pf.skill_lv(id) else Color(PALE, 0.15))
	box("t_" + id, Rect2(R.position.x + 12, y + 14, R.size.x - 24, 50), "ฝึก  %s ทอง" % money(pf.skill_cost(id)) if pf.skill_lv(id) < 10 else "เต็มขั้นแล้ว", pf.skill_lv(id) < 10, 22, pf.skill_lv(id) >= 10 or pf.gold < pf.skill_cost(id))
	txt(Vector2(R.position.x + 14, y + 98), "ใส่ช่องไหน", 19, LIGHT, 0, ft)
	var n := 3 if pas else 4
	var have: Array = p.pas if pas else pf.hand(sel)
	var bw := (R.size.x - 24 - (n - 1) * 8) / n
	for i in n:
		box("put_%d" % i, Rect2(R.position.x + 12 + i * (bw + 8), y + 110, bw, 56), "ช่อง %d" % (i + 1) if pas or i >= pf.arts(sel).size() else "อาวุธ", have[i] == id, 19, not pas and i < pf.arts(sel).size())

func _cell(k: String, r: Rect2, id: String, col: Color, on: bool, tag := "", k_ := 1.0) -> void:
	keys[k] = r
	draw_rect(r, Color(INK.lerp(col, 0.34 if on else 0.10), 0.92))
	draw_rect(r, PALE if on else Color(col, 0.45), false, 2.5 if on else 1.4)
	if id == "":
		txt(r.get_center() + Vector2(0, 7), "ว่าง", int(20 * k_), Color(PALE, 0.35), 1)
		return
	var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.40)
	ic(id, c, minf(r.size.x, r.size.y) * 0.27, col.lerp(PALE, 0.6))
	var z := int(19 * k_)
	while z > 9 and fb.get_string_size(Sk.SKILL[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > r.size.x - 6: z -= 1
	txt(Vector2(c.x, r.end.y - 12 * k_), Sk.SKILL[id].name, z, PALE, 1, fb, 3)
	if tag != "": txt(r.position + Vector2(6, 18), tag, 14, Color(1.0, 0.82, 0.40), 0, ft, 3)

## What the skill looks like: twelve pictures one after the other.
func _clip(id: String, r: Rect2, col: Color) -> void:
	clip_t += get_process_delta_time()
	if not clips.has(id):
		clips[id] = load("res://assets/clips/%s.jpg" % id) if ResourceLoader.exists("res://assets/clips/%s.jpg" % id) else null
	var t: Texture2D = clips[id]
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
	var L := [["quality", "ความสวยของภาพ"], ["music", "เสียงเพลง"], ["sound", "เสียงเอฟเฟกต์"], ["look", "ความไวกล้อง"], ["shake", "กล้องสั่น"], ["left", "ถนัดซ้าย (สลับข้างปุ่ม)"], ["swipe", "ตวัดนิ้วกลางจอเพื่อฟัน"], ["mates", "เพื่อนช่วยสู้"]]
	for i in L.size():
		var y := a.position.y + i * 66
		var k: String = L[i][0]
		pane(Rect2(a.position.x, y, 640, 60))
		txt(Vector2(a.position.x + 18, y + 38), L[i][1], 22)
		var x := a.position.x + 300
		match k:
			"quality":
				for j in 3: box("set_quality_%d" % j, Rect2(x + j * 112, y + 7, 106, 46), ["เบา", "กลาง", "สวย"][j], int(q.quality) == j, 21)
			"left", "swipe":
				box(k, Rect2(x, y + 7, 330, 46), "เปิดอยู่" if q[k] else "ปิดอยู่", q[k], 21)
			"mates":
				for j in 4: box("mates_%d" % j, Rect2(x + j * 84, y + 7, 78, 46), ["ไม่ใช้", "1 คน", "2 คน", "3 คน"][j], int(q.mates) == j, 19)
			_:
				box("set_%s_-" % k, Rect2(x, y + 7, 78, 46), "−", false, 28)
				txt(Vector2(x + 165, y + 40), "%d%%" % roundi(q[k] * 100.0), 25, PALE, 1, ft)
				box("set_%s_+" % k, Rect2(x + 252, y + 7, 78, 46), "+", false, 28)
	txt(a.position + Vector2(4, 550), "ถ้าเครื่องร้อนหรือกระตุก เลือก \"เบา\" หรือลดเพื่อน", 18, Color(PALE, 0.6))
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
	var H := ["กดโจมตีค้างไว้ หรือตวัดนิ้วกลางจอ เพื่อฟัน", "ลากกลางจอช้าๆ หมุนกล้อง  ลากสองนิ้วเพื่อหลบ", "ปุ่มประจำสาย: " + Sk.HOLD[main.battle.me.cls][1], "หลบทันพอดี เวลาจะช้าลง ฟันแรงขึ้น", "ครบทุก 15 ฮิตจะมีฟ้าผ่าช่วย", "ตีบอสจนเสียหลัก แล้วรุมได้เต็มที่", "เกจไม้ตายเต็มจากการตี  ร่างเทพกดเปลี่ยนไปกลับได้ตลอด", "แตะรูปเพื่อนเพื่อสลับไปเล่นตัวนั้น"]
	for i in H.size(): txt(o + Vector2(0, 32 + i * 32), "• " + H[i], 17, Color(PALE, 0.8))

# ---------------------------------------------------------------- the page of the master
const TOGGLES := [["god", "อมตะ"], ["one", "ตีทีเดียวตาย"], ["cd", "สกิลไม่มีคูลดาวน์"], ["meter", "เกจเต็มตลอด"]]
const STEPS := {"foe_hp": ["เลือดศัตรู", [0.25, 0.5, 1.0, 2.0, 4.0]], "foe_dmg": ["ความแรงศัตรู", [0.0, 0.5, 1.0, 2.0]]}
const WISHES := [["gold", "ทอง +1,000,000"], ["stone", "หิน +500"], ["drink", "ยา +20"], ["lv1", "เลเวล +1"], ["lv10", "เลเวล +10"], ["book", "เรียนครบทุกสกิล"], ["maxs", "สกิลทุกตัวเลเวล 10"], ["relic", "ของเทพครบ 12 ชิ้น"], ["coat", "ชุดเซ็ตครบทุกชุดของสายนี้"], ["open", "ปลดล็อกทุกด่าน"], ["chest", "หีบทุกใบกลับมา"], ["calm", "ล้างของธรรมดา"]]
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
	for j in WISHES.size():
		box("m_" + WISHES[j][0], Rect2(a.position + Vector2((j % 4) * (w + 10), 184 + (j / 4) * 72), Vector2(w, 62)), WISHES[j][1], false, 21)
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
