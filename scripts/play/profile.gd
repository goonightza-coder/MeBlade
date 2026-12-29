extends RefCounted
## Everything that belongs to the player and is kept: level, gold, things, skills, what has been done. Knows no scene.
const S = preload("res://scripts/play/skills.gd")
const Sets = preload("res://scripts/play/sets.gd")
const Pets = preload("res://scripts/play/pets.gd")
const Nano = preload("res://scripts/play/nano.gd")
const Books = preload("res://scripts/play/books.gd")
const GRADE := ["c", "r", "l", "n", "g"]
const GNAME := ["ธรรมดา", "หายาก", "ตำนาน", "อภินิหาร", "เทพ"]
const GCOL := [Color(0.72, 0.76, 0.84), Color(0.42, 0.68, 1.0), Color(1.0, 0.74, 0.30), Color(0.82, 0.45, 1.0), Color(1.0, 0.36, 0.30)]
const SLOT := ["weapon", "shield", "armor", "ear", "neck", "ring", "brace"]
const SNAME := {"weapon": "อาวุธ", "shield": "โล่", "armor": "ชุด", "ring": "แหวน", "neck": "สร้อย", "ear": "ต่างหู", "brace": "กำไล"}
const MAX_LV := 60
const MAX_UP := 15
## the first and the second thing a slot gives, in hundredths, by grade; each grows with the level of the piece and with every +
const GIVE := {"weapon": ["atk", [10, 20, 34, 52, 74], "", []], "armor": ["hp", [10, 20, 34, 52, 74], "def", [3, 5, 8, 11, 15]], "ring": ["crit", [3, 5, 8, 11, 15], "atk", [4, 7, 11, 16, 22]], "neck": ["cd", [2, 4, 6, 9, 12], "hp", [5, 9, 14, 20, 28]],
	"shield": ["hp", [5, 9, 14, 20, 28], "def", [3, 5, 7, 10, 13]], "ear": ["pow", [4, 7, 11, 16, 22], "crit", [1, 2, 3, 4, 6]], "brace": ["atk", [4, 7, 11, 16, 22], "walk", [1, 2, 3, 4, 6]]}
const WORD := {"atk": "พลังโจมตี", "hp": "เลือด", "def": "ป้องกัน", "crit": "คริติคอล", "cd": "ลดคูลดาวน์", "pow": "พลังสกิล", "walk": "ความเร็วเดิน", "regen": "ฟื้นเลือด", "gold": "ทองที่ได้", "dash": "หลบเพิ่ม", "cdmg": "ดาเมจคริติคอล", "boss": "ดาเมจใส่บอส", "leech": "ดูดเลือด", "gauge": "เกจเต็มไว", "brk": "ทำบอสเสียหลัก"}
const NAMES := {
	"tank": ["ดาบทหารยาม", "ดาบอรุณ", "ดาบปีกตะวัน", "ดาบมังกรหยก", "ค้อนอสนีบาต"], "swift": ["มีดสอดแนม", "เขี้ยวราตรี", "มีดจันทรา", "มีดจิ้งจอกเพลิง", "ดาบเคียวสุริยคราส"],
	"mage": ["ไม้เท้ากิ่งโอ๊ก", "ไม้เท้ากรงทอง", "ไม้เท้าวงโคจร", "ไม้เท้าราตรีดารา", "เคียวเก็บวิญญาณ"], "great": ["ดาบเหล็กบิ่น", "ดาบอักขระ", "ดาบธารลาวา", "ดาบใหญ่อสนี", "ตรีศูลเจ้าสมุทร"],
	"armor": ["โค้ตฮันเตอร์ฝึกหัด", "โค้ตฮันเตอร์", "โค้ตขอบทองคำ", "โค้ตแสงอภินิหาร", "โค้ตเพลิงเทพ"],
	"shield": ["โล่ไม้ขอบเหล็ก", "โล่อรุณ", "โล่ปีกตะวัน", "โล่เกล็ดมังกร", "โล่ตะวันโอลิมปัส"], "ear": ["ต่างหูเหล็ก", "ต่างหูไพลิน", "ต่างหูทองคำ"], "brace": ["กำไลหนัง", "กำไลเงินคราม", "กำไลสุริยัน"]}
## the things of the gods that are weapons: whose they are
const HOLY := {"tank": ["tank_w_g", "spear_z"], "swift": ["swift_w_g", "w_fang"], "mage": ["mage_w_g", "w_wand"], "great": ["great_w_g", "gungnir"]}
const AS_RELIC := {"tank_w_g": "hammer", "swift_w_g": "khopesh", "mage_w_g": "scythe", "great_w_g": "trident", "w_wand": "wand", "w_fang": "fang"}
const RINGS := [["ring1", "ring2"], ["ring3", "ring4", "ring5", "ring6"], ["ring7", "ring8"], ["ring9", "ring10"], ["ring_raven", "ring_scarab"]]
const EARS := [["ear3"], ["ear4"], ["ear5"], ["ear1", "ear2"], ["ear_soul"]]
const BRACES := [["brace2"], ["brace3"], ["brace4"], ["brace1"], ["brace_hermes"]]
const NECKS := [["neck1", "neck2"], ["neck3", "neck4", "neck5"], ["neck6"], ["neck7", "neck8"], ["neck_ra", "neck_skull"]]
const INAME := {"ring1": "แหวนตราทหาร", "ring2": "แหวนเถาวัลย์เงิน", "ring3": "แหวนทับทิมเพลิง", "ring4": "แหวนไพลินเหมันต์", "ring5": "แหวนอสรพิษทอง", "ring6": "แหวนเสี้ยวจันทร์", "ring7": "แหวนปีกพิทักษ์", "ring8": "แหวนเจ้าเมฆา", "ring9": "แหวนมังกรหยก", "ring10": "แหวนแก่นอสนี", "ring_raven": "แหวนอีการาตรี", "ring_scarab": "แหวนด้วงทอง",
	"neck1": "สร้อยเหรียญป้อม", "neck2": "สร้อยเขี้ยวหมาป่า", "neck3": "สร้อยหยดไพลิน", "neck4": "สร้อยสุริยัน", "neck5": "สร้อยจันทร์เสี้ยว", "neck6": "สร้อยดวงใจป่า", "neck7": "สร้อยหน้ากากจิ้งจอก", "neck8": "สร้อยสายดารา", "neck_ra": "สร้อยเนตรสุริยะ", "neck_skull": "สร้อยหัวกะโหลก",
	"ear1": "ต่างหูหยก", "ear2": "ต่างหูสายฟ้า", "ear_soul": "ต่างหูตะเกียงวิญญาณ", "brace1": "กำไลดาราล้อม", "brace_hermes": "กำไลปีกวายุ", "spear_z": "หอกอัสนีบาต", "gungnir": "หอกราชันเหนือ"}
