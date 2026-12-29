extends "res://scripts/ui/paper.gd"
## The pages behind the game: people, things, skills, tasks, the map and the settings. They draw themselves and say in
## "keys" what lies where; a touch that does not move is a press, one that moves scrolls.
const People = preload("res://scripts/body/people.gd")
const Sk = preload("res://scripts/play/skills.gd")
const Flyer = preload("res://scripts/body/flyer.gd")
const Pf = preload("res://scripts/play/profile.gd")
const Booth = preload("res://scripts/ui/booth.gd")
const GOOD := Color(0.45, 1.0, 0.62)
const BAD := Color(1.0, 0.45, 0.42)
var main: Node
var page := ""
var keys := {} # name -> Vector3 (round: middle and size) or Rect2
var arg := "" # what a page was opened for
var pick := 0 # the thing that is looked at
var f_slot := ""
var f_grade := -1
var f_set := false # only pieces of sets
var area := Rect2() # what the open file leaves for its page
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
var _down := false # a finger that came down on the page
var one := false # the page of the characters shows one of them closely
var arm_k := "" # the weapon whose four keys are shown

const SHUT := ["gear", "shop", "skill", "pet", "quest", "map", "warp", "set", "master", "who", "make"] # pages that cover the whole screen
func open(p: String, why := "") -> void:
	if page == "":
		sel = main.prof.cur
		_down = false
	page = p
	arg = why
	fly_open = false
	one = false
	arm_k = "" # the one in the hand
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
			_down = true
			_from = e.position
			_far = 0.0
			_grab = ""
			var k := key_at(e.position)
			if k.begins_with("sl_") or k == "spin_":
				_grab = k
				slide(k, e.position, Vector2.ZERO)
		elif not _down: return # the finger that opened the page is lifted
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
func _read(_id: String, _i: int) -> void: pass
func key_at(_p: Vector2) -> String: return ""
func safe() -> Rect2: return Rect2()

## Words that break into lines at their spaces. Returns how high they are.
func para(r: Rect2, s: String, z: int, c := PALE) -> float:
	var y := r.position.y + z
	var row := ""
	for w in s.split(" ", false) + PackedStringArray([""]):
		var more := (row + " " + w).strip_edges()
		if w == "" or fb.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > r.size.x:
			if row != "": txt(Vector2(r.position.x, y), row, z, c, 0, fb, 4)
			y += z * 1.35
			row = w
		else: row = more
	return y - r.position.y - z
## One line, made smaller until it fits.
func line_(p: Vector2, s: String, z: int, w: float, c := PALE, al := 0, f: Font = null) -> void:
	while z > 10 and (f if f else fb).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
	txt(p, s, z, c, al, f)

func pic(n: String) -> Texture2D:
	if not pics.has(n):
		var o: Texture2D = null
		for f in ["res://assets/people/icon_%s.png", "res://assets/icons/%s.png"]:
			if ResourceLoader.exists(f % n):
				o = load(f % n)
				break
		if o == null and n.begins_with("coat_") and not n.begins_with("coat_all_"): o = pic("coat_all_" + n.get_slice("_", 2)) # clothes that are the same for every class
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
		f_slot = k.substr(3).strip_edges()
		scroll = 0.0
	elif k == "fset":
		f_set = not f_set
		scroll = 0.0
	elif k.begins_with("fg_"):
		f_grade = int(k.substr(3)) if f_grade != int(k.substr(3)) else -1
		scroll = 0.0
	elif k.begins_with("tabg_"):
		tab = k.substr(5)
	elif k.begins_with("fam_"):
		fam = k.substr(4)
	elif k == "roll":
		var t: Dictionary = pf.by_id(pick)
		if sure != k and (t.g >= 3 or t.get("opt", []).any(func(q): return q[2])):
			sure = k
			say_here("ออปชันเดิมจะหายทั้งหมด กดอีกครั้งเพื่อสุ่มใหม่", Color(1.0, 0.8, 0.4))
		elif pf.reroll(t):
			sure = ""
			say_here("ได้ออปชันใหม่แล้ว", GOOD)
			main.show_.play("light", -4.0, 1.2)
			main.changed(false)
		else: say_here("ทองหรือหินไม่พอ", BAD)
	elif k.begins_with("wearset_"):
		var n: int = pf.wear_set(k.substr(8), sel)
		say_here("ใส่แล้ว %d ชิ้น" % n if n > 0 else "ยังไม่มีชิ้นส่วนของเซ็ตนี้", GOOD if n > 0 else BAD)
		main.changed()
	elif k.begins_with("piece_") or k == "setall":
		_buy_piece(k)
	elif k == "sort":
		sort = (sort + 1) % 3
	elif k == "wear" or k == "wear2":
		var t: Dictionary = pf.by_id(pick)
		var had: int = pf.owner_of(t)
		if t.slot == "shield" and had == sel: # the only piece one may go without
			pf.off_shield(sel)
			main.changed()
			say_here("ถอดโล่แล้ว มือว่างได้โบนัสแทน" if not pf.free_hand(sel).is_empty() else "ถอดโล่แล้ว", GOOD)
			return
		if t.slot == "weapon" and had == sel: # nor does one need a weapon
			pf.strip(t.cls, sel)
			pf.crew[sel].cls = "fist" # one tries it at once
			main.changed()
			say_here("ถอดแล้ว สู้มือเปล่า แรงตามเลเวลและกำไล", GOOD)
			return
		pf.wear(t, sel, 1 if k == "wear2" else 0)
		if t.slot == "weapon": pf.crew[sel].cls = t.cls # one tries it at once
		if t.slot == "shield" and not pf.crew[sel].cls in Sk.ONE:
			say_here("ใส่แล้ว โล่จะออกมาเมื่อถือดาบเดี่ยวหรือไม้เท้า", GOOD)
		elif had >= 0 and had != sel:
			say_here("ย้ายมาจาก %s แล้ว" % pf.crew[had].name, GOOD)
		else:
			say_here("สวมใส่แล้ว", GOOD)
		pf.whole_dress(sel)
		main.changed()
	elif k.begins_with("kind_"):
		wares = k.substr(5)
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
		if pf.raise_skill(id):
			say_here("%s เลเวล %d" % [Sk.SKILL[id].name, pf.skill_lv(id)], GOOD)
			main.show_.play("light", -4.0, 1.3)
			main.changed(false)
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
		if main.story.at_door():
			close()
			main.story.wanted = ""
			main.travel(d)
			return
		main.story.want(d)
		say_here("ไปที่ประตูในสมาคมเพื่อเข้า%s มีลูกศรนำทางให้" % main.place.name_of(d), Sk.DUN[d].col)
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
		elif a[1] == "fps":
			q.fps = int(a[2])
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
			main.story.wanted = ""
			sel = 0
			main.muster(true)
			close()
			main.travel("metro")
	elif k == "take":
		close()
	elif k == "read":
		var id := arg
		close()
		_read(id, pf.cur)

func _worn_by_any(t: Dictionary) -> bool:
	return main.prof.owner_of(t) >= 0

var shelf := "arm"
var tab := "" # what is told about the thing one looks at
var fam := "lion" # the set in the shop
var wares := "" # which kind of weapons the shop lays out, "" for the one in the hand
func _set_cls() -> String: # which weapon of the set the shop shows
	return main.prof.set_arm(fam, sel)
func _set_goods() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([fam, main.prof.lv, main.prof.next]) # what one sees is what one gets
	return Pf.Sets.slots(fam, _set_cls()).map(func(s): return Pf.piece(fam, s, main.prof.lv, _set_cls(), r))
func _has(t: Dictionary) -> bool:
	return main.prof.items.any(func(q): return q.pic == t.pic and q.slot == t.slot)
func _buy_piece(k: String) -> void:
	var pf = main.prof
	var L: Array = _set_goods()
	L = L.filter(func(t): return not _has(t)) if k == "setall" else [L[int(k.substr(6))]]
	var cost := 0
	for t in L: cost += pf.price(t)
	if L.is_empty(): say_here("มีครบทุกชิ้นแล้ว", GOOD)
	elif pf.gold < cost: say_here("ทองไม่พอ ต้องใช้ %s" % money(cost), BAD)
	elif pf.items.size() + L.size() > Pf.BAG: say_here("กระเป๋าเต็ม", BAD)
	elif sure != k:
		sure = k
		say_here("ราคา %s ทอง กดอีกครั้งเพื่อซื้อ" % money(cost), Color(1.0, 0.8, 0.4))
	else:
		sure = ""
		pf.gold -= cost
		for t in L: pf.add(t)
		say_here("ได้ %d ชิ้น ไปสวมที่หน้าอุปกรณ์" % L.size() if L.size() > 1 else "ได้ %s แล้ว" % Pf.title(L[0]), GOOD)
		main.keep()
