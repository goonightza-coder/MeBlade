extends RefCounted
## Everything that can be worn: what it is called, what it does, where it comes from.
## tier c = plain, r = rare, l = legend. Everything is paid for with gold: buying, strengthening up to +10, protection.
const R = preload("res://scripts/roster.gd")
const TIER := {"c": ["ธรรมดา", Color(0.80, 0.83, 0.88)], "r": ["หายาก", Color(0.47, 0.69, 1.0)], "l": ["ตำนาน", Color(1.0, 0.75, 0.35)]}
const STAT := {"atk": "พลังโจมตี +%s%%", "hp": "เลือด +%s%%", "def": "ป้องกัน +%s%%", "crit": "คริติคอล +%s%%", "cd": "ลดคูลดาวน์ %s%%", "walk": "ความเร็วเดิน +%s%%"}
const PERK := {"sunwave": "ปัดป้องแล้ว ดาบถัดไปปล่อยคลื่นแสง", "mirror": "กันด้วยโล่แล้วสะท้อนกลับ", "shade": "พุ่งแล้วทิ้งเงาล่อศัตรู", "shards": "เศษคริสตัลยิงศัตรูเอง", "ember": "ปล่อยดาบที่ง้างแล้วศัตรูติดไฟ", "ward": "โดนตีแรงแล้วมีโล่แสงคุ้มกัน", "flow": "ไม้ตายเติมเร็วขึ้น 25%", "phoenix": "ล้มแล้วลุกทันที 1 ครั้งต่อด่าน"}
const SLOTS := {"weapon": "อาวุธ", "outfit": "ชุด", "shield": "โล่", "ring": "แหวน", "neck": "สร้อย"}
const MAX_UP := 10
const PRICE := {"c": 5000, "r": 40000, "l": 250000}
const FORGE := {"c": 800, "r": 2500, "l": 7000}
const CHANCE := [100, 100, 100, 90, 80, 70, 55, 45, 35, 25]
const FALL := 6 # from here on a failure costs a level, unless it is protected
const START_GOLD := 100000000 # a trial version: money is not the point yet
## id -> [slot, class or "", tier, name, stats in per cent, perk]
const ITEM := {
	"tank_w_c": ["weapon", "tank", "c", "ดาบทหารยาม", {"atk": 4}, ""], "tank_w_r": ["weapon", "tank", "r", "ดาบอรุณ", {"atk": 7}, ""], "tank_w_l": ["weapon", "tank", "l", "ดาบปีกตะวัน", {"atk": 10}, "sunwave"],
	"tank_s_c": ["shield", "tank", "c", "โล่ไม้ขอบเหล็ก", {"def": 4}, ""], "tank_s_r": ["shield", "tank", "r", "โล่อรุณ", {"def": 7}, ""], "tank_s_l": ["shield", "tank", "l", "โล่ปีกตะวัน", {"def": 10}, "mirror"],
	"tank_o_c": ["outfit", "tank", "c", "ทหารยาม", {"hp": 4}, ""], "tank_o_r": ["outfit", "tank", "r", "อัศวินอรุณ", {"hp": 7, "def": 2}, ""], "tank_o_l": ["outfit", "tank", "l", "ผู้พิทักษ์ตะวัน", {"hp": 10, "def": 4}, ""],
	"swift_w_c": ["weapon", "swift", "c", "มีดสอดแนม", {"crit": 4}, ""], "swift_w_r": ["weapon", "swift", "r", "เขี้ยวราตรี", {"crit": 7}, ""], "swift_w_l": ["weapon", "swift", "l", "มีดจันทรา", {"crit": 10}, "shade"],
	"swift_o_c": ["outfit", "swift", "c", "นักสอดแนม", {"hp": 4}, ""], "swift_o_r": ["outfit", "swift", "r", "เงาราตรี", {"hp": 7, "walk": 2}, ""], "swift_o_l": ["outfit", "swift", "l", "จันทราไร้เสียง", {"hp": 10, "walk": 4}, ""],
	"mage_w_c": ["weapon", "mage", "c", "ไม้เท้ากิ่งโอ๊ก", {"cd": 4}, ""], "mage_w_r": ["weapon", "mage", "r", "ไม้เท้ากรงทอง", {"cd": 7}, ""], "mage_w_l": ["weapon", "mage", "l", "ไม้เท้าวงโคจร", {"cd": 10}, "shards"],
	"mage_o_c": ["outfit", "mage", "c", "ผู้ฝึกเวท", {"hp": 4}, ""], "mage_o_r": ["outfit", "mage", "r", "จอมเวทฟ้า", {"hp": 7, "atk": 2}, ""], "mage_o_l": ["outfit", "mage", "l", "ผู้ครองเมฆา", {"hp": 10, "atk": 4}, ""],
	"great_w_c": ["weapon", "great", "c", "ดาบเหล็กบิ่น", {"atk": 4}, ""], "great_w_r": ["weapon", "great", "r", "ดาบอักขระ", {"atk": 7}, ""], "great_w_l": ["weapon", "great", "l", "ดาบธารลาวา", {"atk": 10}, "ember"],
	"great_o_c": ["outfit", "great", "c", "นักรบเร่ร่อน", {"hp": 4}, ""], "great_o_r": ["outfit", "great", "r", "หัวหน้าเผ่า", {"hp": 7, "def": 2}, ""], "great_o_l": ["outfit", "great", "l", "ราชันลาวา", {"hp": 10, "def": 4}, ""],
	"ring1": ["ring", "", "c", "ตราทหาร", {"atk": 2}, ""], "ring2": ["ring", "", "c", "เถาวัลย์เงิน", {"hp": 2}, ""], "ring3": ["ring", "", "r", "ทับทิมเพลิง", {"atk": 3}, ""], "ring4": ["ring", "", "r", "ไพลินเหมันต์", {"cd": 3}, ""],
	"ring5": ["ring", "", "r", "อสรพิษทอง", {"crit": 3}, ""], "ring6": ["ring", "", "r", "เสี้ยวจันทร์", {"walk": 3}, ""], "ring7": ["ring", "", "l", "ปีกพิทักษ์", {"def": 4}, "ward"], "ring8": ["ring", "", "l", "เจ้าแห่งเมฆา", {"cd": 4}, "flow"],
	"neck1": ["neck", "", "c", "เหรียญป้อมปราการ", {"def": 2}, ""], "neck2": ["neck", "", "c", "เขี้ยวหมาป่า", {"atk": 2}, ""], "neck3": ["neck", "", "r", "หยดน้ำไพลิน", {"hp": 4}, ""], "neck4": ["neck", "", "r", "สุริยัน", {"atk": 4}, ""], "neck5": ["neck", "", "r", "จันทร์เสี้ยว", {"crit": 4}, ""], "neck6": ["neck", "", "l", "หัวใจเมฆา", {"hp": 5}, "phoenix"],
}