## Weapons: with whom each goes well when nobody has chosen yet; how the skill at arms grows
const PAIR := {"tank": "great", "swift": "mage", "mage": "swift", "great": "mage", "fist": "tank"}
const MASTER := 20 # the highest level of skill at arms
const CHANCE := [100, 100, 100, 100, 95, 90, 80, 70, 60, 50, 42, 35, 28, 22, 16]
const BAG := 160

## the five gifts one spends points on: name, what a point brings
const ATTR := {"str": ["พลัง", "โจมตี +1.5%"], "vit": ["กาย", "เลือด +2.5% ป้องกัน +0.2%"], "agi": ["ว่องไว", "คริติคอล +0.4% เดิน +0.3%"], "int": ["ปัญญา", "พลังสกิล +2% คูลดาวน์ -0.2%"], "luk": ["โชค", "ทอง +1.5% คริติคอล +0.2%"]}
const PTS := 3 # points of every level
const CREW := 4
## a version to try things out starts rich and has the page of the master
static var trial: bool = not OS.has_feature("store")

var crew: Array = [] # the characters of the player, see person(); one of them is played at a time
var cur := 0 # which one
var lv := 1
var exp := 0
var gold := 500000 if trial else 3000
var stones := 300 if trial else 20
var potions := 10 if trial else 5
var items: Array = [] # {id, slot, g, lv, up, cls, pic}
var skill := {} # id -> level
var known: Array = [] # skills that were learnt from a book
var books := {} # id -> copies that lie on the shelf
var want := "" # the book one is looking for
var want_n := 0 # how many lords have fallen for it
var cleared := {} # dungeon -> how often
var castle := 0 # floors that stand open
var round_ := 0 # how often the last lord has fallen
var kills := 0
var best_combo := 0
var quests: Array = [] # {kind, what, need, have, done}
var found := {}
var set_ := {"quality": 1, "fps": 60, "music": 0.7, "sound": 0.8, "look": 1.0, "shake": 1.0, "left": false}
var taught := {} # lessons that are over
var cheat := {} # what the master has switched on
var pets := {"wolf": {"lv": 1, "exp": 0}} # the servants one has a contract with
var pet := "wolf" # the one that comes when it is called
var pet_out := false
var back := [] # gold and stones that were given back for the machines of old, told once and not kept
var next := 1
## of the one who is played
var who: String:
	get: return crew[cur].who
	set(v): crew[cur].who = v
var cls: String:
	get: return crew[cur].cls
	set(v): crew[cur].cls = v
var worn: Dictionary: # slot or class -> id of the thing
	get: return crew[cur].worn

func _init() -> void:
	crew = [person("kael", "tank", "เคล")]
	for c in S.ORDER:
		var t := add(thing("weapon", 0, 1, c))
		if c in crew[0].arms: wear(t)
	wear(add(thing("armor", 0, 1)))
	wear(add(thing("shield", 0, 1)))
	new_quests()

# ---------------------------------------------------------------- people
static func person(who_: String, cls_: String, name_: String) -> Dictionary:
	return {"who": who_, "cls": cls_, "name": name_, "hc": -1, "iris": -1, "skin": -1, "tall": 0.0, "wide": 0.0, "m": {},
		"arms": [cls_, PAIR[cls_]], "cut": cls_, "fav": cls_, "mast": {}, # the two kinds of weapons, cls is the one in the hand; the cut of the coat; the kind that is learnt fastest
		"st": {"str": 0, "vit": 0, "agi": 0, "int": 0, "luk": 0}, "worn": {}, "kits": {}, "pas": ["", "", ""], "fly": ""}
## The kinds of weapons somebody carries: [first, second].
func arms(i := cur) -> Array: return crew[i].arms
func other(i := cur) -> String: # the one that is not in the hand
	var p: Dictionary = crew[i]
	return p.arms[1] if p.cls == p.arms[0] else p.arms[0]
func turn_arms(i := cur) -> void: crew[i].cls = other(i)
## Takes up a kind of weapon in the first or the second place; the one that was there goes back into the bag.
func carry(c: String, place: int, i := cur) -> void:
	var p: Dictionary = crew[i]
	var had: int = p.arms.find(c)
	if had >= 0: return
	var gone: String = p.arms[place]
	p.arms[place] = c
	p.worn.erase(gone)
	if p.cls == gone: p.cls = c
	if p.fly == "w_" + gone: p.fly = ""
## Puts a weapon away: that place is bare hands from now on. Both places may be.
func strip(c: String, i := cur) -> void:
	var p: Dictionary = crew[i]
	var at: int = p.arms.find(c)
	if c == "fist" or at < 0: return
	p.arms[at] = "fist"
	p.worn.erase(c)
	if p.cls == c: p.cls = "fist"
	if p.fly == "w_" + c: p.fly = ""