func _offers() -> Array:
	var pf = main.prof
	var o := []
	var r := RandomNumberGenerator.new()
	r.seed = pf.lv
	match shelf:
		"arm":
			for x in ["weapon", "armor", "shield"]:
				for g in 3: o.append(pf.thing(x, g, pf.lv, wares if wares != "" else pf.steel(sel)))
		"gem":
			for x in ["ring", "neck", "ear", "brace"]:
				for g in 3: o.append(pf.thing(x, g, pf.lv, "", r))
		"nano": return Pf.Nano.ORDER.map(func(k): return _nano_ware(k))
		"god":
			for n in Sk.RELIC:
				if not n in ["wand", "fang"]: o.append(Pf.holy(n, pf.lv)) # those two only come as pieces of their sets
	return o

func _nano_ware(k: String) -> Dictionary: # what one sees is what one gets
	var t: Dictionary = Pf.Nano.plain(k, main.prof.lv)
	var r := RandomNumberGenerator.new()
	r.seed = hash([k, main.prof.lv, main.prof.next])
	return Pf.gift(t, r)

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
	if paper:
		var c := accent if not off else Color(NAVY, 0.45)
		if hot and not off: draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(NAVY, 0.18))
		draw_rect(r, c if hot and not off else (Color(1, 1, 1, 0.80) if not off else Color(NAVY, 0.05)))
		draw_rect(r, c if hot or off else Color(NAVY, 0.62), false, 2.0 if not off else 1.2)
		ink(r.get_center() + Vector2(0, z * 0.36), s, z, PAPER if hot and not off else (NAVY if not off else Color(NAVY, 0.50)), 1, hot, r.size.x - 8)
		return
	draw_rect(r, Color(0.32, 0.17, 0.86, 0.94) if hot else Color(INK, 0.80))
	draw_rect(r, Color(LIGHT, 0.95 if hot else (0.5 if not off else 0.2)), false, 2.0)
	txt(r.get_center() + Vector2(0, z * 0.36), s, z, Color(PALE, 0.4 if off else 1.0), 1, fb, 0)

func pane(r: Rect2, c := LIGHT) -> void:
	if paper:
		draw_rect(r, PAPER.lerp(ink_of(c), 0.05))
		draw_rect(r, Color(ink_of(c), 0.30), false, 1.5)
		return
	draw_rect(r, Color(INK, 0.78))
	draw_rect(r, Color(c, 0.28), false, 1.5)

func tile(t: Dictionary, r: Rect2, on := false) -> void:
	var of: String = Pf.Sets.of(t)
	var p := pic("coat_%s_%s" % [main.prof.crew[sel].cut, Pf.GRADE[t.g] if of == "" else of] if t.slot == "armor" else t.pic)
	var z := int(r.size.x * 0.20)
	var q := r.size.x * 0.24
	if paper: # the grade is the colour of the paper and of the line below
		var g: Color = GRADE_INK[t.g]
		draw_rect(r, PAPER.lerp(g, 0.20))
		if p: draw_texture_rect(p, r.grow(-r.size.x * 0.07), false)
		draw_rect(Rect2(r.position.x, r.end.y - maxf(3.0, r.size.x * 0.06), r.size.x, maxf(3.0, r.size.x * 0.06)), g)
		if of != "": draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(q, 0), r.position + Vector2(0, q)]), Color(Pf.Sets.SET[of].col[1]))
		if t.up > 0:
			var w := z * (1.5 if t.up < 10 else 1.9)
			draw_rect(Rect2(r.end.x - w, r.position.y, w, z * 1.2), NAVY)
			ink(Vector2(r.end.x - w * 0.5, r.position.y + z * 0.96), "+%d" % t.up, int(z * 0.9), Color(1.0, 0.86, 0.45), 1, true)
		if r.size.x > 56:
			var lz := maxi(12, int(z * 0.74))
			var lw := fb.get_string_size("Lv.%d" % t.lv, HORIZONTAL_ALIGNMENT_LEFT, -1, lz).x + 7
			draw_rect(Rect2(r.position.x, r.end.y - r.size.x * 0.06 - lz - 3, lw, lz + 3), Color(PAPER, 0.86))
			ink(Vector2(r.position.x + 3, r.end.y - r.size.x * 0.06 - 3.5), "Lv.%d" % t.lv, lz, NAVY)
		if on: draw_rect(r.grow(1.5), NAVY, false, 4.0)
		return
	var c: Color = Pf.GCOL[t.g]
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(INK, 0.95), Color(INK, 0.95), Color(INK.lerp(c, 0.45), 0.95), Color(INK.lerp(c, 0.45), 0.95)]))
	if p:
		draw_texture_rect(p, r.grow(-r.size.x * 0.07), false)
	draw_rect(r, PALE if on else Color(c, 0.85), false, 3.0 if on else 1.6)
	if of != "": # a corner in the light of its set
		draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(q, 0), r.position + Vector2(0, q)]), Color(Pf.Sets.SET[of].col[4]))
	if t.up > 0:
		txt(Vector2(r.end.x - 5, r.position.y + z + 1), "+%d" % t.up, z, Color(1.0, 0.86, 0.45), 2, ft, 5)
	txt(Vector2(r.position.x + 5, r.end.y - 5), "Lv.%d" % t.lv, int(z * 0.86), Color(PALE, 0.9), 0, fb, 5)

## The files on the desk with the open one in front. Gives back the room on it.
func head(title: String) -> Rect2:
	desk()
	var pf = main.prof
	var s := safe()
	var at: int = {"gear": 0, "skill": 1, "pet": 2, "quest": 3, "map": 4, "warp": 4, "who": 5, "make": 5, "set": 6, "master": 6, "shop": 7}.get(page, 0)
	var n := 8 if at == 7 else 7
	accent = FILES[at][3]
	var left := maxf(fb.get_string_size("ทอง " + money(pf.gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 12, 90.0)
	var w := minf(172.0, (s.size.x - 104.0 - left) / n - 5.0)
	for k in n + 1: # the open one last
		var i := k if k < n else at
		if k < n and i == at: continue
		var on := i == at
		var x := s.position.x + i * (w + 5)
		var y := s.position.y + (0 if on else 7)
		var b := s.position.y + 52
		poly([Vector2(x, y), Vector2(x + w - 15, y), Vector2(x + w, y + 16), Vector2(x + w, b), Vector2(x, b)], FILES[i][3] if on else (FILES[i][3] as Color).lerp(PAPER, 0.20))
		if FILES[i][1] == "paw":
			for v in [[0, 4, 6.5], [-9, -3, 3.4], [-3.4, -8.5, 3.6], [3.4, -8.5, 3.6], [9, -3, 3.4]]: draw_circle(Vector2(x + 23 + v[0], y + 25 + v[1]), v[2], PAPER, true, -1, true)
		elif FILES[i][1] != "": sign_(FILES[i][1], Vector2(x + 23, y + 24), 13, PAPER)
		else: draw_colored_polygon(hx(Vector2(x + 23, y + 24), 9), PAPER)
		ink(Vector2(x + 42, y + 32), FILES[i][2], 22, PAPER, 0, true, w - 54)
		keys["tab_" + FILES[i][0]] = Rect2(x, s.position.y, w, 50)
		var dot := 0
		if i == 3: dot = pf.quests.filter(func(q): return q.have >= q.need and not q.done).size()
		elif i == 1: dot = pf.books.keys().filter(func(id): return not pf.knows(id) or pf.can_raise(id)).size()
		elif i == 5: dot = pf.crew.size() - pf.crew.filter(func(c): return pf.points(pf.crew.find(c)) == 0).size()
		if dot > 0 and not on:
			draw_circle(Vector2(x + w - 16, y + 8), 10, STAMP, true, -1, true)
			ink(Vector2(x + w - 16, y + 14), str(dot), 15, PAPER, 1, true)
	var q := Rect2(s.end.x - 92, s.position.y, 92, 46)
	keys["close"] = q
	draw_rect(q, NAVY)
	ink(q.get_center() + Vector2(0, 8), "กลับ", 21, PAPER, 1)
	ink(Vector2(q.position.x - 12, s.position.y + 20), "ทอง " + money(pf.gold), 17, NAVY, 2, true)
	ink(Vector2(q.position.x - 12, s.position.y + 42), "หิน %d" % pf.stones, 17, NAVY, 2, true)
	var r := Rect2(s.position.x, s.position.y + 50, s.size.x, s.size.y - 50)
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(NAVY, 0.18))
	draw_rect(r, PAPER)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), accent)
	area = Rect2(r.position + Vector2(16, 16), r.size - Vector2(32, 26))
	if title != "":
		ink(area.position + Vector2(2, 26), title, 28, NAVY, 0, true)
	return area

