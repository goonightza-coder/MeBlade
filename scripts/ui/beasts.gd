extends "res://scripts/ui/folk.gd"
## The page of the servants: who has signed a contract, what each can do, the bond, and the servant itself standing, running or flying.
const Pets = preload("res://scripts/play/pets.gd")
var beast := "" # the one that is looked at
var pose := "stand" # stand, run, sky
var rider := true

func got_pet(k: String) -> void:
	banner_pet(Pets.PET[k].name, Pets.PET[k].col[0])
func banner_pet(_n: String, _c: Color) -> void: pass

func press_more(k: String) -> bool:
	var pf = main.prof
	if k.begins_with("pt_"):
		beast = k.substr(3)
	elif k.begins_with("pose_"):
		pose = k.substr(5)
	elif k == "rider": rider = not rider
	elif k == "pet_use":
		pf.pet = beast
		main.call_servant(true)
		say_here("%s ออกมาแล้ว กดปุ่มขี่เพื่อขึ้นหลังได้เลย" % Pets.PET[beast].short, GOOD)
	elif k == "pet_rest":
		main.call_servant(false)
		say_here("เก็บ%sแล้ว" % Pets.PET[beast].short, GOOD)
	elif k == "pet_feed":
		if pf.pet_lv(beast) >= Pets.MAX: say_here("สายใยเต็มขั้นแล้ว", GOOD)
		elif pf.pet_feed(beast):
			say_here("สายใยเลเวล %d" % pf.pet_lv(beast), GOOD)
			main.show_.play("heal", -2.0, 1.4)
			main.changed(false)
		else:
			var c: Array = Pets.feed(pf.pet_lv(beast))
			say_here("ต้องใช้ %s ทอง หิน %d" % [money(c[0]), c[1]], BAD)
	elif k == "pet_buy":
		var cost: int = Pets.PET[beast].cost
		if pf.gold < cost: say_here("ทองไม่พอ ต้องใช้ %s" % money(cost), BAD)
		elif sure != k:
			sure = k
			say_here("ทำสัญญา %s ทอง กดอีกครั้งเพื่อยืนยัน" % money(cost), Color(1.0, 0.8, 0.4))
		else:
			sure = ""
			pf.buy_pet(beast)
			say_here("%s ยอมรับเป็นผู้รับใช้แล้ว" % Pets.PET[beast].name, GOOD)
			main.show_.play("win", -6.0, 1.2)
			main.keep()
	else: return super(k)
	return true

func slide(k: String, p: Vector2, by: Vector2) -> void:
	if k == "spin_" and page == "pet": booth.turn += by.x * 0.010
	else: super(k, p, by)