## The kind of weapon somebody goes by when it has to be a real one.
func steel(i := cur) -> String:
	for c in [crew[i].cls, other(i), crew[i].fav]: if c != "fist": return c
	return "tank"

# ---------------------------------------------------------------- skill at arms
func mast_lv(c: String, i := cur) -> int: return crew[i].mast.get(c, {}).get("lv", 1)
static func mast_need(l: int) -> int: return int(45.0 * pow(l, 1.2))
func mast_part(c: String, i := cur) -> float: # how far the next level is
	return 1.0 if mast_lv(c, i) >= MASTER else crew[i].mast.get(c, {}).get("exp", 0) / float(mast_need(mast_lv(c, i)))
## Fighting with a kind of weapon. Returns how many levels were gained.
func mast_learn(c: String, n: int, i := cur) -> int:
	var m: Dictionary = crew[i].mast
	if not m.has(c): m[c] = {"lv": 1, "exp": 0}
	var q: Dictionary = m[c]
	if q.lv >= MASTER: return 0
	q.exp += int(n * 1.5) if crew[i].fav == c else n
	var up := 0
	while q.lv < MASTER and q.exp >= mast_need(q.lv):
		q.exp -= mast_need(q.lv)
		q.lv += 1
		up += 1
	if q.lv >= MASTER: q.exp = 0
	return up
func points(i := cur) -> int: # not yet spent
	var n := PTS * (lv - 1)
	for k in crew[i].st: n -= crew[i].st[k]
	return n
func spend(k: String, n := 1, i := cur) -> bool:
	n = mini(n, points(i))
	if n <= 0: return false
	crew[i].st[k] += n
	return true
## Shares the points out as it suits the weapon one likes best.
func spend_all(i := cur) -> void:
	var way: Array = {"tank": ["vit", "str", "vit"], "swift": ["agi", "str", "str"], "mage": ["int", "vit", "int"], "great": ["str", "vit", "str"], "fist": ["str", "agi", "vit"]}[crew[i].fav]
	var j := 0
	while spend(way[j % 3], 1, i):
		j += 1
func kit(i := cur, c := "") -> Array: # every weapon remembers its own
	var p: Dictionary = crew[i]
	if c == "": c = p.cls
	if not p.kits.has(c):
		p.kits[c] = ["", "", "", ""]
	return p.kits[c]
func put_skill(id: String, slot: int, i := cur, c := "") -> void: # two of the same change places
	var k: Array = crew[i].pas if S.SKILL[id].what == "pas" else kit(i, c)
	var was: int = k.find(id)
	if was >= 0: k[was] = k[slot]
	k[slot] = id
func off_skill(id: String, i := cur, c := "") -> void: # the key is free again
	var k: Array = crew[i].pas if S.SKILL[id].what == "pas" else kit(i, c)
	if id in k: k[k.find(id)] = ""
func add_person(p: Dictionary) -> int:
	if crew.size() >= CREW: return -1
	crew.append(p)
	arm_best(crew.size() - 1)
	return crew.size() - 1
func dismiss(i: int) -> void:
	if crew.size() < 2: return
	crew.remove_at(i)
	if cur == i: cur = 0
	elif cur > i: cur -= 1
## The best things nobody else wears.
func arm_best(i := cur, gaps := false) -> void: # gaps: only where there is nothing
	var p: Dictionary = crew[i]
	for q in p.arms + SLOT.slice(1): # both weapons, then the rest
		if q == "fist": continue
		var s: String = "weapon" if q in p.arms else q
		if s == "shield" and (gaps or not may_shield(i) or (p.worn.get(s, 0) == 0 and (p.worn.has(s) or p.fav != "tank"))): continue # a shield is a choice: nobody puts it on for him who took it off
		if gaps and not by_id(p.worn.get(q, 0)).is_empty(): continue
		var best := {}
		for t in items:
			if t.slot == s and (s != "weapon" or t.cls == q) and (best.is_empty() or power(t) > power(best)):
				var o := owner_of(t)
				if o < 0 or o == i: best = t
		if best.is_empty() and s in ["weapon", "armor", "shield"]:
			best = add(thing(s, 0, 1, q))
		if not best.is_empty(): p.worn[q] = best.id
## Nobody stands there without a weapon and a coat.
func whole_dress(i := cur) -> void:
	if crew[i].arms.any(func(c): return c != "fist" and worn_in("weapon", c, i).is_empty()) or worn_in("armor", "", i).is_empty(): arm_best(i, true)
## Has somebody a hand for a shield, with one of his weapons? And is it on his arm while he holds this one?
func may_shield(i := cur) -> bool: return crew[i].arms.any(func(c): return c in S.ONE)
func board(i := cur, c := "") -> Dictionary: return worn_in("shield", "", i) if (c if c != "" else crew[i].cls) in S.ONE else {}
func off_shield(i := cur) -> void: crew[i].worn.shield = 0
## What the free hand gives: [what, hundredths], empty with a shield or a weapon for both hands.
func free_hand(i := cur, c := "") -> Array:
	if c == "": c = crew[i].cls
	return free_gift(i, c) if c in S.ONE and board(i, c).is_empty() else []
func free_gift(i: int, c: String) -> Array:
	var t := worn_in("weapon", c, i)
	return [S.FREE[c][0], S.FREE[c][1][t.get("g", 0)] * (1.0 + 0.03 * (t.get("lv", 1) - 1)) * (1.0 + 0.04 * t.get("up", 0))]
## What bare hands gain from the bracelet: [what, hundredths], empty without one.
func fist_gift(i := cur) -> Array:
	var t := worn_in("brace", "", i)
	return ["atk", S.FIST[t.g] * (1.0 + 0.03 * (t.lv - 1)) * (1.0 + 0.08 * t.up)] if not t.is_empty() else []