func foot() -> void: # over everything else
	if note_t > 0.0 and note != "":
		var w := fb.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 64
		var k := minf(note_t * 2.0, 1.0)
		var r := Rect2(size.x * 0.5 - w * 0.5, safe().end.y - 60, w, 48)
		draw_rect(r, Color(NAVY, 0.96 * k))
		draw_rect(Rect2(r.position, Vector2(7, r.size.y)), Color(note_c, k))
		super.txt(r.get_center() + Vector2(0, 9), note, 25, Color(note_c.lerp(PALE, 0.5), k), 1, fb, 0)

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
	paper = true
	accent = FILES[0][3]
	match page:
		"who": _who()
		"gear": _gear()
		"shop": _shop()
		"skill": _skill()
		"pet": _pets()
		"make": _make()
		"master": _master()
		"quest": _quest()
		"map", "warp": _map()
		"set": _options()
		"result": _result()
		"book": _found()
	foot()
	paper = false

func _who() -> void: pass
func _pets() -> void: pass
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
	var o: Array = main.prof.items.filter(func(t): return (f_slot == "" or t.slot == f_slot) and (f_grade < 0 or t.g == f_grade) and (not f_set or Pf.Sets.of(t) != ""))
	match sort:
		0: o.sort_custom(func(a, b): return a.id > b.id)
		1: o.sort_custom(func(a, b): return a.g > b.g if a.g != b.g else Pf.power(a) > Pf.power(b))
		2: o.sort_custom(func(a, b): return Pf.power(a) > Pf.power(b))
	return o

