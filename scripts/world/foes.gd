extends RefCounted
## Bodies of the foes that were made to fit their worlds, from the walking train to the giant of the glacier.
## They wear the paint of People and move like the figures of the game: hang them in with two lines, see FOES.md.
const DIR := "res://assets/world/foes/"
const OLD := "res://assets/foes/"
## Lords of the castle that keep their figure and only grow, so that none looks small beside the others.
const TALLER := {"b_grave": 1.24, "b_storm": 1.22, "b_raven": 1.22, "b_demon": 1.36}
## The first lords of every world came back as guardians: one meets them on the way, before the lord.
## "body" is the figure they wear. They fall sooner than a lord and do not end the dungeon.
const GUARD := {
	"g_station": {"name": "นายสถานีเที่ยวสุดท้าย", "title": "ผู้คุมสัญญาณแห่งรถไฟที่ไม่เคยมาถึง", "boss": true, "guard": true, "body": "f_b_station", "hp": 1410.0, "dmg": 12.0, "reach": 4.4, "walk": 2.8, "rad": 0.95, "wind": 0.95, "cuts": ["ltr"], "col": Color(0.42, 0.75, 1.0), "tall": 3.4, "adds": "rider", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.85, "w": 2.0}, {"do": "cut", "cut": "rtl", "wind": 0.75, "w": 1.5}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 16.0, "far": 15.0, "wind": 1.05, "mul": 1.4}, {"do": "slam", "cut": "down", "r": 5.0, "wind": 1.25, "mul": 1.4, "max": 5.0}, {"do": "rain", "n": 5, "r": 2.2, "wind": 0.9, "p": 2}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}]},
	"g_tale": {"name": "เจ้าหญิงสวนหนาม", "title": "ผู้เฝ้าสวนจนกว่าราชินีจะตื่น", "boss": true, "guard": true, "body": "f_b_tale", "hp": 1410.0, "dmg": 11.0, "reach": 4.6, "walk": 2.6, "rad": 0.90, "wind": 0.9, "cuts": ["rtl"], "col": Color(1.0, 0.34, 0.66), "tall": 3.3, "adds": "bramble", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.85, "w": 2.0}, {"do": "fan", "n": 5, "speed": 10.0, "max": 18.0, "wind": 0.9, "mul": 0.8, "w": 1.6}, {"do": "rain", "n": 6, "r": 2.0, "wind": 0.9}, {"do": "slam", "cut": "down", "r": 5.2, "wind": 1.25, "mul": 1.3, "max": 5.0}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.7, "p": 2}, {"do": "fan", "n": 14, "speed": 8.0, "wind": 1.2, "mul": 0.8, "wide": 6.28, "p": 2}]},
	"g_forest": {"name": "พญาไม้โบราณ", "title": "ต้นไม้แรกที่ลุกขึ้นเดิน", "boss": true, "guard": true, "body": "f_b_forest", "hp": 1770.0, "dmg": 14.0, "reach": 5.2, "walk": 2.4, "rad": 1.15, "wind": 1.05, "cuts": ["ltr"], "col": Color(0.50, 1.0, 0.45), "tall": 4.2, "adds": "wolf", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 1.0, "w": 2.0}, {"do": "slam", "cut": "down", "r": 4.0, "ahead": 3.4, "wind": 1.15, "mul": 1.5, "w": 1.6, "max": 7.5}, {"do": "charge", "cut": "charge", "min": 4.0, "max": 17.0, "far": 16.0, "wind": 1.15, "mul": 1.5}, {"do": "rain", "n": 7, "r": 2.1, "wind": 1.0}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.7, "p": 2}, {"do": "slam", "cut": "down", "r": 7.5, "wind": 1.7, "mul": 1.7, "p": 2}]},
	"g_ice": {"name": "ราชันธารน้ำแข็ง", "title": "กษัตริย์ผู้แช่แข็งแผ่นดินของตนเอง", "boss": true, "guard": true, "body": "f_b_ice", "hp": 1580.0, "dmg": 13.0, "reach": 5.0, "walk": 3.0, "rad": 0.95, "wind": 0.9, "cuts": ["rtl"], "col": Color(0.60, 0.88, 1.0), "tall": 3.5, "adds": "icewolf", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.85, "w": 2.0}, {"do": "cut", "cut": "ltr", "wind": 0.7, "w": 1.6}, {"do": "rain", "n": 6, "r": 2.2, "wind": 0.9, "w": 1.3}, {"do": "leap", "cut": "down", "r": 4.2, "min": 3.4, "max": 18.0, "wind": 0.9, "mul": 1.5}, {"do": "fan", "n": 7, "speed": 12.0, "wind": 0.9, "mul": 0.8, "p": 2}, {"do": "slam", "cut": "down", "r": 6.8, "wind": 1.6, "mul": 1.6, "p": 2}]},
	"g_desert": {"name": "ฟาโรห์สุริยคราส", "title": "ดวงตะวันที่ดับไปแล้วพันปี", "boss": true, "guard": true, "body": "f_b_desert", "hp": 1520.0, "dmg": 13.0, "reach": 4.4, "walk": 3.0, "rad": 0.90, "wind": 0.85, "cuts": ["cross"], "col": Color(1.0, 0.74, 0.26), "tall": 3.4, "adds": "mummy", "moves": [
		{"do": "cut", "cut": "cross", "wind": 0.8, "w": 2.0}, {"do": "fan", "n": 5, "speed": 14.0, "wind": 0.8, "mul": 0.8, "w": 1.5}, {"do": "leap", "cut": "down", "r": 3.8, "min": 3.4, "max": 18.0, "wind": 0.8, "mul": 1.4}, {"do": "rain", "n": 8, "r": 1.9, "wind": 0.9}, {"do": "summon", "n": 3, "wind": 1.2, "w": 0.6, "p": 2}, {"do": "fan", "n": 16, "speed": 9.0, "wind": 1.2, "mul": 0.8, "wide": 6.28, "p": 2, "w": 1.4}]},
	"g_sea": {"name": "จ้าวนครจมน้ำ", "title": "แสงสุดท้ายที่คนเรือได้เห็น", "boss": true, "guard": true, "body": "f_b_sea", "hp": 1710.0, "dmg": 14.0, "reach": 5.4, "walk": 3.0, "rad": 1.0, "wind": 0.9, "cuts": ["rtl"], "col": Color(0.38, 1.0, 0.95), "tall": 3.6, "adds": "jelly", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.9, "w": 1.8}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 17.0, "far": 16.0, "wind": 0.95, "mul": 1.4, "w": 1.4}, {"do": "rain", "n": 7, "r": 2.4, "wind": 0.9}, {"do": "slam", "cut": "down", "r": 5.6, "wind": 1.3, "mul": 1.4, "max": 6.0}, {"do": "fan", "n": 9, "speed": 10.0, "wind": 1.0, "mul": 0.8, "wide": 2.6, "p": 2, "w": 1.4}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}]},
	"g_gate": {"name": "องครักษ์เหล็กไหม้", "title": "เงาของผู้เฝ้าประตูคนก่อน", "boss": true, "guard": true, "body": "f_b_gate", "hp": 1520.0, "dmg": 14.0, "reach": 4.8, "walk": 2.6, "rad": 0.95, "wind": 1.0, "cuts": ["ltr"], "col": Color(1.0, 0.45, 0.16), "tall": 3.5, "adds": "brute", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.95, "w": 2.0}, {"do": "slam", "cut": "down", "r": 5.0, "wind": 1.2, "mul": 1.5, "max": 5.5}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 16.0, "far": 14.0, "wind": 1.05, "mul": 1.4}, {"do": "rain", "n": 6, "r": 2.1, "wind": 0.9, "p": 2}]},
	"g_lava": {"name": "โกเลมหินหลอม", "title": "ก้อนแรกที่หลุดจากภูเขาไฟ", "boss": true, "guard": true, "body": "f_b_lava", "hp": 1700.0, "dmg": 15.0, "reach": 4.4, "walk": 2.1, "rad": 1.2, "wind": 1.1, "cuts": ["ltr"], "col": Color(1.0, 0.42, 0.10), "tall": 3.9, "adds": "brute", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 1.05, "w": 1.8}, {"do": "slam", "cut": "down", "r": 4.6, "ahead": 2.4, "wind": 1.2, "mul": 1.5, "w": 1.6, "max": 7.0}, {"do": "rain", "n": 9, "r": 2.2, "wind": 1.0, "w": 1.3}, {"do": "leap", "cut": "down", "r": 5.0, "min": 4.0, "max": 18.0, "wind": 1.0, "mul": 1.6}, {"do": "slam", "cut": "down", "r": 8.0, "wind": 1.8, "mul": 1.8, "p": 2}]},
	"g_ice2": {"name": "กวางเขี้ยวน้ำแข็ง", "title": "เจ้าทุ่งก่อนที่หิมะแรกจะตก", "boss": true, "guard": true, "body": "f_g_ice2", "hp": 1520.0, "dmg": 13.0, "reach": 3.9, "walk": 3.4, "rad": 1.0, "wind": 0.85, "cuts": ["down"], "col": Color(0.55, 0.85, 1.0), "tall": 3.5, "adds": "icewolf", "moves": [
		{"do": "cut", "cut": "down", "wind": 0.75, "w": 2.0}, {"do": "charge", "min": 3.4, "max": 16.0, "far": 15.0, "wind": 0.85, "mul": 1.4, "w": 1.6}, {"do": "leap", "cut": "down", "r": 4.0, "min": 3.6, "max": 17.0, "wind": 0.9, "mul": 1.4}, {"do": "slam", "cut": "down", "r": 4.2, "wind": 1.15, "mul": 1.3, "max": 4.6}, {"do": "fan", "n": 7, "speed": 11.0, "wind": 0.95, "mul": 0.7, "wide": 1.6, "p": 2}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}]},
	"g_ice3": {"name": "พญาเขี้ยวธารน้ำแข็ง", "title": "สัตว์เฒ่าผู้แบกหน้าผาไว้บนหลัง", "boss": true, "guard": true, "body": "f_g_ice3", "hp": 1740.0, "dmg": 13.0, "reach": 4.2, "walk": 3.4, "rad": 1.15, "wind": 0.85, "cuts": ["down"], "col": Color(0.55, 0.85, 1.0), "tall": 3.8, "adds": "icewolf", "moves": [
		{"do": "cut", "cut": "down", "wind": 0.75, "w": 2.0}, {"do": "charge", "min": 3.4, "max": 16.0, "far": 15.0, "wind": 0.85, "mul": 1.4, "w": 1.6}, {"do": "leap", "cut": "down", "r": 4.0, "min": 3.6, "max": 17.0, "wind": 0.9, "mul": 1.4}, {"do": "slam", "cut": "down", "r": 4.2, "wind": 1.15, "mul": 1.3, "max": 4.6}, {"do": "fan", "n": 7, "speed": 11.0, "wind": 0.95, "mul": 0.7, "wide": 1.6, "p": 2}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}]}}
