extends "res://scripts/ui/pen.gd"
## The pages behind the game: people, things, skills, tasks, the map and the settings. They draw themselves and say in
## "keys" what lies where; a touch that does not move is a press, one that moves scrolls.
const People = preload("res://scripts/body/people.gd")
const Sk = preload("res://scripts/play/skills.gd")
const Flyer = preload("res://scripts/body/flyer.gd")
const Pf = preload("res://scripts/play/profile.gd")
const Booth = preload("res://scripts/ui/booth.gd")
const TABS := [["who", "ทีม"], ["gear", "อุปกรณ์"], ["skill", "สกิล"], ["quest", "ภารกิจ"], ["map", "แผนที่"], ["set", "ตั้งค่า"]]
const GOOD := Color(0.45, 1.0, 0.62)
const BAD := Color(1.0, 0.45, 0.42)
var main: Node
var page := ""
var keys := {} # name -> Vector3 (round: middle and size) or Rect2
var arg := "" # what a page was opened for
var pick := 0 # the thing that is looked at
var f_slot := ""
var f_grade := -1
var sort := 0 # newest, grade, power
var scroll := 0.0
var scroll_max := 0.0
var note := ""
var note_c := PALE
var note_t := 0.0
var sure := "" # a key that wants a second press
var shown := {} # the reward card
var pics := {}
var _from := Vector2.ZERO
var _far := 0.0
var booth := Booth.new()
var sel := 0 # who of the crew the pages are about
var _grab := "" # a slider under the finger

func open(p: String, why := "") -> void:
	if page == "": sel = main.prof.cur
	page = p
	arg = why
	fly_open = false
	scroll = 0.0
	sure = ""
	note = ""
	if p == "gear" and main.prof.by_id(pick).is_empty():
		pick = main.prof.worn_in("weapon", "", sel).get("id", 0)
	main.touch.clear()
	main.battle.hold(false)

func close() -> void:
	page = ""
	sure = ""

