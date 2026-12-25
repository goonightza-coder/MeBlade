extends RefCounted
## Everything that can be worn: what it is called, what it does, where it comes from.
## tier c = plain, r = rare, l = legend. Everything is paid for with gold: buying, strengthening up to +10, protection.
const R = preload("res://scripts/roster.gd")
const TIER := {"c": ["ธรรมดา", Color(0.80, 0.83, 0.88)], "r": ["หายาก", Color(0.47, 0.69, 1.0)], "l": ["ตำนาน", Color(1.0, 0.75, 0.35)], "n": ["อภินิหาร", Color(0.80, 0.45, 1.0)], "g": ["ของเทพ", Color(1.0, 0.42, 0.30)]}
const STAT := {"atk": "พลังโจมตี +%s%%", "hp": "เลือด +%s%%", "def": "ป้องกัน +%s%%", "crit": "คริติคอล +%s%%", "cd": "ลดคูลดาวน์ %s%%", "walk": "ความเร็วเดิน +%s%%", "pow": "แรงสกิล +%s%%"}
const PERK := {"sunwave": "ปัดป้องแล้ว ดาบถัดไปปล่อยคลื่นแสง", "mirror": "กันด้วยโล่แล้วสะท้อนกลับ", "shade": "พุ่งแล้วทิ้งเงาล่อศัตรู", "shards": "เศษคริสตัลยิงศัตรูเอง", "ember": "ปล่อยดาบที่ง้างแล้วศัตรูติดไฟ", "ward": "โดนตีแรงแล้วมีโล่แสงคุ้มกัน", "flow": "ไม้ตายเติมเร็วขึ้น 25%", "phoenix": "ล้มแล้วลุกทันที 1 ครั้งต่อด่าน",
	"dragon": "ฟันโดนครบ 5 ครั้ง มังกรพุ่งใส่ศัตรู", "scales": "กันสำเร็จแล้วเกล็ดกระจายรอบตัว", "foxfire": "ฟันแล้วศัตรูติดไฟ", "starfall": "ยิงโดนครบ 5 ครั้ง ดาวตกใส่ศัตรู", "thunder": "ปล่อยดาบที่ง้างแล้วฟ้าผ่าซ้ำ", "jadeskin": "เลือดน้อยกว่า 35% ป้องกัน +30%", "arcing": "คริติคอลแล้วฟ้าผ่าตัวข้างๆ", "foxstep": "พุ่งหลบแล้วศัตรูใกล้ๆ ติดไฟ", "starheal": "ใช้ไม้ตายแล้วฟื้นเลือด 15%", "breath": "ฟื้นเลือด 1% ทุก 3 วินาที", "shock": "พุ่งหลบแล้วช็อตศัตรูใกล้ๆ", "orbit": "ดาวหมุนรอบตัว กันกระสุนทุก 8 วินาที"}
