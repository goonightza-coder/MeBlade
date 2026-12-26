extends "res://scripts/world/map_inside.gd"
## A real room inside a house of the city: one walks in through an open door, nothing is loaded.
## In here the door is at +Z and one looks along -Z when one comes in. The city says where the room stands.
## Rooms are seen by their own layer (4): the sun of the city does not shine through their roofs.
const Form = preload("res://scripts/world/form.gd")
const AIR := 4 # the layer of the rooms
const THICK := 1.0 # from the inner wall to the skin of the house
const FAR := 64.0 # furniture is drawn up to here
const DEEP := 170.0 # walls are drawn up to here, a dim light in the door from here on
const ROOM := {"guild": Vector3(32, 11, 25), "forge": Vector3(12, 7, 24), "dojo": Vector3(12, 7, 24), "cafe": Vector3(12, 5.6, 15), "flowers": Vector3(12, 5.6, 14), "noodles": Vector3(22, 5.6, 10.6), "books": Vector3(22, 5.6, 10.6)}
const TONE := {"guild": Color(0.35, 0.78, 1.0), "forge": Color(1.0, 0.55, 0.22), "dojo": Color(1.0, 0.42, 0.45), "cafe": Color(1.0, 0.74, 0.42), "flowers": Color(1.0, 0.60, 0.78), "noodles": Color(1.0, 0.52, 0.30), "books": Color(0.55, 0.80, 1.0)}
const FILL := {"guild": Vector3(0.43, 0.48, 0.58), "forge": Vector3(0.53, 0.43, 0.36), "dojo": Vector3(0.53, 0.48, 0.41), "cafe": Vector3(0.55, 0.48, 0.40), "flowers": Vector3(0.57, 0.58, 0.55), "noodles": Vector3(0.50, 0.41, 0.36), "books": Vector3(0.50, 0.46, 0.41)}
const NAME := {"guild": "ศูนย์ฮันเตอร์", "forge": "ร้านตีบวก", "dojo": "โรงฝึกดาบ", "cafe": "ร้านกาแฟ", "flowers": "ร้านดอกไม้", "noodles": "ร้านก๋วยเตี๋ยว", "books": "ร้านหนังสือ"}
var gap := Vector3(0, 3.2, 4.2) # the door: where along the wall, how wide, how high
var house := Vector3.ONE # width, height and depth of the house round the room
var inner := AABB()
var leaves: Array = [] # tufts for the flower shop

## The walls of the city, reached from inside a room that is turned and moved.
class Moved extends "res://scripts/world/solids.gd":
	var real
	var xf := Transform3D.IDENTITY
	func add(c: Vector3, s: Vector3, yaw := 0.0, ridge := 0.0) -> int:
		return real.add(xf * c, s, yaw + atan2(xf.basis.z.x, xf.basis.z.z), ridge)
	func post(p: Vector3, r: float, h: float) -> int:
		return real.post(xf * p, r, h)

## at = the foot of the door on the skin of the house, turned the way one steps out. door = how far it is off the middle of the room, width, height.
func settle(kind: String, at: Transform3D, door: Vector3, big: Vector3, s: Solids) -> void:
	called = kind
	gap = door
	house = big
	room = ROOM[kind]
	transform = at * Transform3D(Basis.IDENTITY, Vector3(-door.x, 0, -room.z * 0.5 - THICK))
	inner = AABB(Vector3(-room.x * 0.5, -1.0, -room.z * 0.5), Vector3(room.x, room.y + 1.0, room.z))
	var m := Moved.new()
	m.real = s
	m.xf = transform
	solids = m
	rng.seed = hash(kind)
	_walls_solid()
	_walls()
	match kind:
		"guild": _hall()
		"forge": _smithy()
		"dojo": _school()
		"cafe": _cafe()
		"flowers": _flowers()
		"noodles": _noodles()
		"books": _books()

func holds(p: Vector3) -> bool:
	return inner.has_point(transform.affine_inverse() * p)

## How high one may fly in here.
func lid() -> float:
	return position.y + room.y - 2.2

func door_at() -> Vector3:
	return transform * Vector3(gap.x, 0, room.z * 0.5 + THICK)

func _walls_solid() -> void:
	var x := room.x * 0.5
	var z := room.z * 0.5
	var f := z + THICK
	var b := f - house.z
	var hx := house.x * 0.5
	var y := room.y
	var down := position.y # the floor may lie above the street
	var wall := func(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
		if x1 - x0 > 0.01 and z1 - z0 > 0.01 and y1 - y0 > 0.01:
			solids.add(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))
	wall.call(-hx, -x, b, f, -down, y)
	wall.call(x, hx, b, f, -down, y)
	wall.call(-x, x, b, -z, -down, y)
	wall.call(-x, gap.x - gap.y * 0.5, z, f, -down, y)
	wall.call(gap.x + gap.y * 0.5, x, z, f, -down, y)
	wall.call(gap.x - gap.y * 0.5, gap.x + gap.y * 0.5, z, f, gap.z, y)
	wall.call(-hx, hx, b, f, y, house.y - down)
	wall.call(-x, x, -z, f, -down, 0.0) # the floor