func feed(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_from = e.position
			_far = 0.0
			_grab = ""
			var k := key_at(e.position)
			if k.begins_with("sl_") or k == "spin_":
				_grab = k
				slide(k, e.position, Vector2.ZERO)
		elif _grab != "":
			_grab = ""
		elif _far < 16.0:
			var k := key_at(e.position)
			if k != "":
				press(k)
	elif e is InputEventScreenDrag:
		if _grab != "":
			slide(_grab, e.position, e.relative)
			return
		_far += e.relative.length()
		scroll = clampf(scroll - e.relative.y, 0.0, scroll_max)

func slide(_k: String, _p: Vector2, _by: Vector2) -> void: pass
func press_more(_k: String) -> bool: return false
func key_at(_p: Vector2) -> String: return ""
func safe() -> Rect2: return Rect2()

func pic(n: String) -> Texture2D:
	if not pics.has(n):
		var o: Texture2D = null
		for f in ["res://assets/people/icon_%s.png", "res://assets/icons/%s.png"]:
			if ResourceLoader.exists(f % n):
				o = load(f % n)
				break
		pics[n] = o
	return pics[n]

func say_here(s: String, c := PALE) -> void:
	note = s
	note_c = c
	note_t = 2.2

static func money(n: int) -> String:
	var s := str(n)
	var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			o += ","
		o += s[i]
	return o

# ---------------------------------------------------------------- pressing
func press(k: String) -> void:
	var pf = main.prof
	main.show_.play("tap", -14.0)
	if k != sure:
		sure = ""
	if press_more(k):
		pass
	elif k.begins_with("tab_"):
		open(k.substr(4))
	elif k == "close":
		close()
	elif k.begins_with("i_"):
		pick = int(k.substr(2))
	elif k.begins_with("fs_"):
		f_slot = k.substr(3)
		scroll = 0.0
	elif k.begins_with("fg_"):
		f_grade = int(k.substr(3)) if f_grade != int(k.substr(3)) else -1
		scroll = 0.0
	elif k == "sort":
		sort = (sort + 1) % 3
	elif k == "wear":
		var t: Dictionary = pf.by_id(pick)
		var had: int = pf.owner_of(t)
		if t.slot == "weapon" and t.cls != pf.crew[sel].cls:
			pf.crew[sel].cls = t.cls
		pf.wear(t, sel)
		if t.slot == "shield" and pf.crew[sel].cls != "tank":
			say_here("ใส่แล้ว โล่จะใช้ได้เมื่อเป็นสายแทงค์", GOOD)
		elif had >= 0 and had != sel:
			say_here("ย้ายมาจาก %s แล้ว" % pf.crew[had].name, GOOD)
		else:
			say_here("สวมใส่แล้ว", GOOD)
		if pf.worn_in("weapon", "", sel).is_empty() or (pf.crew[sel].cls == "tank" and pf.worn_in("shield", "", sel).is_empty()): pf.arm_best(sel)
		main.changed()
	elif k == "up":
		var t: Dictionary = pf.by_id(pick)
		var had: int = t.up
		match pf.upgrade(t, randf()):
			"ok":
				say_here("ตีบวกสำเร็จ  +%d" % t.up, GOOD)
				main.show_.play("crit", 0.0, 1.3)
			"fail":
				say_here("ไม่สำเร็จ ของไม่เสียหาย", BAD)
				main.show_.play("bash", -4.0, 0.7)
			"down":
				say_here("ไม่สำเร็จ ลดลงเหลือ +%d" % (had - 1), BAD)
				main.show_.play("bash", -2.0, 0.6)
			_: say_here("ทองหรือหินตีบวกไม่พอ" if t.up < Pf.MAX_UP else "ถึงขั้นสูงสุดแล้ว", BAD)
		main.changed(false)
	elif k == "sell":
		var t: Dictionary = pf.by_id(pick)
		if _worn_by_any(t):
			say_here("ใส่อยู่ ขายไม่ได้", BAD)
		elif t.g >= 2 and sure != k:
			sure = k
			say_here("ของดีนะ กดขายอีกครั้งเพื่อยืนยัน", Color(1.0, 0.8, 0.4))
		else:
			say_here("ขายได้ %s ทอง" % money(pf.sell(t)), GOOD)
			pick = pf.worn_in("weapon", "", sel).get("id", 0)
			sure = ""
			main.keep()
	elif k == "clear_c":
		if sure != k:
			sure = k
			say_here("กดอีกครั้งเพื่อขายของธรรมดาที่ไม่ได้ใส่ทั้งหมด", Color(1.0, 0.8, 0.4))
		else:
			var n := 0
			var sum := 0
			for t in pf.items.duplicate():
				if t.g == 0 and not _worn_by_any(t):
					sum += pf.sell(t)
					n += 1
			say_here("ขาย %d ชิ้น ได้ %s ทอง" % [n, money(sum)], GOOD)
			sure = ""
			pick = pf.worn_in("weapon", "", sel).get("id", 0)
			main.keep()
	elif k.begins_with("buy_"):
		_buy(int(k.substr(4)))
	elif k.begins_with("t_"):
		var id := k.substr(2)
		if pf.train(id):
			say_here("%s เลเวล %d" % [Sk.SKILL[id].name, pf.skill_lv(id)], GOOD)
			main.changed(false)
		else:
			say_here("เต็มขั้นแล้ว" if pf.skill_lv(id) >= 10 else "ทองไม่พอ", BAD)
	elif k.begins_with("q_"):
		var q: Dictionary = pf.quests[int(k.substr(2))]
		if q.have >= q.need and not q.done:
			q.done = true
			var p: Array = pf.quest_pay()
			main.gain(p[2], p[0], p[1], "")
			say_here("ได้ %s ทอง หิน %d ประสบการณ์ %d" % [money(p[0]), p[1], p[2]], GOOD)
			if pf.quests.all(func(x): return x.done):
				pf.new_quests()
			main.keep()
	elif k.begins_with("g_"):
		var d := k.substr(2)
		main.story.open_gate(d)
		main.keep()
		say_here("ประตูไป%sจะเปิดที่ลานกลางเมืองหลัก" % main.place.name_of(d), Sk.DUN[d].col)
	elif k == "home":
		main.travel("metro")
	elif k.begins_with("go_"):
		var t: Transform3D = main.place.world.warp_to(int(k.substr(3)))
		main.me.put(t.origin, t.basis.get_euler().y)
		main.eye.behind(main.me)
		close()
	elif k.begins_with("set_"):
		var a := k.split("_") # set_music_+
		var q: Dictionary = pf.set_
		if a[1] == "quality":
			q.quality = int(a[2])
		else:
			q[a[1]] = clampf(snappedf(q[a[1]] + (0.1 if a[2] == "+" else -0.1), 0.1), 0.0 if a[1] != "look" else 0.3, 1.0 if a[1] != "look" else 2.0)
		main.settings()
		main.keep()
	elif k == "wipe":
		if sure != k:
			sure = k
			say_here("ข้อมูลทั้งหมดจะหาย กดอีกครั้งเพื่อเริ่มใหม่", BAD)
		else:
			main.prof = Pf.new()
			main.place.world.load_found({})
			main.story.held = ""
			sel = 0
			for h in main.battle.heroes.duplicate():
				if h != main.battle.me:
					main.battle.leave(h)
					main.show_.forget(h)
			main.muster(true)
			close()
			main.travel("metro")
	elif k == "take":
		close()

func _worn_by_any(t: Dictionary) -> bool:
	return main.prof.owner_of(t) >= 0

var shelf := "arm"
func _offers() -> Array:
	var pf = main.prof
	var o := []
	var r := RandomNumberGenerator.new()
	r.seed = pf.lv
	match shelf:
		"arm":
			for x in ["weapon", "armor", "shield"]:
				for g in 3: o.append(pf.thing(x, g, pf.lv, pf.crew[sel].cls))
		"gem":
			for x in ["ring", "neck", "ear", "brace"]:
				for g in 3: o.append(pf.thing(x, g, pf.lv, "", r))
		"god":
			for n in Sk.RELIC: o.append(Pf.holy(n, pf.lv))
	return o

func _buy(i: int) -> void:
	var pf = main.prof
	if i == 100 or i == 101:
		var cost := 500 if i == 100 else 4000
		if pf.gold < cost:
			say_here("ทองไม่พอ", BAD)
			return
		pf.gold -= cost
		if i == 100:
			pf.potions += 1
		else:
			pf.stones += 10
		say_here("ซื้อแล้ว", GOOD)
	else:
		var t: Dictionary = _offers()[i]
		if t.g == 4 and sure != "buy_%d" % i:
			sure = "buy_%d" % i
			say_here("%s ราคา %s ทอง กดอีกครั้งเพื่อซื้อ" % [Pf.title(t), money(pf.price(t))], Color(1.0, 0.8, 0.4))
			return
		sure = ""
		if pf.gold < pf.price(t):
			say_here("ทองไม่พอ", BAD)
			return
		if pf.items.size() >= Pf.BAG:
			say_here("กระเป๋าเต็ม", BAD)
			return
		pf.gold -= pf.price(t)
		pf.add(t)
		say_here("ได้ %s แล้ว ไปสวมที่หน้าอุปกรณ์" % Pf.title(t), GOOD)
	main.keep()

# ---------------------------------------------------------------- drawing
func box(k: String, r: Rect2, s: String, hot := false, z := 22, off := false) -> void:
	if k != "":
		keys[k] = r
	draw_rect(r, Color(0.32, 0.17, 0.86, 0.94) if hot else Color(INK, 0.80))
	draw_rect(r, Color(LIGHT, 0.95 if hot else (0.5 if not off else 0.2)), false, 2.0)
	txt(r.get_center() + Vector2(0, z * 0.36), s, z, Color(PALE, 0.4 if off else 1.0), 1, fb, 0)

func pane(r: Rect2, c := LIGHT) -> void:
	draw_rect(r, Color(INK, 0.78))
	draw_rect(r, Color(c, 0.28), false, 1.5)

func tile(t: Dictionary, r: Rect2, on := false) -> void:
	var c: Color = Pf.GCOL[t.g]
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(INK, 0.95), Color(INK, 0.95), Color(INK.lerp(c, 0.45), 0.95), Color(INK.lerp(c, 0.45), 0.95)]))
	var p := pic("coat_%s_%s" % [main.prof.crew[sel].cls, Pf.GRADE[t.g]] if t.slot == "armor" else t.pic)
	if p:
		draw_texture_rect(p, r.grow(-r.size.x * 0.07), false)
	draw_rect(r, PALE if on else Color(c, 0.85), false, 3.0 if on else 1.6)
	var z := int(r.size.x * 0.20)
	if t.up > 0:
		txt(Vector2(r.end.x - 5, r.position.y + z + 1), "+%d" % t.up, z, Color(1.0, 0.86, 0.45), 2, ft, 5)
	txt(Vector2(r.position.x + 5, r.end.y - 5), "Lv.%d" % t.lv, int(z * 0.86), Color(PALE, 0.9), 0, fb, 5)

