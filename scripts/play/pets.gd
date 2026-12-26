extends RefCounted
## The servants: beasts that can be called and sent away. While one is out it follows, fights by itself and carries its master over land and through the air.
## run, sky: metres a second on the ground and in the air; turn, climb: as in flyer.gd; far: strikes from a distance; hit: how hard a blow is, cut: seconds between two;
## gift: what the whole team gets while it is out [[what, hundredths, by every level of the bond], ...]; from: the lord who may leave a contract, cost: what one costs in the shop
const ORDER := ["wolf", "tiger", "horse", "qilin", "pega", "sphinx", "bird", "drag", "lava"]
const PET := {
	"wolf": {"name": "หมาป่าจันทร์เหมันต์", "short": "หมาป่า", "txt": "ไวที่สุดบนพื้น กัดแล้วศัตรูช้าลง", "col": [Color(0.72, 0.94, 1.0), Color(0.04, 0.42, 1.0)], "run": 14.0, "sky": 16.0, "turn": 4.6, "climb": 8.0, "far": 0.0, "hit": 1.0, "cut": 0.62, "gift": [["walk", 4.0, 0.4], ["crit", 2.0, 0.3]], "from": "", "cost": 0, "skills": ["sv_wolf1", "sv_wolf2"]},
	"tiger": {"name": "พยัคฆ์สายฟ้าสวรรค์", "short": "พยัคฆ์", "txt": "ตะปบแรงและเร็ว สายฟ้ากระโดดใส่ทั้งฝูง", "col": [Color(0.90, 0.80, 1.0), Color(0.42, 0.10, 1.0)], "run": 13.0, "sky": 16.0, "turn": 4.2, "climb": 8.0, "far": 0.0, "hit": 1.35, "cut": 0.70, "gift": [["atk", 5.0, 0.6], ["cdmg", 6.0, 1.0]], "from": "forest", "cost": 60000, "skills": ["sv_tiger1", "sv_tiger2"]},
	"horse": {"name": "อาชาวิญญาณยมโลก", "short": "อาชาวิญญาณ", "txt": "ควบทะลวงแถว ดูดเลือดคืนให้นาย", "col": [Color(0.66, 1.0, 0.62), Color(0.02, 0.66, 0.18)], "run": 14.5, "sky": 17.0, "turn": 3.6, "climb": 8.0, "far": 0.0, "hit": 1.25, "cut": 0.80, "gift": [["leech", 1.5, 0.15], ["hp", 5.0, 0.6]], "from": "tale", "cost": 60000, "skills": ["sv_horse1", "sv_horse2"]},
	"qilin": {"name": "กิเลนหยกมงคล", "short": "กิเลน", "txt": "คุ้มครองทั้งทีม ฟื้นเลือดและกันดาเมจ", "col": [Color(0.74, 1.0, 0.82), Color(0.02, 0.70, 0.40)], "run": 12.5, "sky": 16.0, "turn": 4.0, "climb": 10.0, "far": 0.0, "hit": 1.0, "cut": 0.80, "gift": [["def", 4.0, 0.4], ["regen", 0.25, 0.03]], "from": "station", "cost": 60000, "skills": ["sv_qilin1", "sv_qilin2"]},
	"pega": {"name": "เพกาซัสโอลิมปัส", "short": "เพกาซัส", "txt": "บินขึ้นเร็วที่สุด กีบเรียกฟ้าผ่า", "col": [Color(1.0, 0.95, 0.72), Color(0.16, 0.44, 1.0)], "run": 13.5, "sky": 21.0, "turn": 4.0, "climb": 14.0, "far": 9.0, "hit": 1.0, "cut": 0.85, "gift": [["cd", 3.0, 0.35], ["walk", 3.0, 0.3]], "from": "ice", "cost": 140000, "skills": ["sv_pega1", "sv_pega2"]},
	"sphinx": {"name": "ราชสีห์สุริยะติดปีก", "short": "ราชสีห์", "txt": "เนตรสุริยะกวาดสนาม ทรายดูดศัตรูมารวม", "col": [Color(1.0, 0.86, 0.40), Color(0.02, 0.66, 0.60)], "run": 12.0, "sky": 19.0, "turn": 3.8, "climb": 12.0, "far": 10.0, "hit": 1.1, "cut": 0.95, "gift": [["pow", 7.0, 0.8], ["boss", 4.0, 0.5]], "from": "desert", "cost": 140000, "skills": ["sv_sphinx1", "sv_sphinx2"]},
	"bird": {"name": "หงส์เพลิงนิรันดร์", "short": "หงส์เพลิง", "txt": "โฉบเผาทั้งวง ล้มแล้วชุบชีวิตให้", "col": [Color(1.0, 0.78, 0.28), Color(1.0, 0.16, 0.0)], "run": 11.0, "sky": 23.0, "turn": 4.6, "climb": 15.0, "far": 10.0, "hit": 1.05, "cut": 0.75, "gift": [["atk", 5.0, 0.6], ["regen", 0.20, 0.03]], "from": "castle", "cost": 260000, "skills": ["sv_bird1", "sv_bird2"]},
	"drag": {"name": "มังกรครามเมฆา", "short": "มังกรคราม", "txt": "เลื้อยเร็วที่สุดบนฟ้า ลมหายใจทะลุทั้งแถว", "col": [Color(0.64, 0.90, 1.0), Color(0.02, 0.26, 1.0)], "run": 12.0, "sky": 25.0, "turn": 3.6, "climb": 13.0, "far": 11.0, "hit": 1.25, "cut": 0.90, "gift": [["pow", 7.0, 0.8], ["crit", 3.0, 0.4]], "from": "sea", "cost": 260000, "skills": ["sv_drag1", "sv_drag2"]},
	"lava": {"name": "มังกรอเวจีหมื่นภพ", "short": "มังกรอเวจี", "txt": "หนักและแรงที่สุด เรียกอุกกาบาตลงสนาม", "col": [Color(1.0, 0.62, 0.16), Color(1.0, 0.08, 0.0)], "run": 11.5, "sky": 20.0, "turn": 3.0, "climb": 11.0, "far": 9.0, "hit": 1.7, "cut": 1.10, "gift": [["atk", 7.0, 0.8], ["boss", 6.0, 0.6]], "from": "throne", "cost": 400000, "skills": ["sv_lava1", "sv_lava2"]}}
