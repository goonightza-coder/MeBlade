extends RefCounted
## What carries one through the air: the blade, the shield or the staff that is worn, or wings that come with a jewel or a weapon of the gods.
const People = preload("res://scripts/body/people.gd")
## kind: name, how the body holds itself (stance.gd), how much the whole of it tips forward at full speed, metres a second, how fast it turns, how fast it climbs, what is said about it
const KIND := {
	"blade": {"name": "ขี่ดาบ", "pose": "sword", "tip": 0.05, "speed": 17.0, "turn": 3.2, "climb": 9.0, "txt": "สมดุลทุกด้าน"},
	"shield": {"name": "โต้โล่", "pose": "board", "tip": 0.05, "speed": 14.5, "turn": 5.0, "climb": 8.0, "txt": "นิ่งที่สุด เลี้ยวง่าย"},
	"staff": {"name": "ขี่ไม้เท้า", "pose": "seat", "tip": 0.04, "speed": 16.0, "turn": 3.4, "climb": 13.0, "txt": "ขึ้นลงเร็ว"},
	"twin": {"name": "เหยียบมีดคู่", "pose": "skate", "tip": 0.06, "speed": 20.0, "turn": 4.2, "climb": 8.0, "txt": "พุ่งเร็ว"},
	"wing": {"name": "กางปีก", "pose": "wing", "tip": 0.55, "speed": 19.0, "turn": 3.8, "climb": 14.0, "txt": "บินขึ้นเร็ว มือว่าง"}}
const WINGS := {"zeus": "ปีกสายฟ้า", "sea": "ครีบวารี", "isis": "ปีกฟาโรห์", "raven": "ปีกอีกา", "storm": "ปีกอัสนี", "bone": "ปีกกระดูก"}

## Hangs it under the feet or on the back. Gives back what has to be freed again.
static func put(f: Dictionary, r: Node3D, under: Node3D) -> Array:
	People._ready_info()
	if f.has("nano"): return [] # its wings are looked after by suit.gd
	if f.kind == "wing":
		var n: String = "x_back_" + f.wing
		var m := People._mat("body", {"pal": People._pal_of(n, People.info.body[n].pal)})
		var x := People._part("res://assets/gods/%s.res" % n, [m])
		People._wear(r, x, People.info.body[n].bind)
		x.custom_aabb = AABB(Vector3(-2.4, -0.6, -2.4), Vector3(4.8, 4.8, 4.8))
		x.set_meta("bind", People.info.body[n].bind)
		return [x]
	var o := []
	for i in (2 if f.kind == "twin" else 1):
		var b: Array = People.info.box[f.mesh]
		var own: bool = b.size() > 2
		var m := People._part("res://assets/%s/%s.res" % [b[3] if b.size() > 3 else ("gods" if own else "arms"), f.mesh], [People.painted(f.mesh) if b.size() > 4 else People._mat("body", {"pal": People._pal_of(f.mesh, b[2]) if own else People._pal}, 0.0014)])
		var mid: Vector3 = (b[0] + b[1]) * 0.5
		var long: float = b[1].y - b[0].y
		var z: float
		match f.kind:
			"shield": # face down, the rim is the deck
				z = 1.45 / long
				m.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(z, z, z)), Vector3.ZERO)
				m.position = -(m.basis * mid) + Vector3(0, -0.05, -0.02)
			"twin":
				z = 1.35
				m.transform = Transform3D(Basis(Vector3.UP, [0.05, -0.05][i]) * Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(z * 1.5, z, z)), Vector3([-0.12, 0.13][i], -0.02, [0.38, 0.57][i]))
			"staff":
				z = 2.3 / long
				m.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(z * 1.2, z, z * 1.2)), Vector3.ZERO)
				m.position = Vector3(0.0, 0.575, 0.0) - m.basis.y.normalized() * (b[0].y + long * 0.42) * z
			_:
				z = 2.0 / long
				m.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(z * 1.75, z, z)), Vector3(0.02, -0.055, 0.0))
				m.position.z = (b[0].y + long * 0.5) * z
		if f.kind == "twin": m.set_meta("foot", [1, 0][i])
		m.set_meta("rest", m.position)
		under.add_child(m)
		o.append(m)
	return o

## What is under the feet goes where they go.
static func follow(L: Array, stance) -> void:
	for m in L:
		if is_instance_valid(m) and m.has_meta("foot"): m.position = m.get_meta("rest") + stance.foot[m.get_meta("foot")] * stance.w

## Wings beat: they open and fold a little about the spine.
static func beat(x: MeshInstance3D, t: float, k: float) -> void:
	if not x.has_meta("bind"): return
	var s := sin(t * lerpf(3.0, 8.0, k))
	var fold := Transform3D(Basis(Vector3(1.0 - 0.16 * k * (0.5 - 0.5 * s), 0, 0), Vector3(0, 1.0 + 0.10 * k * s, 0), Vector3(0, 0, 1)), Vector3(0, -0.13 * k * s, 0))
	var b: Array = x.get_meta("bind")
	for i in b.size(): x.skin.set_bind_pose(i, b[i] * fold)