var as_god := false
var as_nano := false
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
		var k: Dictionary = Flyer.KIND[f.kind] if not f.has("nano") else Pf.Nano.ride(f.nano)
		var on: bool = f.key == now.key
		var r := Rect2(M.position + Vector2((i % 3) * (w + 12), 78 + (i / 3) * 262), Vector2(w, 250))
		keys["fly_" + f.key] = r
		fill(r, sky, 0.36 if on else 0.10)
		edge(r, PALE if on else Color(sky, 0.45), 4.0 if on else 1.5)
		tile(f.item, Rect2(r.position + Vector2(12, 12), Vector2(88, 88)))
		fit(r.position + Vector2(110, 40), k.name if f.kind != "wing" or f.has("nano") else Flyer.WINGS[f.wing], 23, w - 118, PALE, ft)
		fit(r.position + Vector2(110, 66), k.txt, 15, w - 118, Color(PALE, 0.7))
		if on: txt(r.position + Vector2(112, 92), "ใช้อยู่", 18, GOOD, 0, ft)
		var z := 16
		while z > 11 and fb.get_string_size(Pf.title(f.item), HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w - 24: z -= 1
		txt(r.position + Vector2(12, 124), Pf.title(f.item), z, Pf.GCOL[f.item.g].lerp(PALE, 0.35))
		var j := 0
		for q in [["ความเร็ว", k.speed / 26.0], ["เลี้ยว", k.turn / 5.4], ["ขึ้นลง", k.climb / 15.0]]:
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
	txt(Vector2(M.position.x + 2, y + 30), "• อาวุธและโล่ เกรดหายากขึ้นไป (โล่ใช้กับดาบเดี่ยวหรือไม้เท้า)", 17, Color(PALE, 0.75))
	txt(Vector2(M.position.x + 2, y + 56), "• ของเทพที่มีปีก และอาวุธนาโน (ถือไว้ในมือแล้วกางปีกเสมอ)", 17, Color(PALE, 0.75))
	txt(Vector2(M.position.x + 2, y + 82), "• ของเกรดธรรมดาบินไม่ได้", 17, Color(PALE, 0.5))
	ic("fly", Vector2(M.position.x - 168, M.position.y + 210), 46, Color(sky, 0.50))
	pane(R, sky)
	var tex: Texture2D = booth.stand(main.look_of(sel), {}, now.is_empty(), false, now)
	keys["spin_"] = R
	draw_texture_rect(tex, Rect2(R.get_center().x - 200, R.position.y + 18, 400, 564), false)
	txt(R.position + Vector2(16, 34), (Flyer.KIND[now.kind] if not now.has("nano") else Pf.Nano.ride(now.nano)).name if not now.is_empty() else "บินไม่ได้", 24, sky.lerp(PALE, 0.4), 0, ft)

func _gear() -> void:
	var pf = main.prof
	var a := head("")
	var L := Rect2(a.position, Vector2(300, a.size.y))
	heads(L.position + Vector2(4, 0))
	var c_: String = pf.crew[sel].cls
	var god: Dictionary = pf.god_of(sel)
	# the photograph and what is worn round it
	var f := Rect2(L.position + Vector2(67, 60), Vector2(166, 318))
	var cc: Color = Sk.CLASS[c_].col
	poly([f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)], [PAPER.lerp(cc, 0.30), PAPER.lerp(cc, 0.30), PAPER.lerp(ink_of(cc), 0.62), PAPER.lerp(ink_of(cc), 0.62)])
	keys["spin_"] = f
	var nano: String = Pf.Nano.of(pf.worn_in("weapon", "", sel))
	var see_nano: bool = nano != "" and as_nano
	var tex: Texture2D = booth.stand(main.look_of(sel), god.parts if not god.is_empty() and as_god and not see_nano else {}, true, false, {}, nano if see_nano else "") if not fly_open else null
	if tex: draw_texture_rect_region(tex, f, Rect2(66, 8, 308, 590) if not booth.wide else Rect2(94, 92, 252, 483))
	draw_rect(f, NAVY, false, 3.0)
	var i := 0
	var arms: Array = pf.arms(sel)
	for s in arms + ["armor", "shield", "ear", "neck", "ring", "brace"]:
		var arm: bool = i < 2
		if s == "shield" and not pf.may_shield(sel):
			i += 1
			continue
		var t: Dictionary = pf.worn_in("weapon" if arm else s, s if arm else "", sel)
		var r := Rect2(L.position + Vector2(0 if i < 4 else 242, 60 + (i % 4) * 82), Vector2(58, 58))
		if t.is_empty():
			draw_rect(r, Color(NAVY, 0.05))
			draw_rect(r, Color(NAVY, 0.30), false, 1.5)
			keys["fs_" + ("weapon" if arm else s) + (" " if i == 1 else "")] = r # a key of its own for the second
			if s == "fist": sign_("fist", r.get_center(), 21, KIND_INK[4])
			if s == "shield": ink(r.get_center() + Vector2(0, 6), "มือว่าง", 15, Color(NAVY, 0.62), 1)
		else:
			keys["i_%d" % t.id] = r
			tile(t, r, t.id == pick)
		if arm and i == arms.find(c_): # this one is in the hand
			draw_rect(Rect2(r.end.x - 26, r.end.y - 20, 26, 16), LEAF)
			ink(Vector2(r.end.x - 13, r.end.y - 7), "ถือ", 13, PAPER, 1, true)
		ink(r.position + Vector2(29, 73), ("มือเปล่า" if s == "fist" else "อาวุธ %d" % (i + 1)) if arm else Pf.SNAME[s], 14, Color(NAVY, 0.80), 1)
		i += 1
	var sky := Color(0.08, 0.50, 0.78)
	var fr := Rect2(f.position + Vector2(6, f.size.y - 54), Vector2(48, 48))
	var fl: Dictionary = pf.flyer(sel)
	keys["flypick"] = fr
	draw_rect(fr, Color(PAPER.lerp(sky, 0.14), 0.94))
	if fl.is_empty(): sign_("fly", fr.get_center(), 17, Color(sky, 0.4))
	else:
		draw_texture_rect(pic(fl.item.pic), fr.grow(-6), false)
		sign_("fly", fr.position + Vector2(38, 11), 9, sky)
	draw_rect(fr, NAVY if fly_open else sky, false, 4.0 if fly_open else 2.5)
	if not god.is_empty() and not fly_open: box("asgod", Rect2(f.position + Vector2(60, f.size.y - 42), Vector2(100, 34)), "ร่างปกติ" if as_god else "ร่างเทพ", as_god, 16)
	if nano != "" and not fly_open: box("asnano", Rect2(f.position + Vector2(60, f.size.y - (42 if god.is_empty() else 80)), Vector2(100, 34)), "ร่างปกติ" if as_nano else "ร่างนาโน", as_nano, 16)
	var y := L.position.y + 402
	var in_sets: Dictionary = pf.sets_of(sel)
	var said := PackedStringArray()
	for q in in_sets:
		if in_sets[q] >= 2 and said.size() < 2: said.append("%s %d/6" % [Pf.Sets.SET[q].name, mini(in_sets[q], 6)])
	ink(Vector2(L.position.x, y), "เซ็ต  " + ("  ".join(said) if not said.is_empty() else "ยังไม่ครบ 2 ชิ้น"), 17, LEAF if not said.is_empty() else Color(NAVY, 0.55), 0, false, 300)
	ink(Vector2(L.position.x, y + 34), "พลังต่อสู้", 19, Color(NAVY, 0.75))
	ink(Vector2(L.end.x, y + 37), money(pf.fight_power(sel)), 32, STAMP, 2, true)
	var st: Dictionary = pf.stats("", sel)
	i = 0
	for q in [["โจมตี", "%.0f" % st.atk], ["เลือด", money(int(st.hp))], ["ป้องกัน", "%.1f%%" % st.def], ["คริติคอล", "%.1f%%" % st.crit], ["พลังสกิล", "+%.0f%%" % st.pow], ["คูลดาวน์", "-%.1f%%" % st.cd]]:
		var o := Vector2(L.position.x + (i % 2) * 156, y + 66 + (i / 2) * 27)
		ink(o, q[0], 16, Color(NAVY, 0.70))
		ink(o + Vector2(144, 0), q[1], 18, NAVY, 2, true)
		i += 1
	box("best", Rect2(L.position.x, L.end.y - 42, 300, 42), "ใส่ของดีที่สุดให้เลย", false, 19)
	# the certificate and the shelves
	var R := Rect2(a.end.x - 310, a.position.y, 310, a.size.y)
	var M := Rect2(L.end.x + 18, a.position.y, R.position.x - L.end.x - 36, a.size.y)
	for x in [L.end.x + 9, R.position.x - 9]: rule(Vector2(x, a.position.y), Vector2(x, a.end.y))
	if fly_open:
		_flypick(M, R)
		return
	var x := M.position.x
	for q in [["", "ทุกอย่าง"], ["weapon", "อาวุธ"], ["shield", "โล่"], ["armor", "ชุด"], ["ear", "ต่างหู"], ["neck", "สร้อย"], ["ring", "แหวน"], ["brace", "กำไล"]]:
		var bw: float = (M.size.x - 7 * 5) / 8.0
		var r := Rect2(x, M.position.y, bw, 40)
		keys["fs_" + q[0]] = r
		chip(r, q[1], NAVY, f_slot == q[0], 17)
		x += bw + 5
	x = M.position.x
	var gw: float = (M.size.x - 118 - 5 * 5) / 6.0
	for g in 6:
		var r := Rect2(x, M.position.y + 47, gw, 34)
		keys["fg_%d" % g if g < 5 else "fset"] = r
		chip(r, Pf.GNAME[g] if g < 5 else "มีเซ็ต", GRADE_INK[g] if g < 5 else Color(0.06, 0.50, 0.42), f_grade == g if g < 5 else f_set, 16)
		x += gw + 5
	var so := Rect2(M.end.x - 112, M.position.y + 47, 112, 34)
	keys["sort"] = so
	ink(Vector2(so.end.x - 2, so.position.y + 24), ["ล่าสุดก่อน", "เกรดก่อน", "พลังก่อน"][sort] + " ▾", 17, NAVY, 2)
	var G := Rect2(M.position + Vector2(0, 90), M.size - Vector2(0, 90 + 50))
	var cols := maxi(4, int((G.size.x + 8) / 90))
	var w := (G.size.x - (cols - 1) * 8) / cols
	var all := bag()
	scroll_max = maxf(0.0, ceilf(all.size() / float(cols)) * (w + 8) - G.size.y)
	scroll = minf(scroll, scroll_max)
	for j in all.size():
		var r := Rect2(G.position + Vector2((j % cols) * (w + 8), (j / cols) * (w + 8) - scroll), Vector2(w, w))
		if r.position.y < G.position.y - 1 or r.end.y > G.end.y + w * 0.04: # only whole tiles
			continue
		var t: Dictionary = all[j]
		keys["i_%d" % t.id] = r
		tile(t, r, t.id == pick)
		var by: int = pf.owner_of(t)
		if by >= 0:
			draw_circle(r.end - Vector2(13, 18), 10.5, LEAF if by == sel else Color(0.36, 0.42, 0.56), true, -1, true)
			ink(r.end - Vector2(13, 12), "E" if by == sel else str(by + 1), 15, PAPER, 1, true)
		elif t.slot == "weapon" and not t.cls in arms:
			ic({"tank": "sword", "swift": "riposte", "mage": "nova", "great": "cleave"}[t.cls], r.end - Vector2(14, 19), 10, Sk.CLASS[t.cls].col)
	if all.is_empty(): ink(G.get_center(), "ไม่มีของแบบที่เลือก", 21, Color(NAVY, 0.55), 1)
	if scroll_max > 0.0:
		var h := G.size.y * G.size.y / (G.size.y + scroll_max)
		draw_rect(Rect2(G.end.x + 3, G.position.y + (G.size.y - h) * scroll / scroll_max, 4, h), Color(NAVY, 0.45))
	box("clear_c", Rect2(M.position.x, M.end.y - 40, 240, 40), "ขายของธรรมดาทั้งหมด", sure == "clear_c", 18)
	ink(Vector2(M.end.x, M.end.y - 12), "%d จาก %d ชิ้น" % [pf.items.size(), Pf.BAG], 18, Color(NAVY, 0.72), 2)
	var t: Dictionary = pf.by_id(pick)
	if t.is_empty():
		ink(R.get_center(), "แตะของเพื่อดู", 22, Color(NAVY, 0.55), 1)
		return
	tile(t, Rect2(R.position, Vector2(108, 108)))
	var g_: Color = GRADE_INK[t.g]
	ink(R.position + Vector2(120, 26), Pf.title(t), 24, NAVY, 0, true, R.size.x - 120)
	ink(R.position + Vector2(120, 50), "%s%s" % [Pf.SNAME[t.slot], Pf.GNAME[t.g]], 18, g_)
	ink(R.position + Vector2(120, 74), "เลเวล %d%s" % [t.lv, "  " + Sk.CLASS[t.cls].name if t.cls != "" else ""], 17, Color(NAVY, 0.72))
	ink(R.position + Vector2(120, 104), "พลัง %d" % Pf.power(t), 23, STAMP, 0, true)
	var fresh: bool = t.slot == "weapon" and not t.cls in arms # a kind he does not carry yet: it takes the place of one of the two
	var now: Dictionary = pf.worn_in(t.slot, t.cls if not fresh else "", sel)
	var mine: bool = pf.owner_of(t) == sel
	var dp: int = Pf.power(t) - Pf.power(now)
	if not mine: ink(Vector2(R.end.x, R.position.y + 104), "%s%d" % ["▲" if dp >= 0 else "▼", absi(dp)], 19, LEAF if dp >= 0 else STAMP, 2, true)
	var arts: Array = Pf.Sets.arts(t)
	var rel := Pf.relic(t)
	var set_id: String = Pf.Sets.of(t)
	var T := [["", "ค่า"]] + ([["arts", "สกิล"]] if t.slot == "weapon" or rel != "" else []) + ([["set", "เซ็ต"]] if set_id != "" else []) + [["up", "ตีบวก"]]
	if arg == "forge": # one came to make it stronger
		tab = "up"
		arg = ""
	var at_tab: String = tab if T.any(func(q): return q[0] == tab) else ""
	var tw: float = (R.size.x - (T.size() - 1) * 5) / T.size()
	for q in T.size(): box("tabg_" + T[q][0], Rect2(R.position.x + q * (tw + 5), R.position.y + 120, tw, 38), T[q][1], at_tab == T[q][0], 18)
	var I := Rect2(R.position + Vector2(2, 170), Vector2(R.size.x - 4, R.size.y - 170 - 66))
	match at_tab:
		"": _about(t, now, mine, I)
		"arts": _about_arts(t, arts, rel, I)
		"set": _about_set(set_id, I)
		"up": _about_up(t, I)
	var wr := Rect2(R.position.x, R.end.y - 54, 196, 54)
	if fresh:
		for n in 2:
			var hr := Rect2(wr.position + Vector2(n * 100, 0), Vector2(96, 54))
			keys[["wear", "wear2"][n]] = hr
			draw_rect(hr, LEAF)
			ink(hr.position + Vector2(48, 24), "ใส่ช่อง %d" % (n + 1), 19, PAPER, 1, true)
			ink(hr.position + Vector2(48, 44), "แทน" + Sk.CLASS[arms[n]].name, 14, PAPER, 1, false, 90)
	else:
		keys["wear"] = wr
		draw_rect(wr, LEAF if not mine else PAPER.lerp(LEAF, 0.14))
		draw_rect(wr, LEAF, false, 2.0)
		ink(wr.get_center() + Vector2(0, 9), ("ถอดโล่" if t.slot == "shield" else "ถอดอาวุธ" if t.slot == "weapon" else "ใส่อยู่") if mine else "สวมใส่", 25, PAPER if not mine else LEAF, 1, true)
	var free: bool = pf.owner_of(t) < 0
	var sl := Rect2(R.position.x + 204, R.end.y - 54, R.size.x - 204, 54)
	keys["sell"] = sl
	var sc := STAMP if free else Color(NAVY, 0.40)
	draw_rect(sl, sc if sure == "sell" else PAPER.lerp(sc, 0.06))
	draw_rect(sl, sc, false, 2.0)
	ink(sl.get_center() + Vector2(0, 8), "ขาย", 22, PAPER if sure == "sell" else sc, 1, true)