func head(title: String) -> Rect2:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.020, 0.018, 0.050, 0.90))
	var s := safe()
	var x := s.position.x
	for t in TABS:
		box("tab_" + t[0], Rect2(x, s.position.y, 118, 48), t[1], page == t[0], 21)
		x += 124
	box("close", Rect2(s.end.x - 108, s.position.y, 108, 48), "กลับ", false, 21)
	var pf = main.prof
	var q := Vector2(s.end.x - 124, s.position.y + 33)
	txt(q, "ทอง %s   หิน %d" % [money(pf.gold), pf.stones], 20, Color(1.0, 0.86, 0.50), 2)
	if note_t > 0.0:
		var w := fb.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 60
		var r := Rect2(size.x * 0.5 - w * 0.5, s.end.y - 58, w, 50)
		draw_rect(r, Color(INK, 0.95 * minf(note_t * 2.0, 1.0)))
		draw_rect(r, Color(note_c, 0.8 * minf(note_t * 2.0, 1.0)), false, 2.0)
	if title != "":
		txt(s.position + Vector2(2, 86), title, 28, PALE, 0, ft)
	return Rect2(s.position + Vector2(0, 62), s.size - Vector2(0, 62))

func foot() -> void: # over everything else
	if note_t > 0.0:
		txt(Vector2(size.x * 0.5, safe().end.y - 24), note, 26, Color(note_c, minf(note_t * 2.0, 1.0)), 1, fb, 4)

func face(w: String, c: Vector2, r: float, col: Color, t: Texture2D = null) -> void:
	hexa(c, r * 1.08, col, 1.2)
	if t == null: t = pic(w)
	if t:
		var p := hx(c, r)
		var uv := PackedVector2Array()
		for v in p:
			uv.append((v - c) / (r * 2.0) + Vector2(0.5, 0.5))
		draw_colored_polygon(p, Color.WHITE, uv, t)
	hexl(c, r * 1.08, col.lerp(PALE, 0.4), 2.5)

func draw_page() -> void:
	match page:
		"who": _who()
		"gear": _gear()
		"shop": _shop()
		"skill": _skill()
		"make": _make()
		"master": _master()
		"quest": _quest()
		"map", "warp": _map()
		"set": _options()
		"result": _result()
	foot()

func _who() -> void: pass
func _make() -> void: pass
func _skill() -> void: pass
func _master() -> void: pass
func _options() -> void: pass

## The face of somebody of the crew: his own picture when it has been taken, else that of the one he is born as.
func face_i(i: int, c: Vector2, r: float, col: Color) -> void:
	if i >= main.prof.crew.size(): return
	var q: Dictionary = main.look_of(i)
	var t: Texture2D = null
	var p: Dictionary = main.prof.crew[i]
	if p.hc >= 0 or p.iris >= 0 or p.skin >= 0 or not p.m.values().all(func(v): return absf(v) < 0.03):
		t = booth.face_of(q)
	face(p.who, c, r, col, t)

