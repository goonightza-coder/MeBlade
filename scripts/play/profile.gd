extends RefCounted
## Everything that belongs to the player and is kept: level, gold, things, skills, what has been done. Knows no scene.
const S = preload("res://scripts/play/skills.gd")
const GRADE := ["c", "r", "l", "n", "g"]
const GNAME := ["ธรรมดา", "หายาก", "ตำนาน", "อภินิหาร", "เทพ"]
const GCOL := [Color(0.72, 0.76, 0.84), Color(0.42, 0.68, 1.0), Color(1.0, 0.74, 0.30), Color(0.82, 0.45, 1.0), Color(1.0, 0.36, 0.30)]
const SLOT := ["weapon", "armor", "ring", "neck"]
const SNAME := {"weapon": "อาวุธ", "armor": "ชุด", "ring": "แหวน", "neck": "สร้อย"}
const MAX_LV := 60
const MAX_UP := 15
## the first and the second thing a slot gives, in hundredths, by grade; each grows with the level of the piece and with every +
const GIVE := {"weapon": ["atk", [10, 20, 34, 52, 74], "", []], "armor": ["hp", [10, 20, 34, 52, 74], "def", [3, 5, 8, 11, 15]], "ring": ["crit", [3, 5, 8, 11, 15], "atk", [4, 7, 11, 16, 22]], "neck": ["cd", [2, 4, 6, 9, 12], "hp", [5, 9, 14, 20, 28]]}
const WORD := {"atk": "พลังโจมตี", "hp": "เลือด", "def": "ป้องกัน", "crit": "คริติคอล", "cd": "ลดคูลดาวน์"}
const NAMES := {
	"tank": ["ดาบทหารยาม", "ดาบอรุณ", "ดาบปีกตะวัน", "ดาบมังกรหยก", "ค้อนอสนีบาต"], "swift": ["มีดสอดแนม", "เขี้ยวราตรี", "มีดจันทรา", "มีดจิ้งจอกเพลิง", "ดาบเคียวสุริยคราส"],
	"mage": ["ไม้เท้ากิ่งโอ๊ก", "ไม้เท้ากรงทอง", "ไม้เท้าวงโคจร", "ไม้เท้าราตรีดารา", "เคียวเก็บวิญญาณ"], "great": ["ดาบเหล็กบิ่น", "ดาบอักขระ", "ดาบธารลาวา", "ดาบใหญ่อสนี", "ตรีศูลเจ้าสมุทร"],
	"armor": ["โค้ตฮันเตอร์ฝึกหัด", "โค้ตฮันเตอร์", "โค้ตขอบทองคำ", "โค้ตแสงอภินิหาร", "โค้ตเพลิงเทพ"]}
const RINGS := [["ring1", "ring2"], ["ring3", "ring4", "ring5", "ring6"], ["ring7", "ring8"], ["ring9", "ring10"], ["ring_raven", "ring_scarab"]]
const NECKS := [["neck1", "neck2"], ["neck3", "neck4", "neck5"], ["neck6"], ["neck7", "neck8"], ["neck_ra", "neck_skull"]]
const INAME := {"ring1": "แหวนตราทหาร", "ring2": "แหวนเถาวัลย์เงิน", "ring3": "แหวนทับทิมเพลิง", "ring4": "แหวนไพลินเหมันต์", "ring5": "แหวนอสรพิษทอง", "ring6": "แหวนเสี้ยวจันทร์", "ring7": "แหวนปีกพิทักษ์", "ring8": "แหวนเจ้าเมฆา", "ring9": "แหวนมังกรหยก", "ring10": "แหวนแก่นอสนี", "ring_raven": "แหวนอีการาตรี", "ring_scarab": "แหวนด้วงทอง",
	"neck1": "สร้อยเหรียญป้อม", "neck2": "สร้อยเขี้ยวหมาป่า", "neck3": "สร้อยหยดไพลิน", "neck4": "สร้อยสุริยัน", "neck5": "สร้อยจันทร์เสี้ยว", "neck6": "สร้อยดวงใจป่า", "neck7": "สร้อยหน้ากากจิ้งจอก", "neck8": "สร้อยสายดารา", "neck_ra": "สร้อยเนตรสุริยะ", "neck_skull": "สร้อยหัวกะโหลก"}
const CHANCE := [100, 100, 100, 100, 95, 90, 80, 70, 60, 50, 42, 35, 28, 22, 16]
const BAG := 120