const LOOK := {"guild": [Color(0.17, 0.20, 0.27), TILES, Color(0.22, 0.27, 0.36), PANEL, Color(0.16, 0.19, 0.26)],
	"forge": [Color(0.20, 0.17, 0.16), TILES, Color(0.34, 0.20, 0.15), BRICK, Color(0.10, 0.07, 0.06)],
	"dojo": [Color(0.44, 0.26, 0.14), PLANKS, Color(0.62, 0.54, 0.42), PANEL, Color(0.20, 0.12, 0.08)],
	"cafe": [Color(0.40, 0.25, 0.14), PLANKS, Color(0.60, 0.50, 0.38), PANEL, Color(0.34, 0.26, 0.20)],
	"flowers": [Color(0.50, 0.46, 0.42), TILES, Color(0.44, 0.56, 0.48), PANEL, Color(0.52, 0.52, 0.48)],
	"noodles": [Color(0.24, 0.20, 0.19), TILES, Color(0.50, 0.24, 0.16), PANEL, Color(0.22, 0.12, 0.09)],
	"books": [Color(0.34, 0.20, 0.12), PLANKS, Color(0.24, 0.32, 0.38), PANEL, Color(0.28, 0.24, 0.22)]}

func _list(k: String) -> Array:
	if not hard.has(k):
		hard[k] = _lists()
	return hard[k]

func _part(_p: Vector3) -> Array:
	return _list("things")

func _walls() -> void:
	var l: Array = LOOK[called]
	var m := _list("walls")
	var x := room.x * 0.5
	var z := room.z * 0.5
	var y := room.y
	var f := z + THICK
	var a := gap.x - gap.y * 0.5
	var b := gap.x + gap.y * 0.5
	var h := gap.z
	_quad(m, Vector3(-x, 0, z), Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), l[0], l[1])
	_quad(m, Vector3(-x, y, -z), Vector3(-x, y, z), Vector3(x, y, z), Vector3(x, y, -z), l[4], STONE)
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(x, 0, z), Vector3(b, 0, z)], [Vector3(a, 0, z), Vector3(-x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		_quad(m, w[0], w[0] + Vector3(0, y, 0), w[1] + Vector3(0, y, 0), w[1], l[2], l[3])
	_quad(m, Vector3(b, h, z), Vector3(b, y, z), Vector3(a, y, z), Vector3(a, h, z), l[2], l[3])
	# through the wall of the house
	var c: Color = l[2] * 0.8
	_quad(m, Vector3(a, 0, f), Vector3(a, 0, z), Vector3(b, 0, z), Vector3(b, 0, f), l[0] * 0.9, l[1])
	_quad(m, Vector3(a, h, z), Vector3(a, h, f), Vector3(b, h, f), Vector3(b, h, z), c, STONE)
	_quad(m, Vector3(a, 0, f), Vector3(a, h, f), Vector3(a, h, z), Vector3(a, 0, z), c, STONE)
	_quad(m, Vector3(b, 0, z), Vector3(b, h, z), Vector3(b, h, f), Vector3(b, 0, f), c, STONE)

func _lamp(m: Array, p: Vector3, c: Color, s := 0.36) -> void:
	_strip(m, p, Vector3(s, s * 1.3, s), c)
	_plain(m, Transform3D(Basis.IDENTITY, p + Vector3(0, s * 1.3, 0)), Vector3(0.05, maxf(0.1, room.y - p.y - s * 1.3), 0.05), Color(0.10, 0.09, 0.09))
	glints.append([p + Vector3(0, 0.2, 0), 2.6, Color(c.r, c.g, c.b, 0.42)])

func _table(m: Array, p: Vector3, c: Color, r := 0.62, chairs := 2) -> void:
	_turn(m, p, [Vector2(0.34, 0), Vector2(0.07, 0.08), Vector2(0.07, 0.78), Vector2(r, 0.80), Vector2(r, 0.86), Vector2(0.01, 0.86)], 12, c, WOOD_)
	solids.post(p, r, 0.86)
	for i in chairs:
		var a := TAU * i / chairs + 0.5
		_thing(m, p + Vector3(sin(a), 0, cos(a)) * (r + 0.55), Vector3(0.46, 0.46, 0.46), c * 0.8, STONE, false, a)
		_plain(m, _spin(p + Vector3(sin(a), 0, cos(a)) * (r + 0.76) + Vector3(0, 0.46, 0), a), Vector3(0.46, 0.55, 0.06), c * 0.8)
const WOOD_ := STONE

# ---------------------------------------------------------------- the hunters' hall
func _hall() -> void:
	var blue: Color = HUE.guild
	var navy := Color(0.10, 0.14, 0.22)
	var pale2 := Color(0.52, 0.57, 0.66)
	var m := _part(Vector3.ZERO)
	for q in [-1.0, 1.0]:
		for i in 4:
			var p := Vector3(10.6 * q, 0, 9.4 - i * 6.0)
			_thing(m, p, Vector3(1.3, room.y, 1.3), pale2)
			_strip(m, p + Vector3(-0.68 * q, 0.6, 0), Vector3(0.05, room.y - 1.6, 0.16), blue)
			_thing(m, p, Vector3(1.8, 0.5, 1.8), navy, STONE, false)
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(13.4 * q, 5.6, 0)), Vector3(5.2, 0.4, 25.0), navy)
		solids.add(Vector3(13.4 * q, 5.8, 0), Vector3(5.2, 0.4, 25.0))
		_strip(m, Vector3(10.78 * q, 5.72, 0), Vector3(0.05, 0.12, 25.0), blue)
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(10.85 * q, 6.0, 0)), Vector3(0.08, 1.0, 25.0), Color(0.24, 0.36, 0.50))
		for i in 3:
			var z := 6.4 - i * 6.0
			_thing(m, Vector3(14.6 * q, 0, z), Vector3(1.3, 0.5, 3.2), Color(0.12, 0.17, 0.30))
			_thing(m, Vector3(15.25 * q, 0, z), Vector3(0.5, 1.15, 3.2), Color(0.12, 0.17, 0.30))
	for i in 4:
		_strip(m, Vector3(0, room.y - 0.12, 9.0 - i * 6.0), Vector3(14, 0.1, 0.5), Color(0.75, 0.88, 1.0))
	for i in 3: # the tasks of the day, and blades on the other wall
		var z := 6.4 - i * 6.0
		_box(m, _spin(Vector3(-15.9, 1.5, z), PI / 2), Vector3(4.6, 3.2, 0.1), blue, [SCREEN, -1.0, -1.0, -1.0], -1.0)
		words.append([Vector3(-15.75, 5.1, z), PI / 2, [Sym.GATE_OPEN, Sym.CITY, Sym.WANTED][i], 0.8, blue])
		_rack(m, Vector3(15.95, 0.6, z), -PI / 2, 6, Color(0.20, 0.13, 0.10))
	places.append([Vector3(-12.6, 0, 0.4), "กระดานภารกิจ"])
	_thing(m, Vector3(0, 0, -7.4), Vector3(15, 1.15, 1.3), navy)
	_strip(m, Vector3(0, 0.25, -6.72), Vector3(14.6, 0.08, 0.05), blue)
	_thing(m, Vector3(0, 1.15, -7.4), Vector3(15.4, 0.08, 1.6), pale2, TILES, false)
	for q in [-1.0, 1.0]:
		_thing(m, Vector3(7.0 * q, 0, -10.0), Vector3(1.0, 1.15, 4.8), navy)
	_box(m, Transform3D(Basis.IDENTITY, Vector3(0, 2.6, -12.4)), Vector3(17, 5.0, 0.1), Color(0.30, 0.70, 1.0), [SCREEN, -1.0, -1.0, -1.0], -1.0)
	words.append([Vector3(0, 9.1, -12.25), 0.0, Sym.HUNTERS, 2.5, Color(0.75, 0.95, 1.0)])
	for i in 3:
		_man(Vector3(-4.6 + i * 4.6, 0, -9.0), PI, [Color(0.12, 0.24, 0.46), Color(0.55, 0.60, 0.70), Color(0.12, 0.24, 0.46)][i])
		_strip(m, Vector3(-4.6 + i * 4.6, 1.24, -7.2), Vector3(0.9, 0.02, 0.5), blue)
		words.append([Vector3(-4.6 + i * 4.6, 0.68, -6.68), 0.0, [Sym.SCROLL, Sym.PARTY, Sym.PRESENT][i], 0.72, blue])
	places.append([Vector3(-4.6, 0, -5.8), "รับภารกิจ"])
	places.append([Vector3(0, 0, -5.8), "จัดทีม"])
	places.append([Vector3(4.6, 0, -5.8), "ส่งของรางวัล"])
	var o := Vector3(0, 0, 1.6)
	_turn(m, o, [Vector2(2.6, 0), Vector2(2.3, 0.25), Vector2(2.1, 0.9), Vector2(2.5, 1.05), Vector2(2.5, 1.15), Vector2(0.01, 1.15)], 20, navy, STONE)
	_turn(m, o + Vector3(0, 1.16, 0), [Vector2(2.35, 0), Vector2(2.35, 0.03), Vector2(2.1, 0.03)], 28, blue, LIGHT)
	solids.post(o, 2.5, 1.15)
	for q in [[Vector3(-4.0, 0, 4.6), 2.4, Color(0.60, 0.14, 0.12)], [Vector3(4.4, 0, 2.4), 1.3, Color(0.18, 0.34, 0.28)], [Vector3(-13.0, 0, 7.8), 1.6, Color(0.70, 0.66, 0.58)], [Vector3(-12.4, 0, -4.2), 1.5, Color(0.45, 0.24, 0.48)], [Vector3(12.6, 0, 3.4), -1.7, Color(0.10, 0.10, 0.12)]]:
		_man(q[0], q[1], q[2])
	bulbs = [[Vector3(0, 7.5, -6.5), Color(0.70, 0.86, 1.0), 20.0, 2.6, false], [Vector3(0, 7.5, 6.5), Color(0.80, 0.90, 1.0), 20.0, 2.4, false], [o + Vector3(0, 2.8, 0), blue, 8.0, 2.2, false]]
	glints.append([o + Vector3(0, 2.6, 0), 4.6, Color(0.30, 0.70, 1.0, 0.45)])