func owner_of(t: Dictionary) -> int:
	for i in crew.size():
		if crew[i].worn.get(key_of(t), 0) == t.id: return i
	return -1

# ---------------------------------------------------------------- things
func thing(slot: String, g: int, level: int, c := "", rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng if rng else RandomNumberGenerator.new()
	var o := {"id": 0, "slot": slot, "g": g, "lv": level, "up": 0, "cls": c if slot == "weapon" else "", "pic": ""}
	match slot:
		"weapon": o.pic = "%s_w_%s" % [c, GRADE[g]] if g < 4 else HOLY[c][r.randi() % HOLY[c].size()]
		"shield": o.pic = "tank_s_%s" % GRADE[g]
		"ear": o.pic = EARS[g][r.randi() % EARS[g].size()]
		"brace": o.pic = BRACES[g][r.randi() % BRACES[g].size()]
		"armor": o.pic = "coat_%s" % GRADE[g]
		"ring": o.pic = RINGS[g][r.randi() % RINGS[g].size()]
		"neck": o.pic = NECKS[g][r.randi() % NECKS[g].size()]
	return gift(o, r)

## Gives a thing its options and its power by chance.
static func gift(t: Dictionary, r: RandomNumberGenerator = null) -> Dictionary:
	if r == null: r = RandomNumberGenerator.new()
	t.opt = Sets.roll(t.slot, t.g, r)
	t.perk = Sets.roll_perk(t.slot, t.g, r)
	return t
## A piece of a set for a slot; weapons need the class.
static func piece(set_id: String, slot: String, level: int, c := "", r: RandomNumberGenerator = null) -> Dictionary:
	var q: Dictionary = Sets.PIECE[set_id]
	if slot == "weapon" and not q.has(c): c = Sets.SET[set_id].of[0]
	var pic: String = q[c if slot == "weapon" else slot][0]
	return gift({"id": 0, "slot": slot, "g": Sets.SET[set_id].g, "lv": level, "up": 0, "cls": c if slot == "weapon" else "", "pic": pic if pic != "" else "coat_" + set_id}, r)
## Rolls the options anew: "ok" or "no".
func reroll_cost(t: Dictionary) -> Array: return [[400, 1500, 6000, 16000, 40000][t.g], [1, 2, 5, 9, 15][t.g]]
func reroll(t: Dictionary) -> bool:
	var c := reroll_cost(t)
	if gold < c[0] or stones < c[1]: return false
	gold -= c[0]
	stones -= c[1]
	gift(t)
	return true

func add(t: Dictionary) -> Dictionary:
	t.id = next
	next += 1
	items.append(t)
	return t

func by_id(id: int) -> Dictionary:
	for t in items:
		if t.id == id:
			return t
	return {}

static func title(t: Dictionary) -> String:
	var n: String = Sets.name_of(t.pic)
	if n == "": n = INAME.get(t.pic, "")
	if n == "": n = NAMES[t.cls if t.slot == "weapon" else t.slot][t.g]
	return n + (" +%d" % t.up if t.up > 0 else "")

## What a piece gives: [[what, hundredths], ...]
static func gives(t: Dictionary) -> Array:
	var q: Array = GIVE[t.slot]
	var k: float = (1.0 + 0.03 * (t.lv - 1)) * (1.0 + 0.08 * t.up)
	var slow: float = 1.0 + 0.035 * t.up # chances and savings must not grow without end
	var o := [[q[0], q[1][t.g] * (k if q[0] in ["atk", "hp"] else slow)]]
	if q[2] != "":
		o.append([q[2], q[3][t.g] * (k if q[2] in ["atk", "hp"] else slow)])
	return o

## The options as they count now, a little more with every +: [[what, hundredths, golden], ...]
static func opts(t: Dictionary) -> Array:
	return t.get("opt", []).map(func(q): return [q[0], q[1] * (1.0 + 0.02 * t.up), q[2]])

static func power(t: Dictionary) -> int:
	if t.is_empty():
		return 0
	var s := 0.0
	for q in gives(t) + opts(t):
		s += q[1] * {"atk": 10.0, "hp": 8.0, "def": 14.0, "crit": 16.0, "cd": 16.0, "pow": 11.0, "walk": 14.0, "cdmg": 5.0, "boss": 6.0, "leech": 40.0, "gauge": 4.0, "brk": 3.0, "regen": 300.0, "gold": 1.0}[q[0]]
	if t.get("perk", "") != "": s += 60.0
	return roundi(s)

func key_of(t: Dictionary) -> String:
	return t.cls if t.slot == "weapon" else t.slot
func on(t: Dictionary) -> bool:
	return worn.get(key_of(t), 0) == t.id
func wear(t: Dictionary, i := cur, place := -1) -> void: # place: which of the two weapons gives way, else the one in the hand
	var was := owner_of(t)
	if t.slot == "weapon" and not t.cls in crew[i].arms: carry(t.cls, place if place >= 0 else crew[i].arms.find(crew[i].cls), i)
	crew[i].worn[key_of(t)] = t.id
	if was >= 0 and was != i: # one thing, one owner
		crew[was].worn.erase(key_of(t))
		if t.slot in ["weapon", "armor"]: arm_best(was, true)
func worn_in(slot: String, c := "", i := cur) -> Dictionary:
	return by_id(crew[i].worn.get((c if c != "" else crew[i].cls) if slot == "weapon" else slot, 0))

## The name of a thing of the gods, "" for ordinary ones.
static func relic(t: Dictionary) -> String:
	if t.is_empty() or t.g < 4: return ""
	var n: String = AS_RELIC.get(t.pic, t.pic)
	return n if S.RELIC.has(n) else ""
static func holy(n: String, level: int) -> Dictionary: # the thing with that name
	var o := {"id": 0, "slot": "", "g": 4, "lv": level, "up": 0, "cls": "", "pic": n}
	for c in HOLY:
		for p in HOLY[c]:
			if AS_RELIC.get(p, p) == n:
				o.merge({"slot": "weapon", "cls": c, "pic": p}, true)
	if o.slot == "": o.slot = {"neck": "neck", "ring": "ring", "ear_": "ear", "brac": "brace"}[n.substr(0, 4)]
	return gift(o)
## Everything somebody has on, the weapon that hangs at his side too: [[slot, thing], ...]
func dress(i := cur) -> Array:
	var o := []
	for c in crew[i].arms: o.append(["weapon", worn_in("weapon", c, i)])
	for s in SLOT.slice(1):
		if s != "shield" or may_shield(i): o.append([s, worn_in(s, "", i)])
	return o.filter(func(q): return not q[1].is_empty())
## How many pieces of each set somebody wears: {set: number}. Two weapons of one set count once.
func sets_of(i := cur, _c := "") -> Dictionary:
	var o := {}
	var armed := []
	for q in dress(i):
		var s: String = Sets.of(q[1])
		if s == "" or (q[0] == "weapon" and s in armed): continue
		if q[0] == "weapon": armed.append(s)
		o[s] = o.get(s, 0) + 1
	return o
## The set that is whole (six pieces), "" when none is.
func whole(i := cur, c := "") -> String:
	var n := sets_of(i, c)
	for s in n:
		if n[s] >= 6: return s
	return ""
## The skills the weapon brings; how well it knows them grows with every third +.
func arts(i := cur, c := "") -> Array:
	return Sets.arts(worn_in("weapon", c, i))
func art_lv(i := cur, c := "") -> int:
	if Nano.of(worn_in("weapon", c, i)) != "": return Nano.level(worn_in("weapon", c, i))
	return mini(10, 1 + int(worn_in("weapon", c, i).get("up", 0)) / 3)
## What lies under the four keys: first the skills of the weapon, then those chosen from the shelf. A key nobody has filled is "".
func hand(i := cur, c := "") -> Array:
	if c == "": c = crew[i].cls
	var o: Array = arts(i, c).slice(0, 4)
	var k := kit(i, c)
	var ok := func(id): return id != "" and knows(id) and not id in o and S.fits(id, c)
	var spare: Array = k.slice(0, o.size()) # chosen for keys the weapon took: they move on to free ones
	for j in range(o.size(), 4):
		var id: String = k[j] if ok.call(k[j]) else ""
		while id == "" and not spare.is_empty():
			var q: String = spare.pop_front()
			if ok.call(q): id = q
		o.append(id)
	return o
## Does the weapon have the big key, and the finishing move?
func big(i := cur, c := "") -> bool: return (c if c != "" else crew[i].cls) == "fist" or worn_in("weapon", c, i).get("g", 0) >= Sets.BIG
func last(i := cur, c := "") -> bool: return worn_in("weapon", c, i).get("g", 0) >= Sets.LAST
## Which weapon of a set suits somebody: one he carries, else the first there is.
func set_arm(set_id: String, i := cur) -> String:
	var of: Array = Sets.SET[set_id].of
	for c in [crew[i].cls, other(i)]:
		if c in of: return c
	return of[0]
## Puts on every piece of a set that lies in the bag, the best of each.
func wear_set(set_id: String, i := cur) -> int:
	var n := 0
	var c := set_arm(set_id, i)
	for s in Sets.slots(set_id, c):
		var best := {}
		for t in items:
			if t.slot == s and Sets.of(t) == set_id and (s != "weapon" or t.cls == c) and owner_of(t) in [-1, i] and (best.is_empty() or power(t) > power(best)): best = t
		if not best.is_empty():
			wear(best, i)
			n += 1
	return n
## What somebody can turn into: {of, parts, skills, names}; empty without a thing of the gods.
func god_of(i := cur) -> Dictionary:
	var o := {}
	for x in dress(i):
		var n := relic(x[1])
		if n == "": continue
		var q: Array = S.RELIC[n]
		if o.is_empty(): o = {"of": q[0], "parts": {}, "skills": [], "names": []}
		o.parts.merge(q[1])
		o.names.append(q[3])
		for k in q[2]:
			if o.skills.size() < 4: o.skills.append(k)
	return o

## All that is worn and learnt, for one of the weapons of one person. Of the other weapon only what belongs to a set or a god counts.
func stats(c := "", i := cur) -> Dictionary:
	var p: Dictionary = crew[i]
	if c == "": c = p.cls
	var o := {"atk": 0.0, "hp": 0.0, "def": 0.0, "crit": 12.0, "cd": 0.0, "pow": 0.0, "walk": 0.0, "gold": 0.0, "regen": 0.0, "dash": 0.0, "cdmg": 0.0, "boss": 0.0, "leech": 0.0, "gauge": 0.0, "brk": 0.0}
	var perks := {}
	for x in [["weapon", worn_in("weapon", c, i)]] + dress(i).filter(func(q): return q[0] != "weapon" and (q[0] != "shield" or c in S.ONE)):
		var t: Dictionary = x[1]
		if not t.is_empty():
			for q in gives(t) + opts(t):
				o[q[0]] += q[1]
			if t.get("perk", "") != "": perks[t.perk] = true
	var hand_ := free_hand(i, c)
	if not hand_.is_empty(): o[hand_[0]] += hand_[1]
	var fist_ := fist_gift(i) if c == "fist" else []
	if not fist_.is_empty(): o[fist_[0]] += fist_[1]
	var worn_sets := sets_of(i, c)
	var full := ""
	for s in worn_sets:
		var q: Dictionary = Sets.SET[s]
		if worn_sets[s] >= 2:
			for x in q.two: o[x[0]] += x[1]
		if worn_sets[s] >= 4:
			for x in q.four: o[x[0]] += x[1]
			perks[q.perk] = true
		if worn_sets[s] >= 6: full = s
	var known_well: Dictionary = skill.duplicate()
	for id in arts(i, c): known_well[id] = maxi(skill_lv(id), art_lv(i, c))
	if pet_out: # what the servant gives as long as it is out
		for q in Pets.gifts(pet, pet_lv()): o[q[0]] += q[1]
	var arm: Dictionary = worn_in("weapon", c, i)
	var nano := Nano.of(arm)
	if nano != "":
		for q in Nano.gifts(nano, Nano.level(arm)): o[q[0]] += q[1]
	var a: Dictionary = p.st
	o.atk += a.str * 1.5
	o.hp += a.vit * 2.5
	o.def += a.vit * 0.2
	o.crit += a.agi * 0.4 + a.luk * 0.2
	o.walk += a.agi * 0.3
	o.pow += a.int * 2.0
	o.cd += a.int * 0.2
	o.gold += a.luk * 1.5
	for s in p.pas:
		if s != "":
			var q: Array = S.SKILL[s].stat
			o[q[0]] += q[1] * (skill_lv(s) if q[0] != "dash" else 1)
	var k: Dictionary = S.CLASS[c]
	var grow := pow(1.09, lv - 1)
	var trained := 1.0 + 0.01 * (mast_lv(c, i) - 1) # skill at arms
	return {"nano": nano, "nano_lv": Nano.level(arm), "lv": lv, "atk": k.atk * grow * trained * (1.0 + o.atk / 100.0), "hp": S.LIFE * grow * (1.0 + o.hp / 100.0), "def": minf(o.def, 60.0), "crit": minf(o.crit, 70.0), "cd": minf(o.cd, 45.0),
		"pow": o.pow, "walk": minf(o.walk, 40.0), "gold": o.gold, "regen": o.regen, "dash": int(o.dash), "skill": known_well, "kit": hand(i, c), "big": big(i, c), "shield": not board(i, c).is_empty(), "quick": S.FREE_CUT if c == "tank" and not hand_.is_empty() else 1.0, "last": last(i, c), "god": god_of(i),
		"cdmg": o.cdmg, "boss": o.boss, "leech": minf(o.leech, 12.0), "gauge": o.gauge, "brk": o.brk, "perk": perks, "whole": full, "six": Sets.SET[full].six if full != "" else {}}

# ---------------------------------------------------------------- nano weapons
static func nano_arm(k: String, level: int) -> Dictionary: return gift(Nano.plain(k, level))
func has_nano(k: String) -> bool: return items.any(func(t): return Nano.of(t) == k)

# ---------------------------------------------------------------- servants
func pet_lv(k := pet) -> int: return pets.get(k, {}).get("lv", 1)
func add_pet(k: String) -> bool: # false when there is a contract already
	if pets.has(k): return false
	pets[k] = {"lv": 1, "exp": 0}
	return true
## The bond grows with every foe that falls while it is out. True when it reached another level.
func pet_learn(n: int, k := pet) -> bool:
	var q: Dictionary = pets[k]
	if q.lv >= Pets.MAX: return false
	q.exp += n
	var had: int = q.lv
	while q.lv < Pets.MAX and q.exp >= Pets.need(q.lv):
		q.exp -= Pets.need(q.lv)
		q.lv += 1
	if q.lv >= Pets.MAX: q.exp = 0
	return q.lv > had
func pet_feed(k := pet) -> bool:
	var c: Array = Pets.feed(pet_lv(k))
	if not pets.has(k) or pet_lv(k) >= Pets.MAX or gold < c[0] or stones < c[1]: return false
	gold -= c[0]
	stones -= c[1]
	pets[k].lv += 1
	pets[k].exp = 0
	return true
func buy_pet(k: String) -> bool:
	if pets.has(k) or gold < Pets.PET[k].cost: return false
	gold -= Pets.PET[k].cost
	return add_pet(k)

func fight_power(i := cur) -> int:
	var s := stats("", i)
	return roundi(s.atk * 12.0 * (1.0 + s.pow / 250.0) * (1.0 + s.crit * s.cdmg / 20000.0) * (1.15 if s.whole != "" else 1.0) + s.hp * 0.9 + s.crit * 4.0 + s.def * 6.0 + s.cd * 5.0)

## What of the things somebody wears can carry him through the air: [{key, kind, item, mesh or wing, name}]. Plain ones cannot.
func flyers(i := cur) -> Array:
	var o := []
	for x in dress(i):
		var s: String = x[0]
		var t: Dictionary = x[1]
		var c: String = t.cls
		if t.g < 1: continue
		var f := {"key": s if s != "weapon" else "w_" + c, "item": t}
		if Nano.of(t) != "": # its wings, and nothing under the feet
			o.append(f.merged({"kind": "wing", "wing": "", "nano": Nano.of(t)}))
			continue
		var back: String = S.RELIC[relic(t)][1].get("back", "") if relic(t) != "" else ""
		if back != "": f.merge({"kind": "wing", "wing": back})
		elif s == "weapon": f.merge({"kind": {"tank": "blade", "great": "blade", "swift": "twin", "mage": "staff"}[c], "mesh": t.pic if t.pic.begins_with("w_") else "w_%s_%s" % [{"tank": "sword", "great": "great", "swift": "dagger", "mage": "staff"}[c], GRADE[t.g]]})
		elif s == "shield": f.merge({"kind": "shield", "mesh": t.pic if t.pic.begins_with("w_") else "w_shield_%s" % GRADE[t.g]})
		else: continue
		o.append(f)
	return o
## The one that has been chosen, else the first; empty when nothing worn can fly.
func flyer(i := cur) -> Dictionary:
	var L := flyers(i)
	for f in L: # who holds a nano weapon flies on its wings, whatever else he has
		if f.has("nano") and f.key == "w_" + crew[i].cls: return f
	for f in L:
		if f.key == crew[i].fly: return f
	return L[0] if not L.is_empty() else {}

func price(t: Dictionary) -> int:
	if Nano.of(t) != "": return int(Nano.NANO[Nano.of(t)].cost * (1.0 + 0.01 * (t.lv - 1)) * (1.0 + 0.25 * t.up))
	return int([400, 2500, 15000, 60000, 200000][t.g] * (1.0 + 0.08 * t.lv) * (1.0 + 0.25 * t.up))
func sell(t: Dictionary) -> int:
	if owner_of(t) >= 0:
		return 0
	var p := price(t) / 2
	gold += p
	items.erase(t)
	return p

func up_cost(t: Dictionary) -> Array: # gold, stones
	return [int([300, 900, 2500, 6000, 12000][t.g] * (1 + t.up) * (1.0 + 0.05 * t.lv)), 1 + t.up / 2 + t.g]
func can_up(t: Dictionary) -> bool:
	var c := up_cost(t)
	return t.up < MAX_UP and gold >= c[0] and stones >= c[1]
## "ok", "fail" (nothing lost but the price), "down" (one step lost, from +10 on) or "no"
func upgrade(t: Dictionary, luck: float) -> String:
	if not can_up(t):
		return "no"
	var c := up_cost(t)
	gold -= c[0]
	stones -= c[1]
	if luck * 100.0 < CHANCE[t.up]:
		t.up += 1
		tell("up", "")
		return "ok"
	if t.up >= 10:
		t.up -= 1
		return "down"
	return "fail"

# ---------------------------------------------------------------- growing
func need(l := lv) -> int:
	return int(45.0 * pow(l, 1.45))
## Returns how many levels were gained.
func learn(n: int) -> int:
	var k := 0
	exp += n
	while lv < MAX_LV and exp >= need():
		exp -= need()
		lv += 1
		k += 1
	return k

func skill_lv(id: String) -> int:
	return skill.get(id, 1)
func knows(id: String) -> bool:
	return id in known
## Books on the shelf that have not been used yet.
func copies(id: String) -> int: return books.get(id, 0)
func full(id: String) -> bool: # nothing left to learn from it, the copies on the shelf counted
	var n := copies(id) - (0 if knows(id) else 1)
	for l in range(skill_lv(id), Books.MAX): n -= Books.need(l)
	return n >= 0
## True when it is one nobody here had before.
func find_book(id: String) -> bool:
	var new := not knows(id) and copies(id) == 0
	books[id] = copies(id) + 1
	if want == id:
		want = ""
		want_n = 0
	return new
func seek(id: String) -> void:
	want = id if want != id else ""
	want_n = 0
## Reads a book. It goes under the first free key of both weapons, or among the carried ones. Returns the key of the weapon in the hand, -1 when none was free.
func learn_skill(id: String, i := cur) -> int:
	if knows(id) or copies(id) < 1: return -2
	_use(id, 1)
	known.append(id)
	if S.SKILL[id].what == "pas":
		var at: int = crew[i].pas.find("")
		if at >= 0: crew[i].pas[at] = id
		return at
	var o := -1
	for c in crew[i].arms:
		var at: int = hand(i, c).find("") if S.fits(id, c) else -1
		if at < 0: continue
		kit(i, c)[at] = id
		if c == crew[i].cls: o = at
	return o
func can_raise(id: String) -> bool: return knows(id) and skill_lv(id) < Books.MAX and copies(id) >= Books.need(skill_lv(id))
func raise_skill(id: String) -> bool: # copies make it stronger
	if not can_raise(id): return false
	_use(id, Books.need(skill_lv(id)))
	skill[id] = skill_lv(id) + 1
	return true
func _use(id: String, n: int) -> void:
	books[id] = copies(id) - n
	if books[id] <= 0: books.erase(id)

# ---------------------------------------------------------------- tasks of the guild
func new_quests() -> void:
	quests = [{"kind": "kill", "need": 25, "have": 0, "done": false}, {"kind": "clear", "need": 1, "have": 0, "done": false}, {"kind": "chest", "need": 3, "have": 0, "done": false}, {"kind": "combo", "need": 50, "have": 0, "done": false}, {"kind": "up", "need": 3, "have": 0, "done": false}]
static func quest_text(q: Dictionary) -> String:
	return {"kill": "ปราบมอนสเตอร์ %d ตัว", "clear": "ล้มบอสดันเจี้ยน %d ตัว", "chest": "เปิดหีบ %d ใบ", "combo": "ทำคอมโบ %d ฮิต", "up": "ตีบวกสำเร็จ %d ครั้ง"}[q.kind] % q.need
func quest_pay() -> Array: # gold, stones, exp
	return [3000 + 700 * lv, 5 + lv / 4, int(need() * 0.12)]
func tell(kind: String, _what: String, n := 1) -> void:
	for q in quests:
		if q.kind == kind and not q.done:
			q.have = maxi(q.have, n) if kind == "combo" else q.have + n
			q.have = mini(q.have, q.need)

## The next dungeon of the story, "" when all are done.
func next_dungeon() -> String:
	for d in S.PATH:
		if not cleared.has(d):
			return d
	return ""
func dungeon_lv(d: String, floor_ := 0) -> int:
	return S.DUN[d].lv + (2 * floor_ if d == "castle" else 0) + 12 * round_

# ---------------------------------------------------------------- keeping
const KEEP := ["crew", "cur", "lv", "exp", "gold", "stones", "potions", "items", "skill", "known", "books", "want", "want_n", "taught", "cheat", "cleared", "castle", "round_", "kills", "best_combo", "quests", "found", "set_", "pets", "pet", "pet_out", "next"]
func bundle() -> Dictionary:
	var d := {}
	for k in KEEP:
		d[k] = get(k)
	return {"v": 3, "d": d}

func save(path: String) -> void:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_var(bundle())
	f.close()
	DirAccess.rename_absolute(path + ".new", path) # a crash in the middle leaves the old one whole

func read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return unpack(FileAccess.open(path, FileAccess.READ).get_var())

func unpack(q) -> bool:
	if not (q is Dictionary and q.has("d") and q.d is Dictionary):
		return false
	var d: Dictionary = q.d
	for k in KEEP:
		if d.has(k) and typeof(d[k]) == typeof(get(k)):
			if k == "set_":
				for x in d[k]: if set_.has(x) and typeof(set_[x]) in [typeof(d[k][x]), TYPE_FLOAT if d[k][x] is int else -1]: set_[x] = d[k][x]
			else:
				set(k, d[k])
	if d.has("who") and not d.has("crew"): # a save from before there was a crew
		crew = [person(d.who, d.cls, "")]
		crew[0].worn = d.worn
		cur = 0
	known = known.filter(func(id): return id in Books.all())
	if int(q.get("v", 2)) < 3: # from the days when everybody began with sixteen skills: what was bought or trained stays
		for c in S.ORDER: known = known.filter(func(id): return not id in S.CLASS[c].pick or skill_lv(id) > 1)
		if d.get("taught", {}).has("start"): for x in ["skill", "hold", "super", "fly"]: taught[x] = true
		taught.erase("books")
	for id in books.keys(): if not id in Books.all() or not books[id] is int or books[id] < 1: books.erase(id)
	if not want in Books.all(): want = ""
	var ok := []
	for p in crew: # nothing strange may stop the game
		if not (p is Dictionary and p.has("who") and S.CLASS.has(p.get("cls", ""))): continue
		var whole := person(p.who, p.cls, "")
		whole.merge(p, true)
		if not p.has("arms"): _two_arms(whole, d.get("lv", 1))
		var L: Array = whole.arms if whole.arms is Array else []
		if L.size() != 2 or (L[0] == L[1] and L[0] != "fist") or not L.all(func(c): return S.CLASS.has(c)): whole.arms = [whole.cls, PAIR[whole.cls]]
		if not whole.cls in whole.arms: whole.cls = whole.arms[0]
		for k in ["cut", "fav"]:
			if not S.CLASS.has(whole[k]): whole[k] = whole.cls
		var m := {}
		for c in S.ALL:
			var had = whole.mast.get(c) if whole.mast is Dictionary else null
			if had is Dictionary: m[c] = {"lv": clampi(int(had.get("lv", 1)), 1, MASTER), "exp": maxi(0, int(had.get("exp", 0)))}
		whole.mast = m
		for c in S.ORDER: # what lies in the bag belongs to nobody
			if not c in whole.arms: whole.worn.erase(c)
		if whole.name == "": whole.name = preload("res://scripts/body/people.gd").NAMES.get(p.who, "ผู้กล้า")
		for c in whole.kits.keys():
			if not S.CLASS.has(c) or whole.kits[c].size() != 4: whole.kits.erase(c)
			else: whole.kits[c] = whole.kits[c].map(func(s): return s if s in known else "")
		whole.pas = whole.pas.map(func(s): return s if s in known else "") if whole.pas.size() == 3 else ["", "", ""]
		ok.append(whole)
	crew = ok if not ok.is_empty() else [person("kael", "tank", "เคล")]
	cur = clampi(cur, 0, crew.size() - 1)
	for t in items: # things from before there were options get theirs now
		if t is Dictionary and not t.has("opt"):
			var r := RandomNumberGenerator.new()
			r.seed = hash([t.id, t.pic])
			gift(t, r)
	var mine := {} # only what there is, and always the first one
	for k in Pets.ORDER:
		var had = pets.get(k)
		if had is Dictionary: mine[k] = {"lv": clampi(int(had.get("lv", 1)), 1, Pets.MAX), "exp": maxi(0, int(had.get("exp", 0)))}
	if not mine.has("wolf"): mine.wolf = {"lv": 1, "exp": 0}
	pets = mine
	if not pets.has(pet): pet = "wolf"
	back = []
	if d.get("nanos") is Dictionary: # the six machines are gone: what they had cost comes back
		var w := Nano.worth(d.nanos)
		gold += w[0]
		stones += w[1]
		if w[0] > 0: back = w
	for i in crew.size():
		whole_dress(i)
	return true
## A person from the days of the classes: the class becomes the weapon in the hand and the one he likes best, the best of his other weapons the second.
func _two_arms(p: Dictionary, level: int) -> void:
	var best := 0
	for c in S.ORDER:
		var t := by_id(p.worn.get(c, 0))
		if c != p.cls and power(t) > best:
			best = power(t)
			p.arms[1] = c
	if p.fly == "weapon": p.fly = "w_" + p.cls
	var l := clampi(level / 2, 1, 12)
	p.mast = {p.cls: {"lv": l, "exp": 0}} # he has fought for long

## The whole save as letters one can copy.
func code() -> String:
	var b := var_to_bytes(bundle())
	return "MB1" + "%08x" % (b.size()) + Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))
func take_code(s: String) -> bool:
	s = s.strip_edges().replace("\n", "").replace(" ", "")
	if not s.begins_with("MB1") or s.length() < 40:
		return false
	var n := s.substr(3, 8).hex_to_int()
	if n < 100 or n > 4000000:
		return false
	var b := Marshalls.base64_to_raw(s.substr(11)).decompress(n, FileAccess.COMPRESSION_DEFLATE)
	if b.size() != n:
		return false
	var fresh = get_script().new() # tried on another one first
	var q = bytes_to_var(b)
	if not fresh.unpack(q) or fresh.items.is_empty():
		return false
	return unpack(q)
