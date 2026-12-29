extends RefCounted
const Nano = preload("res://scripts/play/nano.gd")
## What makes good things good: the options and powers they carry, the skills of the weapons, the twelve sets and what they give when 2, 4 or 6 pieces are worn.
## To add a set: a line in SET, its pieces in PIECE, its models in tools/art/arms, its skills in skills.gd (w_...) and how they look in scripts/fx/arms.gd.

# ---------------------------------------------------------------- options
## how many options a thing has by its grade
const OPTS := [1, 2, 3, 4, 5]
## what an option can be: name, hundredths by grade (the best roll)
const OPT := {"atk": ["พลังโจมตี", [2.0, 3.0, 4.5, 6.0, 8.0]], "hp": ["เลือด", [4.0, 6.0, 9.0, 12.0, 16.0]], "def": ["ป้องกัน", [1.0, 1.5, 2.0, 2.6, 3.4]], "crit": ["คริติคอล", [0.8, 1.2, 1.7, 2.2, 2.8]], "cdmg": ["ดาเมจคริติคอล", [4.0, 6.0, 9.0, 12.0, 16.0]],
	"cd": ["ลดคูลดาวน์", [0.8, 1.2, 1.7, 2.3, 3.0]], "pow": ["พลังสกิล", [2.0, 3.0, 4.5, 6.0, 8.0]], "boss": ["ดาเมจใส่บอส", [2.0, 3.0, 4.5, 6.0, 8.0]], "leech": ["ดูดเลือด", [0.4, 0.6, 0.9, 1.2, 1.6]], "gauge": ["เกจเต็มไว", [2.0, 3.0, 4.5, 6.0, 8.0]],
	"brk": ["ทำบอสเสียหลัก", [5.0, 8.0, 12.0, 17.0, 24.0]], "walk": ["ความเร็วเดิน", [0.8, 1.2, 1.6, 2.1, 2.8]], "regen": ["ฟื้นเลือดต่อวิ", [0.04, 0.06, 0.09, 0.12, 0.16]], "gold": ["ทองที่ได้", [4.0, 6.0, 9.0, 13.0, 18.0]]}
## which of them suit what: weapons strike, armour keeps, jewels do a bit of all
const SUIT := {"weapon": ["atk", "crit", "cdmg", "pow", "boss", "leech", "brk", "cd"], "armor": ["hp", "def", "regen", "walk", "gauge", "pow", "atk"], "shield": ["hp", "def", "regen", "brk", "gauge", "atk"],
	"ring": ["atk", "crit", "cdmg", "boss", "leech", "gauge", "gold"], "neck": ["hp", "pow", "cd", "gauge", "def", "regen", "cdmg"], "ear": ["pow", "crit", "cd", "cdmg", "gold", "atk"], "brace": ["atk", "walk", "brk", "boss", "leech", "gauge", "hp"]}
const GREAT := [0.0, 0.0, 0.08, 0.16, 0.28] # how often an option turns out golden, half as strong again
## powers that work by themselves; the same one twice does not add up
const PERK := {"ember": ["ไฟลามเลีย", "คริติคอลแล้วศัตรูติดไฟ 3 วิ"], "frost": ["ลมหายใจน้ำแข็ง", "ตี 12% ทำให้ช้าลงครึ่งหนึ่ง 3 วิ"], "thunder": ["อสนีบาตตาม", "ตี 9% เรียกฟ้าผ่าใส่ทั้งกลุ่ม"], "echo": ["เสียงสะท้อน", "ใช้สกิลแล้ว 15% ใช้ซ้ำได้ทันที"],
	"ward": ["โล่ยามวิกฤต", "เลือดต่ำกว่า 35% ได้โล่ 3 วิ ทุก 30 วิ"], "phoenix": ["เถ้าคืนชีพ", "ล้มแล้วลุกทันที ทุก 120 วิ"], "hunter": ["นักล่าราชัน", "ตีบอสแรงขึ้น 15%"], "reaper": ["ผู้เก็บวิญญาณ", "ศัตรูเลือดต่ำกว่า 30% โดนแรงขึ้น 25%"],
	"opener": ["ดาบแรกตัดสิน", "ศัตรูเลือดเต็ม โดนแรงขึ้น 40%"], "gale": ["สายลมสวนกลับ", "หลบแล้วตีแรงขึ้น 25% 3 วิ"], "feast": ["งานเลี้ยงนักรบ", "ปราบศัตรูแล้วเลือดเพิ่ม 5%"], "chainer": ["จังหวะต่อเนื่อง", "ทุก 10 คอมโบ คูลดาวน์ลด 1 วิ"],
	"giant": ["กายาขุนเขา", "เลือดเกิน 70% โดนตีเบาลง 20%"], "spikes": ["หนามเหล็ก", "โดนตีแล้วสะท้อนกลับ"]}