# ---------------------------------------------------------------- the forge, and the shop beside the door
func _smithy() -> void:
	var m := _part(Vector3.ZERO)
	var wood := Color(0.24, 0.13, 0.07)
	var iron := Color(0.11, 0.11, 0.13)
	var red := Color(0.26, 0.22, 0.22)
	for i in 5:
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, room.y - 0.6, 9.6 - i * 4.8)), Vector3(room.x, 0.45, 0.45), wood)
	var h := -10.4
	_thing(m, Vector3(0, 0, h), Vector3(5.6, 1.1, 2.8), red, BRICK)
	for q in [-1.0, 1.0]:
		_thing(m, Vector3(2.45 * q, 1.1, h), Vector3(0.7, 2.5, 2.8), red, BRICK)
	_thing(m, Vector3(0, 3.6, h), Vector3(5.6, 0.7, 2.8), red * 0.85, BRICK)
	_thing(m, Vector3(0, 4.3, h - 0.3), Vector3(3.0, 2.7, 2.0), red * 0.85, BRICK, false)
	_strip(m, Vector3(0, 1.1, h - 0.1), Vector3(4.0, 0.08, 2.2), Color(1.0, 0.30, 0.05))
	for i in 5:
		flames.append([Vector3(-1.5 + i * 0.75, 1.95 + 0.15 * (i % 2), h + 0.1), Vector2(1.4, 2.1)])
	_turn(m, Vector3(0, 0, -5.4), [Vector2(0.65, 0), Vector2(0.55, 0.5), Vector2(0.55, 0.55)], 9, wood)
	_thing(m, Vector3(0, 0.5, -5.4), Vector3(0.5, 0.25, 0.4), iron, STONE, false)
	_thing(m, Vector3(0, 0.75, -5.4), Vector3(1.5, 0.28, 0.5), iron, STONE, false)
	solids.add(Vector3(0, 0.5, -5.4), Vector3(1.5, 1.0, 1.0))
	_blade(m, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), Vector3(-0.6, 1.05, -5.4)), 1.7, Color(1.0, 0.42, 0.10), true)
	glints.append([Vector3(0.3, 1.1, -5.4), 2.0, Color(1.0, 0.45, 0.15, 0.7)])
	glints.append([Vector3(0, 2.2, h + 0.7), 7.0, Color(1.0, 0.36, 0.10, 0.6)])
	places.append([Vector3(0, 0, -4.0), "ตีบวกอาวุธ"])
	_man(Vector3(0, 0, -7.0), PI, Color(0.42, 0.16, 0.08))
	_thing(m, Vector3(4.7, 0, -8.0), Vector3(2.2, 0.9, 1.5), wood, PLANKS)
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(4.7, 0.88, -8.0)), Vector3(1.9, 0.04, 1.2), Color(0.05, 0.12, 0.18), TILES)
	_thing(m, Vector3(-4.6, 0, -8.6), Vector3(2.4, 0.8, 2.0), iron)
	for i in 12:
		_plain(m, Transform3D(Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 3, 0)), Vector3(-4.6 + rng.randf_range(-0.9, 0.9), 0.85, -8.6 + rng.randf_range(-0.7, 0.7))), Vector3.ONE * rng.randf_range(0.25, 0.45), Color(0.03, 0.03, 0.035))
	# the counter where one buys and sells
	_thing(m, Vector3(3.7, 0, 4.0), Vector3(1.1, 1.1, 6.4), wood, PLANKS)
	_thing(m, Vector3(3.7, 1.1, 4.0), Vector3(1.35, 0.08, 6.7), Color(0.34, 0.20, 0.11), PLANKS, false)
	_man(Vector3(5.1, 0, 4.0), PI / 2, Color(0.72, 0.50, 0.20))
	places.append([Vector3(2.4, 0, 4.0), "ซื้อขายอาวุธ"])
	words.append([Vector3(5.9, 4.7, 4.0), -PI / 2, Sym.PURSE, 1.9, Color(1.0, 0.82, 0.32)])
	for i in 5:
		var c: Color = [Color(0.3, 0.7, 1.0), Color(1.0, 0.4, 0.8), Color(0.5, 1.0, 0.6), Color(1.0, 0.8, 0.3), Color(0.8, 0.5, 1.0)][i]
		_plain(m, Transform3D(Basis.from_euler(Vector3(0.7, i, 0.6)), Vector3(3.7, 1.36, 1.6 + i * 1.2)), Vector3.ONE * 0.24, c, LIGHT)
	for q in [[-5.95, PI / 2, 7.4], [-5.95, PI / 2, 1.2], [-5.95, PI / 2, -4.4], [5.95, -PI / 2, -3.4]]:
		_rack(m, Vector3(q[0], 0.5, q[2]), q[1], 6, wood)
	for q in [Vector3(-4.6, 0, 4.4), Vector3(-4.6, 0, -1.6)]:
		_turn(m, q, [Vector2(0.5, 0), Vector2(0.45, 0.12), Vector2(0.08, 0.16), Vector2(0.08, 0.9)], 7, iron)
		_turn(m, q + Vector3(0, 0.85, 0), [Vector2(0.34, 0), Vector2(0.30, 0.3), Vector2(0.44, 0.75), Vector2(0.40, 0.95), Vector2(0.12, 1.02)], 8, Color(0.45, 0.50, 0.60))
		_turn(m, q + Vector3(0, 1.88, 0), [Vector2(0.15, 0), Vector2(0.19, 0.14), Vector2(0.15, 0.32), Vector2(0.02, 0.44)], 7, Color(0.62, 0.45, 0.20))
		solids.post(q, 0.5, 2.2)
	for q in [Vector3(-2.6, 4.6, 6.6), Vector3(2.4, 4.6, 1.4), Vector3(-2.6, 4.6, -2.4)]:
		_lamp(m, q, Color(1.0, 0.66, 0.30))
	words.append([Vector3(0, 5.55, h + 0.78), 0.0, Sym.ANVIL, 1.9, HUE.forge])
	bulbs = [[Vector3(0, 2.4, -8.0), Color(1.0, 0.42, 0.14), 14.0, 5.6, true], [Vector3(-1, 4.6, 6.5), Color(1.0, 0.72, 0.44), 13.0, 2.6, false], [Vector3(1, 4.6, 0), Color(1.0, 0.68, 0.40), 11.0, 1.8, false]]