## Small faces to choose who a page is about.
func heads(at: Vector2) -> void:
	for i in main.prof.crew.size():
		var c := at + Vector2(24 + i * 54, 24)
		keys["sel_%d" % i] = Vector3(c.x, c.y, 24)
		face_i(i, c, 21, Sk.CLASS[main.prof.crew[i].cls].col if i == sel else Color(0.4, 0.4, 0.55))
		if i == sel: hexl(c, 27, PALE, 3.0)

# things
func bag() -> Array:
	var o: Array = main.prof.items.filter(func(t): return (f_slot == "" or t.slot == f_slot) and (f_grade < 0 or t.g == f_grade))
	match sort:
		0: o.sort_custom(func(a, b): return a.id > b.id)
		1: o.sort_custom(func(a, b): return a.g > b.g if a.g != b.g else Pf.power(a) > Pf.power(b))
		2: o.sort_custom(func(a, b): return Pf.power(a) > Pf.power(b))
	return o

var as_god := false
## Words that must not be wider than w.
func fit(p: Vector2, s: String, z: int, w: float, c := PALE, f: Font = null) -> void:
	while z > 9 and (f if f else fb).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
	txt(p, s, z, c, 0, f)

var fly_open := false
## A choice of everything worn that can carry one through the air.
func _flypick(M: Rect2, R: Rect2) -> void:
	var pf = main.prof
	var L: Array = pf.flyers(sel)
	var now: Dictionary = pf.flyer(sel)
	var sky := Color(0.45, 0.80, 1.0)
	txt(M.position + Vector2(2, 28), "บินด้วยอะไร", 28, PALE, 0, ft)
	txt(M.position + Vector2(2, 58), "เลือกจากของที่ใส่อยู่และบินได้  แตะเพื่อเปลี่ยน", 18, Color(PALE, 0.65))
	box("flyback", Rect2(M.end.x - 150, M.position.y, 150, 42), "กลับกระเป๋า", false, 18)
	var w := (M.size.x - 24) / 3.0
	for i in L.size():
		var f: Dictionary = L[i]
		var k: Dictionary = Flyer.KIND[f.kind]
		var on: bool = f.key == now.key
		var r := Rect2(M.position + Vector2((i % 3) * (w + 12), 78 + (i / 3) * 262), Vector2(w, 250))
		keys["fly_" + f.key] = r
		draw_rect(r, Color(INK.lerp(sky, 0.30 if on else 0.08), 0.92))
		draw_rect(r, PALE if on else Color(sky, 0.45), false, 3.0 if on else 1.5)
		tile(f.item, Rect2(r.position + Vector2(12, 12), Vector2(88, 88)))
		fit(r.position + Vector2(110, 40), k.name if f.kind != "wing" else Flyer.WINGS[f.wing], 23, w - 118, PALE, ft)
		fit(r.position + Vector2(110, 66), k.txt, 15, w - 118, Color(PALE, 0.7))
		if on: txt(r.position + Vector2(112, 92), "ใช้อยู่", 18, GOOD, 0, ft)
		var z := 16
		while z > 11 and fb.get_string_size(Pf.title(f.item), HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w - 24: z -= 1
		txt(r.position + Vector2(12, 124), Pf.title(f.item), z, Pf.GCOL[f.item.g].lerp(PALE, 0.35))
		var j := 0
		for q in [["ความเร็ว", k.speed / 21.0], ["เลี้ยว", k.turn / 5.4], ["ขึ้นลง", k.climb / 15.0]]:
			var at := r.position + Vector2(12, 154 + j * 32)
			txt(at + Vector2(0, 7), q[0], 16, Color(PALE, 0.7))
			bar(Rect2(at + Vector2(74, -5), Vector2(w - 104, 11)), q[1], 0.0, sky)
			j += 1
	if L.is_empty():
		var r := Rect2(M.position + Vector2(0, 78), Vector2(M.size.x, 250))
		pane(r)
		ic("fly", r.position + Vector2(M.size.x * 0.5, 74), 40, Color(PALE, 0.35))
		txt(r.position + Vector2(M.size.x * 0.5, 150), "ยังไม่มีของที่บินได้", 27, Color(1.0, 0.55, 0.45), 1, ft)
		txt(r.position + Vector2(M.size.x * 0.5, 184), "ปุ่มบินจะล็อกไว้จนกว่าจะใส่ของที่บินได้", 18, Color(PALE, 0.7), 1)
	var y := M.end.y - 118
	txt(Vector2(M.position.x + 2, y), "ของแบบไหนบินได้", 19, LIGHT, 0, ft)
	txt(Vector2(M.position.x + 2, y + 30), "• อาวุธและโล่ เกรดหายากขึ้นไป (โล่เฉพาะสายแทงค์)", 17, Color(PALE, 0.75))
	txt(Vector2(M.position.x + 2, y + 56), "• ของเทพที่มีปีก: อาวุธเทพ แหวนด้วงทอง แหวนอีการาตรี", 17, Color(PALE, 0.75))
	txt(Vector2(M.position.x + 2, y + 82), "• ของเกรดธรรมดาบินไม่ได้", 17, Color(PALE, 0.5))
	ic("fly", Vector2(safe().position.x + 143, M.position.y + 190), 52, Color(sky, 0.30))
	txt(Vector2(safe().position.x + 143, M.position.y + 280), "เลือกพาหนะ", 18, Color(PALE, 0.5), 1)
	pane(R, sky)
	var tex: Texture2D = booth.stand(main.look_of(sel), {}, now.is_empty(), false, now)
	keys["spin_"] = R
	draw_texture_rect(tex, Rect2(R.get_center().x - 200, R.position.y + 24, 400, 564), false)
	txt(R.position + Vector2(16, 34), Flyer.KIND[now.kind].name if not now.is_empty() else "บินไม่ได้", 24, sky.lerp(PALE, 0.4), 0, ft)

func _gear() -> void:
	var pf = main.prof
	var a := head("")
	# what is worn
	var L := Rect2(a.position, Vector2(286, a.size.y - 4))
	pane(L)
	heads(L.position + Vector2(8, 4))
	var c_: String = pf.crew[sel].cls
	var god: Dictionary = pf.god_of(sel)
	var tex: Texture2D = booth.stand(main.look_of(sel), god.parts if not god.is_empty() and as_god else {}) if not fly_open else null
	keys["spin_"] = Rect2(L.position + Vector2(70, 58), Vector2(146, 300))
	if tex: draw_texture_rect_region(tex, Rect2(L.position + Vector2(66, 58), Vector2(154, 300)), Rect2(70, 10, 300, 584))
	var i := 0
	for s in Pf.SLOT:
		if s == "shield" and c_ != "tank": continue
		var t: Dictionary = pf.worn_in(s, "", sel)
		var r := Rect2(L.position + Vector2(8 if i < 4 else 218, 58 + (i % 4) * 76), Vector2(60, 60))
		if t.is_empty():
			draw_rect(r, Color(INK, 0.9))
			draw_rect(r, Color(LIGHT, 0.3), false, 1.5)
			keys["fs_" + s] = r
		else:
			keys["i_%d" % t.id] = r
			tile(t, r, t.id == pick)
		txt(r.position + Vector2(30, 73), Pf.SNAME[s], 14, Color(PALE, 0.75), 1)
		i += 1
	var fr := Rect2(L.position + Vector2(218, 58 + 3 * 76), Vector2(60, 60))
	var fl: Dictionary = pf.flyer(sel)
	keys["flypick"] = fr
	var sky := Color(0.45, 0.80, 1.0)
	draw_rect(fr, Color(INK.lerp(sky, 0.25), 0.95))
	if fl.is_empty(): ic("fly", fr.get_center(), 20, Color(PALE, 0.35))
	else:
		draw_texture_rect(pic(fl.item.pic), fr.grow(-6), false)
		ic("fly", fr.position + Vector2(47, 14), 11, PALE)
	draw_rect(fr, PALE if fly_open else sky, false, 3.0 if fly_open else 2.0)
	txt(fr.position + Vector2(30, 73), "บินด้วย", 14, sky.lerp(PALE, 0.4), 1)
	if not god.is_empty() and not fly_open:
		box("asgod", Rect2(L.position + Vector2(70, 330), Vector2(146, 30)), "ดูร่างปกติ" if as_god else "ดูร่างเทพ", as_god, 16)
	txt(L.position + Vector2(14, 396), "พลังต่อสู้", 20, Color(PALE, 0.7))
	txt(L.position + Vector2(272, 398), money(pf.fight_power(sel)), 28, Color(1.0, 0.82, 0.40), 2, ft)
	var st: Dictionary = pf.stats("", sel)
	i = 0
	for q in [["โจมตี", "%.1f" % st.atk], ["เลือด", "%d" % st.hp], ["ป้องกัน", "%.1f%%" % st.def], ["คริติคอล", "%.1f%%" % st.crit], ["พลังสกิล", "+%.0f%%" % st.pow], ["ลดคูลดาวน์", "%.1f%%" % st.cd]]:
		var o := L.position + Vector2(14 + (i % 2) * 134, 428 + (i / 2) * 44)
		txt(o, q[0], 15, Color(PALE, 0.6))
		txt(o + Vector2(0, 22), q[1], 20, PALE, 0, ft)
		i += 1
	box("best", Rect2(L.position + Vector2(10, L.size.y - 46), Vector2(266, 38)), "ใส่ของดีที่สุดให้เลย", false, 18)
	# the bag
	var R := Rect2(a.end.x - 318, a.position.y, 318, a.size.y - 4)
	var M := Rect2(L.end.x + 12, a.position.y, R.position.x - L.end.x - 24, a.size.y - 4)
	if fly_open:
		_flypick(M, R)
		return
	var x := M.position.x
	for q in [["", "ทุกอย่าง"], ["weapon", "อาวุธ"], ["shield", "โล่"], ["armor", "ชุด"], ["ear", "ต่างหู"], ["neck", "สร้อย"], ["ring", "แหวน"], ["brace", "กำไล"]]:
		var bw: float = (M.size.x - 7 * 4) / 8.0
		box("fs_" + q[0], Rect2(x, M.position.y, bw, 40), q[1], f_slot == q[0], 16)
		x += bw + 4
	box("sort", Rect2(M.end.x - 96, M.position.y + 46, 96, 38), ["ล่าสุดก่อน", "เกรดก่อน", "พลังก่อน"][sort], false, 16)
	x = M.position.x
	for g in 5:
		var r := Rect2(x, M.position.y + 48, 78, 34)
		keys["fg_%d" % g] = r
		draw_rect(r, Color(INK.lerp(Pf.GCOL[g], 0.55 if f_grade == g else 0.10), 0.9))
		draw_rect(r, Color(Pf.GCOL[g], 0.9), false, 2.5 if f_grade == g else 1.2)
		txt(r.get_center() + Vector2(0, 6), Pf.GNAME[g], 16, Pf.GCOL[g].lerp(PALE, 0.4), 1, fb, 0)
		x += 82
	txt(Vector2(M.end.x - 4, M.end.y - 14), "%d/%d" % [pf.items.size(), Pf.BAG], 18, Color(PALE, 0.7), 2)
	var G := Rect2(M.position + Vector2(0, 92), M.size - Vector2(0, 92 + 50))
	var cols := maxi(4, int((G.size.x + 8) / 92))
	var w := (G.size.x - (cols - 1) * 8) / cols
	var all := bag()
	scroll_max = maxf(0.0, ceilf(all.size() / float(cols)) * (w + 8) - G.size.y)
	scroll = minf(scroll, scroll_max)
	for j in all.size():
		var r := Rect2(G.position + Vector2((j % cols) * (w + 8), (j / cols) * (w + 8) - scroll), Vector2(w, w))
		if r.position.y < G.position.y - 1 or r.end.y > G.end.y + w * 0.02: # only whole tiles
			continue
		var t: Dictionary = all[j]
		keys["i_%d" % t.id] = r
		tile(t, r, t.id == pick)
		var by: int = pf.owner_of(t)
		if by >= 0:
			draw_rect(Rect2(r.position, Vector2(24, 22)), Color(GOOD if by == sel else Color(0.65, 0.72, 0.95), 0.95))
			txt(r.position + Vector2(12, 17), "E" if by == sel else str(by + 1), 17, INK, 1, fb, 0)
		elif t.slot == "weapon" and t.cls != c_:
			ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[t.cls], r.position + Vector2(15, 15), 10, Sk.CLASS[t.cls].col)
	if scroll_max > 0.0:
		var h := G.size.y * G.size.y / (G.size.y + scroll_max)
		draw_rect(Rect2(G.end.x + 3, G.position.y + (G.size.y - h) * scroll / scroll_max, 4, h), Color(LIGHT, 0.7))
	box("clear_c", Rect2(M.position.x, M.end.y - 42, 250, 40), "ขายของธรรมดาทั้งหมด", sure == "clear_c", 18)
	# the one that is looked at
	pane(R)
	var t: Dictionary = pf.by_id(pick)
	if t.is_empty():
		txt(R.get_center(), "แตะของเพื่อดู", 22, Color(PALE, 0.6), 1)
		return
	tile(t, Rect2(R.position + Vector2(16, 16), Vector2(112, 112)))
	var c: Color = Pf.GCOL[t.g]
	var title := Pf.title(t)
	var z := 24
	while z > 15 and fb.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > 170:
		z -= 1
	txt(R.position + Vector2(140, 42), title, z, c.lerp(PALE, 0.35))
	txt(R.position + Vector2(140, 70), "%s%s" % [Pf.SNAME[t.slot], Pf.GNAME[t.g]], 18, c)
	txt(R.position + Vector2(140, 96), "เลเวล %d%s" % [t.lv, "  " + Sk.CLASS[t.cls].name if t.cls != "" else ""], 18, Color(PALE, 0.7))
	txt(R.position + Vector2(140, 122), "พลัง %d" % Pf.power(t), 21, Color(1.0, 0.82, 0.40), 0, ft)
	var now: Dictionary = pf.worn_in(t.slot, t.cls, sel)
	var mine: bool = pf.owner_of(t) == sel
	var had := {}
	if not now.is_empty():
		for q in Pf.gives(now): had[q[0]] = q[1]
	var y := R.position.y + 166
	for q in Pf.gives(t):
		txt(Vector2(R.position.x + 16, y), Pf.WORD[q[0]], 20, Color(PALE, 0.75))
		txt(Vector2(R.position.x + 196, y), "+%.1f%%" % q[1], 21, PALE, 2, ft)
		if not mine:
			var d: float = q[1] - had.get(q[0], 0.0)
			txt(Vector2(R.end.x - 16, y), "%s%.1f" % ["▲" if d >= 0 else "▼", absf(d)], 19, GOOD if d >= 0 else BAD, 2)
		y += 32
	var rel := Pf.relic(t)
	if rel != "": # what one can become with it
		var rq: Array = Sk.RELIC[rel]
		var rc: Color = Sk.GOD[rq[0]][1]
		txt(Vector2(R.position.x + 16, y), "ร่าง%s" % Sk.GOD[rq[0]][0], 19, rc.lerp(PALE, 0.3), 0, ft)
		for q in rq[2].size():
			ic(rq[2][q], Vector2(R.position.x + 28 + q * 142, y + 24), 11, rc.lerp(PALE, 0.4))
			txt(Vector2(R.position.x + 46 + q * 142, y + 30), Sk.SKILL[rq[2][q]].name, 15, Color(PALE, 0.85))
		y += 52
	y += 4
	draw_line(Vector2(R.position.x + 16, y - 14), Vector2(R.end.x - 16, y - 14), Color(PALE, 0.15), 1.0)
	txt(Vector2(R.position.x + 16, y + 16), "ตีบวก", 21, LIGHT, 0, ft)
	if t.up < Pf.MAX_UP:
		var cost: Array = pf.up_cost(t)
		var ch: int = Pf.CHANCE[t.up]
		txt(Vector2(R.end.x - 16, y + 16), "+%d → +%d" % [t.up, t.up + 1], 21, PALE, 2, ft)
		txt(Vector2(R.position.x + 16, y + 48), "โอกาสสำเร็จ", 19, Color(PALE, 0.7))
		txt(Vector2(R.end.x - 16, y + 48), "%d%%" % ch, 22, GOOD if ch >= 80 else (Color(1.0, 0.82, 0.4) if ch >= 45 else BAD), 2, ft)
		txt(Vector2(R.position.x + 16, y + 78), "ทอง %s" % money(cost[0]), 19, PALE if pf.gold >= cost[0] else BAD)
		txt(Vector2(R.end.x - 16, y + 78), "หิน %d" % cost[1], 19, PALE if pf.stones >= cost[1] else BAD, 2)
		txt(Vector2(R.position.x + 16, y + 106), "พลาดแล้วลดลง 1 ขั้น" if t.up >= 10 else "พลาดแล้วของไม่เสียหาย", 17, Color(PALE, 0.55))
	else:
		txt(Vector2(R.end.x - 16, y + 16), "สูงสุดแล้ว", 20, GOOD, 2)
	box("up", Rect2(R.position.x + 14, R.end.y - 128, R.size.x - 28, 52), "ตีบวก", true, 25, not pf.can_up(t))
	box("wear", Rect2(R.position.x + 14, R.end.y - 66, 180, 52), "ใส่อยู่" if mine else "สวมใส่", not mine, 24, mine)
	box("sell", Rect2(R.position.x + 204, R.end.y - 66, R.size.x - 218, 52), "ขาย", sure == "sell", 22, pf.owner_of(t) >= 0)

