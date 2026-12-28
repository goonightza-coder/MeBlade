extends RefCounted
## Classes, skills, cuts and foes: the numbers of MeBlade, set anew for walking freely.
const ORDER := ["tank", "swift", "mage", "great"]
const ALL := ["tank", "swift", "mage", "great", "fist"] # and bare hands, for whoever has put a weapon away
## cut = seconds between cuts, hit = until the blade lands, chain = the cuts one after the other, mult = how hard each is
const LIFE := 125.0 # of everybody at the first level; what one holds does not change it
## The kinds of weapons. One carries two of them, and whichever is in the hand decides how one fights.
const CLASS := {
	"tank": {"name": "ดาบเดี่ยว", "col": Color(0.45, 0.66, 1.0), "hp": 150.0, "atk": 9.2, "cut": 0.36, "hit": 0.13, "reach": 2.7, "dashes": 1, "dash_cd": 1.1, "chain": ["rtl", "ltr", "rise", "down"], "mult": [1.0, 1.0, 1.1, 1.7], "pick": ["bash", "charge", "quake", "heal"]},
	"swift": {"name": "มีดคู่", "col": Color(0.86, 0.45, 1.0), "hp": 115.0, "atk": 7.4, "cut": 0.25, "hit": 0.09, "reach": 2.5, "dashes": 2, "dash_cd": 1.3, "chain": ["rise", "rtl", "ltr", "rtl", "cross"], "mult": [0.9, 0.9, 1.0, 1.0, 1.7], "pick": ["pierce", "storm", "knives", "vanish"]},
	"mage": {"name": "ไม้เท้า", "col": Color(0.38, 0.85, 1.0), "hp": 100.0, "atk": 7.6, "cut": 0.40, "hit": 0.13, "reach": 14.0, "dashes": 1, "dash_cd": 1.3, "chain": ["cast", "cast", "cast"], "mult": [1.0, 1.0, 1.6], "pick": ["fire", "bolt", "ice", "meteor"]},
	"great": {"name": "ดาบใหญ่", "col": Color(1.0, 0.42, 0.30), "hp": 135.0, "atk": 12.2, "cut": 0.52, "hit": 0.20, "reach": 3.2, "dashes": 1, "dash_cd": 1.1, "chain": ["rtl", "ltr", "down"], "mult": [1.0, 1.15, 2.0], "pick": ["sweep", "split", "leap", "rage"]},
	"fist": {"name": "มือเปล่า", "col": Color(1.0, 0.70, 0.24), "hp": 120.0, "atk": 8.2, "cut": 0.28, "hit": 0.10, "reach": 2.2, "gap": 0.80, "dashes": 1, "dash_cd": 0.9, "chain": ["f_jab", "f_cross", "f_elbow", "f_knee", "f_kick"], "mult": [0.85, 0.95, 1.05, 1.1, 1.8], "pick": ["f_wind", "f_moon", "f_sky", "f_quake"]}}