func chip(r: Rect2, s: String, c: Color, on: bool, z := 17) -> void:
	draw_rect(r, c if on else Color(1, 1, 1, 0.80))
	draw_rect(r, Color(c, 1.0 if on else 0.60), false, 2.0)
	ink(r.get_center() + Vector2(0, z * 0.36), s, z, PAPER if on else c, 1, on, r.size.x - 6)

## What a thing gives: its own numbers, its options (golden ones shine) and its power.
func _about(t: Dictionary, now: Dictionary, mine: bool, I: Rect2) -> void:
	var pf = main.prof
	var had := {}
	if not now.is_empty():
		for q in Pf.gives(now): had[q[0]] = q[1]
	var y := I.position.y + 18
	for q in Pf.gives(t):
		txt(Vector2(I.position.x, y), Pf.WORD[q[0]], 20, Color(PALE, 0.85))
		txt(Vector2(I.position.x + 196, y), "+%.1f%%" % q[1], 21, PALE, 2, ft)
		if not mine:
			var d: float = q[1] - had.get(q[0], 0.0)
			txt(Vector2(I.end.x, y), "%s%.1f" % ["▲" if d >= 0 else "▼", absf(d)], 18, GOOD if d >= 0 else BAD, 2)
		y += 28
	if t.slot == "shield" and pf.may_shield(sel): # what one gives away for it
		var c1: String = pf.crew[sel].cls if pf.crew[sel].cls in Sk.ONE else pf.arms(sel).filter(func(q): return q in Sk.ONE)[0]
		var fr: Array = pf.free_gift(sel, c1)
		line_(Vector2(I.position.x, y - 2), "ไม่ใส่โล่ ได้แทน: %s +%.0f%%%s" % [Pf.WORD[fr[0]], fr[1], " ตีไวขึ้น 12%" if c1 == "tank" else ""], 16, I.size.x, Color(1.0, 0.80, 0.34))
		y += 24
	if t.slot == "brace": # it stands in for the weapon of bare hands
		line_(Vector2(I.position.x, y - 2), "มือเปล่าแรงขึ้นอีก +%.0f%%" % (Sk.FIST[t.g] * (1.0 + 0.03 * (t.lv - 1)) * (1.0 + 0.08 * t.up)), 16, I.size.x, Color(1.0, 0.80, 0.34))
		y += 24
	draw_line(Vector2(I.position.x, y - 12), Vector2(I.end.x, y - 12), Color(PALE, 0.15), 1.0)
	y += 10
	txt(Vector2(I.position.x, y), "ออปชัน %d อย่าง" % t.get("opt", []).size(), 16, LIGHT)
	y += 26
	for q in Pf.opts(t):
		var c := Color(1.0, 0.80, 0.34) if q[2] else Color(0.72, 0.88, 1.0)
		hexa(Vector2(I.position.x + 7, y - 6), 6, c, 2.0)
		hexl(Vector2(I.position.x + 7, y - 6), 6, c, 1.5)
		txt(Vector2(I.position.x + 20, y), Pf.Sets.OPT[q[0]][0] + ("  ทอง" if q[2] else ""), 18, c)
		txt(Vector2(I.end.x, y), ("+%.2f%%" if q[0] in ["regen"] else "+%.1f%%") % q[1], 19, c, 2, ft)
		y += 26
	var p: String = t.get("perk", "")
	if p != "":
		y += 4
		var B := Rect2(I.position.x - 4, y - 14, I.size.x + 8, 50)
		draw_rect(B, Color(Pf.GCOL[t.g], 0.14))
		draw_rect(B, Color(Pf.GCOL[t.g], 0.5), false, 1.2)
		txt(Vector2(I.position.x + 4, y + 6), Pf.Sets.PERK[p][0], 18, Pf.GCOL[t.g].lerp(PALE, 0.35), 0, ft)
		line_(Vector2(I.position.x + 4, y + 28), Pf.Sets.PERK[p][1], 16, I.size.x - 8, Color(PALE, 0.85))
	var c_: Array = pf.reroll_cost(t)
	box("roll", Rect2(I.position.x - 2, I.end.y - 44, I.size.x + 4, 42), "สุ่มออปชันใหม่  ทอง %s หิน %d" % [money(c_[0]), c_[1]], sure == "roll", 16, pf.gold < c_[0] or pf.stones < c_[1])

func _about_arts(t: Dictionary, arts: Array, rel: String, I: Rect2) -> void:
	var y := I.position.y
	var lv_: int = mini(10, 1 + t.up / 3)
	for id in arts:
		var own: bool = Pf.Sets.own(id)
		var c: Color = Color(1.0, 0.80, 0.42) if own else Sk.CLASS[t.cls].col.lerp(PALE, 0.4)
		if own: draw_rect(Rect2(I.position.x - 6, y - 2, I.size.x + 12, 62), Color(c, 0.12))
		ic(id, Vector2(I.position.x + 22, y + 28), 17, c)
		line_(Vector2(I.position.x + 50, y + 18), Sk.SKILL[id].name, 19, I.size.x - 104, c.lerp(PALE, 0.3), 0, ft)
		txt(Vector2(I.end.x, y + 18), "Lv.%d" % maxi(lv_, main.prof.skill_lv(id)), 16, Color(1.0, 0.82, 0.40), 2, ft)
		line_(Vector2(I.position.x + 50, y + 38), Sk.SKILL[id].txt, 15, I.size.x - 50, Color(PALE, 0.85))
		txt(Vector2(I.position.x + 50, y + 55), ("ท่าเฉพาะเล่มนี้   " if own else "") + "คูลดาวน์ %d วิ" % int(Sk.SKILL[id].cd), 13, Color(c, 0.8) if own else Color(PALE, 0.55))
		y += 66
	if t.slot == "weapon":
		if arts.is_empty():
			txt(Vector2(I.position.x, y + 16), "อาวุธธรรมดาไม่มีสกิลติดมา", 18, Color(PALE, 0.9))
			para(Rect2(I.position.x, y + 24, I.size.x, 60), "หายากขึ้นไปให้สกิล 2 ถึง 3 ท่า และปุ่มใหญ่ ตำนานขึ้นไปให้ไม้ตายด้วย", 15, Color(PALE, 0.7))
			y += 78
		txt(Vector2(I.position.x, y + 16), "อีก %d ช่องใส่สกิลจากหนังสือ" % (4 - arts.size()), 16, Color(PALE, 0.6))
		y += 24
		if t.g >= Pf.Sets.BIG:
			line_(Vector2(I.position.x, y + 16), "ปุ่มใหญ่ %s" % Sk.HOLD[t.cls][0] + (" (มีโล่: %s)" % Sk.BLOCK[0] if t.cls == "tank" else "") + ("   ไม้ตาย %s" % Sk.SUPER[t.cls] if t.g >= Pf.Sets.LAST else ""), 16, I.size.x, Sk.CLASS[t.cls].col.lerp(PALE, 0.3))
			y += 26
	if rel != "": # what one can become with it
		var rq: Array = Sk.RELIC[rel]
		var rc: Color = Sk.GOD[rq[0]][1]
		txt(Vector2(I.position.x, y + 16), "สกิลตอนกลายร่าง%s" % Sk.GOD[rq[0]][0], 17, rc.lerp(PALE, 0.3), 0, ft)
		for q in rq[2].size():
			ic(rq[2][q], Vector2(I.position.x + 12 + q * 142, y + 38), 11, rc.lerp(PALE, 0.4))
			line_(Vector2(I.position.x + 30 + q * 142, y + 44), Sk.SKILL[rq[2][q]].name, 15, 108, Color(PALE, 0.85))

func _gift_words(L: Array) -> String:
	return " · ".join(L.map(func(q): return "%s +%s%%" % [Pf.WORD[q[0]], str(q[1]).trim_suffix(".0")]))
## A set: its pieces, and what 2, 4 and 6 of them give. n: how many are worn.
func _set_gifts(s: String, n: int, r: Rect2, z := 16) -> void:
	var q: Dictionary = Pf.Sets.SET[s]
	var c: Color = Color(q.col[4]).lerp(PALE, 0.25)
	var y := r.position.y
	for b in [[2, _gift_words(q.two)], [4, _gift_words(q.four) + " · " + Pf.Sets.PERK[q.perk][0] + ": " + Pf.Sets.PERK[q.perk][1]], [6, q.txt]]:
		var on: bool = n >= b[0]
		hexa(Vector2(r.position.x + 11, y + 11), 11, c, 2.0 if on else 0.2)
		hexl(Vector2(r.position.x + 11, y + 11), 11, Color(c, 1.0 if on else 0.35), 1.6)
		txt(Vector2(r.position.x + 11, y + 17), str(b[0]), 15, PALE if on else Color(PALE, 0.5), 1, ft, 0)
		y += maxf(26.0, para(Rect2(r.position.x + 30, y - 1, r.size.x - 30, 60), b[1], z, Color(PALE, 0.95) if on else Color(PALE, 0.52)) + 6.0)
