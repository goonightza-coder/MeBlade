extends RefCounted
## Classes, skills, cuts and foes: the numbers of MeBlade, set anew for walking freely.
const ORDER := ["tank", "swift", "mage", "great"]
## cut = seconds between cuts, hit = until the blade lands, chain = the cuts one after the other, mult = how hard each is
const CLASS := {
	"tank": {"name": "แทงค์", "col": Color(0.45, 0.66, 1.0), "hp": 150.0, "atk": 9.2, "cut": 0.36, "hit": 0.13, "reach": 2.7, "dashes": 1, "dash_cd": 1.1, "chain": ["rtl", "ltr", "rise", "down"], "mult": [1.0, 1.0, 1.1, 1.7], "pick": ["bash", "charge", "quake", "heal"]},
	"swift": {"name": "โจมตีเร็ว", "col": Color(0.86, 0.45, 1.0), "hp": 115.0, "atk": 7.4, "cut": 0.25, "hit": 0.09, "reach": 2.5, "dashes": 2, "dash_cd": 1.3, "chain": ["rise", "rtl", "ltr", "rtl", "cross"], "mult": [0.9, 0.9, 1.0, 1.0, 1.7], "pick": ["pierce", "storm", "knives", "vanish"]},
	"mage": {"name": "นักเวท", "col": Color(0.38, 0.85, 1.0), "hp": 100.0, "atk": 7.6, "cut": 0.40, "hit": 0.13, "reach": 14.0, "dashes": 1, "dash_cd": 1.3, "chain": ["cast", "cast", "cast"], "mult": [1.0, 1.0, 1.6], "pick": ["fire", "bolt", "ice", "meteor"]},
	"great": {"name": "ดาบใหญ่", "col": Color(1.0, 0.42, 0.30), "hp": 135.0, "atk": 12.2, "cut": 0.52, "hit": 0.20, "reach": 3.2, "dashes": 1, "dash_cd": 1.1, "chain": ["rtl", "ltr", "down"], "mult": [1.0, 1.15, 2.0], "pick": ["sweep", "split", "leap", "rage"]}}
## what: rush, around (round the fighter), at (at the target), shot, buff
const SKILL := {
	"bash": {"name": "กระแทกโล่", "cd": 6.0, "what": "around", "r": 3.0, "front": true, "dmg": 2.2, "stun": 1.3, "push": 5.0, "wait": 0.16},
	"charge": {"name": "พุ่งชน", "cd": 9.0, "what": "rush", "r": 1.8, "dmg": 3.2, "stun": 1.2, "push": 5.0, "secs": 0.42},
	"quake": {"name": "ทุบพื้น", "cd": 14.0, "what": "around", "r": 4.6, "dmg": 3.6, "stun": 1.1, "push": 3.0, "wait": 0.34},
	"heal": {"name": "ฟื้นพลัง", "cd": 24.0, "what": "buff"},
	"pierce": {"name": "พุ่งทะลุ", "cd": 7.0, "what": "rush", "through": true, "r": 1.7, "dmg": 4.4, "stun": 0.6, "secs": 0.22},
	"storm": {"name": "ฟันพายุ", "cd": 10.0, "what": "around", "r": 3.2, "dmg": 1.5, "hits": 4, "every": 0.17, "wait": 0.10},
	"knives": {"name": "มีดบิน", "cd": 8.0, "what": "shot", "count": 3, "dmg": 1.7, "speed": 20.0, "wait": 0.18},
	"vanish": {"name": "ล่องหน", "cd": 18.0, "what": "buff", "buff": "hide", "t": 3.5},
	"fire": {"name": "เพลิง", "cd": 7.0, "what": "shot", "dmg": 4.2, "burst": 2.8, "speed": 15.0, "wait": 0.13},
	"bolt": {"name": "สายฟ้า", "cd": 10.0, "what": "at", "r": 1.9, "dmg": 4.8, "stun": 1.4, "wait": 0.18},
	"ice": {"name": "น้ำแข็ง", "cd": 13.0, "what": "at", "r": 3.0, "dmg": 2.0, "stun": 2.6, "wait": 0.20},
	"meteor": {"name": "อุกกาบาต", "cd": 22.0, "what": "at", "r": 4.2, "dmg": 9.0, "stun": 1.0, "push": 5.0, "wait": 0.95},
	"sweep": {"name": "ฟันกวาด", "cd": 8.0, "what": "around", "r": 4.0, "dmg": 2.9, "push": 4.0, "wait": 0.20},
	"split": {"name": "ผ่าปฐพี", "cd": 13.0, "what": "at", "r": 3.0, "dmg": 3.8, "stun": 1.2, "wait": 0.42},
	"leap": {"name": "กระโดดฟัน", "cd": 11.0, "what": "rush", "high": true, "r": 3.0, "dmg": 3.6, "stun": 1.0, "push": 3.0, "secs": 0.50},
	"rage": {"name": "คลั่ง", "cd": 20.0, "what": "buff", "buff": "rage", "t": 7.0}}
## which way a cut runs as the player sees it, and when it lands inside its clip
const ATK := {
	"rise": {"dir": Vector2(0.65, 0.76), "clip": "Sword_Regular_A", "from": 0.0, "back": 0.15, "hit": 0.25},
	"rtl": {"dir": Vector2(-0.98, 0.2), "clip": "Sword_Regular_B", "from": 0.02, "back": 0.18, "hit": 0.255},
	"ltr": {"dir": Vector2(0.86, -0.51), "clip": "Sword_Attack", "from": 0.10, "back": 0.33, "hit": 0.435},
	"cross": {"dir": Vector2(0.71, -0.71), "clip": "Sword_Regular_C", "from": 0.42, "back": 0.57, "hit": 0.67},
	"down": {"dir": Vector2(0.35, -0.94), "clip": "OverhandThrow", "from": 0.02, "back": 0.27, "hit": 0.385},
	"charge": {"dir": Vector2.ZERO, "clip": "Sword_Dash_RM", "from": 0.10, "back": 0.25, "hit": 0.32}}
## Sparring partners. The real foes of every dungeon come in step 4.
const FOE := {
	"frost": {"name": "ทหารซ้อมดาบ", "hp": 240.0, "dmg": 12.0, "reach": 2.5, "walk": 2.7, "rad": 0.50, "wind": 0.80, "cuts": ["ltr", "rtl"], "col": Color(0.42, 0.66, 1.0)},
	"stalker": {"name": "เงาซ้อมมีด", "hp": 180.0, "dmg": 9.0, "reach": 2.3, "walk": 3.9, "rad": 0.45, "wind": 0.60, "cuts": ["rise", "rtl"], "col": Color(1.0, 0.30, 0.34)},
	"brute": {"name": "โล่ซ้อมหนัก", "hp": 340.0, "dmg": 17.0, "reach": 2.7, "walk": 2.1, "rad": 0.58, "wind": 1.05, "cuts": ["down"], "col": Color(1.0, 0.56, 0.24)}}
