extends RefCounted
## The nano weapons. Each is a weapon like any other: it lies in the bag, is worn in a weapon slot, cuts, and grows with every +.
## What it can do besides: one touch and it breaks into a thousand pieces that close round the body, a suit with wings and four skills of its own;
## and whoever flies while he holds one flies on its wings alone, in his own clothes.
## cls: the kind of weapon; gift: what one gets while it is in the hand [[what, hundredths, by every level], ...];
## from: the lord who may leave one, cost: what one costs; hard: how much of a blow comes through the suit; fly: speed, turning, climbing
const ORDER := ["rose", "flare", "demon", "volt"]
const NANO := {
	"rose": {"name": "ดาบปีกเทวทูต", "short": "เทวทูต", "title": "นางพญาเทวทูต", "txt": "สมดุลและฟื้นเลือด ยิงขนนกหาเป้าเอง", "cls": "tank", "col": [Color(1.0, 0.82, 0.92), Color(1.0, 0.16, 0.52)],
		"gift": [["regen", 0.5, 0.08], ["hp", 6.0, 1.2]], "from": "tale", "cost": 180000, "hard": 0.58, "fly": [20.0, 4.0, 17.0], "skills": ["n_rose1", "n_rose2", "n_rose3", "n_rose4"]},
	"flare": {"name": "ดาบมหาเพลิงจักรพรรดิ", "short": "จักรพรรดิ", "title": "จักรพรรดิเพลิง", "txt": "หนักและทนที่สุด ถล่มเป็นวงกว้าง", "cls": "great", "col": [Color(1.0, 0.80, 0.40), Color(1.0, 0.14, 0.04)],
		"gift": [["atk", 7.0, 1.4], ["brk", 8.0, 2.0]], "from": "desert", "cost": 260000, "hard": 0.50, "fly": [18.5, 3.6, 13.5], "skills": ["n_flare1", "n_flare2", "n_flare3", "n_flare4"]},
	"demon": {"name": "กระบี่เคียวมรกต", "short": "มรกต", "title": "อสูรมรกต", "txt": "ไล่ฟันทีละตัวและดูดเลือดคืน", "cls": "mage", "col": [Color(0.72, 1.0, 0.86), Color(0.0, 0.78, 0.44)],
		"gift": [["pow", 7.0, 1.4], ["leech", 1.0, 0.15]], "from": "forest", "cost": 220000, "hard": 0.62, "fly": [22.0, 4.6, 14.5], "skills": ["n_demon1", "n_demon2", "n_demon3", "n_demon4"]},
	"volt": {"name": "ดาบคู่อัสนี", "short": "อัสนี", "title": "อัสนีดาบคู่", "txt": "เร็วที่สุด พุ่งชนแล้วสายฟ้าโยงถึงกัน", "cls": "swift", "col": [Color(0.78, 0.92, 1.0), Color(0.26, 0.24, 1.0)],
		"gift": [["crit", 5.0, 0.7], ["walk", 6.0, 0.7]], "from": "station", "cost": 200000, "hard": 0.62, "fly": [26.0, 4.4, 17.0], "skills": ["n_volt1", "n_volt2", "n_volt3", "n_volt4"]}}
const MAX := 10
const DROP := 0.30
const REST := 20.0 # seconds until putting it on heals and strikes round oneself again
const PIC := "w_n_" # how the picture of such a weapon is called

## Which one a thing is, "" for everything else.
static func of(t: Dictionary) -> String:
	var p: String = t.get("pic", "")
	return p.substr(PIC.length()) if p.begins_with(PIC) and NANO.has(p.substr(PIC.length())) else ""
## The thing itself, without its options.
static func plain(kind: String, level: int) -> Dictionary:
	return {"id": 0, "slot": "weapon", "g": 4, "lv": level, "up": 0, "cls": NANO[kind].cls, "pic": PIC + kind}
## How well it knows its skills: +15 is the top.
static func level(t: Dictionary) -> int: return mini(MAX, 1 + int(t.get("up", 0) * 0.6))
static func gifts(kind: String, lv: int) -> Array:
	return NANO[kind].gift.map(func(q): return [q[0], q[1] + q[2] * (lv - 1)])
static func kind_of(id: String) -> String: return id.substr(2).rstrip("1234")
## How it carries one, in the words of flyer.gd.
static func ride(kind: String) -> Dictionary:
	var f: Array = NANO[kind].fly
	return {"name": "ปีก" + NANO[kind].short, "pose": "wing", "tip": 0.55, "speed": f[0], "turn": f[1], "climb": f[2], "held": true, "txt": "ออกมาแค่ปีก ถืออาวุธต่อได้"}

## What the six machines of 0.9 had cost, for saves from those days: core and every step of it, [gold, stones].
const OLD := {"aegis": 0, "shadow": 90000, "divine": 160000, "titan": 220000, "meteor": 280000, "nexus": 420000}
static func worth(had: Dictionary) -> Array:
	var o := [0, 0]
	for k in OLD:
		if not had.get(k) is Dictionary: continue
		o[0] += OLD[k]
		for l in range(1, clampi(int(had[k].get("lv", 1)), 1, 10)):
			o[0] += 3000 * l
			o[1] += 3 + 2 * l
	return o