var who := "kael"
var cls := "tank"
var lv := 1
var exp := 0
var gold := 500000 # a trial version: money is not the point yet
var stones := 300
var potions := 10
var items: Array = [] # {id, slot, g, lv, up, cls, pic}
var worn := {"armor": 0, "ring": 0, "neck": 0, "tank": 0, "swift": 0, "mage": 0, "great": 0} # slot or class -> id of the thing
var skill := {} # id -> level
var cleared := {} # dungeon -> how often
var castle := 0 # floors that stand open
var round_ := 0 # how often the last lord has fallen
var kills := 0
var best_combo := 0
var quests: Array = [] # {kind, what, need, have, done}
var found := {}
var set_ := {"quality": 1, "music": 0.7, "sound": 0.8, "look": 1.0, "shake": 1.0}
var next := 1

func _init() -> void:
	for c in S.ORDER:
		wear(add(thing("weapon", 0, 1, c)))
	wear(add(thing("armor", 0, 1)))
	new_quests()

# ---------------------------------------------------------------- things
func thing(slot: String, g: int, level: int, c := "", rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng if rng else RandomNumberGenerator.new()
	var o := {"id": 0, "slot": slot, "g": g, "lv": level, "up": 0, "cls": c if slot == "weapon" else "", "pic": ""}
	match slot:
		"weapon": o.pic = "%s_w_%s" % [c, GRADE[g]]
		"armor": o.pic = "coat_%s" % GRADE[g]
		"ring": o.pic = RINGS[g][r.randi() % RINGS[g].size()]
		"neck": o.pic = NECKS[g][r.randi() % NECKS[g].size()]
	return o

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
	var n: String = NAMES[t.cls][t.g] if t.slot == "weapon" else (NAMES.armor[t.g] if t.slot == "armor" else INAME[t.pic])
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

static func power(t: Dictionary) -> int:
	if t.is_empty():
		return 0
	var s := 0.0
	for q in gives(t):
		s += q[1] * {"atk": 10.0, "hp": 8.0, "def": 14.0, "crit": 16.0, "cd": 16.0}[q[0]]
	return roundi(s)

func key_of(t: Dictionary) -> String:
	return t.cls if t.slot == "weapon" else t.slot
func on(t: Dictionary) -> bool:
	return worn.get(key_of(t), 0) == t.id
func wear(t: Dictionary) -> void:
	worn[key_of(t)] = t.id
func worn_in(slot: String, c := "") -> Dictionary:
	return by_id(worn.get((c if c != "" else cls) if slot == "weapon" else slot, 0))

## All that is worn and learnt, for one class.
func stats(c: String) -> Dictionary:
	var o := {"atk": 0.0, "hp": 0.0, "def": 0.0, "crit": 12.0, "cd": 0.0}
	for s in SLOT:
		var t := worn_in(s, c)
		if not t.is_empty():
			for q in gives(t):
				o[q[0]] += q[1]
	var k: Dictionary = S.CLASS[c]
	var grow := pow(1.09, lv - 1)
	return {"lv": lv, "atk": k.atk * grow * (1.0 + o.atk / 100.0), "hp": k.hp * grow * (1.0 + o.hp / 100.0), "def": minf(o.def, 60.0), "crit": minf(o.crit, 70.0), "cd": minf(o.cd, 40.0), "skill": skill}

func fight_power() -> int:
	var s := stats(cls)
	return roundi(s.atk * 12.0 + s.hp * 0.9 + s.crit * 4.0 + s.def * 6.0 + s.cd * 5.0)

func price(t: Dictionary) -> int:
	return int([400, 2500, 15000, 60000, 200000][t.g] * (1.0 + 0.08 * t.lv) * (1.0 + 0.25 * t.up))
func sell(t: Dictionary) -> int:
	if on(t):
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
func skill_cost(id: String) -> int:
	return 1500 * skill_lv(id) * skill_lv(id)
func train(id: String) -> bool:
	if skill_lv(id) >= 10 or gold < skill_cost(id):
		return false
	gold -= skill_cost(id)
	skill[id] = skill_lv(id) + 1
	return true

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
const KEEP := ["who", "cls", "lv", "exp", "gold", "stones", "potions", "items", "worn", "skill", "cleared", "castle", "round_", "kills", "best_combo", "quests", "found", "set_", "next"]
func save(path: String) -> void:
	var d := {}
	for k in KEEP:
		d[k] = get(k)
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"v": 1, "d": d})
	f.close()
	DirAccess.rename_absolute(path + ".new", path) # a crash in the middle leaves the old one whole

func read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var q = FileAccess.open(path, FileAccess.READ).get_var()
	if not (q is Dictionary and q.has("d")):
		return false
	for k in KEEP:
		if q.d.has(k) and typeof(q.d[k]) == typeof(get(k)):
			if q.d[k] is Dictionary and k in ["worn", "set_"]:
				get(k).merge(q.d[k], true)
			else:
				set(k, q.d[k])
	if not S.CLASS.has(cls):
		cls = "tank"
	return true