func _shop() -> void:
	var pf = main.prof
	var a := head("")
	for q in 3: box("shelf_" + ["arm", "gem", "god"][q], Rect2(a.position + Vector2(q * 176, 0), Vector2(170, 40)), ["อาวุธและชุด", "เครื่องประดับ", "ของเทพ"][q], shelf == ["arm", "gem", "god"][q], 20)
	heads(Vector2(a.end.x - 220, a.position.y - 4))
	var o := _offers()
	var w := (a.size.x - 16 * 5) / 6
	var h := 236.0
	for i in 12:
		var r := Rect2(a.position + Vector2((i % 6) * (w + 16), 44 + (i / 6) * (h + 16)), Vector2(w, h))
		pane(r)
		var cost := 0
		var name_ := ""
		var c := PALE
		var key := ""
		var p := Rect2(r.position + Vector2(w * 0.5 - 52, 14), Vector2(104, 104))
		if i < o.size():
			var t: Dictionary = o[i]
			tile(t, p)
			cost = pf.price(t)
			name_ = Pf.title(t)
			c = Pf.GCOL[t.g].lerp(PALE, 0.4)
			key = "buy_%d" % i
			txt(r.position + Vector2(w * 0.5, 170), "พลัง %d" % Pf.power(t) if t.g < 4 else ("ร่าง" + Sk.GOD[Sk.RELIC[Pf.relic(t)][0]][0] + ("  " + Sk.CLASS[t.cls].name if t.cls != "" else "")), 17, Color(PALE, 0.7) if t.g < 4 else Sk.GOD[Sk.RELIC[Pf.relic(t)][0]][1], 1)
		else:
			if shelf != "arm" or i == 11: break
			var drink := i == 9
			draw_rect(p, Color(INK.lerp(GOOD if drink else LIGHT, 0.2), 0.95))
			ic("poison" if drink else "rock", p.get_center(), 36, GOOD if drink else LIGHT)
			cost = 500 if drink else 4000
			name_ = "ยาฟื้นเลือด" if drink else "หินตีบวก 10 ก้อน"
			key = "buy_%d" % (100 if drink else 101)
			txt(r.position + Vector2(w * 0.5, 170), "มี %d" % (pf.potions if drink else pf.stones), 18, Color(PALE, 0.7), 1)
		var z := 20
		while z > 13 and fb.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w - 12:
			z -= 1
		txt(r.position + Vector2(w * 0.5, 144), name_, z, c, 1)
		box(key, Rect2(r.position + Vector2(10, h - 54), Vector2(w - 20, 44)), money(cost), pf.gold >= cost, 21, pf.gold < cost)