const SLOTS := {"weapon": "อาวุธ", "outfit": "ชุด", "shield": "โล่", "ring": "แหวน", "neck": "สร้อย", "ear": "ต่างหู", "brace": "กำไล"}
const MAX_UP := 10
const PRICE := {"c": 5000, "r": 40000, "l": 250000, "n": 600000, "g": 1500000}
const FORGE := {"c": 800, "r": 2500, "l": 7000, "n": 12000, "g": 20000}
const CHANCE := [100, 100, 100, 90, 80, 70, 55, 45, 35, 25]
const FALL := 6 # from here on a failure costs a level, unless it is protected
const START_GOLD := 100000000 # a trial version: money is not the point yet
## id -> [slot, class or "", tier, name, stats in per cent, perk]
const ITEM := {
	"tank_w_c": ["weapon", "tank", "c", "ดาบทหารยาม", {"atk": 4}, ""], "tank_w_r": ["weapon", "tank", "r", "ดาบอรุณ", {"atk": 7}, ""], "tank_w_l": ["weapon", "tank", "l", "ดาบปีกตะวัน", {"atk": 10}, "sunwave"],
	"tank_s_c": ["shield", "", "c", "โล่ไม้ขอบเหล็ก", {"def": 4}, ""], "tank_s_r": ["shield", "", "r", "โล่อรุณ", {"def": 7}, ""], "tank_s_l": ["shield", "", "l", "โล่ปีกตะวัน", {"def": 10}, "mirror"],
	"tank_o_c": ["outfit", "", "c", "ทหารยาม", {"hp": 4}, ""], "tank_o_r": ["outfit", "", "r", "อัศวินอรุณ", {"hp": 7, "def": 2}, ""], "tank_o_l": ["outfit", "", "l", "ผู้พิทักษ์ตะวัน", {"hp": 10, "def": 4}, ""],
	"swift_w_c": ["weapon", "swift", "c", "มีดสอดแนม", {"crit": 4}, ""], "swift_w_r": ["weapon", "swift", "r", "เขี้ยวราตรี", {"crit": 7}, ""], "swift_w_l": ["weapon", "swift", "l", "มีดจันทรา", {"crit": 10}, "shade"],
	"swift_o_c": ["outfit", "", "c", "นักสอดแนม", {"hp": 4}, ""], "swift_o_r": ["outfit", "", "r", "เงาราตรี", {"hp": 7, "walk": 2}, ""], "swift_o_l": ["outfit", "", "l", "จันทราไร้เสียง", {"hp": 10, "walk": 4}, ""],
	"mage_w_c": ["weapon", "mage", "c", "ไม้เท้ากิ่งโอ๊ก", {"cd": 4}, ""], "mage_w_r": ["weapon", "mage", "r", "ไม้เท้ากรงทอง", {"cd": 7}, ""], "mage_w_l": ["weapon", "mage", "l", "ไม้เท้าวงโคจร", {"cd": 10}, "shards"],
	"mage_o_c": ["outfit", "", "c", "ผู้ฝึกเวท", {"hp": 4}, ""], "mage_o_r": ["outfit", "", "r", "จอมเวทฟ้า", {"hp": 7, "atk": 2}, ""], "mage_o_l": ["outfit", "", "l", "ผู้ครองเมฆา", {"hp": 10, "atk": 4}, ""],
	"great_w_c": ["weapon", "great", "c", "ดาบเหล็กบิ่น", {"atk": 4}, ""], "great_w_r": ["weapon", "great", "r", "ดาบอักขระ", {"atk": 7}, ""], "great_w_l": ["weapon", "great", "l", "ดาบธารลาวา", {"atk": 10}, "ember"],
	"great_o_c": ["outfit", "", "c", "นักรบเร่ร่อน", {"hp": 4}, ""], "great_o_r": ["outfit", "", "r", "หัวหน้าเผ่า", {"hp": 7, "def": 2}, ""], "great_o_l": ["outfit", "", "l", "ราชันลาวา", {"hp": 10, "def": 4}, ""],
	"ring1": ["ring", "", "c", "ตราทหาร", {"atk": 2}, ""], "ring2": ["ring", "", "c", "เถาวัลย์เงิน", {"hp": 2}, ""], "ring3": ["ring", "", "r", "ทับทิมเพลิง", {"atk": 3}, ""], "ring4": ["ring", "", "r", "ไพลินเหมันต์", {"cd": 3}, ""],
	"ring5": ["ring", "", "r", "อสรพิษทอง", {"crit": 3}, ""], "ring6": ["ring", "", "r", "เสี้ยวจันทร์", {"walk": 3}, ""], "ring7": ["ring", "", "l", "ปีกพิทักษ์", {"def": 4}, "ward"], "ring8": ["ring", "", "l", "เจ้าแห่งเมฆา", {"cd": 4}, "flow"],
	"neck1": ["neck", "", "c", "เหรียญป้อมปราการ", {"def": 2}, ""], "neck2": ["neck", "", "c", "เขี้ยวหมาป่า", {"atk": 2}, ""], "neck3": ["neck", "", "r", "หยดน้ำไพลิน", {"hp": 4}, ""], "neck4": ["neck", "", "r", "สุริยัน", {"atk": 4}, ""], "neck5": ["neck", "", "r", "จันทร์เสี้ยว", {"crit": 4}, ""], "neck6": ["neck", "", "l", "หัวใจเมฆา", {"hp": 5}, "phoenix"],
	"tank_w_n": ["weapon", "tank", "n", "ดาบมังกรหยก", {"atk": 13}, "dragon"], "tank_s_n": ["shield", "", "n", "โล่เกล็ดมังกร", {"def": 13}, "scales"], "tank_o_n": ["outfit", "", "n", "ชุดมังกรหยก", {"hp": 13, "def": 5}, ""],
	"swift_w_n": ["weapon", "swift", "n", "มีดจิ้งจอกเพลิง", {"crit": 13}, "foxfire"], "swift_o_n": ["outfit", "", "n", "ชุดจิ้งจอกเพลิง", {"hp": 11, "walk": 6}, ""],
	"mage_w_n": ["weapon", "mage", "n", "ไม้เท้าราตรีดารา", {"pow": 14, "cd": 6}, "starfall"], "mage_o_n": ["outfit", "", "n", "ชุดราตรีดารา", {"hp": 10, "pow": 8}, ""],
	"great_w_n": ["weapon", "great", "n", "ดาบใหญ่อัสนี", {"atk": 13}, "thunder"], "great_o_n": ["outfit", "", "n", "ชุดอัสนีบาต", {"hp": 14, "atk": 4}, ""],
	"ring9": ["ring", "", "n", "แหวนมังกรหยก", {"def": 5}, "jadeskin"], "ring10": ["ring", "", "n", "แหวนแก่นอัสนี", {"crit": 5}, "arcing"], "neck7": ["neck", "", "n", "สร้อยหน้ากากจิ้งจอก", {"atk": 5}, "foxstep"], "neck8": ["neck", "", "n", "สร้อยสายดารา", {"pow": 6}, "starheal"],
	"ear1": ["ear", "", "n", "ต่างหูหยก", {"hp": 5}, "breath"], "ear2": ["ear", "", "n", "ต่างหูสายฟ้า", {"crit": 4}, "shock"], "brace1": ["brace", "", "n", "กำไลดาราล้อม", {"cd": 4}, "orbit"],
	"spear_z": ["weapon", "tank", "g", "หอกสายฟ้าซุส", {"atk": 16, "def": 6}, ""], "trident": ["weapon", "great", "g", "ตรีศูลโพไซดอน", {"atk": 14, "hp": 8}, ""], "khopesh": ["weapon", "swift", "g", "ดาบเคียวอนูบิส", {"crit": 15, "atk": 4}, ""],
	"gungnir": ["weapon", "great", "g", "หอกกุงเนียร์", {"atk": 17}, ""], "hammer": ["weapon", "tank", "g", "ค้อนธอร์", {"atk": 17}, ""], "scythe": ["weapon", "mage", "g", "เคียวเก็บวิญญาณ", {"pow": 16, "cd": 6}, ""],
	"neck_ra": ["neck", "", "g", "สร้อยเนตรรา", {"pow": 10}, ""], "neck_skull": ["neck", "", "g", "สร้อยหัวกะโหลก", {"atk": 7}, ""], "ring_scarab": ["ring", "", "g", "แหวนด้วงทอง", {"hp": 8}, ""], "ring_raven": ["ring", "", "g", "แหวนอีกาโอดิน", {"crit": 7}, ""],
	"brace_hermes": ["brace", "", "g", "กำไลปีกเฮอร์มีส", {"walk": 8}, ""], "ear_soul": ["ear", "", "g", "ต่างหูตะเกียงวิญญาณ", {"cd": 7}, ""],
}
## god things: whose, what they turn into (part of the figure -> which one), the skills they lend, what the part is called
const RELIC := {
	"spear_z": ["zeus", {"outfit": "zeus", "crown": "zeus", "back": "zeus"}, ["g_storm", "g_spear"], "เกราะโอลิมปัสและปีกสายฟ้า"], "trident": ["zeus", {"outfit": "sea", "crown": "sea", "back": "sea"}, ["g_tide", "g_whirl"], "เกราะเจ้าสมุทรและครีบวารี"],
	"khopesh": ["ra", {"outfit": "anubis", "crown": "anubis", "back": "isis"}, ["g_sand", "g_scale"], "เกราะสุสานทองและปีกฟาโรห์"], "gungnir": ["odin", {"outfit": "odin", "crown": "odin", "back": "raven"}, ["g_gung", "g_rune"], "เกราะราชาแห่งเหนือและปีกอีกา"],
	"hammer": ["odin", {"outfit": "storm", "crown": "storm", "back": "storm"}, ["g_smash", "g_roar"], "เกราะเจ้าสายฟ้าและปีกอัสนี"], "scythe": ["necro", {"outfit": "necro", "crown": "skull", "back": "bone", "souls": "necro"}, ["g_dead", "g_reap"], "ชุดซี่โครงและปีกกระดูก"],
	"neck_ra": ["ra", {"crown": "ra"}, ["g_sun"], "มงกุฎสุริยะ"], "neck_skull": ["necro", {"crown": "skull"}, ["g_fear"], "มงกุฎกระดูก"], "ring_scarab": ["ra", {"back": "isis"}, ["g_scarab"], "ปีกฟาโรห์"], "ring_raven": ["odin", {"back": "raven"}, ["g_raven"], "ปีกอีกา"],
	"brace_hermes": ["zeus", {"arms": "hermes"}, ["g_dash"], "ปีกที่แขน"], "ear_soul": ["necro", {"souls": "necro"}, ["g_ghost"], "วิญญาณลอยรอบตัว"]}