func _about_set(s: String, I: Rect2) -> void:
	var pf = main.prof
	var q: Dictionary = Pf.Sets.SET[s]
	var c_: String = pf.set_arm(s, sel)
	var n: int = pf.sets_of(sel).get(s, 0)
	line_(I.position + Vector2(0, 16), "เซ็ต" + q.name, 20, I.size.x - 50, Color(q.col[4]).lerp(PALE, 0.3), 0, ft)
	txt(Vector2(I.end.x, I.position.y + 16), "%d/6" % mini(n, 6), 20, PALE, 2, ft)
	var i := 0
	for x in Pf.Sets.slots(s, c_):
		var w: Dictionary = pf.worn_in(x, c_ if x == "weapon" else "", sel)
		var on: bool = not w.is_empty() and Pf.Sets.of(w) == s
		var have: bool = on or pf.items.any(func(t): return t.slot == x and Pf.Sets.of(t) == s and (x != "weapon" or t.cls == c_))
		var o := I.position + Vector2((i % 2) * (I.size.x * 0.5), 40 + (i / 2) * 21)
		hexl(o + Vector2(6, -5), 6, GOOD if on else Color(PALE, 0.7 if have else 0.25), 1.6)
		if on: draw_colored_polygon(hx(o + Vector2(6, -5), 4), GOOD)
		line_(o + Vector2(17, 0), Pf.SNAME[x] + ("" if have else " (ยังไม่มี)"), 15, I.size.x * 0.5 - 20, GOOD if on else Color(PALE, 0.85 if have else 0.45))
		i += 1
	_set_gifts(s, n, Rect2(I.position + Vector2(0, 48 + ceilf(i / 2.0) * 21), Vector2(I.size.x, 200)))
	box("wearset_" + s, Rect2(I.position.x - 2, I.end.y - 44, I.size.x + 4, 42), "ใส่ทุกชิ้นของเซ็ตนี้ที่มี", false, 18)

func _about_up(t: Dictionary, I: Rect2) -> void:
	var pf = main.prof
	var y := I.position.y + 18
	txt(Vector2(I.position.x, y), "ตีบวก", 21, LIGHT, 0, ft)
	if t.up < Pf.MAX_UP:
		var cost: Array = pf.up_cost(t)
		var ch: int = Pf.CHANCE[t.up]
		txt(Vector2(I.end.x, y), "+%d → +%d" % [t.up, t.up + 1], 21, PALE, 2, ft)
		txt(Vector2(I.position.x, y + 34), "โอกาสสำเร็จ", 19, Color(PALE, 0.7))
		txt(Vector2(I.end.x, y + 34), "%d%%" % ch, 22, GOOD if ch >= 80 else (Color(1.0, 0.82, 0.4) if ch >= 45 else BAD), 2, ft)
		txt(Vector2(I.position.x, y + 66), "ทอง %s" % money(cost[0]), 19, PALE if pf.gold >= cost[0] else BAD)
		txt(Vector2(I.end.x, y + 66), "หิน %d" % cost[1], 19, PALE if pf.stones >= cost[1] else BAD, 2)
		txt(Vector2(I.position.x, y + 96), "พลาดแล้วลดลง 1 ขั้น" if t.up >= 10 else "พลาดแล้วของไม่เสียหาย", 17, Color(PALE, 0.55))
		var more := t.duplicate()
		more.up += 1
		var a_ := Pf.gives(t)
		var b_ := Pf.gives(more)
		for i in a_.size():
			txt(Vector2(I.position.x, y + 132 + i * 26), Pf.WORD[a_[i][0]], 18, Color(PALE, 0.8))
			txt(Vector2(I.end.x, y + 132 + i * 26), "%.1f%% → %.1f%%" % [a_[i][1], b_[i][1]], 18, GOOD, 2)
		txt(Vector2(I.position.x, y + 136 + a_.size() * 26), "ออปชันทุกอย่าง +2% ต่อขั้น" + ("  สกิลอาวุธเก่งขึ้นด้วย" if t.slot == "weapon" else ""), 15, Color(PALE, 0.6))
	else:
		txt(Vector2(I.end.x, y), "สูงสุดแล้ว", 20, GOOD, 2)
	box("up", Rect2(I.position.x - 2, I.end.y - 54, I.size.x + 4, 52), "ตีบวก", true, 25, not pf.can_up(t))

## The shelf of the sets: twelve names, the pieces of one, and what it gives.
func _shop_sets(a: Rect2) -> void:
	var pf = main.prof
	var i := 0
	var w := (a.size.x - 8 * 6) / 9.0
	for s in Pf.Sets.SET:
		var q: Dictionary = Pf.Sets.SET[s]
		var r := Rect2(a.position + Vector2((i % 9) * (w + 6), 46 + (i / 9) * 44), Vector2(w, 38))
		keys["fam_" + s] = r
		chip(r, q.name, GRADE_INK[q.g], fam == s, _fit(q.name, w - 12, 17))
		i += 1
	var q: Dictionary = Pf.Sets.SET[fam]
	var c := Color(q.col[4]).lerp(PALE, 0.3)
	var L: Array = _set_goods()
	w = (a.size.x - (L.size() - 1) * 10) / L.size()
	for j in L.size():
		var t: Dictionary = L[j]
		var r := Rect2(a.position + Vector2(j * (w + 10), 142), Vector2(w, 214))
		pane(r, c)
		tile(t, Rect2(r.position + Vector2(w * 0.5 - 50, 10), Vector2(100, 100)))
		line_(r.position + Vector2(w * 0.5, 132), Pf.title(t), 18, w - 8, c, 1)
		line_(r.position + Vector2(w * 0.5, 153), "%s  ออปชัน %d" % [Pf.SNAME[t.slot], t.opt.size()], 15, w - 8, Color(PALE, 0.7), 1)
		if _has(t): box("", Rect2(r.position + Vector2(8, 166), Vector2(w - 16, 40)), "มีแล้ว", false, 18, true)
		else: box("piece_%d" % j, Rect2(r.position + Vector2(8, 166), Vector2(w - 16, 40)), money(pf.price(t)), sure == "piece_%d" % j, 18, pf.gold < pf.price(t))
	var y := a.position.y + 368
	var B := Rect2(a.position.x, y, a.size.x * 0.60 - 6, a.end.y - y - 4)
	var C := Rect2(B.end.x + 12, y, a.end.x - B.end.x - 12, B.size.y)
	pane(B, c)
	pane(C, c)
	txt(B.position + Vector2(14, 26), "โบนัสเซ็ต", 20, c, 0, ft)
	txt(Vector2(B.end.x - 14, B.position.y + 26), "ใส่อยู่ %d/6" % mini(6, pf.sets_of(sel).get(fam, 0)), 17, Color(PALE, 0.7), 2)
	_set_gifts(fam, 6, Rect2(B.position + Vector2(14, 38), B.size - Vector2(28, 40)), 17)
	txt(B.position + Vector2(14, B.size.y - 14), "ดรอปบ่อยสุดที่ %s  หรือซื้อที่นี่" % main.place.name_of(q.from), 15, Color(PALE, 0.6))
	txt(C.position + Vector2(14, 26), "ท่าเฉพาะอาวุธ  %s" % Sk.CLASS[_set_cls()].name, 18, c, 0, ft)
	i = 0
	for id in Pf.Sets.arts(L[0]):
		if Pf.Sets.own(id):
			ic(id, C.position + Vector2(32, 60 + i * 56), 18, c)
			line_(C.position + Vector2(62, 56 + i * 56), Sk.SKILL[id].name, 18, C.size.x - 72, PALE, 0, ft)
			line_(C.position + Vector2(62, 77 + i * 56), Sk.SKILL[id].txt, 15, C.size.x - 72, Color(PALE, 0.8))
			i += 1
	var cost := 0
	for t in L: if not _has(t): cost += pf.price(t)
	box("setall", Rect2(C.position.x + 10, C.end.y - 46, C.size.x * 0.58 - 14, 38), "ซื้อที่ขาดทั้งหมด %s" % money(cost) if cost > 0 else "มีครบแล้ว", sure == "setall", 16, cost == 0 or pf.gold < cost)
	box("wearset_" + fam, Rect2(C.position.x + C.size.x * 0.58 + 4, C.end.y - 46, C.size.x * 0.42 - 14, 38), "ใส่ทั้งเซ็ต", false, 17)