const PERK_IN := {"weapon": ["ember", "frost", "thunder", "opener", "reaper", "hunter"], "armor": ["ward", "phoenix", "giant", "spikes"], "shield": ["giant", "spikes", "ward"], "ring": ["thunder", "ember", "reaper", "hunter"], "neck": ["echo", "phoenix", "feast"], "ear": ["echo", "chainer", "frost"], "brace": ["gale", "chainer", "feast"]}
const PERK_FROM := {"weapon": 2, "armor": 2, "neck": 3, "ring": 3, "shield": 3, "ear": 4, "brace": 4} # from which grade on a slot carries one

# ---------------------------------------------------------------- the skills of the weapons
## how many of the four keys the weapon takes by its grade; the others are free for skill books
const KEYS := [0, 2, 3, 3, 3]
const BIG := 1 # from this grade on a weapon has the big key
const LAST := 2 # and from this one the finishing move
const ARTS := {"tank_w_c": ["bash"], "tank_w_r": ["charge", "judge"], "tank_w_l": ["judge", "wall", "chain"], "tank_w_n": ["judge", "banner", "rock", "quake"],
	"swift_w_c": ["pierce"], "swift_w_r": ["storm", "knives"], "swift_w_l": ["rain", "step", "poison"], "swift_w_n": ["step", "disc", "mark", "clone"],
	"mage_w_c": ["fire"], "mage_w_r": ["ice", "bolt"], "mage_w_l": ["tornado", "ray", "barrier"], "mage_w_n": ["hole", "chainbolt", "meteor", "slow"],
	"great_w_c": ["sweep"], "great_w_r": ["split", "leap"], "great_w_l": ["erupt", "stab", "rage"], "great_w_n": ["spin", "execute", "pull", "blood"],
	"w_lion": ["w_lion1", "w_lion2", "judge"], "w_moth": ["w_moth1", "w_moth2", "poison"], "w_lotus": ["w_lotus1", "w_lotus2", "barrier"], "w_magma": ["w_magma1", "w_magma2", "spin"],
	"w_tort": ["w_tort1", "w_tort2", "quake", "banner"], "w_bird": ["w_bird1", "w_bird2", "disc", "drain"], "w_drag": ["w_drag1", "w_drag2", "chainbolt", "slow"], "w_tiger": ["w_tiger1", "w_tiger2", "execute", "rage"],
	"spear_z": ["w_spear", "judge", "chain", "banner"], "great_w_g": ["w_sea", "pull", "spin", "rage"], "swift_w_g": ["w_khop", "rain", "smoke", "mark"], "w_wand": ["w_wand1", "firewall", "hole", "barrier"],
	"tank_w_g": ["w_hamm", "quake", "rock", "charge"], "gungnir": ["w_gung", "stab", "execute", "shout"], "mage_w_g": ["w_reap", "hole", "meteor", "slow"], "w_fang": ["w_fang1", "step", "drain", "clone"],
	# the flying arms of the schools
	"w_jade": ["w_jade1", "w_jade2", "judge", "banner"], "w_star": ["w_star1", "w_star2", "execute", "rage"], "w_qin": ["w_qin1", "w_qin2", "tornado", "slow"], "w_ink": ["w_ink1", "w_ink2", "blood", "spin"], "w_sickle": ["w_sickle1", "w_sickle2", "drain", "step"],
	"w_ice": ["w_ice1", "w_ice2", "slow", "barrier"], "w_umb": ["w_umb1", "w_umb2", "poison", "smoke"], "w_flame": ["w_flame1", "w_flame2", "step", "rain"], "w_fan": ["w_fan1", "w_fan2", "firewall", "ray"], "w_sun": ["w_sun1", "w_sun2", "charge", "wall"],
	# the nano weapons, two of the four skills of the suit in anybody's hand (nano.gd)
	"w_n_rose": ["n_rose1", "n_rose3", "judge"], "w_n_flare": ["n_flare2", "n_flare3", "spin"], "w_n_demon": ["n_demon2", "n_demon3", "barrier"], "w_n_volt": ["n_volt1", "n_volt2", "step"],
	"w_ring": ["w_ring1", "w_ring2", "clone", "mark"], "w_storm": ["w_storm1", "w_storm2", "stab", "rage"], "w_bell": ["w_bell1", "w_bell2", "taunt", "quake"], "w_brush": ["w_brush1", "w_brush2", "hole", "barrier"]}