# ---------------------------------------------------------------- the sword school
func _school() -> void:
	var wood := Color(0.20, 0.10, 0.055)
	var m := _part(Vector3.ZERO)
	var mat_ := Color(0.06, 0.10, 0.08)
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.0)), Vector3(9.4, 0.05, 12.0), Color(0.42, 0.46, 0.27), TILES)
	for q in [-1.0, 1.0]:
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(4.8 * q, 0, 1.0)), Vector3(0.18, 0.07, 12.3), mat_)
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.0 + 6.1 * q)), Vector3(9.7, 0.07, 0.18), mat_)
		for i in 5:
			_thing(m, Vector3(5.75 * q, 0, 10.0 - i * 4.6), Vector3(0.45, room.y, 0.45), wood, STONE)
			if i < 4:
				_box(m, _spin(Vector3(5.95 * q, 0.9, 7.7 - i * 4.6), -PI / 2 * q), Vector3(3.9, 4.2, 0.1), Color(1.0, 0.80, 0.52), [PAPER, -1.0, -1.0, -1.0], -1.0)
	for i in 5:
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, room.y - 0.6, 10.0 - i * 4.6)), Vector3(room.x, 0.4, 0.36), wood)
	_thing(m, Vector3(0, 0, -10.2), Vector3(11, 0.45, 3.6), Color(0.34, 0.19, 0.10), PLANKS)
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, -11.95)), Vector3(2.8, 4.4, 0.06), Color(0.86, 0.80, 0.68))
	words.append([Vector3(0, 3.6, -11.85), 0.0, Sym.BLADE, 3.6, Color(0.05, 0.03, 0.03)])
	words.append([Vector3(0, 6.2, -11.85), 0.0, Sym.SWORDS, 1.1, Color(0.30, 0.10, 0.05)])
	for q in [-1.0, 1.0]:
		_rack(m, Vector3(3.6 * q, 0.9, -11.95), 0.0, 4, wood)
		_turn(m, Vector3(4.4 * q, 0.45, -9.4), [Vector2(0.4, 0), Vector2(0.55, 0.4), Vector2(0.3, 0.9), Vector2(0.36, 1.0)], 9, Color(0.16, 0.24, 0.36))
	_man(Vector3(0, 0.45, -10.0), PI, Color(0.10, 0.10, 0.12))
	places.append([Vector3(0, 0, -7.0), "เรียนท่าดาบ"])
	places.append([Vector3(0, 0, 2.0), "ลานซ้อม"])
	for q in [Vector3(-3.6, 0, 5.4), Vector3(3.6, 0, 5.4), Vector3(-3.6, 0, -2.6), Vector3(3.6, 0, -2.6)]:
		_turn(m, q, [Vector2(0.5, 0), Vector2(0.42, 0.14), Vector2(0.07, 0.18), Vector2(0.07, 0.8)], 7, wood)
		_turn(m, q + Vector3(0, 0.72, 0), [Vector2(0.10, 0), Vector2(0.30, 0.16), Vector2(0.24, 0.5), Vector2(0.33, 0.85), Vector2(0.10, 1.0)], 8, Color(0.62, 0.46, 0.22))
		_turn(m, q + Vector3(0, 1.72, 0), [Vector2(0.08, 0), Vector2(0.19, 0.14), Vector2(0.17, 0.30), Vector2(0.02, 0.42)], 7, Color(0.62, 0.46, 0.22))
		_plain(m, _spin(q + Vector3(0, 1.32, 0), 0.0), Vector3(1.5, 0.09, 0.09), wood)
		solids.post(q, 0.45, 2.1)
	for q in [[Vector3(-4.9, 0, 1.6), -1.6, Color(0.62, 0.62, 0.66)], [Vector3(4.9, 0, 0.6), 1.6, Color(0.62, 0.62, 0.66)]]:
		_man(q[0], q[1], q[2])
	for q in [Vector3(-3.4, 4.6, 4), Vector3(3.4, 4.6, 4), Vector3(-3.4, 4.6, -5), Vector3(3.4, 4.6, -5)]:
		_turn(m, q, [Vector2(0.22, 0), Vector2(0.44, 0.22), Vector2(0.44, 0.66), Vector2(0.22, 0.88)], 9, Color(1.0, 0.50, 0.24), LIGHT)
		_plain(m, Transform3D(Basis.IDENTITY, q + Vector3(0, 0.88, 0)), Vector3(0.04, 1.5, 0.04), wood)
		glints.append([q + Vector3(0, 0.44, 0), 3.4, Color(1.0, 0.52, 0.24, 0.4)])
	bulbs = [[Vector3(0, 4.8, 5), Color(1.0, 0.76, 0.50), 15.0, 2.4, false], [Vector3(0, 4.6, -6), Color(1.0, 0.76, 0.50), 14.0, 2.4, false]]