const MAX := 10 # levels of the bond
const DROP := 0.30 # how often a lord leaves the contract of the beast of its place

static func need(lv: int) -> int: return 40 + 35 * lv * lv
## What one level costs when one does not want to wait: [gold, stones]
static func feed(lv: int) -> Array: return [1500 * lv, 2 + lv]
static func gifts(kind: String, lv: int) -> Array:
	return PET[kind].gift.map(func(q): return [q[0], q[1] + q[2] * (lv - 1)])
## The part of its master's strength it fights with.
static func share(lv: int) -> float: return 0.70 + 0.07 * (lv - 1)
## The numbers of a "class", so that the rules of the fight can use it like a hero.
static func klass(kind: String) -> Dictionary:
	var p: Dictionary = PET[kind]
	return {"name": p.name, "col": p.col[1].lerp(p.col[0], 0.45), "hp": 100.0, "atk": 8.0, "cut": p.cut, "hit": 0.22, "reach": p.far if p.far > 0.0 else 2.9, "far": p.far > 0.0, "dashes": 1, "dash_cd": 2.0, "chain": ["rtl", "ltr", "down"], "mult": [p.hit, p.hit, p.hit * 1.6], "pick": p.skills}
## How it carries somebody, in the words of flyer.gd.
static func ride(kind: String) -> Dictionary:
	var p: Dictionary = PET[kind]
	return {"name": "ขี่" + p.short, "pose": "mount", "tip": 0.0, "speed": p.sky, "turn": p.turn, "climb": p.climb, "run": p.run, "beast": kind}