## The shelf of the nano weapons: each with a picture of its suit, its four skills, and where one may find it.
func _shop_nano(a: Rect2) -> void:
	var pf = main.prof
	var w := (a.size.x - 3 * 14) / 4.0
	for i in 4:
		var k: String = Pf.Nano.ORDER[i]
		var N: Dictionary = Pf.Nano.NANO[k]
		var t: Dictionary = _nano_ware(k)
		var c: Color = N.col[1].lerp(N.col[0], 0.45)
		var r := Rect2(a.position + Vector2(i * (w + 14), 50), Vector2(w, a.size.y - 54))
		pane(r, c)
		var ph := Rect2(r.position + Vector2(8, 8), Vector2(w - 16, minf(r.size.y * 0.42, 236)))
		poly([ph.position, Vector2(ph.end.x, ph.position.y), ph.end, Vector2(ph.position.x, ph.end.y)], [INK.lerp(N.col[1], 0.30), INK.lerp(N.col[1], 0.30), INK, INK])
		var p := pic("nano_" + k)
		if p:
			var z: float = p.get_width() / maxf(ph.size.x / ph.size.y, 1.0)
			var cut := Vector2(p.get_width(), p.get_width() * ph.size.y / ph.size.x) if ph.size.x >= ph.size.y else Vector2(z * ph.size.x / ph.size.y, z)
			draw_texture_rect_region(p, ph, Rect2((Vector2(p.get_size()) - cut) * Vector2(0.5, 0.12), cut))
		tile(t, Rect2(ph.end - Vector2(66, 66), Vector2(60, 60)))
		var y := ph.end.y + 28
		line_(Vector2(r.get_center().x, y), N.name, 23, w - 16, c.lerp(PALE, 0.45), 1, ft)
		line_(Vector2(r.get_center().x, y + 23), "%s   พลัง %d" % [Sk.CLASS[N.cls].name, Pf.power(t)], 16, w - 16, Color(PALE, 0.75), 1)
		line_(Vector2(r.get_center().x, y + 45), N.txt, 15, w - 16, Color(PALE, 0.85), 1)
		var step: float = clampf((r.end.y - 84 - y - 58) / 4.0, 20.0, 34.0)
		for j in 4:
			var id: String = N.skills[j]
			ic(id, Vector2(r.position.x + 24, y + 66 + j * step), 11, c)
			line_(Vector2(r.position.x + 44, y + 72 + j * step), Sk.SKILL[id].name, 17, w - 54, PALE)
		line_(Vector2(r.get_center().x, r.end.y - 62), "บอสที่%sมีโอกาสดรอป %d%%" % [main.place.name_of(N.from), int(Pf.Nano.DROP * 100)], 14, w - 14, Color(PALE, 0.6), 1)
		var cost: int = pf.price(t)
		if pf.has_nano(k): box("", Rect2(r.position + Vector2(10, r.size.y - 52), Vector2(w - 20, 42)), "มีแล้ว", false, 19, true)
		else: box("buy_%d" % i, Rect2(r.position + Vector2(10, r.size.y - 52), Vector2(w - 20, 42)), "สร้าง  %s ทอง" % money(cost), sure == "buy_%d" % i, 19, pf.gold < cost)

func _shop() -> void:
	var pf = main.prof
	var a := head("")
	for q in 5: box("shelf_" + ["arm", "gem", "set", "nano", "god"][q], Rect2(a.position + Vector2(q * 129, 0), Vector2(123, 40)), ["อาวุธและชุด", "เครื่องประดับ", "ชุดเซ็ต", "อาวุธนาโน", "ของเทพ"][q], shelf == ["arm", "gem", "set", "nano", "god"][q], 20)
	heads(Vector2(a.end.x - 220, a.position.y - 4))
	if shelf == "arm":
		var kw := minf(104.0, (a.size.x - 220 - 652) / 4.0)
		for i in 4:
			var c: String = Sk.ORDER[i]
			var r := Rect2(a.position + Vector2(652 + i * kw, 0), Vector2(kw - 6, 40))
			keys["kind_" + c] = r
			chip(r, Sk.CLASS[c].name, KIND_INK[i], c == (wares if wares != "" else pf.steel(sel)), 16)
	if shelf == "set":
		_shop_sets(a)
		return
	if shelf == "nano":
		_shop_nano(a)
		return
	var o := _offers()
	var w := (a.size.x - 16 * 5) / 6
	var h := (a.size.y - 48 - 16) / 2.0
	for i in 12:
		var r := Rect2(a.position + Vector2((i % 6) * (w + 16), 48 + (i / 6) * (h + 16)), Vector2(w, h))
		if i >= o.size() and (shelf != "arm" or i == 11): break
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
			var drink := i == 9
			fill(p, GOOD if drink else LIGHT, 0.3)
			ic("poison" if drink else "rock", p.get_center(), 36, GOOD if drink else LIGHT)
			cost = 500 if drink else 4000
			name_ = "ยาฟื้นเลือด" if drink else "หินตีบวก 10 ก้อน"
			key = "buy_%d" % (100 if drink else 101)
			txt(r.position + Vector2(w * 0.5, 170), "มี %d" % (pf.potions if drink else pf.stones), 18, Color(PALE, 0.7), 1)
		var z := 20
		while z > 13 and fb.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w - 12:
			z -= 1
		txt(r.position + Vector2(w * 0.5, 144), name_, z, c, 1)
		box(key, Rect2(r.position + Vector2(10, h - 54), Vector2(w - 20, 44)), money(cost) + " ทอง", pf.gold >= cost, 21, pf.gold < cost)

func _quest() -> void:
	var pf = main.prof
	var a := head("")
	if arg == "door": # in front of the gate in the guild: only where it leads to
		_gates(a.position.x, a)
		return
	var w := clampf(a.size.x * 0.40, 480.0, 600.0)
	ink(a.position + Vector2(0, 26), "ใบสั่งงานวันนี้", 27, NAVY, 0, true)
	var pay: Array = pf.quest_pay()
	ink(Vector2(a.position.x + w, a.position.y + 24), "ทำครบรับ ทอง %s หิน %d ต่อใบ" % [money(pay[0]), pay[1]], 17, Color(NAVY, 0.72), 2)
	var h: float = (a.size.y - 42 - (pf.quests.size() - 1) * 11) / pf.quests.size()
	for i in pf.quests.size():
		var q: Dictionary = pf.quests[i]
		var full: bool = q.have >= q.need
		var r := Rect2(a.position + Vector2(0, 42 + i * (h + 11)), Vector2(w, h))
		sheet(r)
		draw_rect(Rect2(r.position, Vector2(8, h)), accent if full else Color(NAVY, 0.35))
		var cut := r.end.x - 150
		var n := int(h / 8.0)
		for k in n: draw_line(Vector2(cut, r.position.y + 3 + k * 8), Vector2(cut, r.position.y + 7 + k * 8), Color(NAVY, 0.40), 2.0)
		for y in [r.position.y, r.end.y]: draw_circle(Vector2(cut, y), 9, PAPER.lerp(NAVY, 0.10), true, -1, true)
		ink(r.position + Vector2(24, h * 0.40), Pf.quest_text(q), 23, NAVY, 0, true, w - 190)
		bar(Rect2(r.position + Vector2(24, h * 0.62), Vector2(w - 280, 14)), q.have / float(q.need), 0.0, accent)
		ink(Vector2(cut - 14, r.position.y + h * 0.62 + 14), "%d/%d" % [q.have, q.need], 19, NAVY, 2, true)
		var c := Vector2(cut + 75, r.position.y + h * 0.5)
		if q.done:
			draw_rect(Rect2(r.position + Vector2(8, 0), Vector2(w - 158, h)), Color(PAPER, 0.62))
			stamp(c, minf(37.0, h * 0.42), "รับแล้ว", 17)
		elif full:
			var b := Rect2(c - Vector2(60, 27), Vector2(120, 54))
			keys["q_%d" % i] = b
			draw_rect(b, STAMP)
			ink(c + Vector2(0, 10), "รับ", 27, PAPER, 1, true)
		else:
			keys["q_%d" % i] = Rect2(c - Vector2(60, 27), Vector2(120, 54))
			ink(c + Vector2(0, 7), "กำลังทำ", 19, Color(NAVY, 0.55), 1)
	rule(Vector2(a.position.x + w + 16, a.position.y), Vector2(a.position.x + w + 16, a.end.y))
	var x := a.position.x + w + 32
	_gates(x, a)