# ---------------------------------------------------------------- places to look into
func _cafe() -> void:
	var m := _part(Vector3.ZERO)
	var wood := Color(0.30, 0.17, 0.09)
	var cream := Color(0.80, 0.72, 0.60)
	_thing(m, Vector3(0, 0, -5.0), Vector3(8.4, 1.1, 1.0), wood, PLANKS)
	_thing(m, Vector3(0, 1.1, -5.0), Vector3(8.7, 0.08, 1.3), cream, STONE, false)
	_thing(m, Vector3(-2.8, 1.18, -5.0), Vector3(1.5, 0.75, 0.8), Color(0.55, 0.57, 0.60), STONE, false) # the coffee machine
	_strip(m, Vector3(-2.8, 1.75, -4.57), Vector3(1.1, 0.06, 0.03), Color(1.0, 0.55, 0.25))
	_thing(m, Vector3(2.6, 1.18, -5.0), Vector3(2.4, 0.55, 0.8), Color(0.40, 0.55, 0.62), TILES, false) # cakes behind glass
	for i in 6:
		_turn(m, Vector3(1.65 + i * 0.38, 1.73, -5.0), [Vector2(0.13, 0), Vector2(0.15, 0.10), Vector2(0.02, 0.17)], 7, [Color(0.85, 0.45, 0.50), Color(0.90, 0.75, 0.45), Color(0.40, 0.22, 0.14)][i % 3])
	for j in 3: # shelves with cups
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 1.7 + j * 0.8, -7.25)), Vector3(7.6, 0.07, 0.45), wood)
		for i in 11:
			_turn(m, Vector3(-3.5 + i * 0.7, 1.77 + j * 0.8, -7.2), [Vector2(0.10, 0), Vector2(0.15, 0.22), Vector2(0.13, 0.22)], 7, [cream, Color(0.30, 0.45, 0.55), Color(0.70, 0.34, 0.26)][(i + j) % 3])
	words.append([Vector3(0, 4.75, -7.4), 0.0, Sym.CUP, 1.2, TONE.cafe])
	_man(Vector3(0, 0, -6.2), PI, Color(0.20, 0.32, 0.26))
	for q in [Vector3(-4.0, 0, 4.4), Vector3(-4.0, 0, 0.4), Vector3(4.0, 0, 4.4), Vector3(4.0, 0, 0.4)]:
		_table(m, q, wood)
		_turn(m, q + Vector3(0.2, 0.86, 0.1), [Vector2(0.06, 0), Vector2(0.09, 0.13), Vector2(0.07, 0.13)], 7, cream)
	_man(Vector3(-2.7, 0, 5.2), 1.0, Color(0.62, 0.40, 0.46))
	_man(Vector3(4.6, 0, -1.2), 2.8, Color(0.30, 0.40, 0.58))
	for q in [Vector3(-4.0, 3.2, 2.4), Vector3(4.0, 3.2, 2.4), Vector3(0, 3.4, -3.6)]:
		_lamp(m, q, Color(1.0, 0.70, 0.36), 0.32)
	bulbs = [[Vector3(0, 3.8, 2.5), Color(1.0, 0.76, 0.50), 13.0, 2.6, false], [Vector3(0, 3.4, -4.0), Color(1.0, 0.70, 0.42), 9.0, 2.0, false]]