static func slots(cls: String) -> Array:
	return ["weapon", "outfit"] + (["shield"] if cls == "tank" else []) + ["ring", "neck"]

static func of(cls: String, slot: String) -> Array:
	return ITEM.keys().filter(func(i): return ITEM[i][0] == slot and ITEM[i][1] in ["", cls])

## What everyone owns on the first day: id -> level.
static func start() -> Dictionary:
	var o := {}
	for c in R.ORDER:
		for s in ["w", "o"] + (["s"] if c == "tank" else []):
			o["%s_%s_c" % [c, s]] = 0
	return o

static func start_worn(cls: String) -> Dictionary:
	return {"weapon": cls + "_w_c", "outfit": cls + "_o_c", "shield": "tank_s_c" if cls == "tank" else "", "ring": ["", ""], "neck": ""}

static func tier(id: String) -> String:
	return ITEM[id][2]

static func look(worn: Dictionary) -> Dictionary:
	var o := {}
	for s in ["weapon", "outfit", "shield"]:
		if worn.get(s, "") != "":
			o[s] = tier(worn[s])
	return o

static func value(v: float, up: int) -> float:
	return v * (1.0 + 0.2 * up)

static func num(x: float) -> String:
	return str(int(round(x))) if absf(x - round(x)) < 0.05 else "%.1f" % x

static func lines(id: String, up: int) -> Array:
	var o := []
	for s in ITEM[id][4]:
		o.append(STAT[s] % num(value(ITEM[id][4][s], up)))
	if ITEM[id][5] != "":
		o.append(PERK[ITEM[id][5]])
	return o