## The skills a weapon brings, as many as KEYS lets it.
static func arts(t: Dictionary) -> Array:
	return ARTS.get(t.get("pic", ""), []).slice(0, KEYS[t.get("g", 0)])
## the skill only this weapon has
static func own(id: String) -> bool: return id.begins_with("w_") or id.begins_with("n_")

# ---------------------------------------------------------------- the sets
## col: cloth, second cloth, metal, inside, light. two, four: [what, hundredths]. perk: a power of PERK that comes with four.
## six: what the skill of the weapon turns into; "more" is done after it, everything else takes the place of its numbers.
const SET := {
	"lion": {"name": "ราชสีห์สุริยา", "g": 2, "of": ["tank"], "from": "station", "col": ["#efe4cf", "#a81c28", "#e09a22", "#4a1420", "#ff9a1e"], "two": [["def", 4.0], ["hp", 10.0]], "four": [["pow", 8.0], ["gauge", 8.0]], "perk": "giant",
		"six": {"w_lion1": {"self": {"aegis": 2.0}, "team": 14.0, "more": [[0.12, {"what": "line", "turn": 0.42, "len": 9.0, "wide": 1.5, "dmg": 1.76, "push": 4.0}], [0.12, {"what": "line", "turn": -0.42, "len": 9.0, "wide": 1.5, "dmg": 1.76, "push": 4.0}]]}}, "txt": "ราชสีห์ตะลุย ออกมา 3 ตัว และได้โล่ 2 วิ"},
	"moth": {"name": "ผีเสื้อราตรี", "g": 2, "of": ["swift"], "from": "tale", "col": ["#2c1a60", "#6a36c0", "#6fe3f2", "#150c30", "#d44bff"], "two": [["crit", 4.0], ["walk", 4.0]], "four": [["cdmg", 15.0], ["pow", 4.0]], "perk": "gale",
		"six": {"w_moth1": {"self": {"hide": 2.0}, "more": [[1.15, {"what": "shot", "count": 10, "home": true, "dmg": 0.44, "speed": 10.0}]]}}, "txt": "ระบำผีเสื้อราตรี ปล่อยผีเสื้อไล่ล่า 10 ตัว แล้วล่องหน 2 วิ"},
	"lotus": {"name": "บัวหิมะ", "g": 2, "of": ["mage"], "from": "ice", "col": ["#f2f7ff", "#7fb8ea", "#c9d6ea", "#2c5d96", "#3fc4ff"], "two": [["pow", 6.0], ["hp", 8.0]], "four": [["cd", 5.0], ["regen", 0.2]], "perk": "frost",
		"six": {"w_lotus1": {"heal": 0.14, "more": [[1.75, {"what": "at", "r": 6.0, "dmg": 2.4, "stun": 2.0, "slow": 4.0}]]}}, "txt": "บัวหิมะเก้าชั้น บานซ้ำอีกชั้นใหญ่กว่าเดิม และฟื้นเลือดทีม 14%"},
	"magma": {"name": "อสูรลาวา", "g": 2, "of": ["great"], "from": "forest", "col": ["#1c1616", "#5a1a10", "#8a4a2c", "#120c0c", "#ff5a10"], "two": [["atk", 10.0], ["brk", 12.0]], "four": [["atk", 8.0], ["leech", 1.5]], "perk": "ember",
		"six": {"w_magma1": {"self": {"fury": 3.5}, "more": [[1.0, {"what": "line", "len": 12.0, "wide": 3.6, "dmg": 1.92, "burn": 4.0, "stun": 0.6}]]}}, "txt": "ผ่านรกโลกันตร์ แยกแผ่นดินรอบที่สาม และเข้าคลั่ง 3.5 วิ"},
	"tort": {"name": "เต่าดำพิทักษ์เหนือ", "g": 3, "of": ["tank"], "from": "sea", "col": ["#0e2e2a", "#1f6a54", "#c8a24a", "#0a1c1a", "#28ffa0"], "two": [["def", 7.0], ["hp", 14.0]], "four": [["pow", 12.0], ["regen", 0.3]], "perk": "spikes",
		"six": {"w_tort1": {"self": {"aegis": 4.0, "stone": 8.0}, "heal": 0.18, "boom": 1.5}}, "txt": "กระดองหมื่นปี กันนาน 4 วิ ฟื้นเลือดทีม 18% ระเบิดแรงขึ้น 50%"},
	"bird": {"name": "หงส์เพลิงแดนใต้", "g": 3, "of": ["swift"], "from": "desert", "col": ["#b8201a", "#ff7a1c", "#ffc23a", "#5a0c10", "#ff6a10"], "two": [["crit", 6.0], ["atk", 10.0]], "four": [["cdmg", 22.0], ["walk", 6.0]], "perk": "ember",
		"six": {"w_bird1": {"self": {"scarab": 14.0}, "more": [[1.0, {"what": "at", "r": 5.0, "hits": 5, "every": 0.16, "dmg": 0.52, "burn": 3.0}]]}}, "txt": "หงส์เพลิงผงาดฟ้า โปรยไฟซ้ำ และถ้าล้มใน 14 วิ จะเกิดใหม่จากเถ้า"},
	"drag": {"name": "มังกรครามบูรพา", "g": 3, "of": ["mage"], "from": "sea", "col": ["#103a90", "#cfe4ff", "#e2b95a", "#0a1c4c", "#3aa8ff"], "two": [["pow", 10.0], ["hp", 8.0]], "four": [["cd", 8.0], ["pow", 8.0]], "perk": "thunder",
		"six": {"w_drag1": {"more": [[0.95, {"what": "around", "r": 6.5, "dmg": 1.68, "stun": 0.8}], [1.35, {"what": "line", "len": 15.0, "wide": 2.6, "dmg": 2.38, "push": 5.0}]]}}, "txt": "มังกรครามทะลวงฟ้า วนรอบตัวแล้วพุ่งซ้ำอีกครั้ง"},
	"tiger": {"name": "พยัคฆ์ขาวประจิม", "g": 3, "of": ["great"], "from": "ice", "col": ["#eef0f6", "#2a2a36", "#8a90a8", "#14141c", "#8a6cff"], "two": [["atk", 9.0], ["crit", 3.0]], "four": [["boss", 12.0], ["brk", 25.0]], "perk": "thunder",
		"six": {"w_tiger1": {"self": {"might": 6.0}, "more": [[0.8, {"what": "shot", "count": 6, "home": true, "dmg": 0.62, "speed": 17.0, "stun": 0.4}]]}}, "txt": "พยัคฆ์ฉีกฟ้า ดาบลอย 6 เล่มพุ่งตาม และตีแรงขึ้น 25% 6 วิ"},
	"zeus": {"name": "ราชันโอลิมปัส", "g": 4, "of": ["tank", "great"], "from": "castle", "col": ["#f6f0e2", "#2a56b8", "#f4b83a", "#1a2c66", "#ffd23a"], "two": [["atk", 10.0], ["hp", 14.0]], "four": [["pow", 10.0], ["gauge", 12.0]], "perk": "thunder",
		"six": {"w_spear": {"self": {"might": 5.0}, "team": 14.0, "more": [[1.3, {"what": "around", "r": 9.0, "dmg": 1.87, "stun": 1.0}]]}, "w_sea": {"self": {"might": 5.0}, "team": 14.0, "more": [[1.6, {"what": "line", "len": 13.0, "wide": 4.0, "dmg": 1.87, "push": 8.0}]]}}, "txt": "ท่าของอาวุธเรียกพายุรอบสุดท้าย และตีแรงขึ้น 25% 5 วิ"},
	"ra": {"name": "สุริยเทพแห่งไนล์", "g": 4, "of": ["mage", "swift"], "from": "desert", "col": ["#1a1c4a", "#12a0a0", "#f2a81c", "#14122a", "#28e6d8"], "two": [["pow", 11.0], ["crit", 5.0]], "four": [["boss", 13.0], ["cdmg", 15.0]], "perk": "phoenix",
		"six": {"w_wand1": {"more": [[1.0, {"what": "at", "r": 5.5, "hits": 4, "every": 0.22, "dmg": 0.6, "burn": 4.0}]]}, "w_khop": {"more": [[1.25, {"what": "summon", "n": 4, "t": 9.0, "dmg": 0.48}]]}}, "txt": "คทาเรียกดวงอาทิตย์ซ้ำ ดาบเคียวปลุกทหารสุสาน 4 ตน"},
	"odin": {"name": "ราชันแห่งแอสการ์ด", "g": 4, "of": ["tank", "great"], "from": "castle", "col": ["#2c3850", "#7c8fae", "#b8c4d8", "#161e30", "#48d8ff"], "two": [["def", 8.0], ["atk", 9.0]], "four": [["cd", 10.0], ["brk", 30.0]], "perk": "frost",
		"six": {"w_hamm": {"self": {"stone": 6.0}, "more": [[1.25, {"what": "chain", "n": 6, "dmg": 1.08, "stun": 0.6}]]}, "w_gung": {"self": {"stone": 6.0}, "more": [[1.9, {"what": "around", "r": 6.5, "dmg": 1.56, "stun": 2.2, "slow": 4.0}]]}}, "txt": "ท่าของอาวุธตามด้วยสายฟ้าและรูนเยือกแข็ง ตัวแกร่งขึ้น 6 วิ"},
	"death": {"name": "ราชาแห่งความตาย", "g": 4, "of": ["mage", "swift"], "from": "castle", "col": ["#1a1224", "#4a2a66", "#a89c78", "#0c0812", "#3cff6a"], "two": [["pow", 9.0], ["leech", 2.0]], "four": [["crit", 6.0], ["pow", 9.0]], "perk": "reaper",
		"six": {"w_reap": {"more": [[1.2, {"what": "summon", "n": 3, "t": 11.0, "dmg": 0.48}]]}, "w_fang1": {"self": {"drain": 6.0}, "more": [[1.0, {"what": "shot", "count": 7, "home": true, "dmg": 0.48, "speed": 10.0}]]}}, "txt": "เคียวปลุกโครงกระดูก 3 ตน กรงเล็บปล่อยวิญญาณไล่ล่าและดูดเลือด"},
	# the six schools of the rivers and lakes: their clothes are a body of their own (people.gd, robe) and their arms fly by themselves (fx/swarm.gd)
	"cloud": {"name": "สำนักกระบี่เมฆา", "g": 4, "of": ["tank", "great", "mage"], "from": "tale", "col": ["#eaf2fa", "#245f8f", "#e8c878", "#17466e", "#5cf0b0"], "two": [["atk", 9.0], ["cd", 5.0]], "four": [["pow", 11.0], ["crit", 6.0]], "perk": "gale",
		"six": {"w_jade1": {"self": {"might": 5.0}, "more": [[1.35, {"what": "at", "r": 5.0, "hits": 4, "every": 0.14, "dmg": 0.62, "stun": 0.6}]]}, "w_star1": {"self": {"might": 5.0}, "more": [[2.0, {"what": "around", "r": 7.0, "dmg": 1.9, "stun": 1.2}]]}, "w_qin1": {"heal": 0.12, "more": [[0.85, {"what": "around", "r": 7.0, "dmg": 1.7, "slow": 4.0}]]}}, "txt": "กระบี่บินกลับมาโจมตีซ้ำอีกระลอก ตีแรงขึ้น 5 วิ พิณฟื้นเลือดทั้งทีม 12%"},
	"fiend": {"name": "พรรคมารราตรี", "g": 4, "of": ["great", "swift"], "from": "castle", "col": ["#120d14", "#7c0c1c", "#e0a440", "#0c080c", "#a050ff"], "two": [["atk", 11.0], ["leech", 1.5]], "four": [["cdmg", 24.0], ["brk", 25.0]], "perk": "reaper",
		"six": {"w_ink1": {"self": {"fury": 3.0}, "more": [[1.35, {"what": "shot", "count": 8, "home": true, "dmg": 0.55, "speed": 14.0}]]}, "w_sickle1": {"self": {"drain": 6.0}, "more": [[0.95, {"what": "around", "r": 5.5, "dmg": 1.9, "stun": 0.8}]]}}, "txt": "มังกรหมึกแตกเป็นดาบไล่ล่า 8 เล่ม โซ่เคียวฟันซ้ำและดูดเลือด 6 วิ"},
	"lily": {"name": "แดนเซียนบัวหิมะ", "g": 4, "of": ["mage", "swift"], "from": "ice", "col": ["#f4f0ff", "#b494e4", "#e8c070", "#7c58bc", "#7fd0ff"], "two": [["pow", 11.0], ["regen", 0.3]], "four": [["hp", 16.0], ["cd", 8.0]], "perk": "frost",
		"six": {"w_ice1": {"heal": 0.14, "more": [[1.7, {"what": "at", "r": 6.0, "dmg": 2.5, "stun": 1.8, "slow": 4.0}]]}, "w_umb1": {"self": {"aegis": 3.0}, "heal": 0.10, "more": [[1.7, {"what": "around", "r": 6.0, "dmg": 1.9, "push": 5.0}]]}}, "txt": "บัวกระบี่บานซ้ำใหญ่กว่าเดิม ร่มกันนาน 3 วิ ฟื้นเลือดทั้งทีม"},
	"phoen": {"name": "สำนักหงส์แดง", "g": 3, "of": ["swift", "mage", "tank"], "from": "desert", "col": ["#c01420", "#17121a", "#f0b848", "#5c0610", "#ff7a20"], "two": [["atk", 9.0], ["crit", 4.0]], "four": [["pow", 9.0], ["walk", 6.0]], "perk": "ember",
		"six": {"w_flame1": {"self": {"might": 5.0}, "more": [[1.0, {"what": "at", "r": 5.0, "hits": 5, "every": 0.15, "dmg": 0.5, "burn": 3.0}]]}, "w_fan1": {"more": [[0.9, {"what": "around", "r": 6.5, "dmg": 1.6, "push": 6.0, "burn": 3.0}]]}, "w_sun1": {"self": {"stone": 5.0}, "more": [[1.35, {"what": "around", "r": 5.5, "dmg": 1.8, "burn": 4.0}]]}}, "txt": "ท่าของอาวุธปิดท้ายด้วยเพลิงหงส์ระเบิดอีกรอบ และตัวเราแกร่งขึ้น 5 วิ"},
	"shade": {"name": "หอเงาไร้นาม", "g": 3, "of": ["swift"], "from": "forest", "col": ["#10161c", "#1c8c94", "#b8ccd4", "#0c1016", "#8ab0ff"], "two": [["crit", 6.0], ["walk", 5.0]], "four": [["cdmg", 24.0], ["cd", 5.0]], "perk": "opener",
		"six": {"w_ring1": {"self": {"hide": 2.0}, "more": [[1.0, {"what": "chain", "n": 6, "dmg": 1.05, "stun": 0.4}]]}}, "txt": "จักรจันทราออกล่าอีก 6 ตัว แล้วเราหายตัว 2 วิ"},
	"roam": {"name": "พเนจรไร้สำนัก", "g": 3, "of": ["great", "tank", "mage"], "from": "sea", "col": ["#4c5a5e", "#7a5434", "#c8a060", "#2c3230", "#ffd060"], "two": [["hp", 14.0], ["gold", 8.0]], "four": [["atk", 9.0], ["brk", 22.0]], "perk": "giant",
		"six": {"w_storm1": {"self": {"might": 5.0}, "more": [[1.7, {"what": "chain", "n": 6, "dmg": 1.0, "stun": 0.5}]]}, "w_bell1": {"self": {"aegis": 4.4, "stone": 8.0}, "heal": 0.16, "boom": 1.4}, "w_brush1": {"more": [[0.95, {"what": "shot", "count": 7, "home": true, "dmg": 0.52, "speed": 11.0}]]}}, "txt": "สายฟ้าโยงต่ออีก 6 ตัว ระฆังกันนานและฟื้นเลือดทีม 16% ภาพวาดกลายเป็นนก 7 ตัว"}}