## What bare hands gain from the bracelet, by its grade: it stands in for the weapon and grows with its level and every + as a weapon does.
const FIST := [12, 24, 40, 62, 88]
## The books of the fists are for bare hands only; every other skill goes with anything.
static func fits(id: String, c: String) -> bool: return c == "fist" or not id.begins_with("f_")
## what: rush, around (round the fighter), at (at the target), shot, buff
const SKILL := {
	"bash": {"name": "กระแทกโล่", "txt": "กระแทกด้านหน้า ศัตรูมึน", "cd": 6.0, "what": "around", "r": 3.0, "front": true, "dmg": 2.2, "stun": 1.3, "push": 5.0, "wait": 0.16},
	"charge": {"name": "พุ่งชน", "txt": "พุ่งเข้าชนศัตรูไกล", "cd": 9.0, "what": "rush", "r": 1.8, "dmg": 3.2, "stun": 1.2, "push": 5.0, "secs": 0.42},
	"quake": {"name": "ทุบพื้น", "txt": "สะเทือนรอบตัว ศัตรูมึน", "cd": 14.0, "what": "around", "r": 4.6, "dmg": 3.6, "stun": 1.1, "push": 3.0, "wait": 0.34},
	"heal": {"name": "ฟื้นพลัง", "txt": "ฟื้นเลือดทันที 45%", "cd": 24.0, "what": "buff"},
	"pierce": {"name": "พุ่งทะลุ", "txt": "พุ่งทะลุไปโผล่ด้านหลัง", "cd": 7.0, "what": "rush", "through": true, "r": 1.7, "dmg": 4.4, "stun": 0.6, "secs": 0.22},
	"storm": {"name": "ฟันพายุ", "txt": "ฟันรอบตัว 4 ครั้ง", "cd": 10.0, "what": "around", "r": 3.2, "dmg": 1.5, "hits": 4, "every": 0.17, "wait": 0.10},
	"knives": {"name": "มีดบิน", "txt": "ขว้างมีด 3 เล่ม", "cd": 8.0, "what": "shot", "count": 3, "dmg": 1.7, "speed": 20.0, "wait": 0.18},
	"vanish": {"name": "ล่องหน", "txt": "หายตัว ฟันครั้งถัดไปแรงมาก", "cd": 18.0, "what": "buff", "buff": "hide", "t": 3.5},
	"fire": {"name": "เพลิง", "txt": "ลูกไฟระเบิด ศัตรูติดไฟ", "cd": 7.0, "what": "shot", "dmg": 4.2, "burst": 2.8, "speed": 15.0, "wait": 0.13},
	"bolt": {"name": "สายฟ้า", "txt": "ฟ้าผ่าศัตรูตรงหน้าจนมึน", "cd": 10.0, "what": "at", "r": 1.9, "dmg": 4.8, "stun": 1.4, "wait": 0.18},
	"ice": {"name": "น้ำแข็ง", "txt": "แช่แข็งศัตรูเป็นกลุ่ม", "cd": 13.0, "what": "at", "r": 3.0, "dmg": 2.0, "stun": 2.6, "wait": 0.20},
	"meteor": {"name": "อุกกาบาต", "txt": "ถล่มวงกว้าง แรงที่สุด", "cd": 22.0, "what": "at", "r": 4.2, "dmg": 9.0, "stun": 1.0, "push": 5.0, "wait": 0.95},
	"sweep": {"name": "ฟันกวาด", "txt": "กวาดดาบรอบตัว", "cd": 8.0, "what": "around", "r": 4.0, "dmg": 2.9, "push": 4.0, "wait": 0.20},
	"split": {"name": "ผ่าปฐพี", "txt": "ผ่าพื้น ศัตรูเสียหลัก", "cd": 13.0, "what": "at", "r": 3.0, "dmg": 3.8, "stun": 1.2, "wait": 0.42},
	"leap": {"name": "กระโดดฟัน", "txt": "กระโดดฟันจากฟ้า", "cd": 11.0, "what": "rush", "high": true, "r": 3.0, "dmg": 3.6, "stun": 1.0, "push": 3.0, "secs": 0.50},
	"rage": {"name": "คลั่ง", "txt": "ตีแรงขึ้น 7 วินาที", "cd": 20.0, "what": "buff", "buff": "rage", "t": 7.0},
	"disk": {"name": "ขว้างโล่", "txt": "ขว้างแล้วเด้งไปตัวถัดไป", "cd": 10.0, "what": "shot", "dmg": 3.0, "speed": 14.0, "wait": 0.26},
	"wall": {"name": "กำแพงแสง", "txt": "กำแพงแสงกันดาเมจ 5 วินาที", "cd": 18.0, "what": "buff", "buff": "aegis", "t": 5.0, "team": 14.0},
	"clone": {"name": "ร่างเงา", "txt": "ทิ้งร่างเงาล่อศัตรู 5 วินาที", "cd": 16.0, "what": "buff", "buff": "clone", "t": 5.0},
	"poison": {"name": "ดาบพิษ", "txt": "ฟันแล้วติดพิษ 7 วินาที", "cd": 15.0, "what": "buff", "buff": "poison", "t": 7.0},
	"barrier": {"name": "บาเรีย", "txt": "กันดาเมจตัวเอง 4 วินาที", "cd": 16.0, "what": "buff", "buff": "aegis", "t": 4.0},
	"wave": {"name": "คลื่นดาบ", "txt": "คลื่นดาบทะลุทุกตัว", "cd": 10.0, "what": "shot", "pierce": true, "dmg": 2.6, "speed": 13.0, "wait": 0.18},
	"shout": {"name": "คำราม", "txt": "คำรามให้ศัตรูรอบตัวมึน", "cd": 16.0, "what": "around", "r": 6.2, "dmg": 0.6, "stun": 1.7, "wait": 0.35},
	"judge": {"name": "ดาบพิพากษา", "txt": "ดาบแสงตกใส่ศัตรูทั้งวง", "cd": 14.0, "what": "at", "r": 3.5, "dmg": 5.0, "stun": 0.8, "wait": 0.36},
	"rock": {"name": "ปราการหิน", "txt": "หินล้อมตัว โดนตีเบาลงครึ่ง 6 วินาที", "cd": 16.0, "what": "around", "r": 3.2, "dmg": 1.5, "wait": 0.2, "self": {"stone": 6.0}},
	"chain": {"name": "โซ่ดึง", "txt": "ดึงศัตรูตัวไกลเข้ามาจนมึน", "cd": 10.0, "what": "hook", "dmg": 1.8, "stun": 1.2, "wait": 0.22},
	"taunt": {"name": "ท้าทาย", "txt": "ศัตรูทุกตัวหันมาตีเรา เราแกร่งขึ้น", "cd": 14.0, "what": "around", "r": 9.0, "dmg": 0.2, "wait": 0.25, "taunt": true, "self": {"stone": 4.0}},
	"thorn": {"name": "เกราะหนาม", "txt": "โดนตีแล้วสะท้อนกลับ 8 วินาที", "cd": 18.0, "what": "buff", "self": {"thorn": 8.0}},
	"banner": {"name": "ธงศึก", "txt": "เราและผู้รับใช้ตีแรงขึ้น 25% 8 วินาที", "cd": 22.0, "what": "buff", "team": 14.0, "self": {"might": 8.0}},
	"rain": {"name": "ฝนมีด", "txt": "มีดเงาตกใส่ทั้งวง", "cd": 13.0, "what": "at", "r": 3.8, "dmg": 1.15, "hits": 5, "every": 0.15, "wait": 0.25},
	"disc": {"name": "วงจักรเงา", "txt": "จักรหมุนรอบตัว เดินไปด้วยได้", "cd": 12.0, "what": "around", "r": 3.6, "dmg": 0.9, "hits": 6, "every": 0.22, "wait": 0.1, "free": true},
	"step": {"name": "ก้าวพริบตา", "txt": "ฟันศัตรูทุกตัวในพริบตา", "cd": 16.0, "what": "step", "dmg": 3.2, "stun": 0.5},
	"smoke": {"name": "ระเบิดควัน", "txt": "ศัตรูมึน เราหายตัวชั่วครู่", "cd": 17.0, "what": "around", "r": 4.5, "dmg": 0.4, "stun": 1.7, "wait": 0.12, "self": {"hide": 2.0}},
	"drain": {"name": "ดูดเลือด", "txt": "ตีแล้วเลือดเพิ่ม 7 วินาที", "cd": 18.0, "what": "buff", "self": {"drain": 7.0}},
	"mark": {"name": "หมายหัว", "txt": "เป้าโดนตีแรงขึ้น 35% 8 วินาที", "cd": 14.0, "what": "at", "r": 1.1, "dmg": 1.2, "wait": 0.16, "mark": 8.0},
	"hole": {"name": "หลุมดำ", "txt": "ดูดศัตรูมารวมกันแล้วระเบิด", "cd": 20.0, "what": "at", "r": 4.8, "dmg": 1.3, "hits": 5, "every": 0.28, "pull": 3.4, "wait": 0.35, "stun": 0.9},
	"tornado": {"name": "พายุหมุน", "txt": "หอบศัตรูลอยขึ้นจนมึน", "cd": 15.0, "what": "at", "r": 3.4, "dmg": 1.0, "hits": 5, "every": 0.24, "pull": 1.2, "wait": 0.25, "stun": 1.5},
	"ray": {"name": "ลำแสงดารา", "txt": "ยิงทะลุทุกตัวเป็นเส้น", "cd": 13.0, "what": "line", "len": 11.2, "wide": 1.1, "dmg": 4.8, "wait": 0.25},
	"chainbolt": {"name": "สายฟ้าลูกโซ่", "txt": "กระโดดใส่ศัตรู 4 ตัว", "cd": 12.0, "what": "chain", "n": 4, "dmg": 3.4, "stun": 0.6, "wait": 0.18},
	"firewall": {"name": "กำแพงไฟ", "txt": "ไฟขวางทาง เผา 5 วินาที", "cd": 18.0, "what": "at", "r": 3.2, "dmg": 0.75, "hits": 10, "every": 0.5, "burn": 2.0, "wait": 0.25, "stay": true},
	"slow": {"name": "หยุดเวลา", "txt": "ศัตรูทุกตัวช้าลงครึ่งหนึ่ง 5 วินาที", "cd": 24.0, "what": "around", "r": 14.0, "dmg": 0.3, "wait": 0.3, "slow": 5.0},
	"erupt": {"name": "ปะทุลาวา", "txt": "ลาวาพุ่งเป็นแนวตรงหน้า", "cd": 14.0, "what": "line", "len": 8.5, "wide": 1.8, "dmg": 4.4, "stun": 0.8, "burn": 3.0, "wait": 0.40},
	"spin": {"name": "หมุนดาบ", "txt": "หมุนฟันไม่หยุด เดินไปด้วยได้", "cd": 13.0, "what": "around", "r": 4.2, "dmg": 1.15, "hits": 6, "every": 0.20, "wait": 0.12, "free": true},
	"stab": {"name": "แทงทะลวง", "txt": "แทงทะลุการ์ดจนเสียหลัก", "cd": 9.0, "what": "line", "len": 4.8, "wide": 1.1, "dmg": 4.8, "wait": 0.22},
	"blood": {"name": "เลือดแลกพลัง", "txt": "เสียเลือด 12% ตีแรงขึ้น 80% 7 วินาที", "cd": 20.0, "what": "buff", "cost": 0.12, "self": {"fury": 7.0}},
	"execute": {"name": "ฟันสังหาร", "txt": "ศัตรูเลือดน้อยกว่า 35% โดนแรง 2.5 เท่า", "cd": 15.0, "what": "at", "r": 2.0, "dmg": 4.2, "exec": [0.35, 2.5], "wait": 0.26},
	"pull": {"name": "วังวนดาบ", "txt": "ดูดศัตรูรอบตัวเข้ามาฟัน", "cd": 14.0, "what": "around", "r": 6.2, "dmg": 2.4, "pull": 9.0, "stun": 0.8, "wait": 0.24},
	"f_hundred": {"name": "หมัดร้อยเงา", "txt": "รัวหมัดเงาตรงหน้า ปิดด้วยหมัดหนัก", "cd": 10.0, "what": "around", "front": true, "r": 3.2, "dmg": 0.52, "hits": 8, "every": 0.09, "wait": 0.14, "then": [[0.88, {"what": "around", "front": true, "r": 3.8, "dmg": 2.2, "stun": 0.8, "push": 6.0}]]},
	"f_sky": {"name": "เสยทะลุเมฆ", "txt": "หมัดเสยยกศัตรูลอยขึ้นฟ้า", "cd": 8.0, "what": "around", "front": true, "r": 3.0, "dmg": 4.0, "stun": 1.0, "up": 7.0, "wait": 0.20},
	"f_wind": {"name": "ฝ่ามือผลักลม", "txt": "ฝ่ามือยักษ์ผลักทั้งแถวกระเด็น", "cd": 9.0, "what": "line", "len": 9.0, "wide": 1.6, "dmg": 4.2, "stun": 0.7, "push": 7.0, "wait": 0.26},
	"f_moon": {"name": "เตะกงจักร", "txt": "หมุนเตะรอบตัว 3 รอบ เดินไปด้วยได้", "cd": 11.0, "what": "around", "r": 3.8, "dmg": 1.55, "hits": 3, "every": 0.22, "push": 2.0, "wait": 0.18, "free": true},
	"f_quake": {"name": "ย่ำธรณี", "txt": "กระทืบพื้นสองระลอก ยืนหยัดโดนตีเบาลง", "cd": 14.0, "what": "around", "r": 4.6, "dmg": 3.0, "stun": 1.3, "up": 4.0, "wait": 0.32, "self": {"stone": 4.0}, "then": [[0.32, {"what": "around", "r": 6.8, "dmg": 1.5, "slow": 3.0}]]},
	"f_soar": {"name": "เข่าทะยาน", "txt": "พุ่งแทงเข่าใส่ตัวไกล เสียหลักหนัก", "cd": 9.0, "what": "rush", "r": 2.4, "dmg": 4.0, "stun": 1.2, "poise": 5.0, "push": 3.0, "secs": 0.30},
	"p_hp": {"name": "กายเหล็ก", "txt": "เลือดเพิ่ม 6% ต่อขั้น", "what": "pas", "stat": ["hp", 6.0]},
	"p_crit": {"name": "ตาเหยี่ยว", "txt": "คริติคอลเพิ่ม 3% ต่อขั้น", "what": "pas", "stat": ["crit", 3.0]},
	"p_regen": {"name": "ฟื้นตัว", "txt": "เลือดค่อยๆ เพิ่มตลอดเวลา", "what": "pas", "stat": ["regen", 0.18]},
	"p_walk": {"name": "เท้าไว", "txt": "เดินเร็วขึ้น 3% ต่อขั้น", "what": "pas", "stat": ["walk", 3.0]},
	"p_gold": {"name": "โชคทอง", "txt": "ได้เงินเพิ่ม 10% ต่อขั้น", "what": "pas", "stat": ["gold", 10.0]},
	"p_cd": {"name": "สมาธิ", "txt": "สกิลพร้อมเร็วขึ้น 3% ต่อขั้น", "what": "pas", "stat": ["cd", 3.0]},
	"p_res": {"name": "ผิวมังกร", "txt": "ป้องกันเพิ่ม 3% ต่อขั้น", "what": "pas", "stat": ["def", 3.0]},
	"p_dash": {"name": "พุ่งคู่", "txt": "หลบได้เพิ่ม 1 ครั้ง ขั้นสูงเติมเร็วขึ้น", "what": "pas", "stat": ["dash", 1.0]},
	"g_storm": {"name": "พายุสายฟ้า", "txt": "ฟ้าผ่าทั้งสนาม มึนทุกตัว", "cd": 12.0, "what": "around", "r": 14.0, "dmg": 4.8, "stun": 1.2, "wait": 0.34},
	"g_spear": {"name": "หอกอัสนี", "txt": "ขว้างหอกทะลุเป็นแนว", "cd": 8.0, "what": "line", "len": 12.5, "wide": 1.4, "dmg": 7.0, "wait": 0.24},
	"g_tide": {"name": "คลื่นยักษ์", "txt": "ซัดศัตรูกระเด็นไปทั้งแถว", "cd": 10.0, "what": "line", "len": 9.4, "wide": 3.2, "dmg": 4.8, "stun": 1.0, "push": 7.0, "wait": 0.3},
	"g_whirl": {"name": "น้ำวน", "txt": "ดูดศัตรูจมลงกลางวง", "cd": 12.0, "what": "at", "r": 4.8, "dmg": 1.4, "hits": 6, "every": 0.25, "pull": 3.4, "wait": 0.25, "stun": 1.0},
	"g_dash": {"name": "พริบตาเทพ", "txt": "หลบได้ 3 ครั้งติด เร็วขึ้น 6 วินาที", "cd": 11.0, "what": "buff", "self": {"wings": 6.0}},
	"g_sand": {"name": "พายุทะเลทราย", "txt": "ดูดศัตรูเข้ากลาง ตาพร่า", "cd": 12.0, "what": "at", "r": 4.8, "dmg": 1.15, "hits": 6, "every": 0.24, "pull": 2.6, "stun": 1.7, "wait": 0.28},
	"g_scale": {"name": "ชั่งหัวใจ", "txt": "เลือดน้อยกว่าครึ่ง โดนแรง 2 เท่า", "cd": 9.0, "what": "at", "r": 2.8, "dmg": 4.8, "exec": [0.5, 2.0], "wait": 0.30},
	"g_sun": {"name": "ดวงตาสุริยะ", "txt": "ดวงอาทิตย์เผาวงกว้างจากฟ้า", "cd": 14.0, "what": "at", "r": 6.2, "dmg": 1.9, "hits": 5, "every": 0.35, "burn": 3.0, "wait": 0.45},
	"g_scarab": {"name": "ด้วงคืนชีพ", "txt": "ถ้าล้มใน 20 วินาที จะลุกทันที", "cd": 30.0, "what": "buff", "self": {"scarab": 20.0}},
	"g_gung": {"name": "หอกไม่พลาดเป้า", "txt": "หอกยักษ์ตกใส่ตัวแรงสุด", "cd": 12.0, "what": "at", "strong": true, "r": 3.5, "dmg": 9.5, "stun": 1.5, "wait": 0.60},
	"g_rune": {"name": "อักษรรูนเยือกแข็ง", "txt": "แช่แข็งศัตรูรอบตัว 3 วินาที", "cd": 14.0, "what": "around", "r": 6.5, "dmg": 2.6, "stun": 3.0, "wait": 0.28},
	"g_smash": {"name": "ทุบสะเทือนฟ้า", "txt": "ทุบพื้น ล้มทั้งวง", "cd": 10.0, "what": "around", "r": 6.0, "dmg": 6.2, "stun": 1.4, "wait": 0.36},
	"g_roar": {"name": "ฟ้าคำราม", "txt": "ค้อนเรียกฟ้าผ่ารอบตัวไม่หยุด", "cd": 12.0, "what": "around", "r": 7.0, "dmg": 1.25, "hits": 6, "every": 0.30, "wait": 0.2, "free": true},
	"g_raven": {"name": "ฝูงอีกา", "txt": "รุมจิกต่อเนื่อง 5 วินาที", "cd": 13.0, "what": "at", "r": 3.8, "dmg": 0.85, "hits": 10, "every": 0.5, "wait": 0.25, "follow": true},
	"g_dead": {"name": "ปลุกกองทัพกระดูก", "txt": "เรียกโครงกระดูก 5 ตัวมาสู้ 12 วินาที", "cd": 16.0, "what": "summon", "n": 5, "t": 12.0, "dmg": 0.8, "wait": 0.3},
	"g_reap": {"name": "เคียวเกี่ยววิญญาณ", "txt": "กวาดกว้างตรงหน้า ดูดเลือด", "cd": 8.0, "what": "around", "r": 6.2, "front": true, "dmg": 5.0, "drain": 0.35, "wait": 0.20},
	"g_fear": {"name": "เสียงกรีดร้อง", "txt": "ศัตรูทุกตัวขวัญหนี 3 วินาที", "cd": 15.0, "what": "around", "r": 9.0, "dmg": 0.8, "stun": 3.0, "wait": 0.30},
	"g_ghost": {"name": "วิญญาณล้อมตัว", "txt": "กันดาเมจแล้วพุ่งใส่ศัตรู 5 ดวง", "cd": 12.0, "what": "shot", "count": 5, "home": true, "dmg": 2.0, "speed": 9.0, "wait": 0.25, "self": {"aegis": 3.0}},
	# only the weapons of the sets have these. then: what follows, [seconds after the first blow, what]
	"w_lion1": {"name": "ราชสีห์ตะลุย", "txt": "สิงห์แสงวิ่งทะลุแถว แล้วระเบิดปลายทาง", "cd": 12.0, "what": "line", "len": 10.0, "wide": 1.8, "dmg": 3.34, "push": 5.0, "wait": 0.30, "then": [[0.38, {"what": "ahead", "far": 8.0, "r": 3.6, "dmg": 2.29, "stun": 1.0}]]},
	"w_lion2": {"name": "แผงคอสุริยา", "txt": "ไฟสุริยะรอบตัว เราแกร่งและตีแรงขึ้น", "cd": 17.0, "what": "around", "r": 5.0, "dmg": 2.2, "stun": 0.8, "burn": 3.0, "wait": 0.25, "self": {"stone": 5.0, "might": 6.0}},
	"w_moth1": {"name": "ระบำผีเสื้อราตรี", "txt": "พริบตาฟันทุกตัว ทิ้งละอองพิษระเบิด", "cd": 14.0, "what": "step", "dmg": 2.38, "stun": 0.4, "burn": 3.0, "then": [[0.95, {"what": "around", "r": 4.4, "dmg": 2.11, "slow": 3.0}]]},
	"w_moth2": {"name": "ละอองฝัน", "txt": "ละอองปีกทำให้ช้าและติดพิษ เราหายตัว", "cd": 15.0, "what": "at", "r": 4.0, "dmg": 0.57, "hits": 6, "every": 0.35, "slow": 3.0, "burn": 1.5, "wait": 0.25, "stay": true, "self": {"hide": 1.6}},
	"w_lotus1": {"name": "บัวหิมะเก้าชั้น", "txt": "บัวน้ำแข็งบานทีละชั้น แล้วแตกกระจาย", "cd": 15.0, "what": "at", "r": 4.2, "dmg": 1.14, "hits": 3, "every": 0.34, "stun": 1.2, "slow": 3.0, "wait": 0.25, "then": [[1.15, {"what": "at", "r": 4.8, "dmg": 2.99, "stun": 1.6}]]},
	"w_lotus2": {"name": "กลีบเหมันต์", "txt": "กลีบน้ำแข็ง 8 กลีบพุ่งหาเป้าเอง", "cd": 9.0, "what": "shot", "count": 8, "home": true, "dmg": 0.49, "speed": 13.0, "wait": 0.20},
	"w_magma1": {"name": "ผ่านรกโลกันตร์", "txt": "ฟันแผ่นดินแยก ลาวาปะทุสองรอบ", "cd": 14.0, "what": "line", "len": 11.0, "wide": 1.8, "dmg": 3.87, "stun": 0.8, "burn": 3.0, "wait": 0.42, "then": [[0.50, {"what": "line", "len": 11.0, "wide": 2.8, "dmg": 2.46, "burn": 3.0}]]},
	"w_magma2": {"name": "เขาอสูรขวิด", "txt": "พุ่งขวิดศัตรูลอย แล้วคลั่ง 4 วินาที", "cd": 13.0, "what": "rush", "r": 2.8, "dmg": 3.34, "stun": 1.0, "up": 6.4, "secs": 0.38, "self": {"fury": 4.0}},
	"w_tort1": {"name": "กระดองหมื่นปี", "txt": "กระดองคุ้มกาย แล้วระเบิดแรงสะสม", "cd": 18.0, "what": "buff", "team": 14.0, "self": {"aegis": 2.6}, "then": [[2.6, {"what": "around", "r": 6.5, "dmg": 5.78, "stun": 1.4, "push": 5.0, "boom": true}]]},
	"w_tort2": {"name": "งูดำรัดวิญญาณ", "txt": "งูยักษ์รัดศัตรูมารวมกันจนมึน", "cd": 13.0, "what": "at", "r": 4.4, "dmg": 0.81, "hits": 5, "every": 0.25, "pull": 2.8, "stun": 1.6, "wait": 0.28},
	"w_bird1": {"name": "หงส์เพลิงผงาดฟ้า", "txt": "กลายเป็นหงส์โฉบลง ไฟระเบิดสองชั้น", "cd": 14.0, "what": "rush", "high": true, "r": 3.2, "dmg": 2.45, "burn": 3.0, "stun": 0.8, "secs": 0.55, "then": [[0.28, {"what": "around", "r": 5.0, "dmg": 1.77, "burn": 3.0}], [0.65, {"what": "shot", "count": 6, "home": true, "dmg": 0.41, "speed": 12.0}]]},
	"w_bird2": {"name": "ฝนขนนกเพลิง", "txt": "ขนนกไฟตกตามเป้าไม่หยุด", "cd": 12.0, "what": "at", "r": 4.0, "dmg": 0.66, "hits": 8, "every": 0.16, "burn": 2.0, "wait": 0.25, "follow": true},
	"w_drag1": {"name": "มังกรครามทะลวงฟ้า", "txt": "มังกรพุ่งทะลุแถว สายฟ้าแตกแขนงตาม", "cd": 14.0, "what": "line", "len": 14.0, "wide": 2.0, "dmg": 4.08, "stun": 0.6, "push": 5.0, "wait": 0.36, "then": [[0.55, {"what": "chain", "n": 5, "dmg": 1.44, "stun": 0.5}]]},
	"w_drag2": {"name": "ไข่มุกเรียกพายุ", "txt": "ไข่มุกดูดศัตรูใต้พายุ เราได้เลือดคืน", "cd": 16.0, "what": "at", "r": 4.8, "dmg": 0.81, "hits": 7, "every": 0.28, "pull": 2.4, "drain": 0.06, "stun": 0.5, "wait": 0.32},
	"w_tiger1": {"name": "พยัคฆ์ฉีกฟ้า", "txt": "กรงเล็บสามจังหวะ ใกล้ตายโดนแรงขึ้น", "cd": 12.0, "what": "line", "len": 8.0, "wide": 2.4, "dmg": 1.61, "wait": 0.20, "then": [[0.24, {"what": "line", "len": 8.5, "wide": 2.4, "dmg": 1.61, "stun": 0.3}], [0.54, {"what": "line", "len": 9.5, "wide": 2.8, "dmg": 2.38, "stun": 0.8, "exec": [0.35, 1.8], "poise": 6.0}]]},
	"w_tiger2": {"name": "เขี้ยวสายฟ้าขาว", "txt": "กระโจนใส่ สายฟ้าระเบิดรอบตัวซ้ำ ๆ", "cd": 13.0, "what": "rush", "high": true, "r": 3.2, "dmg": 2.72, "stun": 1.0, "secs": 0.48, "then": [[0.25, {"what": "around", "r": 4.6, "dmg": 0.85}], [0.50, {"what": "around", "r": 5.0, "dmg": 0.85}], [0.75, {"what": "around", "r": 5.4, "dmg": 1.19, "stun": 0.6}]]},
	"w_spear": {"name": "อัสนีสิบทิศ", "txt": "ฟ้าผ่ารอบทิศ กระโดดต่อ แล้วผ่าตัวแรงสุด", "cd": 14.0, "what": "around", "r": 7.0, "dmg": 1.72, "stun": 0.8, "wait": 0.32, "then": [[0.35, {"what": "chain", "n": 6, "dmg": 1.32, "stun": 0.4}], [0.85, {"what": "at", "strong": true, "r": 3.2, "dmg": 3.3, "stun": 1.2}]]},
	"w_sea": {"name": "สมุทรคำรณ", "txt": "คลื่นซัดไป น้ำวนดูดกลับ คลื่นซัดซ้ำ", "cd": 14.0, "what": "line", "len": 11.0, "wide": 3.0, "dmg": 2.24, "push": 5.0, "wait": 0.32, "then": [[0.45, {"what": "at", "r": 5.0, "dmg": 1.06, "pull": 5.0, "stun": 0.8}], [1.0, {"what": "line", "len": 12.0, "wide": 3.4, "dmg": 2.51, "push": 6.0, "stun": 0.8}]]},
	"w_khop": {"name": "พิพากษาสุสาน", "txt": "พริบตาฟัน แล้วตาชั่งตัดสินตัวที่อ่อนแรง", "cd": 13.0, "what": "step", "dmg": 1.9, "stun": 0.4, "then": [[0.95, {"what": "at", "r": 3.4, "dmg": 3.95, "exec": [0.5, 1.7], "stun": 0.8}]]},
	"w_wand1": {"name": "เนตรสุริยะผลาญ", "txt": "ลำแสงกวาดสนาม 4 เส้น ปิดด้วยแสงจากฟ้า", "cd": 15.0, "what": "line", "len": 14.0, "wide": 1.4, "turn": -0.45, "dmg": 1.12, "burn": 3.0, "wait": 0.32, "then": [[0.16, {"what": "line", "len": 14.0, "wide": 1.4, "turn": -0.15, "dmg": 1.12, "burn": 3.0}], [0.32, {"what": "line", "len": 14.0, "wide": 1.4, "turn": 0.15, "dmg": 1.12, "burn": 3.0}], [0.48, {"what": "line", "len": 14.0, "wide": 1.4, "turn": 0.45, "dmg": 1.12, "burn": 3.0}], [0.95, {"what": "at", "r": 4.4, "dmg": 2.77, "burn": 4.0, "stun": 0.8}]]},
	"w_hamm": {"name": "ค้อนสายฟ้าวนกลับ", "txt": "ขว้างค้อนทะลุไป วนกลับ แล้วทุบสะเทือน", "cd": 13.0, "what": "line", "len": 12.0, "wide": 1.5, "dmg": 2.11, "stun": 0.6, "wait": 0.28, "then": [[0.55, {"what": "line", "len": 12.0, "wide": 1.8, "dmg": 1.98, "stun": 0.4}], [0.95, {"what": "around", "r": 5.4, "dmg": 2.38, "stun": 1.2}]]},
	"w_gung": {"name": "หอกพันรูน", "txt": "หอกรูนตกเป็นฝน ปิดด้วยหอกยักษ์", "cd": 15.0, "what": "at", "r": 4.4, "dmg": 0.56, "hits": 7, "every": 0.13, "wait": 0.35, "then": [[1.25, {"what": "at", "strong": true, "r": 4.4, "dmg": 3.56, "stun": 1.6}]]},
	"w_reap": {"name": "เก็บเกี่ยวหมื่นวิญญาณ", "txt": "เคียวกวาดดูดเลือด วิญญาณออกล่า 8 ดวง", "cd": 14.0, "what": "around", "r": 6.0, "dmg": 2.52, "drain": 0.22, "wait": 0.24, "then": [[0.40, {"what": "shot", "count": 8, "home": true, "dmg": 0.45, "speed": 9.0}], [1.05, {"what": "around", "r": 6.4, "dmg": 1.32, "slow": 3.0}]]},
	"w_fang1": {"name": "กรงเล็บโลกันตร์", "txt": "พุ่งทะลุ แล้วกรงเล็บผีผุดจากพื้น 3 ครั้ง", "cd": 12.0, "what": "rush", "through": true, "r": 2.4, "dmg": 2.38, "secs": 0.22, "stun": 0.5, "burn": 3.0, "then": [[0.28, {"what": "at", "r": 3.2, "dmg": 1.06}], [0.50, {"what": "at", "r": 3.6, "dmg": 1.06}], [0.75, {"what": "at", "r": 4.2, "dmg": 1.58, "stun": 1.0}]]},
	# the flying arms of the six schools
	"w_jade1": {"name": "หมื่นกระบี่ใบหยก", "txt": "ฝูงกระบี่ 36 เล่มว่ายไปรุมศัตรูไม่หยุด", "cd": 13.0, "what": "at", "r": 4.2, "dmg": 0.74, "hits": 8, "every": 0.13, "wait": 0.45, "follow": true, "stun": 0.3},
	"w_jade2": {"name": "ค่ายกระบี่คุ้มกาย", "txt": "กระบี่หมุนล้อมตัว กันดาเมจและฟันรอบทิศ", "cd": 17.0, "what": "around", "r": 3.9, "dmg": 0.62, "hits": 6, "every": 0.32, "wait": 0.25, "free": true, "self": {"aegis": 2.2, "stone": 5.0}},
	"w_star1": {"name": "เจ็ดดาราร่วงฟ้า", "txt": "ดาบยักษ์ 7 เล่มตกทีละดวง แล้วระเบิดทั้งวง", "cd": 16.0, "what": "at", "r": 4.4, "dmg": 0.80, "hits": 7, "every": 0.15, "wait": 0.45, "then": [[1.25, {"what": "at", "r": 5.2, "dmg": 2.6, "stun": 1.4}]]},
	"w_star2": {"name": "ผนึกดาวเหนือ", "txt": "ดาบดาวปักเป็นวง ดูดศัตรูเข้ากลางแล้วตรึงไว้", "cd": 15.0, "what": "at", "r": 5.0, "dmg": 0.70, "hits": 5, "every": 0.26, "pull": 3.2, "stun": 1.8, "slow": 3.0, "wait": 0.35},
	"w_qin1": {"name": "บทเพลงเจ็ดสายพิฆาต", "txt": "ดีดพิณปล่อยคมเสียงเจ็ดสายแผ่ไปข้างหน้า", "cd": 13.0, "what": "line", "len": 12.0, "wide": 1.7, "turn": -0.36, "dmg": 1.30, "wait": 0.30, "then": [[0.14, {"what": "line", "len": 13.0, "wide": 1.7, "dmg": 1.30}], [0.28, {"what": "line", "len": 12.0, "wide": 1.7, "turn": 0.36, "dmg": 1.30}], [0.55, {"what": "line", "len": 14.0, "wide": 3.4, "dmg": 1.90, "stun": 0.8}]]},
	"w_qin2": {"name": "เพลงกล่อมวิญญาณ", "txt": "เสียงพิณกล่อมศัตรูให้ช้าลง และฟื้นเลือดทั้งทีม", "cd": 18.0, "what": "around", "r": 7.5, "dmg": 0.62, "hits": 4, "every": 0.40, "slow": 4.0, "stun": 0.5, "heal": 0.10, "wait": 0.30, "free": true},
	"w_ink1": {"name": "มังกรหมึกกลืนฟ้า", "txt": "ดาบนับร้อยต่อเป็นมังกร พุ่งกลืนทั้งแถว", "cd": 15.0, "what": "line", "len": 14.0, "wide": 2.2, "dmg": 3.60, "push": 5.0, "stun": 0.6, "wait": 0.40, "then": [[0.60, {"what": "ahead", "far": 9.0, "r": 4.6, "dmg": 2.6, "stun": 1.0}]]},
	"w_ink2": {"name": "เกล็ดมังกรแตกกระจาย", "txt": "มังกรขดรอบตัว แล้วแตกเป็นดาบไล่ล่า 10 เล่ม", "cd": 11.0, "what": "shot", "count": 10, "home": true, "dmg": 0.58, "speed": 14.0, "wait": 0.35, "self": {"stone": 3.0}},
	"w_sickle1": {"name": "โซ่อสรพิษลากวิญญาณ", "txt": "โซ่เจ็ดเส้นพุ่งออกไปเกี่ยวศัตรูลากเข้ามาฟัน", "cd": 13.0, "what": "around", "r": 7.0, "dmg": 1.70, "pull": 9.0, "stun": 0.9, "wait": 0.38, "then": [[0.45, {"what": "around", "r": 4.4, "dmg": 2.3, "drain": 0.10}]]},
	"w_sickle2": {"name": "พายุเคียวโลหิต", "txt": "เคียวหมุนรอบตัวไม่หยุด ดูดเลือดคืน", "cd": 13.0, "what": "around", "r": 4.2, "dmg": 0.76, "hits": 7, "every": 0.17, "drain": 0.08, "wait": 0.12, "free": true},
	"w_ice1": {"name": "บัวกระบี่เหมันต์", "txt": "กระบี่น้ำแข็งบานเป็นดอกบัวสามชั้น แช่แข็งทั้งวง", "cd": 15.0, "what": "at", "r": 4.6, "dmg": 1.20, "hits": 3, "every": 0.34, "stun": 1.3, "slow": 3.0, "wait": 0.30, "then": [[1.15, {"what": "at", "r": 5.2, "dmg": 2.3, "stun": 0.8}]]},
	"w_ice2": {"name": "กลีบน้ำแข็งพันลี้", "txt": "กระบี่น้ำแข็ง 8 เล่มพุ่งหาเป้าเอง", "cd": 9.0, "what": "shot", "count": 8, "home": true, "dmg": 0.56, "speed": 14.0, "wait": 0.25},
	"w_umb1": {"name": "ร่มเหมยร่ายรำ", "txt": "ร่มหกคันหมุนออกรอบตัว กันกระสุนและเฉือนศัตรู", "cd": 14.0, "what": "around", "r": 4.6, "dmg": 0.72, "hits": 6, "every": 0.22, "wait": 0.18, "free": true, "self": {"aegis": 1.6}},
	"w_umb2": {"name": "ฝนกลีบโลหิต", "txt": "ร่มกางกลางฟ้า โปรยกลีบดอกคมเหมือนมีด", "cd": 13.0, "what": "at", "r": 4.2, "dmg": 0.62, "hits": 8, "every": 0.18, "slow": 2.0, "wait": 0.30, "follow": true},
	"w_flame1": {"name": "ปีกหงส์พันดาบ", "txt": "กางปีกดาบพุ่งโฉบใส่ ไฟระเบิดสองชั้น", "cd": 13.0, "what": "rush", "high": true, "r": 3.2, "dmg": 2.5, "burn": 3.0, "stun": 0.8, "secs": 0.52, "then": [[0.26, {"what": "around", "r": 5.0, "dmg": 1.9, "burn": 3.0}]]},
	"w_flame2": {"name": "พายุขนหงส์เพลิง", "txt": "ดาบขนหงส์ตกตามเป้าเป็นฝนไฟ", "cd": 12.0, "what": "at", "r": 4.0, "dmg": 0.64, "hits": 8, "every": 0.15, "burn": 2.0, "wait": 0.30, "follow": true},
	"w_fan1": {"name": "ตานกยูงพันลำแสง", "txt": "รำแพนหางนกยูง ยิงลำแสงกวาดสามทิศ", "cd": 13.0, "what": "line", "len": 13.0, "wide": 1.5, "turn": -0.40, "dmg": 1.45, "wait": 0.40, "then": [[0.16, {"what": "line", "len": 13.0, "wide": 1.5, "turn": 0.40, "dmg": 1.45}], [0.36, {"what": "line", "len": 14.0, "wide": 2.4, "dmg": 2.4, "stun": 0.8}]]},
	"w_fan2": {"name": "พายุพัดเหล็ก", "txt": "พัดหมุนเป็นพายุ หอบศัตรูลอยเข้ากลาง", "cd": 15.0, "what": "at", "r": 4.0, "dmg": 0.78, "hits": 7, "every": 0.20, "pull": 2.0, "up": 5.0, "stun": 1.0, "wait": 0.28},
	"w_sun1": {"name": "กงล้อสุริยะบดฟ้า", "txt": "วงล้อดาบกลิ้งออกไปเผาทั้งแถว แล้ววนกลับ", "cd": 13.0, "what": "line", "len": 12.0, "wide": 1.9, "dmg": 2.1, "burn": 3.0, "wait": 0.32, "then": [[0.60, {"what": "line", "len": 12.0, "wide": 1.9, "dmg": 2.1, "burn": 3.0, "stun": 0.7}]]},
	"w_sun2": {"name": "ตะวันสิบสองพิพากษา", "txt": "ดาบตะวัน 12 เล่มลอยเป็นวง แล้วแทงลงพร้อมกัน", "cd": 16.0, "what": "at", "r": 5.0, "dmg": 4.4, "burn": 4.0, "stun": 1.3, "wait": 0.85},
	"w_ring1": {"name": "จักรจันทร์ล่าวิญญาณ", "txt": "จักรชิ่งใส่ศัตรูทีละตัว 6 ครั้ง", "cd": 11.0, "what": "chain", "n": 6, "dmg": 1.75, "stun": 0.4, "wait": 0.20, "then": [[0.55, {"what": "chain", "n": 4, "dmg": 1.2}]]},
	"w_ring2": {"name": "วงโคจรจันทรา", "txt": "จักรโคจรรอบตัวสามวง เดินไปฟันไป", "cd": 13.0, "what": "around", "r": 4.0, "dmg": 0.66, "hits": 9, "every": 0.18, "wait": 0.12, "free": true},
	"w_storm1": {"name": "ห่าฝนทวนอัสนี", "txt": "ทวนตกจากฟ้าเป็นห่าฝน สายฟ้าโยงถึงกัน", "cd": 15.0, "what": "at", "r": 4.8, "dmg": 0.70, "hits": 8, "every": 0.14, "wait": 0.38, "then": [[1.30, {"what": "at", "r": 5.2, "dmg": 2.9, "stun": 1.4}]]},
	"w_storm2": {"name": "ทวนมังกรทะลวง", "txt": "ทวนยักษ์พุ่งทะลุทั้งแถวพร้อมสายฟ้า", "cd": 12.0, "what": "line", "len": 13.0, "wide": 1.8, "dmg": 4.6, "stun": 0.9, "push": 4.0, "wait": 0.32},
	"w_bell1": {"name": "ระฆังทองครอบฟ้า", "txt": "ระฆังครอบตัวกันทั้งทีม แล้วดังระเบิดแรงสะสม", "cd": 18.0, "what": "buff", "team": 14.0, "self": {"aegis": 2.8}, "then": [[2.8, {"what": "around", "r": 6.8, "dmg": 5.6, "stun": 1.5, "push": 5.0, "boom": true}]]},
	"w_bell2": {"name": "เสียงระฆังสะกดใจ", "txt": "ตีระฆังสามครั้ง คลื่นเสียงแผ่กว้างจนมึน", "cd": 15.0, "what": "around", "r": 7.5, "dmg": 1.05, "hits": 3, "every": 0.42, "stun": 1.5, "wait": 0.32},
	"w_brush1": {"name": "ตวัดหมึกผ่าสวรรค์", "txt": "ตวัดพู่กันเป็นคลื่นหมึกไขว้ผ่าทั้งแถว", "cd": 12.0, "what": "line", "len": 12.0, "wide": 2.0, "dmg": 2.0, "wait": 0.28, "then": [[0.26, {"what": "line", "len": 12.0, "wide": 2.0, "dmg": 2.0}], [0.55, {"what": "ahead", "far": 6.5, "r": 4.4, "dmg": 2.2, "slow": 3.0}]]},
	"w_brush2": {"name": "ฝูงนกหมึกคืนชีพ", "txt": "วาดนก 7 ตัวให้มีชีวิต บินเข้าจิกเป้าเอง", "cd": 11.0, "what": "shot", "count": 7, "home": true, "dmg": 0.70, "speed": 12.0, "wait": 0.32},
	# only the servants have these, see pets.gd
	"n_aegis1": {"name": "ดาบผ่ารุ่งอรุณ", "txt": "ฟันคลื่นแสงสองสายทะลุทั้งแถว", "cd": 7.0, "what": "line", "len": 12.0, "wide": 1.6, "dmg": 2.3, "wait": 0.22, "then": [[0.22, {"what": "line", "len": 13.0, "wide": 1.8, "dmg": 2.3, "stun": 0.5}]]},
	"n_aegis2": {"name": "ลำแสงพิพากษา", "txt": "ปืนยิงลำแสงต่อเนื่องกวาดตรงหน้า", "cd": 10.0, "what": "line", "len": 16.0, "wide": 1.2, "dmg": 1.0, "wait": 0.35, "then": [[0.14, {"what": "line", "len": 16.0, "wide": 1.2, "dmg": 1.0}], [0.28, {"what": "line", "len": 16.0, "wide": 1.2, "dmg": 1.0}], [0.42, {"what": "line", "len": 16.0, "wide": 1.8, "dmg": 1.9, "stun": 0.8, "push": 2.0}]]},
	"n_aegis3": {"name": "ค่ายโล่แสง", "txt": "โดรนกางโล่กันทั้งทีม แล้วระเบิดออก", "cd": 17.0, "what": "buff", "team": 14.0, "self": {"aegis": 2.6}, "then": [[2.4, {"what": "around", "r": 6.0, "dmg": 3.4, "stun": 1.0, "push": 4.0}]]},
	"n_aegis4": {"name": "ปืนใหญ่ฟ้าสาง", "txt": "เสาแสงยักษ์ตกจากฟ้า 5 ครั้งแล้วระเบิด", "cd": 20.0, "what": "at", "r": 5.0, "dmg": 1.0, "hits": 5, "every": 0.16, "wait": 0.55, "then": [[1.15, {"what": "at", "r": 6.4, "dmg": 4.2, "stun": 1.6}]]},
	"n_shadow1": {"name": "เงาแยกสังหาร", "txt": "หายตัวไล่ฟันศัตรู 5 ตัว", "cd": 9.0, "what": "step", "dmg": 1.45},
	"n_shadow2": {"name": "ห่ากระสุนโลหิต", "txt": "กระสุน 8 นัดเลี้ยวหาเป้า ดูดเลือดคืน", "cd": 9.0, "what": "shot", "count": 8, "home": true, "dmg": 0.55, "speed": 20.0, "wait": 0.2, "drain": 0.25},
	"n_shadow3": {"name": "กรงเล็บรัตติกาล", "txt": "โดรนลากศัตรูเข้ามาแล้วฉีกรอบตัว", "cd": 13.0, "what": "around", "r": 5.2, "dmg": 0.70, "hits": 5, "every": 0.16, "wait": 0.25, "pull": 2.4, "drain": 0.15},
	"n_shadow4": {"name": "คมเขี้ยวปิดฉาก", "txt": "พุ่งทะลุ ยิ่งศัตรูใกล้ตายยิ่งแรง", "cd": 18.0, "what": "rush", "through": true, "secs": 0.28, "r": 3.6, "dmg": 4.6, "exec": [0.4, 1.8], "then": [[0.30, {"what": "around", "r": 5.0, "dmg": 2.6, "stun": 0.8}]]},
	"n_divine1": {"name": "ขนนกแสงพันสาย", "txt": "ปีกยิงขนนกแสง 10 เส้นหาเป้าเอง", "cd": 8.0, "what": "shot", "count": 10, "home": true, "dmg": 0.42, "speed": 17.0, "wait": 0.25},
	"n_divine2": {"name": "ศรสวรรค์ทะลุเมฆ", "txt": "ศรแสงเส้นเดียวทะลุไกลที่สุด", "cd": 11.0, "what": "line", "len": 20.0, "wide": 1.5, "dmg": 4.4, "stun": 0.8, "wait": 0.55},
	"n_divine3": {"name": "ปีกโอบคุ้ม", "txt": "ฟื้นเลือดทั้งทีม 25% ลดดาเมจครึ่งหนึ่ง 6 วินาที", "cd": 20.0, "what": "buff", "team": 14.0, "heal": 0.25, "self": {"stone": 6.0}, "then": [[0.5, {"what": "around", "r": 6.0, "dmg": 1.8, "stun": 0.6}]]},
	"n_divine4": {"name": "พิธีอภิเษกฟ้า", "txt": "เสาแสงสวรรค์ 8 ต้นไล่ลงรอบเป้า", "cd": 21.0, "what": "at", "r": 5.2, "dmg": 0.85, "hits": 8, "every": 0.15, "wait": 0.5, "then": [[1.45, {"what": "at", "r": 6.4, "dmg": 3.6, "stun": 1.4}]]},
	"n_titan1": {"name": "บุกทะลวงเหล็กกล้า", "txt": "พุ่งชนกระเด็นทั้งกลุ่ม", "cd": 9.0, "what": "rush", "secs": 0.42, "r": 3.6, "dmg": 3.0, "stun": 1.2, "push": 5.0},
	"n_titan2": {"name": "ปืนกลหกลำกล้อง", "txt": "กราดยิง 16 นัดไม่หยุด", "cd": 10.0, "what": "shot", "count": 16, "home": true, "dmg": 0.32, "speed": 30.0, "wait": 0.25},
	"n_titan3": {"name": "จรวดปูพรม", "txt": "จรวด 8 ลูกถล่มเป็นวงกว้าง", "cd": 14.0, "what": "at", "r": 5.0, "dmg": 0.80, "hits": 8, "every": 0.12, "wait": 0.55, "stun": 0.3, "burn": 2.0},
	"n_titan4": {"name": "หมัดแยกพิภพ", "txt": "กระโดดทุบพื้น แผ่นดินแตกรอบตัว", "cd": 21.0, "what": "rush", "high": true, "secs": 0.62, "r": 5.6, "dmg": 4.6, "stun": 1.8, "then": [[0.35, {"what": "around", "r": 8.0, "dmg": 2.8, "stun": 0.8, "push": 4.0}]]},
	"n_meteor1": {"name": "ดาวตกเฉือน", "txt": "พุ่งทะลุไวจนเห็นแค่เส้นแดง", "cd": 6.5, "what": "rush", "through": true, "secs": 0.24, "r": 3.0, "dmg": 2.6, "burn": 2.0},
	"n_meteor2": {"name": "อัสนีโลหิต", "txt": "สายฟ้าแดงโยงศัตรู 8 ตัว", "cd": 10.0, "what": "chain", "n": 8, "dmg": 2.0, "stun": 0.5, "wait": 0.2},
	"n_meteor3": {"name": "พายุใบมีดเพลิง", "txt": "โดรนหมุนเป็นวงฟันรอบตัว เดินได้", "cd": 13.0, "what": "around", "r": 4.6, "dmg": 0.62, "hits": 7, "every": 0.17, "wait": 0.2, "free": true, "burn": 2.0},
	"n_meteor4": {"name": "อุกกาบาตดิ่งนรก", "txt": "ทะยานขึ้นฟ้าแล้วดิ่งใส่เป้า", "cd": 19.0, "what": "rush", "high": true, "secs": 0.58, "r": 5.2, "dmg": 5.2, "stun": 1.4, "burn": 3.0, "then": [[0.28, {"what": "around", "r": 6.8, "dmg": 2.2, "burn": 3.0}]]},
	"n_nexus1": {"name": "หลุมดำพกพา", "txt": "ดูดศัตรูมารวมแล้วบีบให้ระเบิด", "cd": 12.0, "what": "at", "r": 5.0, "dmg": 0.45, "hits": 6, "every": 0.17, "wait": 0.3, "pull": 3.0, "then": [[1.25, {"what": "at", "r": 5.0, "dmg": 2.6, "stun": 1.0}]]},
	"n_nexus2": {"name": "คลื่นพัลซาร์", "txt": "วงแหวนยิงคลื่นเป็นแถว ศัตรูช้าลง", "cd": 9.0, "what": "line", "len": 15.0, "wide": 1.8, "dmg": 1.5, "slow": 3.0, "wait": 0.3, "then": [[0.20, {"what": "line", "len": 15.0, "wide": 1.8, "dmg": 1.5, "slow": 3.0}], [0.40, {"what": "line", "len": 15.0, "wide": 1.8, "dmg": 1.5, "slow": 3.0}]]},
	"n_nexus3": {"name": "ข่ายดาวหน่วงเวลา", "txt": "วงโคจรแช่ศัตรูรอบตัว ตีแรงขึ้น 6 วินาที", "cd": 17.0, "what": "around", "r": 7.0, "dmg": 1.6, "slow": 5.0, "stun": 1.0, "wait": 0.4, "self": {"might": 6.0}},
	"n_nexus4": {"name": "ดาราจักรถล่ม", "txt": "ดาวทั้งวงร่วงใส่เป้าแล้วยุบเป็นจุดเดียว", "cd": 22.0, "what": "at", "r": 5.6, "dmg": 0.70, "hits": 10, "every": 0.12, "wait": 0.5, "then": [[1.55, {"what": "at", "r": 7.0, "dmg": 4.4, "stun": 1.6, "pull": 3.0}]]},
	"sv_wolf1": {"name": "กระโจนเหมันต์", "txt": "กระโจนกัด น้ำแข็งแตกรอบตัว ศัตรูช้าลง", "cd": 9.0, "what": "rush", "high": true, "r": 2.8, "dmg": 2.6, "stun": 0.8, "slow": 3.0, "secs": 0.42, "then": [[0.18, {"what": "around", "r": 4.4, "dmg": 1.3, "slow": 3.0}]]},
	"sv_wolf2": {"name": "หอนจันทร์เยือก", "txt": "ศัตรูรอบตัวช้าลง เราตีแรงขึ้น 6 วินาที", "cd": 16.0, "what": "around", "r": 8.0, "dmg": 1.0, "slow": 5.0, "stun": 0.6, "wait": 0.45, "team": 20.0, "self": {"might": 6.0}},
	"sv_tiger1": {"name": "เขี้ยวอัสนีไล่ล่า", "txt": "สายฟ้ากระโดดใส่ศัตรู 6 ตัว", "cd": 9.0, "what": "chain", "n": 6, "dmg": 2.3, "stun": 0.6, "wait": 0.20},
	"sv_tiger2": {"name": "พยัคฆ์คำรามฟ้า", "txt": "คำรามจนมึน แล้วฟ้าผ่ารอบตัว 3 ระลอก", "cd": 15.0, "what": "around", "r": 6.0, "dmg": 1.6, "stun": 1.3, "wait": 0.35, "then": [[0.30, {"what": "around", "r": 6.4, "dmg": 1.1}], [0.60, {"what": "around", "r": 6.8, "dmg": 1.1}], [0.95, {"what": "around", "r": 7.2, "dmg": 1.8, "stun": 0.8}]]},
	"sv_horse1": {"name": "ควบทะลวงยมโลก", "txt": "กองอาชาผีวิ่งทะลุแถว ดูดเลือดคืนให้นาย", "cd": 10.0, "what": "line", "len": 13.0, "wide": 2.2, "dmg": 3.0, "push": 5.0, "drain": 0.12, "wait": 0.28},
	"sv_horse2": {"name": "ประตูวิญญาณ", "txt": "หัวกะโหลก 8 ดวงออกล่าศัตรูเอง", "cd": 14.0, "what": "shot", "count": 8, "home": true, "dmg": 0.75, "speed": 11.0, "wait": 0.32},
	"sv_qilin1": {"name": "เมฆามงคลหยก", "txt": "ฟื้นเลือดเจ้านาย 22% และกันดาเมจ 2.5 วินาที", "cd": 20.0, "what": "buff", "team": 24.0, "heal": 0.22, "self": {"aegis": 2.5}},
	"sv_qilin2": {"name": "เสาหยกพิทักษ์ฟ้า", "txt": "เสาหยกผุดล้อมศัตรูจนมึน แล้วระเบิด", "cd": 13.0, "what": "at", "r": 4.0, "dmg": 0.9, "hits": 3, "every": 0.24, "stun": 1.2, "wait": 0.28, "then": [[0.90, {"what": "at", "r": 4.6, "dmg": 2.2, "stun": 0.8}]]},
	"sv_pega1": {"name": "ปีกแสงโอลิมปัส", "txt": "ม้าแสงพุ่งทะลุแถว ขนนกตามไล่ล่า", "cd": 11.0, "what": "line", "len": 14.0, "wide": 2.2, "dmg": 2.5, "stun": 0.5, "wait": 0.28, "then": [[0.35, {"what": "shot", "count": 6, "dmg": 0.45, "speed": 15.0}]]},
	"sv_pega2": {"name": "อัสนีกีบสวรรค์", "txt": "กระทืบเท้าเรียกฟ้าผ่าตามเป้า 6 ครั้ง", "cd": 13.0, "what": "at", "r": 3.8, "dmg": 0.85, "hits": 6, "every": 0.18, "stun": 0.5, "wait": 0.35, "follow": true},
	"sv_sphinx1": {"name": "เนตรสุริยะพิพากษา", "txt": "ลำแสงจากดวงตากวาดสนาม 3 เส้น เผาไหม้", "cd": 11.0, "what": "line", "len": 15.0, "wide": 1.5, "turn": -0.35, "dmg": 1.5, "burn": 3.0, "wait": 0.30, "then": [[0.18, {"what": "line", "len": 15.0, "wide": 1.5, "dmg": 1.5, "burn": 3.0}], [0.36, {"what": "line", "len": 15.0, "wide": 1.5, "turn": 0.35, "dmg": 1.5, "burn": 3.0}]]},
	"sv_sphinx2": {"name": "ทรายดูดพีระมิด", "txt": "ทรายดูดศัตรูเข้ากลาง แล้วพีระมิดแสงทับ", "cd": 16.0, "what": "at", "r": 5.0, "dmg": 0.45, "hits": 5, "every": 0.24, "pull": 2.8, "wait": 0.28, "then": [[1.35, {"what": "at", "r": 4.6, "dmg": 3.4, "stun": 1.4, "exec": [0.4, 1.5]}]]},
	"sv_bird1": {"name": "หงส์เพลิงโฉบฟ้า", "txt": "พุ่งโฉบเป็นลูกไฟ เปลวไฟลามสองชั้น", "cd": 10.0, "what": "rush", "high": true, "r": 3.4, "dmg": 2.6, "burn": 3.0, "stun": 0.6, "secs": 0.46, "then": [[0.22, {"what": "around", "r": 5.0, "dmg": 1.2, "burn": 3.0}], [0.46, {"what": "around", "r": 6.4, "dmg": 1.0, "burn": 3.0}]]},
	"sv_bird2": {"name": "นิพพานเพลิง", "txt": "ถ้าล้มใน 15 วินาที จะลุกทันที ไฟเผารอบตัว", "cd": 26.0, "what": "around", "r": 5.6, "dmg": 2.0, "burn": 4.0, "wait": 0.40, "team": 24.0, "heal": 0.10, "self": {"scarab": 15.0}},
	"sv_drag1": {"name": "ลมหายใจมังกรคราม", "txt": "ลมหายใจสายฟ้าทะลุทั้งแถว 4 จังหวะ", "cd": 11.0, "what": "line", "len": 16.0, "wide": 2.0, "dmg": 1.3, "push": 2.0, "wait": 0.34, "then": [[0.20, {"what": "line", "len": 16.0, "wide": 2.0, "dmg": 1.0}], [0.40, {"what": "line", "len": 16.0, "wide": 2.0, "dmg": 1.0}], [0.62, {"what": "line", "len": 16.0, "wide": 2.6, "dmg": 1.9, "stun": 0.8, "push": 6.0}]]},
	"sv_drag2": {"name": "มังกรวนเรียกพายุ", "txt": "พายุรอบตัวดูดศัตรูเข้ามา แล้วฟ้าผ่ากลางวง", "cd": 16.0, "what": "around", "r": 7.0, "dmg": 0.6, "hits": 6, "every": 0.24, "pull": 3.0, "wait": 0.30, "free": true, "then": [[1.55, {"what": "around", "r": 7.4, "dmg": 2.8, "stun": 1.3}]]},
	"sv_lava1": {"name": "ลมหายใจอเวจี", "txt": "พ่นไฟนรกเป็นแนวกว้าง เผาหนัก 5 วินาที", "cd": 11.0, "what": "line", "len": 12.0, "wide": 3.0, "dmg": 1.5, "burn": 5.0, "wait": 0.36, "then": [[0.22, {"what": "line", "len": 12.0, "wide": 3.0, "dmg": 1.2, "burn": 5.0}], [0.46, {"what": "line", "len": 13.0, "wide": 3.4, "dmg": 1.9, "burn": 5.0, "stun": 0.6}]]},
	"sv_lava2": {"name": "อุกกาบาตหมื่นภพ", "txt": "อุกกาบาตตก 6 ลูก ปิดด้วยลูกยักษ์", "cd": 18.0, "what": "at", "r": 4.0, "dmg": 0.8, "hits": 6, "every": 0.20, "burn": 3.0, "wait": 0.45, "follow": true, "then": [[1.75, {"what": "at", "r": 6.4, "dmg": 4.2, "stun": 1.4, "push": 5.0}]]}}