func _flowers() -> void:
	var m := _part(Vector3.ZERO)
	var wood := Color(0.52, 0.42, 0.30)
	var pot := Color(0.62, 0.34, 0.22)
	for q in [-1.0, 1.0]:
		for j in 3: # steps full of pots along both walls
			_thing(m, Vector3((5.4 - j * 0.75) * q, 0, 0.4), Vector3(0.75, 1.5 - j * 0.45, 9.6), wood * (1.0 - 0.1 * j), PLANKS)
			for i in 9:
				var p := Vector3((5.4 - j * 0.75) * q, 1.5 - j * 0.45, 4.6 - i * 1.05)
				_turn(m, p, [Vector2(0.14, 0), Vector2(0.21, 0.26), Vector2(0.18, 0.26)], 7, pot if (i + j) % 3 else Color(0.80, 0.78, 0.74))
				leaves.append([p + Vector3(0, 0.44, 0), (i * 2 + j) % 5, 0.30])
	_thing(m, Vector3(0, 0, -4.6), Vector3(5.0, 1.0, 1.0), Color(0.74, 0.70, 0.64), PLANKS)
	for i in 2:
		_turn(m, Vector3(-2.0 + i * 4.0, 1.0, -4.6), [Vector2(0.10, 0), Vector2(0.17, 0.2), Vector2(0.10, 0.42), Vector2(0.14, 0.48)], 8, Color(0.45, 0.62, 0.70))
		leaves.append([Vector3(-2.0 + i * 4.0, 1.62, -4.6), i, 0.30])
	_man(Vector3(0, 0, -5.8), PI, Color(0.70, 0.44, 0.52))
	_turn(m, Vector3(0, 0, 1.0), [Vector2(1.2, 0), Vector2(1.3, 0.45), Vector2(1.2, 0.5), Vector2(0.01, 0.5)], 16, Color(0.76, 0.74, 0.70))
	solids.post(Vector3(0, 0, 1.0), 1.25, 1.6)
	for i in 7:
		leaves.append([Vector3(sin(i * 0.9) * 0.7, 0.85 + 0.12 * (i % 2), 1.0 + cos(i * 0.9) * 0.7) if i < 6 else Vector3(0, 1.35, 1.0), i % 5, 0.58])
	words.append([Vector3(0, 3.7, -6.9), 0.0, Sym.FLOWER, 2.0, TONE.flowers])
	for i in 7: # baskets under the roof
		var p := Vector3(-4.5 + i * 1.5, 4.5, -1.0 + 3.0 * (i % 2))
		_turn(m, p, [Vector2(0.10, 0), Vector2(0.32, 0.26)], 8, wood * 0.7)
		_plain(m, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.26, 0)), Vector3(0.03, 0.9, 0.03), wood * 0.5)
		leaves.append([p + Vector3(0, 0.30, 0), i % 5, 0.52])
	_man(Vector3(2.0, 0, 3.6), 0.6, Color(0.86, 0.80, 0.62))
	bulbs = [[Vector3(0, 4.4, 2.5), Color(1.0, 0.94, 0.84), 13.0, 3.0, false], [Vector3(0, 4.0, -4.0), Color(1.0, 0.90, 0.80), 10.0, 2.2, false]]