## What a weapon makes of its bearer.
static func cls(worn: Dictionary) -> String:
	return ITEM[worn.weapon][1]

static func slots(worn: Dictionary) -> Array:
	return ["weapon"] + (["shield"] if cls(worn) == "tank" and worn.weapon != "spear_z" else []) + ["outfit", "neck", "ring", "ear", "brace"]

static func of(slot: String) -> Array:
	return ITEM.keys().filter(func(i): return ITEM[i][0] == slot)

## What everyone owns on the first day: id -> level.
static func start() -> Dictionary:
	var o := {}
	for c in R.ORDER:
		for s in ["w", "o"] + (["s"] if c == "tank" else []):
			o["%s_%s_c" % [c, s]] = 0
	return o

static func start_worn(c: String) -> Dictionary:
	return {"weapon": c + "_w_c", "outfit": c + "_o_c", "shield": "tank_s_c", "ring": ["", ""], "neck": "", "ear": "", "brace": ""}

static func tier(id: String) -> String:
	return ITEM[id][2]

## The mesh of a weapon or shield, the outfit's place in the wardrobe.
static func mesh(id: String) -> String:
	if RELIC.has(id):
		return "w_" + id
	var c := id.get_slice("_", 0)
	return "w_%s_%s" % [{"tank": "sword", "swift": "dagger", "mage": "staff", "great": "great"}[c] if ITEM[id][0] == "weapon" else "shield", tier(id)]