## Who stands where. In the castle [floor, guardian].
const POST := {"station": ["g_station"], "tale": ["g_tale"], "forest": ["g_forest"], "ice": ["g_ice2", "g_ice3", "g_ice"], "desert": ["g_desert"], "sea": ["g_sea"]}
const FLOOR := {0: "g_gate", 1: "g_lava"}
static var _book := {}

## Everything about the bodies: bones, colours, size. The same shape as assets/foes/foes.bin.
static func book() -> Dictionary:
	if _book.is_empty():
		_book = bytes_to_var(FileAccess.get_file_as_bytes(DIR + "foes.bin")).body
		for k in _book:
			_book[k].dir = DIR
		var old: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(OLD + "foes.bin")).body
		for k in TALLER:
			var h: Dictionary = old["f_" + k]
			h.scale *= TALLER[k]
			h.dir = OLD
			_book["f_" + k] = h
		var gone: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(DIR + "elders.bin")).body
		for k in GUARD:
			var n: String = GUARD[k].body
			var mine: bool = gone.has(n)
			var h: Dictionary = (gone if mine else old)[n].duplicate()
			h.file = (DIR if mine else OLD) + n + ".res"
			_book["f_" + k] = h
	return _book

## The file with the mesh of a kind.
static func file(kind: String, h: Dictionary) -> String:
	return h.get("file", h.get("dir", OLD) + "f_%s.res" % kind)

## Which camps the guardians take on this floor: {number of the camp: kind}. They keep far from the door, from the lord
## and from each other, so that one never fights two of them at once.
static func posts(w: Node3D, map: String, n := 0) -> Dictionary:
	var who: Array = ([FLOOR[n]] if FLOOR.has(n) else []) if map == "castle" else POST.get(map, [])
	var at: Array = w.camps(n)
	var far: Array = [w.spawn_at(n).origin, w.boss_pos(n if map == "castle" else -1)]
	var o := {}
	for k in who:
		var best := -1
		var most := 0.0
		for i in at.size():
			if o.has(i): continue
			var d := 1e9
			for q in far: d = minf(d, at[i].distance_to(q))
			if d > most:
				most = d
				best = i
		if best < 0: break
		o[best] = k
		far.append(at[best])
	return o

static func has(kind: String) -> bool:
	return book().has("f_" + kind)