func _pets() -> void:
	var pf = main.prof
	var a := head("")
	if beast == "": beast = pf.pet
	var P: Dictionary = Pets.PET[beast]
	var c: Color = P.col[1].lerp(P.col[0], 0.35)
	var own: bool = pf.pets.has(beast)
	var out: bool = pf.pet_out and pf.pet == beast
	var lv: int = pf.pet_lv(beast)
	# the nine, each a photograph on its card
	var tw := 122.0
	var low := 0.0
	var th := (a.size.y - low - 18.0) / 3.0
	for i in Pets.ORDER.size():
		var k: String = Pets.ORDER[i]
		var r := Rect2(a.position + Vector2((i % 3) * (tw + 9), low + (i / 3) * (th + 9)), Vector2(tw, th))
		var kc: Color = ink_of(Pets.PET[k].col[1].lerp(Pets.PET[k].col[0], 0.35))
		var has: bool = pf.pets.has(k)
		var with: bool = pf.pet_out and pf.pet == k
		keys["pt_" + k] = r
		draw_rect(Rect2(r.position + Vector2(2, 4), r.size), Color(NAVY, 0.14))
		draw_rect(r, PAPER)
		var f := Rect2(r.position + Vector2(5, 5), Vector2(tw - 10, r.size.y - 52))
		var lo := PAPER.lerp(kc, 0.72 if has else 0.16)
		var hi := PAPER.lerp(kc, 0.22 if has else 0.08)
		poly([f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)], [hi, hi, lo, lo])
		var t := pic("pet_" + k)
		if t: # the head fills the frame; what is too wide is left away
			var g := t.get_size()
			var z := maxf(f.size.x / g.x, f.size.y / g.y)
			var part := f.size / z
			draw_texture_rect_region(t, f, Rect2(Vector2(g.x - part.x, (g.y - part.y) * 0.5), part), Color.WHITE if has else Color(NAVY.lerp(PAPER, 0.35), 0.45))
		ink(Vector2(r.get_center().x, r.end.y - 26), Pets.PET[k].short, 18, NAVY if has else Color(NAVY, 0.55), 1, true, tw - 10)
		ink(Vector2(r.get_center().x, r.end.y - 8), ("ออกอยู่" if with else "เลเวล %d" % pf.pet_lv(k)) if has else "ยังไม่มี", 14, LEAF if with else Color(NAVY, 0.70 if has else 0.45), 1, with)
		draw_rect(r, NAVY if k == beast else Color(NAVY, 0.22), false, 4.0 if k == beast else 1.5)
	# itself
	var x := a.position.x + 3 * (tw + 9) + 9
	var rw := clampf(a.size.x * 0.33, 400.0, 520.0)
	var M := Rect2(x, a.position.y, a.end.x - rw - 34 - x, a.size.y)
	for v in [x - 9, M.end.x + 17]: rule(Vector2(v, a.position.y), Vector2(v, a.end.y))
	var cc := ink_of(c)
	ink(M.position + Vector2(2, 28), P.name, 31, cc, 0, true, M.size.x - 4)
	ink(M.position + Vector2(3, 54), P.txt, 17, Color(NAVY, 0.80), 0, false, M.size.x - 6)
	var F := Rect2(M.position + Vector2(0, 68), M.size - Vector2(0, 68 + 56))
	poly([F.position, Vector2(F.end.x, F.position.y), F.end, Vector2(F.position.x, F.end.y)], [PAPER.lerp(cc, 0.16), PAPER.lerp(cc, 0.16), PAPER.lerp(cc, 0.66), PAPER.lerp(cc, 0.66)])
	keys["spin_"] = F
	var q: Dictionary = main.look_of(pf.cur) if rider else {}
	var tex: Texture2D = booth.beast(beast, pose, q)
	var z := minf(F.size.x / 760.0, F.size.y / 600.0) * 1.02
	var s := Vector2(760, 600) * z
	var spot := Rect2(F.get_center() - s * 0.5, s)
	var cut := spot.intersection(F.grow(-2)) # what does not fit is left away
	draw_texture_rect_region(tex, cut, Rect2((cut.position - spot.position) / z, cut.size / z), Color.WHITE if own else Color(0.74, 0.76, 0.86))
	draw_rect(F, NAVY, false, 3.0)
	var bw := (M.size.x - 3 * 8) / 4.0
	for i in 3: box("pose_" + ["stand", "run", "sky"][i], Rect2(M.position.x + i * (bw + 8), M.end.y - 44, bw, 44), ["ยืน", "วิ่ง", "บิน"][i], pose == ["stand", "run", "sky"][i], 20)
	box("rider", Rect2(M.position.x + 3 * (bw + 8), M.end.y - 44, bw, 44), "คนขี่", rider, 20)
	# what it can do
	var R := Rect2(a.end.x - rw, a.position.y, rw, a.size.y)
	var y := R.position.y
	var L := [["วิ่ง", P.run, 14.5], ["บิน", P.sky, 25.0], ["ไต่ฟ้า", P.climb, 15.0], ["ตีแรง", P.hit / P.cut, 1.95]]
	for i in L.size():
		var o := Vector2(R.position.x + (i % 2) * (rw + 16) * 0.5, y + (i / 2) * 27)
		ink(o + Vector2(0, 16), L[i][0], 16, Color(NAVY, 0.80))
		bar(Rect2(o + Vector2(56, 6), Vector2((rw - 16) * 0.5 - 56, 9)), L[i][1] / L[i][2], 0.0, c)
	y += 62
	for id in P.skills:
		var sk: Dictionary = Sk.SKILL[id]
		var S := Rect2(R.position.x, y, rw, 90)
		draw_rect(S, PAPER.lerp(cc, 0.09))
		draw_rect(Rect2(S.position, Vector2(5, S.size.y)), cc)
		var t := pic("sk_" + id)
		draw_rect(Rect2(S.position + Vector2(14, 9), Vector2(72, 72)), NAVY.lerp(cc, 0.35))
		if t: draw_texture_rect(t, Rect2(S.position + Vector2(16, 11), Vector2(68, 68)), false)
		ink(S.position + Vector2(98, 27), sk.name, 21, NAVY, 0, true, rw - 158)
		ink(Vector2(S.end.x - 10, y + 26), "%d วิ" % sk.cd, 16, Color(NAVY, 0.65), 2)
		para(Rect2(S.position.x + 98, y + 32, rw - 108, 56), sk.txt, 16, Color(PALE, 0.88))
		y += 97
	ink(Vector2(R.position.x, y + 20), "พรเมื่อออกมาด้วย", 17, cc, 0, true)
	var g := PackedStringArray()
	for x_ in Pets.gifts(beast, lv): g.append("%s +%s%%" % [Pf.WORD.get(x_[0], {"regen": "ฟื้นเลือด"}.get(x_[0], x_[0])), ("%.1f" % x_[1]).trim_suffix(".0") if x_[0] != "regen" else "%.2f" % x_[1]])
	ink(Vector2(R.position.x, y + 46), "   ".join(g), 18, LEAF, 0, false, rw)
	y += 58
	if own: # the bond
		ink(Vector2(R.position.x, y + 20), "สายใย เลเวล %d / %d" % [lv, Pets.MAX], 17, cc, 0, true)
		ink(Vector2(R.end.x, y + 20), "ยิ่งสูงยิ่งตีแรง พรแรงขึ้น", 14, Color(NAVY, 0.60), 2)
		var full: bool = lv >= Pets.MAX
		bar(Rect2(R.position.x, y + 30, rw, 10), 1.0 if full else pf.pets[beast].exp / float(Pets.need(lv)), 0.0, c)
		y += 50
		var f: Array = Pets.feed(lv)
		var half := (rw - 10) * 0.5
		if R.end.y - y > 78: ink(Vector2(R.position.x, y + 14), "ปราบศัตรูขณะที่ออกอยู่ สายใยจะโตเอง", 14, Color(NAVY, 0.55), 0, false, rw)
		box("pet_feed", Rect2(R.position.x, R.end.y - 54, half, 54), "เต็มขั้นแล้ว" if full else "", false, 18, full)
		if not full:
			ink(Vector2(R.position.x + half * 0.5, R.end.y - 31), "เพิ่มสายใย", 19, NAVY, 1)
			ink(Vector2(R.position.x + half * 0.5, R.end.y - 10), "%s ทอง  หิน %d" % [money(f[0]), f[1]], 14, Color(0.62, 0.40, 0.04), 1, false, half - 10)
		box("pet_rest" if out else "pet_use", Rect2(R.position.x + 10 + half, R.end.y - 54, half, 54), "เก็บ" if out else "เรียกออกมา", not out, 22)
	else:
		var from: String = main.place.name_of(P.from) if P.from != "" else ""
		para(Rect2(R.position.x, y, rw, 60), "บอสที่%s มีโอกาส %d%% ทิ้งพันธสัญญาไว้ หรือทำสัญญาด้วยทองได้เลย" % [from, int(Pets.DROP * 100)], 16, Color(PALE, 0.8))
		box("pet_buy", Rect2(R.position.x, R.end.y - 54, rw, 54), "ทำสัญญา  %s ทอง" % money(P.cost), true, 21)