## The skill books, shelf by shelf. The last ones are carried, not pressed. Where they are found: books.gd
const BOOK := {
	"tank": ["bash", "charge", "disk", "quake", "wall", "heal", "judge", "rock", "chain", "taunt", "thorn", "banner"],
	"swift": ["pierce", "storm", "knives", "clone", "poison", "vanish", "rain", "disc", "step", "smoke", "drain", "mark"],
	"mage": ["fire", "bolt", "ice", "meteor", "barrier", "hole", "tornado", "ray", "chainbolt", "firewall", "slow"],
	"great": ["sweep", "split", "leap", "wave", "rage", "shout", "erupt", "spin", "stab", "blood", "execute", "pull"],
	"fist": ["f_wind", "f_moon", "f_quake", "f_soar", "f_sky", "f_hundred"],
	"all": ["p_hp", "p_crit", "p_regen", "p_walk", "p_gold", "p_cd", "p_res", "p_dash"]}
## what gathers the big keys, and what they do
const HOLD := {"fist": ["ปัดหมัด", "กดพอดีจังหวะที่โดนตี ปัดแล้วสวนด้วยฝ่ามือ"], "tank": ["ปัดดาบ", "กดพอดีจังหวะที่โดนฟัน ปัดแล้วสวนกลับ"], "swift": ["ท่าสวน", "กดค้าง โดนฟันแล้วหลบไปแทงสวนด้านหลัง"], "mage": ["ชาร์จเวท", "กดค้างแล้วปล่อย ยิ่งนานยิ่งแรง"], "great": ["ง้างดาบ", "กดค้างแล้วปล่อย ฟันหนักวงกว้าง"]}
const BLOCK := ["ยกโล่", "กดค้างกันดาเมจ กันพอดีจังหวะ ศัตรูเสียหลัก"] # the same key of a sword when a shield is on the other arm
static func hold_of(c: String, shield: bool) -> Array: return BLOCK if c == "tank" and shield else HOLD[c]
## Weapons held in one hand: a shield may be on the other arm, or none. What the free hand brings instead, by the grade of the weapon.
const ONE := ["tank", "mage"]
const FREE := {"tank": ["atk", [8, 12, 17, 23, 30]], "mage": ["pow", [10, 15, 22, 30, 40]]}
const FREE_CUT := 0.88 # and a sword alone cuts faster
const SUPER := {"tank": "ดาบพิพากษา", "swift": "ร้อยเงา", "mage": "ดาราถล่ม", "great": "ผ่าสวรรค์"}
const SUPER_T := {"tank": 0.30, "swift": 0.72, "mage": 0.55, "great": 0.22} # when it lands
const SUPER_DMG := 11.0
const GOD_REST := 20.0 # seconds until changing shape heals and strikes again; the change itself is free at any time
const GOD := {"zeus": ["เทพกรีก", Color(1.0, 0.84, 0.44)], "ra": ["เทพอียิปต์", Color(1.0, 0.58, 0.22)], "odin": ["เทพนอร์ส", Color(0.50, 0.88, 1.0)], "necro": ["เนโครแมนเซอร์", Color(0.45, 1.0, 0.60)]}
## things of the highest grade: whose, what they turn into, the skills they lend, what that is called
const RELIC := {
	"spear_z": ["zeus", {"outfit": "zeus", "crown": "zeus", "back": "zeus"}, ["g_storm", "g_spear"], "เกราะโอลิมปัสและปีกสายฟ้า"], "trident": ["zeus", {"outfit": "sea", "crown": "sea", "back": "sea"}, ["g_tide", "g_whirl"], "เกราะเจ้าสมุทรและครีบวารี"],
	"khopesh": ["ra", {"outfit": "anubis", "crown": "anubis", "back": "isis"}, ["g_sand", "g_scale"], "เกราะสุสานทองและปีกฟาโรห์"], "gungnir": ["odin", {"outfit": "odin", "crown": "odin", "back": "raven"}, ["g_gung", "g_rune"], "เกราะราชาแห่งเหนือและปีกอีกา"],
	"hammer": ["odin", {"outfit": "storm", "crown": "storm", "back": "storm"}, ["g_smash", "g_roar"], "เกราะเจ้าสายฟ้าและปีกอัสนี"], "wand": ["ra", {"outfit": "anubis", "crown": "ra", "back": "isis"}, ["g_sun", "g_sand"], "มงกุฎสุริยะและปีกฟาโรห์"], "fang": ["necro", {"outfit": "necro", "crown": "skull", "souls": "necro"}, ["g_reap", "g_fear"], "ชุดซี่โครงและวิญญาณล้อมตัว"], "scythe": ["necro", {"outfit": "necro", "crown": "skull", "back": "bone", "souls": "necro"}, ["g_dead", "g_reap"], "ชุดซี่โครงและปีกกระดูก"],
	"neck_ra": ["ra", {"crown": "ra"}, ["g_sun"], "มงกุฎสุริยะ"], "neck_skull": ["necro", {"crown": "skull"}, ["g_fear"], "มงกุฎกระดูก"], "ring_scarab": ["ra", {"back": "isis"}, ["g_scarab"], "ปีกฟาโรห์"], "ring_raven": ["odin", {"back": "raven"}, ["g_raven"], "ปีกอีกา"],
	"brace_hermes": ["zeus", {"arms": "hermes"}, ["g_dash"], "ปีกที่แขน"], "ear_soul": ["necro", {"souls": "necro"}, ["g_ghost"], "วิญญาณลอยรอบตัว"]}