## All dungeons, open from the beginning. In front of the gate a touch leads in, elsewhere it shows the way.
func _gates(x: float, a: Rect2) -> void:
	var pf = main.prof
	var there: bool = main.story.at_door()
	ink(Vector2(x, a.position.y + 26), "เลือกดันเจี้ยน", 27, NAVY, 0, true)
	ink(Vector2(a.end.x, a.position.y + 24), "เข้าได้ทุกที่ แตะเพื่อเข้าไป" if there else "แตะเพื่อนำทางไปประตูในสมาคม", 17, Color(NAVY, 0.72), 2)
	var next: String = pf.next_dungeon()
	var cw := (a.end.x - x - 3 * 14) / 4.0
	var ch := (a.size.y - 42 - 14) / 2.0
	var L: Array = Sk.PATH + ["throne"]
	for i in L.size():
		var d: String = L[i]
		var r := Rect2(x + (i % 4) * (cw + 14), a.position.y + 42 + (i / 4) * (ch + 14), cw, ch)
		sheet(r)
		var ph := Rect2(r.position + Vector2(9, 9), Vector2(cw - 18, ch - 86))
		var t := view(d if d != "throne" else "castle")
		if t: cover(t, ph, Color.WHITE if d != "throne" else Color(1.0, 0.55, 0.50))
		else: draw_rect(ph, PAPER.lerp(Sk.DUN[d].col, 0.4))
		draw_rect(ph, NAVY, false, 2.0)
		keys["g_" + d] = r
		var lv: int = pf.dungeon_lv(d)
		var hard: int = lv - pf.lv
		ink(r.position + Vector2(10, ch - 50), main.place.name_of(d), 21, NAVY, 0, true, cw - 20)
		ink(r.position + Vector2(10, ch - 22), "แนะนำ Lv.%d" % lv, 19, STAMP, 0, true)
		var won: bool = pf.cleared.has(d)
		var word: String = "ด่านแนะนำ" if d == next else ("ยากมาก" if hard > 8 else ("ยาก" if hard > 3 else ("ล้มบอส %d ครั้ง" % pf.cleared[d] if won else "พร้อมลุย")))
		ink(r.position + Vector2(cw - 10, ch - 23), word, 15, accent if d == next else (STAMP if hard > 3 else Color(NAVY, 0.65)), 2, false, cw - 116)
		if won: stamp(ph.end - Vector2(42, 38), 34, "ผ่านแล้ว", 15, -0.24)
		if d == (next if there else main.story.wanted): draw_rect(r.grow(2), accent, false, 5.0)
## The picture of a place, null when there is none.
var views := {}
func view(m: String) -> Texture2D:
	if not views.has(m):
		var f := "res://assets/world/view_%s.jpg" % m
		views[m] = load(f) if ResourceLoader.exists(f) else null
	return views[m]

func _map() -> void:
	var a := head("")
	draw_rect(Rect2(a.position - Vector2(3, 3), Vector2.ONE * (a.size.y + 6)), NAVY) # the map itself is drawn by the world
	var x := a.position.x + a.size.y + 28
	var w = main.place.world
	var t := view(w.map_name)
	var top := a.position.y
	if t:
		var ph := Rect2(x, top, a.end.x - x, minf(190.0, (a.end.x - x) * 0.5))
		cover(t, ph)
		draw_rect(ph, NAVY, false, 3.0)
		top = ph.end.y + 12
	ink(Vector2(x, top + 26), main.place.name_of(w.map_name), 30, NAVY, 0, true, a.end.x - x)
	ink(Vector2(x, top + 54), "แตะหินวาร์ปที่จุดแล้วเพื่อเดินทาง", 18, Color(NAVY, 0.72))
	var y := top + 70
	var i := 0
	var W: Array = w.warps()
	var room: float = a.end.y - y - (66.0 if w.map_name != "metro" else 0.0)
	var h: float = clampf(room / maxi(W.size(), 1) - 8.0, 30.0, 52.0)
	for q in W:
		var on: bool = q.on
		box("go_%d" % i if on and main.battle.me.calm > 4.0 else "", Rect2(x, y, a.end.x - x, h), q.get("name", "หินวาร์ป %d" % (i + 1)) + ("" if on else "  (ยังไม่จุด)"), false, 20, not on)
		y += h + 8
		i += 1
	if w.map_name != "metro":
		box("home", Rect2(x, a.end.y - 56, a.end.x - x, 56), "กลับเมืองหลัก", true, 24)

func result(f, exp: int, gold: int, stones: int, loot: Array, read := []) -> void:
	shown = {"name": f.k.name, "col": f.k.col, "exp": exp, "gold": gold, "stones": stones, "loot": loot, "read": read, "t": 0.0, "wait": 2.6, "last": f.kind == "b_demon"}

func _result() -> void:
	var s := shown
	accent = STAMP
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.05, 0.62))
	var r := Rect2(size * 0.5 - Vector2(400, 250), Vector2(800, 500))
	draw_rect(r, PAPER)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 9)), ink_of(s.col))
	draw_rect(r, NAVY, false, 3.0)
	stamp(r.position + Vector2(92, 96), 54, "ผ่านแล้ว", 22, -0.24)
	var x := r.get_center().x
	txt(Vector2(x, r.position.y + 66), "จบเนื้อเรื่องรอบที่ %d" % main.prof.round_ if s.last else "ล้มบอสสำเร็จ", 44, PALE, 1, ft)
	txt(Vector2(x, r.position.y + 106), s.name, 26, s.col.lerp(PALE, 0.4), 1)
	txt(Vector2(x, r.position.y + 156), "EXP +%s     ทอง +%s     หินตีบวก +%d" % [money(s.exp), money(s.gold), s.stones], 24, Color(1.0, 0.86, 0.50), 1)
	var all: int = s.loot.size() + s.read.size()
	var gap := minf(200.0, 770.0 / all)
	for i in s.read.size(): # the skill books lie at the end of the row
		var id: String = s.read[i]
		var q := Rect2(x + (s.loot.size() + i - all * 0.5 + 0.5) * gap - 55, r.position.y + 186, 110, 144)
		accent = FILES[1][3]
		tome(q, id, Sk.SKILL[id].name, 1)
		accent = STAMP
		ink(Vector2(q.get_center().x, q.end.y + 26), "หนังสือสกิล", 17, FILES[1][3], 1, false, gap - 8)
	for i in s.loot.size():
		var t: Dictionary = s.loot[i]
		var q := Rect2(x + (i - all * 0.5 + 0.5) * gap - 66, r.position.y + 190, 132, 132)
		tile(t, q)
		var name_ := Pf.title(t)
		var z := 21
		while z > 13 and fb.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > gap - 8:
			z -= 1
		txt(Vector2(q.get_center().x, q.end.y + 30), name_, z, Pf.GCOL[t.g].lerp(PALE, 0.35), 1)
	if s.last:
		txt(Vector2(x, r.end.y - 92), "ดันเจี้ยนทุกแห่งกลับมาอีกรอบ มอนสเตอร์เลเวลสูงขึ้น 12", 20, Color(PALE, 0.7), 1)
	box("take", Rect2(x - 130, r.end.y - 72, 260, 56), "รับรางวัล", true, 26)

## A book nobody here had before: what it teaches, and whether to read it now.
func _found() -> void:
	var id := arg
	accent = FILES[1][3]
	var s: Dictionary = Sk.SKILL[id]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.05, 0.55))
	var r := Rect2(size * 0.5 - Vector2(430, 250), Vector2(860, 500))
	draw_rect(r, PAPER)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 9)), accent)
	draw_rect(r, NAVY, false, 3.0)
	tome(Rect2(r.position + Vector2(56, 74), Vector2(262, 354)), id, s.name, 1)
	var x := r.position.x + 366
	ink(Vector2(x, r.position.y + 92), "พบหนังสือสกิล", 24, STAMP, 0, true)
	ink(Vector2(x, r.position.y + 138), s.name, 40, NAVY, 0, true, 330)
	ink(Vector2(x, r.position.y + 170), s.txt, 19, Color(NAVY, 0.85), 0, false, 440)
	stamp(Vector2(r.end.x - 84, r.position.y + 88), 54, "เล่มใหม่", 21, 0.2)
	var v := Rect2(x, r.position.y + 194, 302, 170)
	draw_rect(v, PAPER.lerp(accent, 0.18))
	_clip(id, v, accent)
	draw_rect(v, NAVY, false, 3.0)
	ink(Vector2(v.end.x + 16, v.position.y + 24), "เรียนแล้ว", 16, Color(NAVY, 0.70))
	ink(Vector2(v.end.x + 16, v.position.y + 50), "ใช้ได้ถาวร", 21, LEAF, 0, true)
	ink(Vector2(v.end.x + 16, v.position.y + 92), "ใส่ได้กับ", 16, Color(NAVY, 0.70))
	ink(Vector2(v.end.x + 16, v.position.y + 118), "อาวุธทุกแบบ" if s.what != "pas" else "ช่องติดตัว", 21, NAVY, 0, true)
	box("read", Rect2(x, r.end.y - 104, 252, 64), "เรียนเลย", true, 27)
	box("take", Rect2(x + 264, r.end.y - 104, 186, 64), "เก็บไว้ก่อน", false, 21)
func _clip(_id: String, _r: Rect2, _c: Color) -> void: pass

## The biggest letters, up to z, in which a word still fits.
func _fit(t: String, w: float, z: int) -> int:
	while z > 11 and fb.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
	return z