static func look(worn: Dictionary) -> Dictionary:
	var c := cls(worn)
	var o: String = worn.outfit
	return {"cls": c, "weapon": mesh(worn.weapon), "outfit": o.get_slice("_", 0) + "_" + tier(o), "shield": "w_shield_z" if worn.weapon == "spear_z" else (mesh(worn.shield) if c == "tank" and worn.shield != "" else "")}

## The shape the god things give: jewels take their own part over from the weapon.
static func shape(worn: Dictionary) -> Dictionary:
	var o := {}
	for id in relics(worn):
		o.merge(RELIC[id][1], true)
	return o

static func relics(worn: Dictionary) -> Array:
	return worn_list(worn).filter(func(i): return RELIC.has(i))

static func lent(worn: Dictionary) -> Array:
	var o := []
	for id in relics(worn):
		for s in RELIC[id][2]:
			if not s in o:
				o.append(s)
	return o

## Which thing lends a skill, "" when nobody does.
static func lender(skill: String) -> String:
	for id in RELIC:
		if skill in RELIC[id][2]:
			return id
	return ""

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
	for s in ["weapon", "outfit", "shield", "neck", "ear", "brace"]:
		if s == "shield" and (cls(worn) != "tank" or worn.weapon == "spear_z"):
			continue
		if worn.get(s, "") != "":
			o.append(worn[s])
	for r in worn.get("ring", []):
		if r != "":
			o.append(r)
	return o