## the pieces: slot -> [picture, name]; weapons by class
const PIECE := {
	"lion": {"tank": ["w_lion", "ดาบราชสีห์สุริยา"], "shield": ["w_s_lion", "โล่พักตร์ราชสีห์"], "armor": ["", "เกราะแผงคอทองคำ"], "ear": ["j_ear_lion", "ต่างหูสุริยสิงห์"], "neck": ["j_neck_lion", "สร้อยหน้าสิงห์"], "ring": ["j_ring_lion", "แหวนตราสิงห์"], "brace": ["j_brace_lion", "กำไลกรงเล็บทอง"]},
	"moth": {"swift": ["w_moth", "มีดคู่ปีกราตรี"], "armor": ["", "ชุดปีกผีเสื้อราตรี"], "ear": ["j_ear_moth", "ต่างหูละอองจันทร์"], "neck": ["j_neck_moth", "สร้อยผีเสื้อม่วง"], "ring": ["j_ring_moth", "แหวนดักแด้"], "brace": ["j_brace_moth", "กำไลใยไหมราตรี"]},
	"lotus": {"mage": ["w_lotus", "คทาบัวหิมะ"], "armor": ["", "อาภรณ์กลีบเหมันต์"], "ear": ["j_ear_lotus", "ต่างหูหยดน้ำแข็ง"], "neck": ["j_neck_lotus", "สร้อยบัวแก้ว"], "ring": ["j_ring_lotus", "แหวนบัวตูม"], "brace": ["j_brace_lotus", "กำไลธารน้ำแข็ง"]},
	"magma": {"great": ["w_magma", "ดาบอสูรโลกันตร์"], "armor": ["", "เกราะหินหลอมเขาอสูร"], "ear": ["j_ear_magma", "ต่างหูถ่านแดง"], "neck": ["j_neck_magma", "สร้อยเปลวอสูร"], "ring": ["j_ring_magma", "แหวนแก่นลาวา"], "brace": ["j_brace_magma", "กำไลหินไฟ"]},
	"tort": {"tank": ["w_tort", "กระบี่งูดำเสวียนอู่"], "shield": ["w_s_tort", "โล่กระดองหมื่นปี"], "armor": ["", "เกราะเต่าดำ"], "ear": ["j_ear_tort", "ต่างหูแก้ววารี"], "neck": ["j_neck_tort", "สร้อยกระดองหยก"], "ring": ["j_ring_tort", "แหวนหกเหลี่ยม"], "brace": ["j_brace_tort", "กำไลงูขด"]},
	"bird": {"swift": ["w_bird", "ดาบคู่ขนหงส์เพลิง"], "armor": ["", "อาภรณ์หงส์เพลิง"], "ear": ["j_ear_bird", "ต่างหูขนนกไฟ"], "neck": ["j_neck_bird", "สร้อยหัวใจหงส์"], "ring": ["j_ring_bird", "แหวนไข่หงส์"], "brace": ["j_brace_bird", "กำไลปีกเพลิง"]},
	"drag": {"mage": ["w_drag", "คทามังกรคาบแก้ว"], "armor": ["", "อาภรณ์เกล็ดมังกรคราม"], "ear": ["j_ear_drag", "ต่างหูไข่มุกมังกร"], "neck": ["j_neck_drag", "สร้อยเศียรมังกร"], "ring": ["j_ring_drag", "แหวนเกล็ดคราม"], "brace": ["j_brace_drag", "กำไลเมฆมังกร"]},
	"tiger": {"great": ["w_tiger", "ง้าวพยัคฆ์ขาว"], "armor": ["", "เกราะพยัคฆ์ขาว"], "ear": ["j_ear_tiger", "ต่างหูเขี้ยวเสือ"], "neck": ["j_neck_tiger", "สร้อยหน้าพยัคฆ์"], "ring": ["j_ring_tiger", "แหวนลายพาด"], "brace": ["j_brace_tiger", "กำไลกรงเล็บขาว"]},
	"zeus": {"tank": ["spear_z", "หอกอัสนีบาต"], "great": ["great_w_g", "ตรีศูลเจ้าสมุทร"], "shield": ["tank_s_g", "โล่ตะวันโอลิมปัส"], "armor": ["", "เกราะราชันโอลิมปัส"], "ear": ["j_ear_zeus", "ต่างหูสายฟ้าทอง"], "neck": ["j_neck_zeus", "สร้อยอัสนีบาต"], "ring": ["j_ring_zeus", "แหวนจอมเทพ"], "brace": ["brace_hermes", "กำไลปีกวายุ"]},
	"ra": {"mage": ["w_wand", "คทาเนตรสุริยะ"], "swift": ["swift_w_g", "ดาบเคียวสุริยคราส"], "armor": ["", "อาภรณ์ฟาโรห์สุริยะ"], "ear": ["j_ear_ra", "ต่างหูเนตรฮอรัส"], "neck": ["neck_ra", "สร้อยเนตรสุริยะ"], "ring": ["ring_scarab", "แหวนด้วงทอง"], "brace": ["j_brace_ra", "กำไลปีกเหยี่ยว"]},
	"odin": {"tank": ["tank_w_g", "ค้อนอสนีบาต"], "great": ["gungnir", "หอกราชันเหนือ"], "shield": ["w_s_odin", "โล่รูนแปดทิศ"], "armor": ["", "เกราะขนหมาป่าแอสการ์ด"], "ear": ["j_ear_odin", "ต่างหูปมสามเหลี่ยม"], "neck": ["j_neck_odin", "สร้อยรูนวัลคนุต"], "ring": ["ring_raven", "แหวนอีการาตรี"], "brace": ["j_brace_odin", "กำไลสาบานเหล็ก"]},
	"death": {"mage": ["mage_w_g", "เคียวเก็บวิญญาณ"], "swift": ["w_fang", "เขี้ยวคู่โลกันตร์"], "armor": ["", "เกราะซี่โครงราชันผี"], "ear": ["ear_soul", "ต่างหูตะเกียงวิญญาณ"], "neck": ["neck_skull", "สร้อยหัวกะโหลก"], "ring": ["j_ring_death", "แหวนกระดูกราชา"], "brace": ["j_brace_death", "กำไลสันหลังมังกรผี"]},
	"cloud": {"tank": ["w_jade", "กระบี่ใบหยก"], "great": ["w_star", "กระบี่เจ็ดดารา"], "mage": ["w_qin", "พิณเจ็ดสายพิฆาต"], "armor": ["", "อาภรณ์เซียนกระบี่เมฆา"], "ear": ["j_ear_cloud", "ต่างหูหยกเมฆา"], "neck": ["j_neck_cloud", "สร้อยหยกกระเรียน"], "ring": ["j_ring_cloud", "แหวนเมฆวน"], "brace": ["j_brace_cloud", "กำไลสายลม"]},
	"fiend": {"great": ["w_ink", "กระบี่เกล็ดมังกรหมึก"], "swift": ["w_sickle", "เคียวโซ่อสรพิษโลหิต"], "armor": ["", "อาภรณ์ประมุขมารราตรี"], "ear": ["j_ear_fiend", "ต่างหูเขี้ยวมาร"], "neck": ["j_neck_fiend", "สร้อยเนตรโลหิต"], "ring": ["j_ring_fiend", "แหวนเขามังกรดำ"], "brace": ["j_brace_fiend", "กำไลเปลวมาร"]},
	"lily": {"mage": ["w_ice", "กระบี่กลีบบัวน้ำแข็ง"], "swift": ["w_umb", "ร่มกลีบเหมยโลหิต"], "armor": ["", "อาภรณ์เซียนบัวหิมะ"], "ear": ["j_ear_lily", "ต่างหูหยาดบัว"], "neck": ["j_neck_lily", "สร้อยบัวสวรรค์"], "ring": ["j_ring_lily", "แหวนกลีบบัว"], "brace": ["j_brace_lily", "กำไลแพรเซียน"]},
	"phoen": {"swift": ["w_flame", "กระบี่ปีกหงส์เพลิง"], "mage": ["w_fan", "พัดเหล็กรำแพนยูง"], "tank": ["w_sun", "กระบี่กงล้อสุริยะ"], "armor": ["", "ชุดรบหงส์แดง"], "ear": ["j_ear_phoen", "ต่างหูขนหงส์"], "neck": ["j_neck_phoen", "สร้อยหัวใจเพลิง"], "ring": ["j_ring_phoen", "แหวนตาหงส์"], "brace": ["j_brace_phoen", "กำไลปีกแดง"]},
	"shade": {"swift": ["w_ring", "จักรจันทราเหมันต์"], "armor": ["", "ชุดเงาไร้นาม"], "ear": ["j_ear_shade", "ต่างหูเสี้ยวจันทร์"], "neck": ["j_neck_shade", "สร้อยมีดเงา"], "ring": ["j_ring_shade", "แหวนไร้เสียง"], "brace": ["j_brace_shade", "กำไลพันเงา"]},
	"roam": {"great": ["w_storm", "ทวนฝนอัสนี"], "tank": ["w_bell", "ระฆังทองคุ้มกาย"], "mage": ["w_brush", "พู่กันปลุกวิญญาณ"], "armor": ["", "ชุดพเนจรหมวกสาน"], "ear": ["j_ear_roam", "ต่างหูเหรียญเก่า"], "neck": ["j_neck_roam", "สร้อยน้ำเต้า"], "ring": ["j_ring_roam", "แหวนเชือกถัก"], "brace": ["j_brace_roam", "กำไลลูกประคำ"]}}