## which way a cut runs as the player sees it, and when it lands inside its clip
const ATK := {
	"rise": {"dir": Vector2(0.65, 0.76), "clip": "Sword_Regular_A", "from": 0.0, "back": 0.15, "hit": 0.25},
	"rtl": {"dir": Vector2(-0.98, 0.2), "clip": "Sword_Regular_B", "from": 0.02, "back": 0.18, "hit": 0.255},
	"ltr": {"dir": Vector2(0.86, -0.51), "clip": "Sword_Attack", "from": 0.10, "back": 0.33, "hit": 0.435},
	"cross": {"dir": Vector2(0.71, -0.71), "clip": "Sword_Regular_C", "from": 0.42, "back": 0.57, "hit": 0.67},
	"down": {"dir": Vector2(0.35, -0.94), "clip": "OverhandThrow", "from": 0.02, "back": 0.27, "hit": 0.385},
	"charge": {"dir": Vector2.ZERO, "clip": "Sword_Dash_RM", "from": 0.10, "back": 0.25, "hit": 0.32},
	# bare hands, see body/fist.gd. by: what lands
	"f_jab": {"dir": Vector2.ZERO, "clip": "Fist_Jab", "from": 0.0, "back": 0.16, "hit": 0.34, "by": "hd_l"},
	"f_cross": {"dir": Vector2.ZERO, "clip": "Fist_Cross", "from": 0.0, "back": 0.18, "hit": 0.40, "by": "hd_r"},
	"f_elbow": {"dir": Vector2.ZERO, "clip": "Fist_Elbow", "from": 0.0, "back": 0.18, "hit": 0.40, "by": "fa_l"},
	"f_knee": {"dir": Vector2.ZERO, "clip": "Fist_Knee", "from": 0.0, "back": 0.18, "hit": 0.40, "by": "sn_r"},
	"f_kick": {"dir": Vector2(-0.98, 0.2), "clip": "Fist_Kick", "from": 0.0, "back": 0.32, "hit": 0.50, "by": "ft_r"},
	"f_palm": {"dir": Vector2.ZERO, "clip": "Fist_Palm", "from": 0.0, "back": 0.26, "hit": 0.50, "by": "hd_r"},
	"f_upper": {"dir": Vector2.ZERO, "clip": "Fist_Rise", "from": 0.0, "back": 0.24, "hit": 0.46, "by": "hd_r"},
	"f_stomp": {"dir": Vector2.ZERO, "clip": "Fist_Stomp", "from": 0.0, "back": 0.30, "hit": 0.48, "by": "ft_r"}}
