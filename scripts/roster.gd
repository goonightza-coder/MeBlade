extends RefCounted
## Numbers and names of every class, skill, foe and attack.
const ORDER := ["tank", "swift", "mage", "great"]
## cut = seconds between cuts, hit = seconds until the blade lands
const CLASS := {
	"tank": {"name": "แทงค์", "sub": "อัศวินโล่", "col": Color(0.45, 0.66, 1.0), "hp": 112.0, "atk": 9.2, "walk": 3.4, "cut": 0.30, "hit": 0.13, "reach": 2.6, "dash_cd": 1.3, "dashes": 1, "back": 1.2, "sig": "กดค้างยกโล่ เดินไปด้วยได้", "bars": [1.0, 0.45, 0.4, 0.3],
		"pick": ["bash", "charge", "quake", "heal"], "hold": "ยกโล่", "hold_txt": "กดค้าง กันได้ทุกท่าจนกว่าแรงโล่หมด", "skills": ["bash", "charge", "disk", "quake", "wall", "heal"]},
	"swift": {"name": "โจมตีเร็ว", "sub": "นักดาบเงา", "col": Color(0.86, 0.45, 1.0), "hp": 112.0, "atk": 9.0, "walk": 4.5, "cut": 0.20, "hit": 0.09, "reach": 2.5, "dash_cd": 1.5, "dashes": 2, "back": 2.0, "sig": "พุ่งหลบได้ 2 ครั้งติด", "bars": [0.45, 0.65, 1.0, 0.3],
		"pick": ["pierce", "storm", "knives", "vanish"], "hold": "ท่าสวน", "hold_txt": "กดค้าง โดนฟันแล้วหลบไปแทงสวนด้านหลัง", "skills": ["pierce", "storm", "knives", "clone", "poison", "vanish"]},
	"mage": {"name": "นักเวท", "sub": "จอมเวทฟ้า", "col": Color(0.38, 0.85, 1.0), "hp": 96.0, "atk": 7.6, "walk": 3.6, "cut": 0.42, "hit": 0.13, "reach": 8.5, "dash_cd": 1.7, "dashes": 1, "back": 1.0, "sig": "ปัดจอเพื่อยิงเวทระยะไกล", "bars": [0.35, 0.9, 0.55, 1.0],
		"pick": ["fire", "bolt", "ice", "meteor"], "hold": "ชาร์จเวท", "hold_txt": "กดค้างแล้วปล่อย ยิ่งนานลูกพลังยิ่งแรง", "skills": ["fire", "bolt", "ice", "meteor", "barrier", "heal"]},
	"great": {"name": "ดาบใหญ่", "sub": "นักรบคลั่ง", "col": Color(1.0, 0.52, 0.25), "hp": 124.0, "atk": 12.2, "walk": 3.5, "cut": 0.46, "hit": 0.20, "reach": 3.0, "dash_cd": 1.2, "dashes": 1, "back": 1.2, "sig": "ปัดป้องแล้วดาบถัดไปแรงขึ้น", "bars": [0.75, 1.0, 0.45, 0.5],
		"pick": ["sweep", "split", "leap", "rage"], "hold": "ง้างดาบ", "hold_txt": "กดค้างแล้วปล่อย ฟันหนักทะลุการ์ด", "skills": ["sweep", "split", "leap", "wave", "rage", "shout"]},
}
## the last four are not on buttons: they come from gear and from the big button
## what: rush, around (area round the fighter), at (area at the target), shot, buff
const SUPER := 9.0 # the finishing move, in cuts
const SUPER_T := {"tank": 0.30, "swift": 0.72, "mage": 0.55, "great": 0.22} # when it lands
const SKILL := {
	"bash": {"name": "กระแทกโล่", "txt": "กระแทกด้านหน้า ศัตรูมึน", "cd": 6.0, "what": "around", "r": 2.7, "front": true, "dmg": 2.2, "stun": 1.3, "poise": 34.0, "wait": 0.16},
	"charge": {"name": "พุ่งชน", "txt": "พุ่งเข้าชนศัตรูไกล", "cd": 9.0, "what": "rush", "dmg": 3.2, "stun": 1.2, "poise": 34.0},
	"disk": {"name": "ขว้างโล่", "txt": "ขว้างแล้วเด้งไปตัวถัดไป", "cd": 10.0, "what": "shot", "dmg": 3.0, "poise": 16.0, "speed": 14.0, "wait": 0.26},
	"quake": {"name": "ทุบพื้น", "txt": "สะเทือนรอบตัว ศัตรูมึน", "cd": 14.0, "what": "around", "r": 4.0, "dmg": 3.6, "stun": 1.1, "poise": 22.0, "wait": 0.34},
	"wall": {"name": "กำแพงแสง", "txt": "กันดาเมจให้ทั้งทีม 4 วินาที", "cd": 18.0, "what": "buff", "buff": "aegis", "t": 4.0, "team": 4.5},
	"heal": {"name": "ฟื้นพลัง", "txt": "ฟื้นเลือดทั้งทีม", "cd": 24.0, "what": "buff", "buff": "heal", "team": 6.0},
	"pierce": {"name": "พุ่งทะลุ", "txt": "พุ่งทะลุไปโผล่ด้านหลัง", "cd": 7.0, "what": "rush", "through": true, "dmg": 4.4, "stun": 0.6, "poise": 18.0},
	"storm": {"name": "ฟันพายุ", "txt": "ฟันรอบตัว 4 ครั้ง", "cd": 10.0, "what": "around", "r": 2.9, "dmg": 1.5, "hits": 4, "poise": 7.0, "wait": 0.10},
	"knives": {"name": "มีดบิน", "txt": "ขว้างมีด 3 เล่ม", "cd": 8.0, "what": "shot", "count": 3, "dmg": 1.7, "poise": 7.0, "speed": 18.0, "wait": 0.18},
	"clone": {"name": "ร่างเงา", "txt": "ทิ้งร่างเงาล่อศัตรู 5 วินาที", "cd": 16.0, "what": "buff", "buff": "clone", "t": 5.0},
	"poison": {"name": "ดาบพิษ", "txt": "ฟันแล้วติดพิษ 7 วินาที", "cd": 15.0, "what": "buff", "buff": "poison", "t": 7.0},
	"vanish": {"name": "ล่องหน", "txt": "หายตัว ฟันครั้งถัดไปแรงมาก", "cd": 18.0, "what": "buff", "buff": "hide", "t": 3.5},
	"fire": {"name": "เพลิง", "txt": "ลูกไฟระเบิด ศัตรูติดไฟ", "cd": 7.0, "what": "shot", "dmg": 4.2, "burst": 2.4, "burn": 3.0, "poise": 14.0, "speed": 13.0, "wait": 0.13},
	"bolt": {"name": "สายฟ้า", "txt": "ฟ้าผ่าศัตรูตรงหน้าจนมึน", "cd": 10.0, "what": "at", "r": 1.5, "dmg": 4.8, "stun": 1.4, "poise": 18.0, "wait": 0.18},
	"ice": {"name": "น้ำแข็ง", "txt": "แช่แข็งศัตรูเป็นกลุ่ม", "cd": 13.0, "what": "at", "r": 2.6, "dmg": 2.0, "stun": 2.6, "poise": 10.0, "wait": 0.20},
	"meteor": {"name": "อุกกาบาต", "txt": "ถล่มวงกว้าง แรงที่สุด", "cd": 22.0, "what": "at", "r": 3.4, "dmg": 9.0, "stun": 1.0, "burn": 3.0, "poise": 40.0, "wait": 0.95},
	"barrier": {"name": "บาเรีย", "txt": "กันดาเมจตัวเอง 4 วินาที", "cd": 16.0, "what": "buff", "buff": "aegis", "t": 4.0},
	"sweep": {"name": "ฟันกวาด", "txt": "กวาดดาบรอบตัว", "cd": 8.0, "what": "around", "r": 3.6, "dmg": 2.9, "poise": 22.0, "wait": 0.20},
	"split": {"name": "ผ่าปฐพี", "txt": "ผ่าพื้น ศัตรูเสียหลัก", "cd": 13.0, "what": "at", "r": 2.6, "dmg": 3.8, "stun": 1.2, "poise": 34.0, "wait": 0.42},
	"leap": {"name": "กระโดดฟัน", "txt": "กระโดดฟันจากฟ้า", "cd": 11.0, "what": "rush", "high": true, "dmg": 3.6, "stun": 1.0, "poise": 30.0},
	"wave": {"name": "คลื่นดาบ", "txt": "คลื่นดาบทะลุทุกตัว", "cd": 10.0, "what": "shot", "pierce": true, "dmg": 2.6, "poise": 16.0, "speed": 13.0, "wait": 0.18},
	"rage": {"name": "คลั่ง", "txt": "ตีแรงขึ้น 7 วินาที", "cd": 20.0, "what": "buff", "buff": "rage", "t": 7.0},
	"sunwave": {"pierce": true, "dmg": 1.8, "poise": 8.0, "speed": 14.0},
	"shard": {"dmg": 0.7, "poise": 2.0, "speed": 15.0},
	"nova": {"burst": 1.9, "dmg": 3.4, "poise": 9.0, "speed": 17.0},
	"cleave": {"r": 3.5, "front": true, "dmg": 2.6, "poise": 22.0},
	"shout": {"name": "คำราม", "txt": "คำรามให้ศัตรูรอบตัวมึน", "cd": 16.0, "what": "around", "r": 5.0, "dmg": 0.6, "stun": 1.7, "poise": 12.0, "wait": 0.35},
	# shield line
	"judge": {"name": "ดาบพิพากษา", "txt": "ดาบแสงตกใส่ศัตรูทั้งวง", "cd": 14.0, "what": "at", "r": 2.8, "dmg": 5.0, "stun": 0.8, "poise": 30.0, "wait": 0.36},
	"rock": {"name": "ปราการหิน", "txt": "หินล้อมตัว โดนตีเบาลงครึ่ง 6 วินาที", "cd": 16.0, "what": "around", "r": 2.6, "dmg": 1.5, "poise": 14.0, "wait": 0.2, "self": {"stone": 6.0}},
	"chain": {"name": "โซ่ดึง", "txt": "ดึงศัตรูตัวไกลเข้ามาจนมึน", "cd": 10.0, "what": "hook", "dmg": 1.8, "stun": 1.2, "poise": 14.0, "wait": 0.22},
	"taunt": {"name": "ท้าทาย", "txt": "ศัตรูทุกตัวหันมาตีเรา เราแกร่งขึ้น", "cd": 14.0, "what": "around", "r": 9.0, "dmg": 0.2, "poise": 8.0, "wait": 0.25, "taunt": true, "self": {"stone": 4.0}},
	"thorn": {"name": "เกราะหนาม", "txt": "โดนตีแล้วสะท้อนกลับ 8 วินาที", "cd": 18.0, "what": "buff", "self": {"thorn": 8.0}},
	"banner": {"name": "ธงศึก", "txt": "ทั้งทีมตีแรงขึ้น 25% 8 วินาที", "cd": 22.0, "what": "buff", "team": 7.0, "self": {"might": 8.0}},
	# quick line
	"rain": {"name": "ฝนมีด", "txt": "มีดเงาตกใส่ทั้งวง", "cd": 13.0, "what": "at", "r": 3.0, "dmg": 1.15, "hits": 5, "every": 0.15, "poise": 6.0, "wait": 0.25},
	"disc": {"name": "วงจักรเงา", "txt": "จักรหมุนรอบตัว เดินไปด้วยได้", "cd": 12.0, "what": "around", "r": 2.9, "dmg": 0.9, "hits": 6, "every": 0.22, "poise": 5.0, "wait": 0.1, "free": true},
	"step": {"name": "ก้าวพริบตา", "txt": "ฟันศัตรูทุกตัวในพริบตา", "cd": 16.0, "what": "step", "dmg": 3.2, "stun": 0.5, "poise": 14.0},
	"smoke": {"name": "ระเบิดควัน", "txt": "ศัตรูมึน เราหายตัวชั่วครู่", "cd": 17.0, "what": "around", "r": 3.6, "dmg": 0.4, "stun": 1.7, "poise": 8.0, "wait": 0.12, "self": {"hide": 2.0}},
	"drain": {"name": "ดูดเลือด", "txt": "ตีแล้วเลือดเพิ่ม 7 วินาที", "cd": 18.0, "what": "buff", "self": {"drain": 7.0}},
	"mark": {"name": "หมายหัว", "txt": "เป้าโดนตีแรงขึ้น 35% 8 วินาที", "cd": 14.0, "what": "at", "r": 0.9, "dmg": 1.2, "poise": 8.0, "wait": 0.16, "mark": 8.0},
	# magic line
	"hole": {"name": "หลุมดำ", "txt": "ดูดศัตรูมารวมกันแล้วระเบิด", "cd": 20.0, "what": "at", "r": 3.8, "dmg": 1.3, "hits": 5, "every": 0.28, "pull": 3.4, "poise": 8.0, "wait": 0.35, "stun": 0.9},
	"tornado": {"name": "พายุหมุน", "txt": "หอบศัตรูลอยขึ้นจนมึน", "cd": 15.0, "what": "at", "r": 2.7, "dmg": 1.0, "hits": 5, "every": 0.24, "pull": 1.2, "poise": 7.0, "wait": 0.25, "stun": 1.5},
	"ray": {"name": "ลำแสงดารา", "txt": "ยิงทะลุทุกตัวเป็นเส้น", "cd": 13.0, "what": "line", "len": 9.0, "wide": 1.0, "dmg": 4.8, "poise": 20.0, "wait": 0.25},
	"chainbolt": {"name": "สายฟ้าลูกโซ่", "txt": "กระโดดใส่ศัตรู 4 ตัว", "cd": 12.0, "what": "chain", "n": 4, "dmg": 3.4, "stun": 0.6, "poise": 14.0, "wait": 0.18},
	"firewall": {"name": "กำแพงไฟ", "txt": "ไฟขวางทาง เผา 5 วินาที", "cd": 18.0, "what": "at", "r": 2.6, "dmg": 0.75, "hits": 10, "every": 0.5, "burn": 2.0, "poise": 3.0, "wait": 0.25, "stay": true},
	"slow": {"name": "หยุดเวลา", "txt": "ศัตรูทุกตัวช้าลงครึ่งหนึ่ง 5 วินาที", "cd": 24.0, "what": "around", "r": 14.0, "dmg": 0.3, "poise": 6.0, "wait": 0.3, "slow": 5.0},
	# great line
	"erupt": {"name": "ปะทุลาวา", "txt": "ลาวาพุ่งเป็นแนวตรงหน้า", "cd": 14.0, "what": "line", "len": 6.8, "wide": 1.6, "dmg": 4.4, "stun": 0.8, "burn": 3.0, "poise": 24.0, "wait": 0.40},
	"spin": {"name": "หมุนดาบ", "txt": "หมุนฟันไม่หยุด เดินไปด้วยได้", "cd": 13.0, "what": "around", "r": 3.4, "dmg": 1.15, "hits": 6, "every": 0.20, "poise": 7.0, "wait": 0.12, "free": true},
	"stab": {"name": "แทงทะลวง", "txt": "แทงทะลุการ์ดจนเสียหลัก", "cd": 9.0, "what": "line", "len": 3.8, "wide": 1.0, "dmg": 4.8, "poise": 46.0, "wait": 0.22},
	"blood": {"name": "เลือดแลกพลัง", "txt": "เสียเลือด 12% ตีแรงขึ้น 80% 7 วินาที", "cd": 20.0, "what": "buff", "cost": 0.12, "self": {"fury": 7.0}},
	"execute": {"name": "ฟันสังหาร", "txt": "ศัตรูเลือดน้อยกว่า 35% โดนแรง 2.5 เท่า", "cd": 15.0, "what": "at", "r": 1.6, "dmg": 4.2, "exec": [0.35, 2.5], "poise": 26.0, "wait": 0.26},
	"pull": {"name": "วังวนดาบ", "txt": "ดูดศัตรูรอบตัวเข้ามาฟัน", "cd": 14.0, "what": "around", "r": 5.0, "dmg": 2.4, "pull": 9.0, "stun": 0.8, "poise": 20.0, "wait": 0.24},
	# carried all the time
	"p_hp": {"name": "กายเหล็ก", "txt": "เลือดเพิ่ม 6% ต่อขั้น", "what": "pas", "stat": ["hp", 6.0]},
	"p_crit": {"name": "ตาเหยี่ยว", "txt": "คริติคอลเพิ่ม 3% ต่อขั้น", "what": "pas", "stat": ["crit", 3.0]},
	"p_regen": {"name": "ฟื้นตัว", "txt": "เลือดค่อยๆ เพิ่มตลอดเวลา", "what": "pas", "stat": ["regen", 0.18]},
	"p_walk": {"name": "เท้าไว", "txt": "เดินเร็วขึ้น 3% ต่อขั้น", "what": "pas", "stat": ["walk", 3.0]},
	"p_gold": {"name": "โชคทอง", "txt": "ได้เงินเพิ่ม 10% ต่อขั้น", "what": "pas", "stat": ["gold", 10.0]},
	"p_cd": {"name": "สมาธิ", "txt": "สกิลพร้อมเร็วขึ้น 3% ต่อขั้น", "what": "pas", "stat": ["cd", 3.0]},
	"p_res": {"name": "ผิวมังกร", "txt": "ป้องกันเพิ่ม 3% ต่อขั้น", "what": "pas", "stat": ["def", 3.0]},
	"p_dash": {"name": "พุ่งคู่", "txt": "หลบได้เพิ่ม 1 ครั้ง ขั้นสูงเติมเร็วขึ้น", "what": "pas", "stat": ["dash", 1.0]},
	# of the gods
	"g_storm": {"name": "พายุสายฟ้า", "txt": "ฟ้าผ่าทั้งสนาม มึนทุกตัว", "cd": 12.0, "what": "around", "r": 14.0, "dmg": 4.8, "stun": 1.2, "poise": 26.0, "wait": 0.34},
	"g_spear": {"name": "หอกอัสนี", "txt": "ขว้างหอกทะลุเป็นแนว", "cd": 8.0, "what": "line", "len": 10.0, "wide": 1.2, "dmg": 7.0, "poise": 40.0, "wait": 0.24},
	"g_tide": {"name": "คลื่นยักษ์", "txt": "ซัดศัตรูกระเด็นไปทั้งแถว", "cd": 10.0, "what": "line", "len": 7.5, "wide": 2.8, "dmg": 4.8, "stun": 1.0, "push": 7.0, "poise": 26.0, "wait": 0.3},
	"g_whirl": {"name": "น้ำวน", "txt": "ดูดศัตรูจมลงกลางวง", "cd": 12.0, "what": "at", "r": 3.8, "dmg": 1.4, "hits": 6, "every": 0.25, "pull": 3.4, "poise": 8.0, "wait": 0.25, "stun": 1.0},
	"g_dash": {"name": "พริบตาเทพ", "txt": "หลบได้ 3 ครั้งติด เร็วขึ้น 6 วินาที", "cd": 11.0, "what": "buff", "self": {"wings": 6.0}},
	"g_sand": {"name": "พายุทะเลทราย", "txt": "ดูดศัตรูเข้ากลาง ตาพร่า", "cd": 12.0, "what": "at", "r": 3.8, "dmg": 1.15, "hits": 6, "every": 0.24, "pull": 2.6, "stun": 1.7, "poise": 8.0, "wait": 0.28},
	"g_scale": {"name": "ชั่งหัวใจ", "txt": "เลือดน้อยกว่าครึ่ง โดนแรง 2 เท่า", "cd": 9.0, "what": "at", "r": 2.2, "dmg": 4.8, "exec": [0.5, 2.0], "poise": 24.0, "wait": 0.30},
	"g_sun": {"name": "ดวงตาสุริยะ", "txt": "ดวงอาทิตย์เผาวงกว้างจากฟ้า", "cd": 14.0, "what": "at", "r": 5.0, "dmg": 1.9, "hits": 5, "every": 0.35, "burn": 3.0, "poise": 12.0, "wait": 0.45},
	"g_scarab": {"name": "ด้วงคืนชีพ", "txt": "ถ้าล้มใน 20 วินาที จะลุกทันที", "cd": 30.0, "what": "buff", "self": {"scarab": 20.0}},
	"g_gung": {"name": "หอกไม่พลาดเป้า", "txt": "หอกยักษ์ตกใส่ตัวแรงสุด", "cd": 12.0, "what": "at", "strong": true, "r": 2.8, "dmg": 9.5, "stun": 1.5, "poise": 55.0, "wait": 0.60},
	"g_rune": {"name": "อักษรรูนเยือกแข็ง", "txt": "แช่แข็งศัตรูรอบตัว 3 วินาที", "cd": 14.0, "what": "around", "r": 5.2, "dmg": 2.6, "stun": 3.0, "poise": 14.0, "wait": 0.28},
	"g_smash": {"name": "ทุบสะเทือนฟ้า", "txt": "ทุบพื้น ล้มทั้งวง", "cd": 10.0, "what": "around", "r": 4.8, "dmg": 6.2, "stun": 1.4, "poise": 46.0, "wait": 0.36},
	"g_roar": {"name": "ฟ้าคำราม", "txt": "ค้อนเรียกฟ้าผ่ารอบตัวไม่หยุด", "cd": 12.0, "what": "around", "r": 5.6, "dmg": 1.25, "hits": 6, "every": 0.30, "poise": 9.0, "wait": 0.2, "free": true},
	"g_raven": {"name": "ฝูงอีกา", "txt": "รุมจิกต่อเนื่อง 5 วินาที", "cd": 13.0, "what": "at", "r": 3.0, "dmg": 0.85, "hits": 10, "every": 0.5, "poise": 4.0, "wait": 0.25, "follow": true},
	"g_dead": {"name": "ปลุกกองทัพกระดูก", "txt": "เรียกโครงกระดูก 5 ตัวมาสู้ 12 วินาที", "cd": 16.0, "what": "summon", "n": 5, "t": 12.0, "dmg": 0.8, "poise": 5.0, "wait": 0.3},
	"g_reap": {"name": "เคียวเกี่ยววิญญาณ", "txt": "กวาดกว้างตรงหน้า ดูดเลือด", "cd": 8.0, "what": "around", "r": 5.0, "front": true, "dmg": 5.0, "drain": 0.35, "poise": 22.0, "wait": 0.20},
	"g_fear": {"name": "เสียงกรีดร้อง", "txt": "ศัตรูทุกตัวขวัญหนี 3 วินาที", "cd": 15.0, "what": "around", "r": 9.0, "dmg": 0.8, "stun": 3.0, "poise": 14.0, "wait": 0.30},
	"g_ghost": {"name": "วิญญาณล้อมตัว", "txt": "กันดาเมจแล้วพุ่งใส่ศัตรู 5 ดวง", "cd": 12.0, "what": "shot", "count": 5, "home": true, "dmg": 2.0, "poise": 8.0, "speed": 9.0, "wait": 0.25, "self": {"aegis": 3.0}},
	"dragon": {"pierce": true, "dmg": 1.6, "poise": 8.0, "speed": 13.0},
	"star": {"r": 1.8, "dmg": 2.4, "poise": 10.0},
	"strike": {"r": 1.4, "dmg": 2.2, "poise": 10.0},
	"scales": {"r": 2.8, "dmg": 1.0, "poise": 8.0},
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
	"slam": {"dir": Vector2.ZERO, "wind": 1.55, "dmg": 1.5, "heavy": true, "around": 4.3, "clip": "OverhandThrow", "from": 0.02, "back": 0.27, "hit": 0.385},
	"cast": {"dir": Vector2.ZERO, "wind": 1.0, "dmg": 1.0, "heavy": true, "shot": 1, "clip": "Spell_Simple_Shoot", "from": 0.0, "back": 0.12, "hit": 0.26},
	"fan": {"dir": Vector2.ZERO, "wind": 1.35, "dmg": 0.8, "heavy": true, "shot": 5, "clip": "Spell_Simple_Shoot", "from": 0.0, "back": 0.12, "hit": 0.26},
	"charge": {"dir": Vector2.ZERO, "wind": 1.15, "dmg": 1.6, "heavy": true, "clip": "Sword_Dash_RM", "from": 0.10, "back": 0.25, "hit": 0.32},
}
const COMBO1 := [["ltr"], ["rtl"], ["down"], ["rise", "rtl"], ["ltr", "rtl"], ["rtl", "down"], ["thrust"], ["cross", "rtl"], ["rise", "rtl", "cross"]]
const COMBO2 := [["rise", "rtl", "cross"], ["ltr", "rtl", "thrust"], ["rtl", "ltr", "down"], ["down", "thrust"], ["cross", "rtl", "rise", "down"], ["thrust", "rtl"], ["ltr", "rise", "rtl"]]
const CASTS := [["cast"], ["cast", "cast"], ["cast"], ["fan"]]
const CUTS1 := [["ltr", "rtl"], ["rise", "rtl"], ["cross", "rtl"], ["rtl"], ["rise", "rtl", "cross"], ["charge"]]
const WALLS := [["down"], ["ltr"], ["slam"], ["thrust"], ["down", "slam"]]
const KING1 := [["slam"], ["rise", "rtl"], ["ltr", "rtl", "down"], ["down", "slam"], ["thrust", "rtl"], ["cross", "rtl"], ["charge"]]
const KING2 := [["slam", "slam"], ["rise", "rtl", "cross", "slam"], ["fan", "charge"], ["ltr", "rtl", "slam"], ["thrust", "slam"], ["cross", "rtl", "rise", "down"]]
const QUEEN1 := [["fan"], ["rise", "rtl", "cross"], ["ltr", "rtl"], ["slam"], ["rtl", "fan"], ["thrust"]]
const QUEEN2 := [["fan", "fan"], ["slam", "fan"], ["cross", "rtl", "rise", "down"], ["thrust", "slam"], ["ltr", "rise", "rtl", "fan"]]
## big = has a second half in which it rages; wall = turns blades away from the front; far = keeps away and shoots; blink = appears behind you
const FOE := {
	"guard": {"name": "ผู้เฝ้าประตูเมฆา", "big": true, "hp": 1500.0, "dmg": 29.0, "reach": 3.0, "walk": 1.8, "rad": 0.62, "pace": 1.0, "size": 1.32, "col": Color(0.86, 0.42, 0.10)},
	"frost": {"name": "อัศวินน้ำแข็ง", "hp": 680.0, "dmg": 20.0, "reach": 2.6, "walk": 2.2, "rad": 0.5, "pace": 0.92, "size": 1.12, "col": Color(0.30, 0.58, 0.92)},
	"stalker": {"name": "มือสังหารโลหิต", "hp": 470.0, "dmg": 15.0, "reach": 2.4, "walk": 3.4, "rad": 0.45, "pace": 0.74, "size": 1.04, "blink": true, "c1": CUTS1, "col": Color(0.85, 0.12, 0.16)},
	"brute": {"name": "ทหารโล่ลาวา", "hp": 860.0, "dmg": 21.0, "reach": 2.6, "walk": 1.7, "rad": 0.58, "pace": 1.12, "size": 1.16, "wall": true, "c1": WALLS, "col": Color(0.95, 0.50, 0.14)},
	"witch": {"name": "นักเวทวิญญาณ", "hp": 370.0, "dmg": 13.0, "reach": 2.2, "walk": 2.1, "rad": 0.45, "pace": 1.0, "size": 1.06, "far": true, "c1": CASTS, "col": Color(0.35, 0.85, 0.60)},
	"king": {"name": "ราชาเกราะลาวา", "boss": true, "big": true, "hp": 2150.0, "dmg": 27.0, "reach": 3.4, "walk": 1.9, "rad": 0.75, "pace": 1.05, "size": 1.62, "c1": KING1, "c2": KING2, "col": Color(1.0, 0.30, 0.08)},
	"queen": {"name": "ราชันย์เหมันต์", "boss": true, "big": true, "hp": 1850.0, "dmg": 23.0, "reach": 3.1, "walk": 2.2, "rad": 0.68, "pace": 0.95, "size": 1.52, "c1": QUEEN1, "c2": QUEEN2, "col": Color(0.35, 0.72, 1.0)},
}
## Who waits in a stage: every fifth has a lord, new kinds join in as the stages go on.
static func squad(stage: int, n: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 77 + stage * 131
	var pool := ["frost"]
	if stage >= 2: pool.append("stalker")
	if stage >= 3: pool.append("brute")
	if stage >= 4: pool.append("witch")
	var o := []
	if stage % 5 == 0:
		o.append("king" if stage % 10 == 5 else "queen")
	elif stage < 6 or stage % 3 == 0:
		o.append("guard")
	else:
		o.append(pool[r.randi() % pool.size()])
	while o.size() < n:
		var k: String = pool[(r.randi() + o.size()) % pool.size()]
		if o.size() == 1 and stage in [2, 3, 4]: # meet the new kind right away
			k = pool[-1]
		if k == "witch" and o.count("witch") >= 2:
			k = "frost"
		o.append(k)
	return o

static func boss(stage: int) -> bool:
	return stage % 5 == 0

## 0 temple of clouds, 1 hall of ice, 2 forge of fire: five stages each
static func place(stage: int) -> int:
	return ((stage - 1) / 5) % 3
## parry window, wind-up scale, damage scale, foe life scale
const DIFF := [[0.56, 1.2, 0.5, 0.6], [0.42, 1.0, 1.0, 1.0], [0.30, 0.86, 1.3, 1.1]]

## The skill book: what can be learned, line by line. The last group is carried, not pressed.
const BOOK := {
	"tank": ["bash", "charge", "disk", "quake", "wall", "heal", "judge", "rock", "chain", "taunt", "thorn", "banner"],
	"swift": ["pierce", "storm", "knives", "clone", "poison", "vanish", "rain", "disc", "step", "smoke", "drain", "mark"],
	"mage": ["fire", "bolt", "ice", "meteor", "barrier", "hole", "tornado", "ray", "chainbolt", "firewall", "slow"],
	"great": ["sweep", "split", "leap", "wave", "rage", "shout", "erupt", "spin", "stab", "blood", "execute", "pull"],
	"all": ["p_hp", "p_crit", "p_regen", "p_walk", "p_gold", "p_cd", "p_res", "p_dash"]}
const TOP := 5 # steps of a skill
const GOD_T := 20.0 # seconds in the shape of a god
const GOD := {"zeus": ["เทพกรีก", Color(1.0, 0.84, 0.44)], "ra": ["เทพอียิปต์", Color(1.0, 0.58, 0.22)], "odin": ["เทพนอร์ส", Color(0.50, 0.88, 1.0)], "necro": ["เนโครแมนเซอร์", Color(0.45, 1.0, 0.60)]}

static func line(id: String) -> String:
	if id.begins_with("g_"):
		return "god"
	for k in BOOK:
		if id in BOOK[k]:
			return k
	return "all"

static func passive(id: String) -> bool:
	return id.begins_with("p_")

## A skill as strong as it has been trained.
static func trained(id: String, lvl: int) -> Dictionary:
	var s: Dictionary = SKILL[id].duplicate()
	var n := clampi(lvl, 1, TOP) - 1
	if s.has("dmg"):
		s.dmg *= 1.0 + 0.12 * n
	if s.has("cd"):
		s.cd *= 1.0 - 0.03 * n
	return s

static func skill_cost(id: String, lvl: int) -> int:
	return [20000, 40000, 80000, 160000, 320000][clampi(lvl, 0, 4)]

## Hero level a step asks for.
static func skill_need(id: String, lvl: int) -> int:
	return 1 + lvl * 3