func _quest() -> void:
	var pf = main.prof
	var a := head("")
	var w := a.size.x * 0.46
	txt(a.position + Vector2(2, 26), "ภารกิจ", 26, PALE, 0, ft)
	var pay: Array = pf.quest_pay()
	txt(a.position + Vector2(w, 24), "ข้อละ %s ทอง  หิน %d" % [money(pay[0]), pay[1]], 18, Color(1.0, 0.86, 0.5), 2)
	for i in pf.quests.size():
		var q: Dictionary = pf.quests[i]
		var r := Rect2(a.position + Vector2(0, 40 + i * 98), Vector2(w, 88))
		pane(r)
		txt(r.position + Vector2(16, 36), Pf.quest_text(q), 22, Color(PALE, 0.5 if q.done else 1.0))
		bar(Rect2(r.position + Vector2(16, 54), Vector2(w - 190, 14)), q.have / float(q.need), 0.0, GOOD if q.have >= q.need else LIGHT)
		txt(r.position + Vector2(w - 160, 36), "%d/%d" % [q.have, q.need], 19, Color(PALE, 0.7), 2)
		if q.done:
			txt(r.position + Vector2(w - 74, 52), "รับแล้ว", 20, Color(PALE, 0.5), 1)
		else:
			box("q_%d" % i, Rect2(r.position + Vector2(w - 138, 20), Vector2(126, 48)), "รับรางวัล", q.have >= q.need, 20, q.have < q.need)
	var x := a.position.x + w + 24
	var W := a.size.x - w - 24
	txt(Vector2(x, a.position.y + 26), "เลือกประตูมิติที่จะเปิดในเมืองหลัก", 24, PALE, 0, ft)
	var n: String = pf.next_dungeon()
	var u := (W - 14) / 2
	for i in Sk.PATH.size():
		var d: String = Sk.PATH[i]
		var r := Rect2(x + (i % 2) * (u + 14), a.position.y + 40 + (i / 2) * 122, u, 112)
		var free: bool = pf.cleared.has(d) or d == n or n == "" or pf.round_ > 0
		var c: Color = Sk.DUN[d].col
		draw_rect(r, Color(INK.lerp(c, 0.22 if free else 0.04), 0.92))
		draw_rect(r, Color(c, 0.9 if d == n else (0.5 if free else 0.15)), false, 3.0 if d == n else 1.5)
		if free:
			keys["g_" + d] = r
		txt(r.position + Vector2(16, 38), main.place.name_of(d), 23, Color(PALE, 1.0 if free else 0.35))
		txt(r.position + Vector2(16, 66), "Lv.%d" % pf.dungeon_lv(d), 20, Color(1.0, 0.82, 0.4, 1.0 if free else 0.35), 0, ft)
		txt(r.position + Vector2(16, 94), "ล้มบอสแล้ว %d ครั้ง" % pf.cleared[d] if pf.cleared.has(d) else ("ด่านต่อไป" if d == n else ("เปิดได้" if free else "ต้องผ่านด่านก่อนหน้า")), 17, Color(PALE, 0.65 if free else 0.3))