static func worn_list(worn: Dictionary) -> Array:
	var o := []
	for s in ["weapon", "outfit", "shield", "neck"]:
		if worn.get(s, "") != "":
			o.append(worn[s])
	for r in worn.get("ring", []):
		if r != "":
			o.append(r)
	return o

## Adds it all up: {"atk": per cent, ..., "perks": {name: true}}
static func total(worn: Dictionary, own: Dictionary) -> Dictionary:
	var o := {"atk": 0.0, "hp": 0.0, "def": 0.0, "crit": 0.0, "cd": 0.0, "walk": 0.0, "perks": {}}
	for id in worn_list(worn):
		for s in ITEM[id][4]:
			o[s] += value(ITEM[id][4][s], own.get(id, 0))
		if ITEM[id][5] != "":
			o.perks[ITEM[id][5]] = true
	return o

## One find after a win. Later stages and harder fights bring better things; the classes in the team are favoured.
static func roll(rng: RandomNumberGenerator, own: Dictionary, team: Array, stage: int, diff: int, foes: int) -> String:
	var luck := minf(stage * 0.012 + diff * 0.04 + (foes - 1) * 0.02, 0.32)
	var x := rng.randf()
	var t := "l" if x < 0.05 + luck * 0.45 else ("r" if x < 0.38 + luck else "c")
	for k in [t, "r", "c", "l"]:
		var bag := []
		for i in ITEM:
			if ITEM[i][2] == k:
				for n in (3 if ITEM[i][1] in team else (2 if ITEM[i][1] == "" else 1)) * (1 if own.has(i) else 2):
					bag.append(i)
		if not bag.is_empty():
			return bag[rng.randi() % bag.size()]
	return ""

## Puts a find into the bag. Returns 0 if it is new, else the gold paid for the spare one.
static func take(own: Dictionary, id: String) -> int:
	if own.has(id):
		return price(id) / 4
	own[id] = 0
	return 0

static func price(id: String) -> int:
	return PRICE[tier(id)]

static func forge_cost(id: String, up: int, safe: bool) -> int:
	return int(FORGE[tier(id)] * pow(up + 1, 1.6) / 100.0) * 100 * (2 if safe else 1)

static func forge_chance(up: int, luck: int, bonus := 0) -> int:
	return clampi(CHANCE[clampi(up, 0, 9)] + luck + bonus, 0, 100)

## One blow of the hammer. The caller has already paid.
static func forge(rng: RandomNumberGenerator, own: Dictionary, id: String, safe: bool, luck: int, bonus: int) -> bool:
	var up: int = own[id]
	if rng.randi_range(1, 100) <= forge_chance(up, luck, bonus):
		own[id] = mini(up + 1, MAX_UP)
		return true
	if up >= FALL and not safe:
		own[id] = up - 1
	return false

static func level_cost(lvl: int) -> int:
	return 5000 * lvl

static func reward(stage: int, foes: int, diff: int, won: bool) -> int:
	var x: float = (2000.0 + 800.0 * stage) * (0.6 + 0.4 * foes) * [0.7, 1.0, 1.4][diff]
	if stage % 5 == 0:
		x *= 2.5
	return int(x * (1.0 if won else 0.2) / 10.0) * 10

## What wearing `id` instead of `old` changes: [[stat, difference], ...]
static func diff(id: String, up: int, old: String, old_up: int) -> Array:
	var a := {}
	for s in ITEM[id][4]:
		a[s] = value(ITEM[id][4][s], up)
	if old != "":
		for s in ITEM[old][4]:
			a[s] = a.get(s, 0.0) - value(ITEM[old][4][s], old_up)
	var o := []
	for s in STAT:
		if absf(a.get(s, 0.0)) > 0.04:
			o.append([s, a[s]])
	return o

## The colour a strengthened weapon shines in, and how strongly.
static func shine(up: int) -> Array:
	if up >= 10:
		return [Color(1.0, 0.62, 0.16), 1.5]
	if up >= 7:
		return [Color(0.72, 0.30, 1.0), 0.7 + 0.2 * (up - 7)]
	if up >= 4:
		return [Color(0.28, 0.60, 1.0), 0.45 + 0.15 * (up - 4)]
	return [Color.BLACK, 0.0]

static func money(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