func _noodles() -> void:
	var m := _part(Vector3.ZERO)
	var wood := Color(0.30, 0.13, 0.08)
	var red := Color(0.66, 0.12, 0.08)
	_thing(m, Vector3(0, 0, -1.9), Vector3(16, 1.05, 0.8), wood, PLANKS)
	_thing(m, Vector3(0, 1.05, -1.9), Vector3(16.4, 0.08, 1.1), Color(0.52, 0.30, 0.16), PLANKS, false)
	for i in 9:
		var x := -7.2 + i * 1.8
		_turn(m, Vector3(x, 0, -0.6), [Vector2(0.24, 0), Vector2(0.06, 0.06), Vector2(0.06, 0.58), Vector2(0.24, 0.60), Vector2(0.24, 0.68), Vector2(0.01, 0.68)], 9, red)
		solids.post(Vector3(x, 0, -0.6), 0.24, 0.55)
		if i % 2 == 0:
			_turn(m, Vector3(x, 1.13, -1.75), [Vector2(0.12, 0), Vector2(0.27, 0.16), Vector2(0.24, 0.16), Vector2(0.01, 0.12)], 10, Color(0.85, 0.82, 0.76))
	_thing(m, Vector3(0, 0, -4.6), Vector3(16, 0.95, 1.0), Color(0.40, 0.42, 0.45), TILES)
	for i in 4: # pots that steam
		_turn(m, Vector3(-5.4 + i * 3.6, 0.95, -4.6), [Vector2(0.50, 0), Vector2(0.54, 0.6), Vector2(0.48, 0.6), Vector2(0.01, 0.5)], 12, Color(0.55, 0.56, 0.58))
		glints.append([Vector3(-5.4 + i * 3.6, 1.9, -4.5), 1.6, Color(0.9, 0.85, 0.8, 0.22)])
	for i in 10: # cloth over the counter
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(-7.2 + i * 1.6, 3.0, -1.9)), Vector3(1.45, 0.75, 0.03), red if i % 2 else Color(0.80, 0.72, 0.58))
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 3.75, -1.9)), Vector3(16.4, 0.12, 0.12), wood)
	words.append([Vector3(0, 4.55, -5.2), 0.0, Sym.BOWL, 1.5, TONE.noodles])
	_man(Vector3(-2.6, 0, -3.3), PI, Color(0.82, 0.80, 0.76))
	_man(Vector3(3.4, 0, -3.3), PI + 0.4, Color(0.82, 0.80, 0.76))
	for q in [Vector3(-7.6, 0, 3.0), Vector3(-4.0, 0, 3.0), Vector3(4.4, 0, 3.0), Vector3(8.0, 0, 3.0)]:
		_table(m, q, wood, 0.7, 3)
	_man(Vector3(-6.0, 0, 1.5), 2.2, Color(0.26, 0.40, 0.44))
	_man(Vector3(6.2, 0, 1.4), -2.0, Color(0.60, 0.44, 0.20))
	for i in 6:
		var p := Vector3(-9.0 + i * 3.6, 3.7, 1.0)
		_turn(m, p, [Vector2(0.16, 0), Vector2(0.36, 0.18), Vector2(0.36, 0.52), Vector2(0.16, 0.70)], 9, Color(1.0, 0.28, 0.14), LIGHT)
		_plain(m, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.7, 0)), Vector3(0.03, 1.2, 0.03), wood)
		glints.append([p + Vector3(0, 0.35, 0), 2.6, Color(1.0, 0.36, 0.18, 0.4)])
	bulbs = [[Vector3(-5.5, 3.9, 0.5), Color(1.0, 0.68, 0.42), 12.0, 2.6, false], [Vector3(5.5, 3.9, 0.5), Color(1.0, 0.68, 0.42), 12.0, 2.6, false]]

func _books() -> void:
	var m := _part(Vector3.ZERO)
	var wood := Color(0.24, 0.13, 0.08)
	var shelf := func(p: Vector3, yaw: float, w: float) -> void:
		var xf := _spin(p, yaw)
		_thing(m, p, Vector3(w, 3.2, 0.5), wood, STONE, true, yaw)
		for j in 4:
			_plain(m, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.30 + j * 0.72, 0.18)), Vector3(w - 0.2, 0.62, 0.16), wood * 0.35)
			var x := -w * 0.5 + 0.2
			while x < w * 0.5 - 0.3:
				var t := rng.randf_range(0.10, 0.24)
				var h := rng.randf_range(0.36, 0.56)
				var c := Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.7), rng.randf_range(0.30, 0.65))
				_box(m, xf * Transform3D(Basis.IDENTITY, Vector3(x + t * 0.5, 0.30 + j * 0.72, 0.30)), Vector3(t - 0.015, h, 0.14), c, [STONE, -1.0, -1.0, -1.0], STONE)
				x += t
	for i in 5:
		shelf.call(Vector3(-8.4 + i * 4.2, 0, -5.0), 0.0, 3.7)
	for q in [-1.0, 1.0]:
		shelf.call(Vector3(10.7 * q, 0, 0.0), -PI / 2 * q, 6.0)
	for x in [-6.4, 6.4]:
		shelf.call(Vector3(x, 0, -0.9), 0.0, 3.4)
		shelf.call(Vector3(x, 0, -1.4), PI, 3.4)
	_thing(m, Vector3(0, 0, -1.6), Vector3(3.6, 1.0, 1.1), Color(0.36, 0.21, 0.12), PLANKS)
	for i in 5:
		_plain(m, _spin(Vector3(-1.2 + i * 0.12, 1.0 + i * 0.09, -1.5), i * 0.3), Vector3(0.5, 0.085, 0.36), Color.from_hsv(i * 0.17, 0.5, 0.5))
	_man(Vector3(0.4, 0, -2.8), PI, Color(0.34, 0.30, 0.46))
	_man(Vector3(-6.6, 0, 0.6), 0.2, Color(0.56, 0.50, 0.40))
	for q in [Vector3(-3.6, 0, 3.2), Vector3(4.6, 0, 3.4)]:
		_table(m, q, Color(0.36, 0.21, 0.12), 0.66, 2)
	words.append([Vector3(0, 4.35, -5.2), 0.0, Sym.BOOK, 1.5, TONE.books])
	for q in [Vector3(-6.4, 3.8, 1.6), Vector3(0, 3.8, -0.4), Vector3(6.4, 3.8, 1.6)]:
		_lamp(m, q, Color(1.0, 0.80, 0.52), 0.34)
	bulbs = [[Vector3(-5.0, 4.2, 0.5), Color(1.0, 0.84, 0.62), 12.0, 2.6, false], [Vector3(5.0, 4.2, 0.5), Color(1.0, 0.84, 0.62), 12.0, 2.6, false]]