func _map() -> void:
	var a := head("")
	var x := a.position.x + a.size.y + 40
	var w = main.place.world
	txt(Vector2(x, a.position.y + 30), main.place.name_of(w.map_name), 30, PALE, 0, ft)
	txt(Vector2(x, a.position.y + 62), "แตะหินวาร์ปที่จุดแล้วเพื่อเดินทาง", 19, Color(PALE, 0.65))
	var y := a.position.y + 82
	var i := 0
	for q in w.warps():
		var on: bool = q.on
		var r := Rect2(x, y, a.end.x - x, 54)
		box("go_%d" % i if on and main.battle.me.calm > 4.0 else "", r, q.get("name", "หินวาร์ป %d" % (i + 1)) + ("" if on else "  (ยังไม่จุด)"), false, 21, not on)
		y += 62
		i += 1
	if w.map_name != "metro":
		box("home", Rect2(x, a.end.y - 64, a.end.x - x, 56), "กลับเมืองหลัก", true, 24)

func result(f, exp: int, gold: int, stones: int, loot: Array) -> void:
	shown = {"name": f.k.name, "col": f.k.col, "exp": exp, "gold": gold, "stones": stones, "loot": loot, "t": 0.0, "wait": 2.6, "last": f.kind == "b_demon"}

func _result() -> void:
	var s := shown
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.05, 0.72))
	var r := Rect2(size * 0.5 - Vector2(400, 250), Vector2(800, 500))
	pane(r, s.col)
	draw_rect(r, Color(s.col, 0.8), false, 2.5)
	var x := r.get_center().x
	txt(Vector2(x, r.position.y + 66), "จบเนื้อเรื่องรอบที่ %d" % main.prof.round_ if s.last else "ล้มบอสสำเร็จ", 44, PALE, 1, ft)
	txt(Vector2(x, r.position.y + 106), s.name, 26, s.col.lerp(PALE, 0.4), 1)
	txt(Vector2(x, r.position.y + 156), "EXP +%s     ทอง +%s     หินตีบวก +%d" % [money(s.exp), money(s.gold), s.stones], 24, Color(1.0, 0.86, 0.50), 1)
	var n: int = s.loot.size()
	for i in n:
		var t: Dictionary = s.loot[i]
		var q := Rect2(x - n * 100 + i * 200 + 30, r.position.y + 186, 140, 140)
		tile(t, q)
		var name_ := Pf.title(t)
		var z := 21
		while z > 13 and fb.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > 190:
			z -= 1
		txt(Vector2(q.get_center().x, q.end.y + 30), name_, z, Pf.GCOL[t.g].lerp(PALE, 0.35), 1)
	if s.last:
		txt(Vector2(x, r.end.y - 92), "ประตูมิติจะกลับมาอีก มอนสเตอร์เลเวลสูงขึ้น 12", 20, Color(PALE, 0.7), 1)
	box("take", Rect2(x - 130, r.end.y - 72, 260, 56), "รับรางวัล", true, 26)
