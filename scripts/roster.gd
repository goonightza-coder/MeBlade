extends RefCounted
## Numbers and names of every class, skill, foe and attack.
const ORDER := ["tank", "swift", "mage", "great"]
## cut = seconds between cuts, hit = seconds until the blade lands
const CLASS := {
	"tank": {"name": "แทงค์", "sub": "อัศวินโล่", "col": Color(0.45, 0.66, 1.0), "hp": 150.0, "atk": 9.5, "walk": 3.4, "cut": 0.30, "hit": 0.13, "reach": 2.6, "dash_cd": 1.3, "dashes": 1, "back": 1.2, "sig": "กดค้างยกโล่ เดินไปด้วยได้", "bars": [1.0, 0.45, 0.4, 0.3],
		"skills": ["bash", "charge", "disk", "quake", "wall", "heal"]},
	"swift": {"name": "โจมตีเร็ว", "sub": "นักดาบเงา", "col": Color(0.86, 0.45, 1.0), "hp": 88.0, "atk": 9.0, "walk": 4.5, "cut": 0.20, "hit": 0.09, "reach": 2.5, "dash_cd": 1.5, "dashes": 2, "back": 2.0, "sig": "พุ่งหลบได้ 2 ครั้งติด", "bars": [0.45, 0.65, 1.0, 0.3],
		"skills": ["pierce", "storm", "knives", "clone", "poison", "vanish"]},
	"mage": {"name": "นักเวท", "sub": "จอมเวทฟ้า", "col": Color(0.38, 0.85, 1.0), "hp": 75.0, "atk": 9.0, "walk": 3.6, "cut": 0.42, "hit": 0.13, "reach": 8.5, "dash_cd": 1.7, "dashes": 1, "back": 1.0, "sig": "ปัดจอเพื่อยิงเวทระยะไกล", "bars": [0.35, 0.9, 0.55, 1.0],
		"skills": ["fire", "bolt", "ice", "meteor", "barrier", "heal"]},
	"great": {"name": "ดาบใหญ่", "sub": "นักรบคลั่ง", "col": Color(1.0, 0.52, 0.25), "hp": 115.0, "atk": 17.0, "walk": 3.5, "cut": 0.46, "hit": 0.20, "reach": 3.0, "dash_cd": 1.2, "dashes": 1, "back": 1.2, "sig": "ปัดป้องแล้วดาบถัดไปแรงขึ้น", "bars": [0.75, 1.0, 0.45, 0.5],
		"skills": ["sweep", "split", "leap", "wave", "rage", "shout"]},
}
## what: rush, around (area round the fighter), at (area at the target), shot, buff
const SKILL := {
	"bash": {"name": "กระแทกโล่", "cd": 6.0, "what": "around", "r": 2.7, "front": true, "dmg": 2.2, "stun": 1.3, "poise": 34.0, "wait": 0.16},
	"charge": {"name": "พุ่งชน", "cd": 9.0, "what": "rush", "dmg": 3.2, "stun": 1.2, "poise": 34.0},
	"disk": {"name": "ขว้างโล่", "cd": 10.0, "what": "shot", "dmg": 3.0, "poise": 16.0, "speed": 14.0, "wait": 0.26},
	"quake": {"name": "ทุบพื้น", "cd": 14.0, "what": "around", "r": 4.0, "dmg": 3.6, "stun": 1.1, "poise": 22.0, "wait": 0.34},
	"wall": {"name": "กำแพงแสง", "cd": 18.0, "what": "buff", "buff": "aegis", "t": 4.0, "team": 4.5},
	"heal": {"name": "ฟื้นพลัง", "cd": 24.0, "what": "buff", "buff": "heal", "team": 6.0},
	"pierce": {"name": "พุ่งทะลุ", "cd": 7.0, "what": "rush", "through": true, "dmg": 4.4, "stun": 0.6, "poise": 18.0},
	"storm": {"name": "ฟันพายุ", "cd": 10.0, "what": "around", "r": 2.9, "dmg": 1.5, "hits": 4, "poise": 7.0, "wait": 0.10},
	"knives": {"name": "มีดบิน", "cd": 8.0, "what": "shot", "count": 3, "dmg": 1.7, "poise": 7.0, "speed": 18.0, "wait": 0.18},
	"clone": {"name": "ร่างเงา", "cd": 16.0, "what": "buff", "buff": "clone", "t": 5.0},
	"poison": {"name": "ดาบพิษ", "cd": 15.0, "what": "buff", "buff": "poison", "t": 7.0},
	"vanish": {"name": "ล่องหน", "cd": 18.0, "what": "buff", "buff": "hide", "t": 3.5},
	"fire": {"name": "เพลิง", "cd": 7.0, "what": "shot", "dmg": 4.2, "burst": 2.4, "burn": 3.0, "poise": 14.0, "speed": 13.0, "wait": 0.13},
	"bolt": {"name": "สายฟ้า", "cd": 10.0, "what": "at", "r": 1.5, "dmg": 4.8, "stun": 1.4, "poise": 18.0, "wait": 0.18},
	"ice": {"name": "น้ำแข็ง", "cd": 13.0, "what": "at", "r": 2.6, "dmg": 2.0, "stun": 2.6, "poise": 10.0, "wait": 0.20},
	"meteor": {"name": "อุกกาบาต", "cd": 22.0, "what": "at", "r": 3.4, "dmg": 9.0, "stun": 1.0, "burn": 3.0, "poise": 40.0, "wait": 0.95},
	"barrier": {"name": "บาเรีย", "cd": 16.0, "what": "buff", "buff": "aegis", "t": 4.0},
	"sweep": {"name": "ฟันกวาด", "cd": 8.0, "what": "around", "r": 3.6, "dmg": 2.9, "poise": 22.0, "wait": 0.20},
	"split": {"name": "ผ่าปฐพี", "cd": 13.0, "what": "at", "r": 2.6, "dmg": 3.8, "stun": 1.2, "poise": 34.0, "wait": 0.42},
	"leap": {"name": "กระโดดฟัน", "cd": 11.0, "what": "rush", "high": true, "dmg": 3.6, "stun": 1.0, "poise": 30.0},
	"wave": {"name": "คลื่นดาบ", "cd": 10.0, "what": "shot", "pierce": true, "dmg": 2.6, "poise": 16.0, "speed": 13.0, "wait": 0.18},
	"rage": {"name": "คลั่ง", "cd": 20.0, "what": "buff", "buff": "rage", "t": 7.0},
	"shout": {"name": "คำราม", "cd": 16.0, "what": "around", "r": 5.0, "dmg": 0.6, "stun": 1.7, "poise": 12.0, "wait": 0.35},
}
## Blade directions are how the player sees them on screen, taken from the animation clips.
## clip, from = first second used, back = wind-up peak, hit = contact second in the clip
const ATK := {
	"rise": {"dir": Vector2(0.65, 0.76), "wind": 0.95, "dmg": 1.0, "clip": "Sword_Regular_A", "from": 0.0, "back": 0.15, "hit": 0.25},
	"rtl": {"dir": Vector2(-0.98, 0.2), "wind": 0.95, "dmg": 1.0, "clip": "Sword_Regular_B", "from": 0.02, "back": 0.18, "hit": 0.255},
	"ltr": {"dir": Vector2(0.86, -0.51), "wind": 1.0, "dmg": 1.1, "clip": "Sword_Attack", "from": 0.10, "back": 0.33, "hit": 0.435},
	"cross": {"dir": Vector2(0.71, -0.71), "wind": 1.0, "dmg": 1.15, "clip": "Sword_Regular_C", "from": 0.42, "back": 0.57, "hit": 0.67},
	"down": {"dir": Vector2(0.35, -0.94), "wind": 1.05, "dmg": 1.25, "clip": "OverhandThrow", "from": 0.02, "back": 0.27, "hit": 0.385},
	"thrust": {"dir": Vector2.ZERO, "wind": 1.1, "dmg": 1.7, "heavy": true, "clip": "Shield_Dash_RM", "from": 0.0, "back": 0.03, "hit": 0.17},
	"charge": {"dir": Vector2.ZERO, "wind": 1.15, "dmg": 1.6, "heavy": true, "clip": "Sword_Dash_RM", "from": 0.10, "back": 0.25, "hit": 0.32},
}
const COMBO1 := [["ltr"], ["rtl"], ["down"], ["rise", "rtl"], ["ltr", "rtl"], ["rtl", "down"], ["thrust"], ["cross", "rtl"], ["rise", "rtl", "cross"]]
const COMBO2 := [["rise", "rtl", "cross"], ["ltr", "rtl", "thrust"], ["rtl", "ltr", "down"], ["down", "thrust"], ["cross", "rtl", "rise", "down"], ["thrust", "rtl"], ["ltr", "rise", "rtl"]]
const FOE := {
	"guard": {"name": "ผู้เฝ้าประตูเมฆา", "hp": 1250.0, "dmg": 25.0, "reach": 3.0, "walk": 1.8, "rad": 0.62, "pace": 1.0, "size": 1.32},
	"frost": {"name": "อัศวินน้ำแข็ง", "hp": 560.0, "dmg": 17.0, "reach": 2.6, "walk": 2.2, "rad": 0.5, "pace": 0.92, "size": 1.12},
}
const SQUAD := [["guard"], ["guard", "frost"], ["guard", "frost", "frost"], ["guard", "frost", "frost", "frost"], ["guard", "guard", "frost", "frost", "frost"]]
## parry window, wind-up scale, damage scale, foe life scale
const DIFF := [[0.56, 1.2, 0.5, 0.6], [0.42, 1.0, 1.0, 1.0], [0.30, 0.86, 1.3, 1.1]]