## The foes. hp, dmg: of the first level. do: what a move is, see battle.gd. A foe without "moves" cuts with one of its "cuts".
## tall = height of the figure, voice = pitch of its cry
const FOE := {
	"frost": {"name": "อัศวินน้ำแข็ง", "hp": 170.0, "dmg": 12.0, "reach": 2.5, "walk": 2.7, "rad": 0.50, "wind": 0.80, "cuts": ["ltr", "rtl"], "col": Color(0.42, 0.66, 1.0), "tall": 2.1},
	"stalker": {"name": "เงาโลหิต", "hp": 120.0, "dmg": 9.0, "reach": 2.3, "walk": 3.9, "rad": 0.45, "wind": 0.60, "cuts": ["rise", "rtl"], "col": Color(1.0, 0.30, 0.34), "tall": 2.2},
	"brute": {"name": "โล่ปราสาท", "hp": 240.0, "dmg": 16.0, "reach": 2.7, "walk": 2.1, "rad": 0.58, "wind": 1.05, "cuts": ["down"], "col": Color(1.0, 0.56, 0.24), "tall": 2.1},
	"witch": {"name": "วิญญาณจอมเวท", "hp": 105.0, "dmg": 11.0, "reach": 11.0, "walk": 2.4, "rad": 0.45, "wind": 0.95, "cuts": ["rise"], "col": Color(0.45, 1.0, 0.62), "tall": 2.3, "moves": [{"do": "fan", "n": 1, "speed": 11.0, "max": 11.0, "wind": 0.95, "rest": 1.1}]},
	"rider": {"name": "ผู้โดยสารเงา", "hp": 120.0, "dmg": 8.0, "reach": 2.4, "walk": 2.6, "rad": 0.45, "wind": 0.75, "cuts": ["ltr", "rtl"], "col": Color(0.42, 0.75, 1.0), "tall": 2.1},
	"ticket": {"name": "นายตรวจไร้หน้า", "hp": 130.0, "dmg": 9.0, "reach": 2.4, "walk": 3.3, "rad": 0.45, "wind": 0.65, "cuts": ["rise", "ltr"], "col": Color(0.42, 0.75, 1.0), "tall": 2.0, "moves": [{"do": "cut", "cut": "ltr", "wind": 0.65, "w": 2.0}, {"do": "fan", "n": 1, "speed": 13.0, "min": 4.0, "max": 10.0, "wind": 0.8, "mul": 0.8}]},
	"puppet": {"name": "หุ่นเชิดในกล่อง", "hp": 115.0, "dmg": 9.0, "reach": 2.7, "walk": 3.6, "rad": 0.42, "wind": 0.60, "cuts": ["rtl", "cross"], "col": Color(1.0, 0.42, 0.75), "tall": 2.0},
	"bramble": {"name": "โครงกระดูกหนาม", "hp": 150.0, "dmg": 11.0, "reach": 2.5, "walk": 2.4, "rad": 0.45, "wind": 0.85, "cuts": ["ltr", "down"], "col": Color(1.0, 0.36, 0.60), "tall": 1.95},
	"wolf": {"name": "หมาป่าเห็ดมอส", "hp": 115.0, "dmg": 9.0, "reach": 2.2, "walk": 4.6, "rad": 0.62, "wind": 0.55, "cuts": ["down"], "col": Color(1.0, 0.85, 0.30), "tall": 1.7, "moves": [{"do": "cut", "cut": "down", "wind": 0.55, "w": 2.0}, {"do": "charge", "min": 3.0, "max": 8.0, "far": 7.5, "wind": 0.60, "mul": 1.1}]},
	"ent": {"name": "ตอไม้เดินได้", "hp": 230.0, "dmg": 14.0, "reach": 2.8, "walk": 1.9, "rad": 0.65, "wind": 1.00, "cuts": ["ltr", "down"], "col": Color(0.50, 1.0, 0.45), "tall": 2.5, "moves": [{"do": "cut", "cut": "ltr", "wind": 0.95}, {"do": "slam", "cut": "down", "r": 2.7, "wind": 1.15, "mul": 1.25, "max": 2.6}]},
	"icewolf": {"name": "หมาป่าหนามน้ำแข็ง", "hp": 120.0, "dmg": 10.0, "reach": 2.2, "walk": 4.8, "rad": 0.62, "wind": 0.50, "cuts": ["down"], "col": Color(0.55, 0.85, 1.0), "tall": 1.7, "moves": [{"do": "cut", "cut": "down", "wind": 0.50, "w": 2.0}, {"do": "charge", "min": 3.0, "max": 9.0, "far": 8.0, "wind": 0.55, "mul": 1.1}]},
	"scorp": {"name": "แมงป่องทราย", "hp": 175.0, "dmg": 12.0, "reach": 2.8, "walk": 3.0, "rad": 0.75, "wind": 0.75, "cuts": ["down", "rise"], "col": Color(1.0, 0.72, 0.28), "tall": 1.8, "moves": [{"do": "cut", "cut": "down", "wind": 0.75, "w": 2.0}, {"do": "fan", "n": 3, "speed": 11.0, "min": 3.5, "max": 9.0, "wind": 0.95, "mul": 0.6}]},
	"mummy": {"name": "ยามสุสาน", "hp": 185.0, "dmg": 13.0, "reach": 2.5, "walk": 2.3, "rad": 0.48, "wind": 0.85, "cuts": ["ltr", "rtl"], "col": Color(1.0, 0.72, 0.28), "tall": 1.95},
	"crab": {"name": "ปูเกราะปะการัง", "hp": 250.0, "dmg": 15.0, "reach": 2.7, "walk": 2.3, "rad": 0.80, "wind": 0.95, "cuts": ["down"], "col": Color(0.38, 1.0, 0.95), "tall": 1.3, "moves": [{"do": "slam", "cut": "down", "r": 2.3, "ahead": 1.4, "wind": 0.95}, {"do": "charge", "cut": "cross", "min": 3.0, "max": 7.0, "far": 6.0, "wind": 0.85}]},
	"jelly": {"name": "แมงกะพรุนวิญญาณ", "hp": 105.0, "dmg": 10.0, "reach": 10.0, "walk": 2.3, "rad": 0.50, "wind": 0.90, "cuts": ["rise"], "col": Color(0.92, 0.50, 1.0), "tall": 2.1, "moves": [{"do": "fan", "n": 3, "speed": 9.5, "max": 10.0, "wind": 0.95, "mul": 0.7, "rest": 1.1}]},
	"icebear": {"name": "หมีเกราะธารน้ำแข็ง", "hp": 240.0, "dmg": 14.0, "reach": 2.8, "walk": 2.6, "rad": 0.90, "wind": 0.95, "cuts": ["down"], "col": Color(0.55, 0.85, 1.0), "tall": 1.8, "moves": [{"do": "cut", "cut": "down", "wind": 0.95, "w": 2.0}, {"do": "slam", "cut": "down", "r": 2.6, "ahead": 1.2, "wind": 1.15, "mul": 1.25, "max": 2.8}, {"do": "charge", "min": 3.5, "max": 8.0, "far": 7.0, "wind": 0.85, "mul": 1.1}]},
	"catstone": {"name": "แมวหินเฝ้าเมือง", "hp": 150.0, "dmg": 12.0, "reach": 2.3, "walk": 4.4, "rad": 0.55, "wind": 0.55, "cuts": ["down"], "col": Color(1.0, 0.68, 0.22), "tall": 1.9, "moves": [{"do": "cut", "cut": "down", "wind": 0.55, "w": 2.0}, {"do": "charge", "min": 3.0, "max": 9.0, "far": 8.0, "wind": 0.60, "mul": 1.1}]},
	"seaguard": {"name": "องครักษ์ม้าน้ำ", "hp": 190.0, "dmg": 14.0, "reach": 2.9, "walk": 2.8, "rad": 0.48, "wind": 0.80, "cuts": ["ltr", "rtl"], "col": Color(0.38, 1.0, 0.95), "tall": 2.2, "moves": [{"do": "cut", "cut": "ltr", "wind": 0.80, "w": 1.5}, {"do": "cut", "cut": "rtl", "wind": 0.70, "w": 1.5}, {"do": "charge", "cut": "charge", "min": 3.2, "max": 8.0, "far": 7.0, "wind": 0.80, "mul": 1.1}]},
	"seal": {"name": "ผนึก", "hp": 260.0, "dmg": 0.0, "reach": 0.0, "walk": 0.0, "rad": 1.1, "wind": 9.0, "cuts": [], "col": Color(1.0, 0.45, 0.65), "tall": 3.0, "still": true},
	# the lords
	"b_station": {"name": "รถไฟเที่ยวสุดท้าย", "title": "ขบวนที่ลุกขึ้นเดินตามหาผู้โดยสาร", "boss": true, "hp": 2300.0, "dmg": 15.0, "reach": 6.0, "walk": 2.6, "rad": 1.45, "wind": 0.95, "cuts": ["ltr"], "col": Color(0.42, 0.75, 1.0), "tall": 5.6, "adds": "rider", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.85, "w": 2.0}, {"do": "cut", "cut": "rtl", "wind": 0.75, "w": 1.5}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 16.0, "far": 15.0, "wind": 1.05, "mul": 1.4}, {"do": "slam", "cut": "down", "r": 5.0, "wind": 1.25, "mul": 1.4, "max": 5.0}, {"do": "rain", "n": 5, "r": 2.2, "wind": 0.9, "p": 2}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}]},
	"b_tale": {"name": "ราชินีกุหลาบดำ", "title": "กุหลาบทั้งสวนลุกขึ้นเดินตามนาง", "boss": true, "hp": 2300.0, "dmg": 14.0, "reach": 5.8, "walk": 2.6, "rad": 1.35, "wind": 0.9, "cuts": ["rtl"], "col": Color(1.0, 0.34, 0.66), "tall": 4.6, "adds": "bramble", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.85, "w": 2.0}, {"do": "fan", "n": 5, "speed": 10.0, "max": 18.0, "wind": 0.9, "mul": 0.8, "w": 1.6}, {"do": "rain", "n": 6, "r": 2.0, "wind": 0.9}, {"do": "slam", "cut": "down", "r": 5.2, "wind": 1.25, "mul": 1.3, "max": 5.0}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.7, "p": 2}, {"do": "fan", "n": 14, "speed": 8.0, "wind": 1.2, "mul": 0.8, "wide": 6.28, "p": 2}]},
	"b_forest": {"name": "เจ้าป่าเขากวาง", "title": "ภูเขาลูกแรกที่ลุกขึ้นเดิน", "boss": true, "hp": 2900.0, "dmg": 17.0, "reach": 6.2, "walk": 2.4, "rad": 1.4, "wind": 1.05, "cuts": ["ltr"], "col": Color(0.50, 1.0, 0.45), "tall": 5.1, "adds": "wolf", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 1.0, "w": 2.0}, {"do": "slam", "cut": "down", "r": 4.0, "ahead": 3.4, "wind": 1.15, "mul": 1.5, "w": 1.6, "max": 7.5}, {"do": "charge", "cut": "charge", "min": 4.0, "max": 17.0, "far": 16.0, "wind": 1.15, "mul": 1.5}, {"do": "rain", "n": 7, "r": 2.1, "wind": 1.0}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.7, "p": 2}, {"do": "slam", "cut": "down", "r": 7.5, "wind": 1.7, "mul": 1.7, "p": 2}]},
	"b_ice": {"name": "จ้าวธารน้ำแข็ง", "title": "ยักษ์ที่หลับอยู่ใต้ภูเขามาก่อนมีหิมะ", "boss": true, "hp": 2800.0, "dmg": 17.0, "reach": 6.0, "walk": 2.7, "rad": 1.55, "wind": 1.0, "cuts": ["ltr"], "col": Color(0.60, 0.88, 1.0), "tall": 5.6, "adds": "icewolf", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.95, "w": 1.8}, {"do": "cut", "cut": "rtl", "wind": 0.80, "w": 1.4}, {"do": "slam", "cut": "down", "r": 4.6, "ahead": 3.4, "wind": 1.15, "mul": 1.5, "w": 1.7, "max": 8.0}, {"do": "leap", "cut": "down", "r": 5.0, "min": 4.4, "max": 18.0, "wind": 1.0, "mul": 1.5, "w": 1.3}, {"do": "rain", "n": 7, "r": 2.2, "wind": 0.95, "w": 1.3}, {"do": "charge", "cut": "charge", "min": 4.4, "max": 17.0, "far": 15.0, "wind": 1.05, "mul": 1.4}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}, {"do": "slam", "cut": "down", "r": 8.0, "wind": 1.8, "mul": 1.7, "p": 2}]},
	"b_desert": {"name": "เทวรูปราชาผู้ล่มสลาย", "title": "กษัตริย์องค์สุดท้ายที่ยังไม่ยอมเป็นทราย", "boss": true, "hp": 2700.0, "dmg": 17.0, "reach": 5.2, "walk": 2.4, "rad": 1.15, "wind": 1.0, "cuts": ["ltr"], "col": Color(1.0, 0.62, 0.20), "tall": 4.2, "adds": "catstone", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.95, "w": 1.8}, {"do": "slam", "cut": "down", "r": 4.4, "ahead": 3.2, "wind": 1.15, "mul": 1.5, "w": 1.7, "max": 7.5}, {"do": "rain", "n": 8, "r": 2.0, "wind": 0.95, "w": 1.3}, {"do": "leap", "cut": "down", "r": 4.6, "min": 4.0, "max": 18.0, "wind": 1.0, "mul": 1.5}, {"do": "fan", "n": 5, "speed": 12.0, "wind": 0.9, "mul": 0.8}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}, {"do": "slam", "cut": "down", "r": 7.6, "wind": 1.7, "mul": 1.7, "p": 2}]},
	"b_sea": {"name": "ราชันหอยสังข์", "title": "เจ้าของมหานครที่ไม่มีใครเคยเห็นหน้า", "boss": true, "hp": 2800.0, "dmg": 17.0, "reach": 5.4, "walk": 2.9, "rad": 1.0, "wind": 0.9, "cuts": ["rtl"], "col": Color(0.38, 1.0, 0.95), "tall": 3.9, "adds": "seaguard", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.9, "w": 1.8}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 17.0, "far": 16.0, "wind": 0.95, "mul": 1.4, "w": 1.4}, {"do": "rain", "n": 7, "r": 2.4, "wind": 0.9}, {"do": "slam", "cut": "down", "r": 5.6, "wind": 1.3, "mul": 1.4, "max": 6.0}, {"do": "fan", "n": 9, "speed": 10.0, "wind": 1.0, "mul": 0.8, "wide": 2.6, "w": 1.3}, {"do": "fan", "n": 16, "speed": 8.0, "wind": 1.2, "mul": 0.8, "wide": 6.28, "p": 2, "w": 1.4}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.6, "p": 2}]},
	"b_gate": {"name": "ผู้เฝ้าประตูเหล็กไหม้", "title": "เจ้าแห่งชั้นที่หนึ่ง", "boss": true, "hp": 2500.0, "dmg": 17.0, "reach": 6.0, "walk": 2.6, "rad": 1.25, "wind": 1.0, "cuts": ["ltr"], "col": Color(1.0, 0.45, 0.16), "tall": 4.8, "adds": "brute", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.95, "w": 2.0}, {"do": "slam", "cut": "down", "r": 5.0, "wind": 1.2, "mul": 1.5, "max": 5.5}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 16.0, "far": 14.0, "wind": 1.05, "mul": 1.4}, {"do": "rain", "n": 6, "r": 2.1, "wind": 0.9, "p": 2}]},
	"b_lava": {"name": "อสูรลาวา", "title": "ภูเขาไฟที่ลุกขึ้นเดิน", "boss": true, "hp": 3200.0, "dmg": 19.0, "reach": 5.8, "walk": 2.1, "rad": 1.6, "wind": 1.1, "cuts": ["ltr"], "col": Color(1.0, 0.42, 0.10), "tall": 5.9, "adds": "brute", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 1.05, "w": 1.8}, {"do": "slam", "cut": "down", "r": 4.6, "ahead": 2.4, "wind": 1.2, "mul": 1.5, "w": 1.6, "max": 7.0}, {"do": "rain", "n": 9, "r": 2.2, "wind": 1.0, "w": 1.3}, {"do": "leap", "cut": "down", "r": 5.0, "min": 4.0, "max": 18.0, "wind": 1.0, "mul": 1.6}, {"do": "slam", "cut": "down", "r": 8.0, "wind": 1.8, "mul": 1.8, "p": 2}]},
	"b_grave": {"name": "จอมเวทสุสาน", "title": "เจ้าแห่งชั้นที่สาม", "boss": true, "hp": 2300.0, "dmg": 16.0, "reach": 5.6, "walk": 2.5, "rad": 1.1, "wind": 0.95, "cuts": ["rtl"], "col": Color(0.45, 1.0, 0.68), "tall": 4.2, "adds": "witch", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.9, "w": 1.5}, {"do": "fan", "n": 7, "speed": 9.0, "wind": 0.95, "mul": 0.8, "wide": 1.8, "w": 1.6}, {"do": "rain", "n": 8, "r": 2.0, "wind": 0.9, "w": 1.4}, {"do": "summon", "n": 2, "wind": 1.2, "w": 0.8}, {"do": "fan", "n": 18, "speed": 7.5, "wind": 1.2, "mul": 0.8, "wide": 6.28, "p": 2, "w": 1.6}]},
	"b_storm": {"name": "อัศวินอสนี", "title": "เจ้าแห่งชั้นที่สี่", "boss": true, "hp": 2800.0, "dmg": 19.0, "reach": 6.0, "walk": 3.1, "rad": 1.2, "wind": 0.9, "cuts": ["ltr"], "col": Color(0.52, 0.76, 1.0), "tall": 4.4, "adds": "stalker", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.9, "w": 1.8}, {"do": "leap", "cut": "down", "r": 4.6, "min": 4.0, "max": 20.0, "wind": 0.85, "mul": 1.5, "w": 1.5}, {"do": "rain", "n": 8, "r": 2.0, "wind": 0.7, "w": 1.5}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 18.0, "far": 17.0, "wind": 0.8, "mul": 1.3}, {"do": "slam", "cut": "down", "r": 7.4, "wind": 1.6, "mul": 1.7, "p": 2}]},
	"b_raven": {"name": "แม่ทัพปีกรัตติกาล", "title": "เจ้าแห่งชั้นที่ห้า", "boss": true, "hp": 2900.0, "dmg": 20.0, "reach": 6.4, "walk": 3.6, "rad": 1.15, "wind": 0.75, "cuts": ["rtl"], "col": Color(0.84, 0.46, 1.0), "tall": 4.4, "adds": "stalker", "moves": [
		{"do": "cut", "cut": "rtl", "wind": 0.7, "w": 1.6}, {"do": "cut", "cut": "ltr", "wind": 0.6, "w": 1.6}, {"do": "charge", "cut": "charge", "min": 3.2, "max": 20.0, "far": 18.0, "wind": 0.7, "mul": 1.3, "w": 1.8}, {"do": "leap", "cut": "down", "r": 4.0, "min": 3.4, "max": 20.0, "wind": 0.75, "mul": 1.4}, {"do": "fan", "n": 9, "speed": 13.0, "wind": 0.8, "mul": 0.8, "wide": 2.0}, {"do": "rain", "n": 9, "r": 1.9, "wind": 0.7, "p": 2, "w": 1.4}, {"do": "summon", "n": 2, "wind": 1.1, "w": 0.6, "p": 2}]},
	"b_demon": {"name": "จอมมารราตรีนิรันดร์", "title": "ผู้นั่งรออยู่บนบัลลังก์สุดท้าย", "boss": true, "hp": 4600.0, "dmg": 22.0, "reach": 7.6, "walk": 3.2, "rad": 1.5, "wind": 0.85, "cuts": ["ltr"], "col": Color(1.0, 0.26, 0.18), "tall": 5.7, "adds": "stalker", "moves": [
		{"do": "cut", "cut": "ltr", "wind": 0.85, "w": 1.6}, {"do": "cut", "cut": "rtl", "wind": 0.7, "w": 1.6}, {"do": "slam", "cut": "down", "r": 4.6, "ahead": 3.4, "wind": 1.1, "mul": 1.5, "w": 1.4, "max": 9.0}, {"do": "leap", "cut": "down", "r": 5.2, "min": 3.4, "max": 22.0, "wind": 0.9, "mul": 1.5}, {"do": "charge", "cut": "charge", "min": 3.4, "max": 20.0, "far": 18.0, "wind": 0.85, "mul": 1.4}, {"do": "fan", "n": 9, "speed": 11.0, "wind": 0.9, "mul": 0.8, "wide": 2.4},
		{"do": "rain", "n": 10, "r": 2.3, "wind": 0.8, "w": 1.5}, {"do": "fan", "n": 20, "speed": 8.0, "wind": 1.2, "mul": 0.8, "wide": 6.28, "p": 2, "w": 1.4}, {"do": "slam", "cut": "down", "r": 9.0, "wind": 1.9, "mul": 1.9, "p": 2}, {"do": "summon", "n": 3, "wind": 1.2, "w": 0.5, "p": 2}]}}