## Adds it all up: {"atk": per cent, ..., "perks": {name: true}}
static func total(worn: Dictionary, own: Dictionary) -> Dictionary:
	var o := {"atk": 0.0, "hp": 0.0, "def": 0.0, "crit": 0.0, "cd": 0.0, "walk": 0.0, "pow": 0.0, "regen": 0.0, "gold": 0.0, "dash": 0.0, "perks": {}}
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
	var t := "g" if x < luck * 0.10 else ("n" if x < 0.02 + luck * 0.25 else ("l" if x < 0.06 + luck * 0.6 else ("r" if x < 0.38 + luck else "c")))
	for k in [t, "r", "c", "l", "n", "g"]:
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

# ---------------------------------------------------------------- the person
const ATTR := {"str": ["พลัง", "ตีแรงขึ้น 2%"], "vit": ["กาย", "เลือด +2.5% ป้องกัน +0.3%"], "agi": ["ว่องไว", "คริติคอล +0.6% เดิน +0.5%"], "int": ["ปัญญา", "แรงสกิล +2% คูลดาวน์ -0.4%"], "luk": ["โชค", "เงิน +1.5% คริติคอล +0.2%"]}
const ATTR_LVL := 3 # points per level

static func person(cls_: String, who: String, name_: String) -> Dictionary:
	return {"name": name_, "who": who, "hc": -1, "iris": -1, "skin": -1, "m": {}, "tall": 0.0, "wide": 0.0, "lvl": 1, "xp": 0, "pts": 0, "st": {"str": 0, "vit": 0, "agi": 0, "int": 0, "luk": 0}, "worn": start_worn(cls_), "kit": R.CLASS[cls_].pick.duplicate(), "gkit": ["", "", "", ""], "pas": ["", ""]}

## Things, attributes and carried skills together.
static func sum(p: Dictionary, own: Dictionary, book: Dictionary) -> Dictionary:
	var o := total(p.worn, own)
	var a: Dictionary = p.st
	o.atk += a.str * 2.0
	o.hp += a.vit * 2.5
	o.def += a.vit * 0.3
	o.crit += a.agi * 0.6 + a.luk * 0.2
	o.walk += a.agi * 0.5
	o.pow += a.int * 2.0
	o.cd += a.int * 0.4
	o.gold += a.luk * 1.5
	for s in p.pas:
		if s != "":
			var q: Array = R.SKILL[s].stat
			o[q[0]] += q[1] * maxi(1, book.get(s, 1))
	if o.perks.has("breath"):
		o.regen += 0.33
	return o

## One number for how strong someone is.
static func power(p: Dictionary, own: Dictionary, book: Dictionary) -> int:
	var t := sum(p, own, book)
	var k: Dictionary = R.CLASS[cls(p.worn)]
	var l: float = 1.0 + 0.13 * (p.lvl - 1)
	var n := 0
	for s in p.kit:
		n += book.get(s, 1)
	return int(10.0 * l * (k.hp * 0.5 * (1.0 + t.hp * 0.01) * (1.0 + t.def * 0.01) + k.atk * 5.0 * (1.0 + t.atk * 0.01) * (1.0 + t.crit * 0.007) * (1.0 + t.pow * 0.004 + t.cd * 0.004)) * (1.0 + 0.02 * n + 0.10 * relics(p.worn).size()) / 10.0)

static func attr_auto(c: String) -> Array:
	return {"tank": ["vit", "str", "vit"], "swift": ["agi", "str", "agi"], "mage": ["int", "vit", "int"], "great": ["str", "vit", "str"]}[c]

static func attr_name(k: String) -> String:
	return ATTR[k][0]