static var _of := {} # picture -> its set
static var _named := {}

static func _learn() -> void:
	for s in PIECE:
		for k in PIECE[s]:
			var p: Array = PIECE[s][k]
			var n: String = p[0] if p[0] != "" else "coat_" + s
			_of[n] = s
			_named[n] = p[1]
	for k in Nano.NANO: _named[Nano.PIC + k] = Nano.NANO[k].name
## Whose piece a thing is, "" for one that belongs to none.
static func of(t: Dictionary) -> String:
	if _of.is_empty(): _learn()
	return _of.get(t.get("pic", ""), "")
static func name_of(pic: String) -> String:
	if _of.is_empty(): _learn()
	return _named.get(pic, "")
## The sets of a grade; with a class only those that have a weapon for it.
static func at(g: int, c := "") -> Array:
	return SET.keys().filter(func(s): return SET[s].g == g and (c == "" or c in SET[s].of))
## All slots a set fills for a class: weapon, (shield), armour and jewels.
static func slots(s: String, c: String) -> Array:
	var o := ["weapon", "armor", "ear", "neck", "ring", "brace"]
	if c == "tank" and PIECE[s].has("shield"): o.insert(1, "shield")
	return o

## The options of a new thing: [[what, how much, golden], ...], never the same twice.
static func roll(slot: String, g: int, r: RandomNumberGenerator) -> Array:
	var from: Array = SUIT[slot].duplicate()
	var o := []
	for i in OPTS[g]:
		var k: String = from.pop_at(r.randi() % from.size())
		var great: bool = r.randf() < GREAT[g]
		var v: float = OPT[k][1][g] * r.randf_range(0.70, 1.0) * (1.5 if great else 1.0)
		o.append([k, snappedf(v, 0.01), great])
	return o
static func roll_perk(slot: String, g: int, r: RandomNumberGenerator) -> String:
	return PERK_IN[slot][r.randi() % PERK_IN[slot].size()] if g >= PERK_FROM[slot] else ""