const PATH := ["station", "tale", "forest", "ice", "desert", "sea", "castle"]
## the dungeons: level, who lives there, who rules, colour
const DUN := {
	"station": {"lv": 1, "foes": ["rider", "rider", "ticket"], "boss": "b_station", "col": Color(0.42, 0.70, 1.0)}, "tale": {"lv": 4, "foes": ["puppet", "bramble", "puppet"], "boss": "b_tale", "col": Color(1.0, 0.40, 0.75)},
	"forest": {"lv": 7, "foes": ["wolf", "ent", "wolf"], "boss": "b_forest", "col": Color(0.50, 1.0, 0.50)}, "ice": {"lv": 10, "foes": ["icewolf", "icebear", "frost"], "boss": "b_ice", "col": Color(0.62, 0.90, 1.0)},
	"desert": {"lv": 13, "foes": ["catstone", "scorp", "mummy"], "boss": "b_desert", "col": Color(1.0, 0.75, 0.32)}, "sea": {"lv": 16, "foes": ["seaguard", "jelly", "crab"], "boss": "b_sea", "col": Color(0.35, 0.90, 1.0)},
	"castle": {"lv": 19, "foes": ["stalker", "brute", "witch"], "boss": "b_gate", "col": Color(1.0, 0.34, 0.22)}, "throne": {"lv": 31, "foes": [], "boss": "b_demon", "col": Color(1.0, 0.22, 0.20)}}
const LORDS := ["b_gate", "b_lava", "b_grave", "b_storm", "b_raven"] # of the five floors of the castle