# ---------------------------------------------------------------- building it
func build() -> void:
	await super.build()
	var o := Shader.new() # the same paint, but the dusk of the street does not colour it
	o.code = mat.shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode ambient_light_disabled;")
	mat.shader = o
	mat.set_shader_parameter("own", FILL[called])
	for k in 5 if not leaves.is_empty() else 0: # one mesh for each colour of flowers
		var c: Color = [Color(1.0, 0.44, 0.60), Color(1.0, 0.78, 0.30), Color(0.70, 0.52, 1.0), Color(1.0, 0.97, 0.94), Color(1.0, 0.42, 0.30)][k]
		var g := Form.lists()
		for q in leaves:
			if q[1] == k:
				Form.puff(g, q[0], Vector3(q[2], q[2] * 0.8, q[2]), 5, q[2] * 1.7, 1, Color(0.10, 0.26, 0.08), Color(0.24, 0.44, 0.14), 0.05)
		var n := MeshInstance3D.new()
		n.mesh = Form.mesh(g, _leaf_material(Vector3(c.r, c.g, c.b), 0.16))
		add_child(n)
	for q in find_children("*", "", true, false):
		if q is GeometryInstance3D:
			q.layers = AIR
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.visibility_range_end = FAR
		elif q is OmniLight3D:
			q.light_cull_mask = AIR | 2
			q.distance_fade_enabled = true
			q.distance_fade_begin = 40.0
			q.distance_fade_length = 14.0
	walls_.visibility_range_end = DEEP
	if gem:
		gem.position.z = 1.6
	_frame()

var walls_: MeshInstance3D
func _commit(m: Array, mt: Material, shade: bool) -> MeshInstance3D:
	var o := super._commit(m, mt, shade)
	if hard.has("walls") and is_same(m, hard.walls):
		walls_ = o
	return o

## The frame of the door with a thin line of light, and a dim glow in it for those who look from far away.
func _frame() -> void:
	var st := _start()
	var c: Color = TONE[called]
	var stone := Color(0.80, 0.79, 0.77, 0.0)
	var w := gap.y
	var h := gap.z
	for q in [-1.0, 1.0]:
		_cube(st, Vector3(q * (w * 0.5 + 0.2), h * 0.5, 0.0), Vector3(0.4, h, 0.5), stone)
		_cube(st, Vector3(q * (w * 0.5 + 0.03), h * 0.5, 0.26), Vector3(0.07, h, 0.05), Color(c, 1.0))
	_cube(st, Vector3(0, h + 0.2, 0.0), Vector3(w + 0.8, 0.4, 0.5), stone)
	_cube(st, Vector3(0, h + 0.03, 0.26), Vector3(w, 0.07, 0.05), Color(c, 1.0))
	var o := MeshInstance3D.new()
	o.mesh = _end(st)
	o.material_override = prop
	o.position = Vector3(gap.x, 0, room.z * 0.5 + THICK)
	o.visibility_range_end = 260.0
	add_child(o)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var b := MeshInstance3D.new()
	b.mesh = q
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(c.r, c.g, c.b) * 0.45
	b.material_override = bm
	b.position = Vector3(gap.x, h * 0.5, room.z * 0.5 + THICK * 0.6)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visibility_range_begin = DEEP - 1.0
	add_child(b)

## Takes a doorway out of a skin of triangles. m = the lists, from = the first index that belongs to the skin.
## at = the foot of the door, turned the way one steps out; w, h = its size.
static func cut(m: Array, from: int, at: Transform3D, w: float, h: float) -> void:
	var back := at.affine_inverse()
	var old: PackedInt32Array = m[5]
	var idx := old.slice(0, from)
	for t in range(from, old.size(), 3):
		var poly := []
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for k in 3:
			var i := old[t + k]
			var p: Vector3 = back * m[0][i]
			lo = lo.min(p)
			hi = hi.max(p)
			poly.append([p, m[0][i], m[1][i], m[3][i], m[4][i]])
		if lo.x > w * 0.5 or hi.x < -w * 0.5 or lo.y > h or lo.z > 1.0 or hi.z < -1.6:
			idx.append_array(PackedInt32Array([old[t], old[t + 1], old[t + 2]]))
			continue
		var col: Color = m[2][old[t]]
		for pl in [[Vector3(-1, 0, 0), w * 0.5], [Vector3(1, 0, 0), w * 0.5], [Vector3(0, 1, 0), h]]: # what lies outside of each side stays
			var out := []
			var rest := []
			for i in poly.size():
				var a: Array = poly[i]
				var b: Array = poly[(i + 1) % poly.size()]
				var da: float = pl[0].dot(a[0]) - pl[1]
				var db: float = pl[0].dot(b[0]) - pl[1]
				(out if da > 0.0 else rest).append(a)
				if da * db < 0.0:
					var u := da / (da - db)
					var c := [a[0].lerp(b[0], u), a[1].lerp(b[1], u), a[2].lerp(b[2], u).normalized(), a[3].lerp(b[3], u), a[4].lerp(b[4], u)]
					out.append(c)
					rest.append(c)
			if out.size() > 2:
				var n: int = m[0].size()
				for q in out:
					m[0].append(q[1])
					m[1].append(q[2])
					m[2].append(col)
					m[3].append(q[3])
					m[4].append(q[4])
				for i in range(1, out.size() - 1):
					idx.append_array(PackedInt32Array([n, n + i, n + i + 1]))
			poly = rest
			if poly.size() < 3:
				break
	m[5] = idx
