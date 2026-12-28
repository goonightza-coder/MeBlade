extends RefCounted
## The nano machines. One that is out is a set of arms: a blade of light in the hand, a gun, a shield and four drones in the air that shoot and guard by themselves.
## One touch and all of it closes round the body: a machine that is worn, with skills of its own, that flies without a blade under its feet.
## gun: [seconds between two shots, how hard, how fast it flies, how wide it bursts], drone: the same for the four together; ward: seconds until the shield takes another blow;
## gift: what one gets while it is out [[what, hundredths, by every level], ...]; from: the lord who may leave a core, cost: what one costs
const ORDER := ["aegis", "shadow", "divine", "titan", "meteor", "nexus"]
const NANO := {
	"aegis": {"name": "เอจิส เบลด", "short": "เอจิส", "title": "นักรบแห่งแสง", "txt": "สมดุลทุกด้าน โล่กันบ่อยที่สุด", "col": [Color(0.70, 0.92, 1.0), Color(0.04, 0.30, 1.0)], "gun": [0.95, 0.55, 34.0, 0.0], "drone": [0.55, 0.20, 22.0, 0.0], "ward": 6.0, "gift": [["def", 5.0, 0.6], ["atk", 5.0, 1.0]], "from": "", "cost": 0, "skills": ["n_aegis1", "n_aegis2", "n_aegis3", "n_aegis4"]},
	"shadow": {"name": "ชาโดว์ แฟง", "short": "ชาโดว์", "title": "เงามัจจุราช", "txt": "เร็วและคริแรง โดรนดูดเลือดคืน", "col": [Color(1.0, 0.62, 0.60), Color(0.95, 0.02, 0.10)], "gun": [0.70, 0.40, 40.0, 0.0], "drone": [0.42, 0.18, 26.0, 0.0], "ward": 9.0, "gift": [["crit", 6.0, 0.8], ["leech", 1.0, 0.15]], "from": "forest", "cost": 90000, "skills": ["n_shadow1", "n_shadow2", "n_shadow3", "n_shadow4"]},
	"divine": {"name": "ดิวีน เครสต์", "short": "ดิวีน", "title": "เทพผู้พิทักษ์", "txt": "ปีกแสงฟื้นเลือดทั้งทีม ยิงไกล", "col": [Color(1.0, 0.95, 0.70), Color(1.0, 0.62, 0.10)], "gun": [1.30, 0.85, 44.0, 0.0], "drone": [0.60, 0.20, 22.0, 0.0], "ward": 7.0, "gift": [["regen", 0.6, 0.08], ["hp", 6.0, 1.2]], "from": "station", "cost": 160000, "skills": ["n_divine1", "n_divine2", "n_divine3", "n_divine4"]},
	"titan": {"name": "ไททัน เบรกเกอร์", "short": "ไททัน", "title": "ยักษ์ทำลายล้าง", "txt": "หนักและทนที่สุด ปืนกลกับจรวดถล่มเป็นวง", "col": [Color(0.86, 1.0, 0.55), Color(0.22, 0.85, 0.05)], "gun": [0.22, 0.16, 36.0, 0.0], "drone": [1.60, 0.52, 15.0, 2.2], "ward": 7.0, "gift": [["hp", 9.0, 1.6], ["brk", 8.0, 2.0]], "from": "desert", "cost": 220000, "skills": ["n_titan1", "n_titan2", "n_titan3", "n_titan4"]},
	"meteor": {"name": "มีเทียร์ ไรเดอร์", "short": "มีเทียร์", "title": "นักรบสายฟ้า", "txt": "บินเร็วที่สุด พุ่งชนแล้วสายฟ้าโยงถึงกัน", "col": [Color(1.0, 0.78, 0.66), Color(1.0, 0.10, 0.12)], "gun": [0.60, 0.38, 42.0, 0.0], "drone": [0.50, 0.20, 30.0, 0.0], "ward": 9.0, "gift": [["walk", 7.0, 0.8], ["atk", 6.0, 1.2]], "from": "castle", "cost": 280000, "skills": ["n_meteor1", "n_meteor2", "n_meteor3", "n_meteor4"]},
	"nexus": {"name": "สตาร์ เน็กซัส", "short": "เน็กซัส", "title": "เชื่อมต่อจักรวาล", "txt": "วงแหวนดูดศัตรูมารวม สกิลกลับมาไวขึ้น", "col": [Color(0.78, 0.98, 1.0), Color(0.02, 0.60, 1.0)], "gun": [1.10, 0.50, 30.0, 1.8], "drone": [0.50, 0.21, 24.0, 0.0], "ward": 8.0, "gift": [["cd", 5.0, 0.7], ["pow", 6.0, 1.4]], "from": "throne", "cost": 420000, "skills": ["n_nexus1", "n_nexus2", "n_nexus3", "n_nexus4"]}}
const MAX := 10
const DROP := 0.30
const FAR := 17.0 # as far as the gun finds somebody
const REST := 20.0 # seconds until putting it on heals and strikes round oneself again
## Where the arms float, seen from the feet of whoever they belong to: the gun, the shield, the four that fly
const GUN := Vector3(0.66, 1.62, 0.06)
const SHIELD := Vector3(-0.74, 1.02, -0.36)
const DRONE := [Vector3(-0.72, 1.98, 0.34), Vector3(-0.26, 2.36, 0.50), Vector3(0.34, 2.38, 0.52), Vector3(0.98, 2.12, 0.40)]
## the same while it is worn: the gun is part of the arm, the drones circle wider
const WORN_GUN := Vector3(0.34, 1.42, -0.62)
const WORN_DRONE := [Vector3(-1.50, 1.95, -0.55), Vector3(-0.95, 2.62, -0.30), Vector3(0.95, 2.62, -0.30), Vector3(1.50, 1.95, -0.55)]

## What it costs to make the core stronger: [gold, stones]
static func feed(lv: int) -> Array: return [3000 * lv, 3 + 2 * lv]
static func gifts(kind: String, lv: int) -> Array:
	return NANO[kind].gift.map(func(q): return [q[0], q[1] + q[2] * (lv - 1)])
static func might(lv: int) -> float: return 1.0 + 0.08 * (lv - 1)
static func kind_of(id: String) -> String: return id.substr(3 if id.begins_with("ng_") or id.begins_with("nd_") else 2, id.length()).rstrip("1234")
## How it carries one, in the words of flyer.gd.
const FLY := {"aegis": [21.0, 4.0, 14.0], "shadow": [23.0, 4.6, 14.0], "divine": [20.0, 4.0, 17.0], "titan": [18.0, 3.4, 13.0], "meteor": [27.0, 4.2, 17.0], "nexus": [22.0, 4.4, 15.0]}
static func ride(kind: String) -> Dictionary:
	return {"name": "บินด้วยไอพ่น", "pose": "wing", "tip": 0.55, "speed": FLY[kind][0], "turn": FLY[kind][1], "climb": FLY[kind][2], "jet": true, "txt": "ไม่ต้องใช้ดาบ"}
