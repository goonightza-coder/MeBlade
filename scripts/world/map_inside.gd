extends "res://scripts/world/map_stone.gd"
## Rooms behind the doors: the hunters' hall, the forge, the sword school and the hidden treasure room.
## "spots" are the places where the game offers its services.
const Crowd = preload("res://scripts/world/crowd.gd")
const GATE := Vector3(0, -60, 0) # there is no dungeon gate in here
const GATE_SCALE := 0.2
const GATE_CALM := true
const SUN := Vector3(0.45, 1.0, 0.55)
const TILES := 0.2
const PLANKS := 0.4
const PANEL := 0.6
const BRICK := 0.7
const SCREEN := 0.8
const PAPER := 0.9
const SIZE := {"guild": Vector3(32, 11, 38), "forge": Vector3(20, 7.5, 22), "dojo": Vector3(24, 8.5, 30), "vault": Vector3(18, 8, 20)}
const HUE := {"guild": Color(0.35, 0.78, 1.0), "forge": Color(1.0, 0.55, 0.22), "dojo": Color(1.0, 0.72, 0.40), "vault": Color(0.72, 0.45, 1.0)}
var room := Vector3.ONE
var folk: Array = []
var places: Array = [] # [place, name]
var words: Array = [] # [place, yaw, symbol, size, colour]
var bulbs: Array = [] # [place, colour, range, strength, trembles]
var flames: Array = []
var glints: Array = [] # [place, size, colour]
var gem: Node3D
var _lamps: Array = []

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 9
	room = SIZE[called]
	match called:
		"guild": _guild()
		"forge": _forge()
		"dojo": _dojo()
		_: _vault()
	_door(Vector3(0, 0, room.z * 0.5 - 0.05), PI, back if called == "vault" else "metro", HUE[called], 3.4, 4.4)

func _shell(floor_c: Color, floor_k: float, wall_c: Color, wall_k: float, roof_c: Color) -> Array:
	var m := _part(Vector3.ZERO)
	var x := room.x * 0.5
	var z := room.z * 0.5
	var y := room.y
	_quad(m, Vector3(-x, 0, z), Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), floor_c, floor_k)
	_quad(m, Vector3(-x, y, -z), Vector3(-x, y, z), Vector3(x, y, z), Vector3(x, y, -z), roof_c, STONE)
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(x, 0, z), Vector3(-x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		_quad(m, w[0], w[0] + Vector3(0, y, 0), w[1] + Vector3(0, y, 0), w[1], wall_c, wall_k)
	for w in [[Vector3(0, y * 0.5, -z - 0.5), Vector3(room.x + 2, y, 1)], [Vector3(0, y * 0.5, z + 0.5), Vector3(room.x + 2, y, 1)], [Vector3(-x - 0.5, y * 0.5, 0), Vector3(1, y, room.z)], [Vector3(x + 0.5, y * 0.5, 0), Vector3(1, y, room.z)]]:
		solids.add(w[0], w[1])
	return m

func _thing(m: Array, p: Vector3, s: Vector3, c: Color, k := 0.0, wall := true, yaw := 0.0) -> void:
	_plain(m, _spin(p, yaw), s, c, k)
	if wall:
		solids.add(p + Vector3(0, s.y * 0.5, 0), s, yaw)

func _strip(m: Array, p: Vector3, s: Vector3, c: Color) -> void:
	_plain(m, Transform3D(Basis.IDENTITY, p), s, c, LIGHT)

func _man(p: Vector3, yaw: float, c: Color) -> void:
	folk.append([p, yaw, c])
	solids.post(p, 0.35, 1.8)

func _blade(m: Array, xf: Transform3D, l: float, c: Color, hot := false) -> void:
	_plain(m, xf, Vector3(0.10, l, 0.03), c, LIGHT if hot else STONE)
	_plain(m, xf.translated_local(Vector3(0, -0.04, 0)), Vector3(0.36, 0.06, 0.08), Color(0.75, 0.52, 0.18))
	_plain(m, xf.translated_local(Vector3(0, -0.34, 0)), Vector3(0.06, 0.30, 0.06), Color(0.16, 0.07, 0.05))

## Blades on a wall board: yaw 0 looks along +Z.
func _rack(m: Array, p: Vector3, yaw: float, n: int, c: Color) -> void:
	var xf := _spin(p, yaw)
	_plain(m, xf.translated_local(Vector3(0, 0.9, 0.10)), Vector3(n * 0.62 + 0.4, 0.14, 0.2), c)
	_plain(m, xf.translated_local(Vector3(0, 2.2, 0.10)), Vector3(n * 0.62 + 0.4, 0.14, 0.2), c)
	for i in n:
		var steel := Color(0.62, 0.68, 0.78) if i % 3 else Color(0.40, 0.55, 0.82)
		_blade(m, xf.translated_local(Vector3((i - (n - 1) * 0.5) * 0.62, 1.15, 0.26)) * Transform3D(Basis(Vector3(0, 0, 1), 0.06 * (i % 3 - 1)), Vector3.ZERO), 1.5 + 0.3 * (i % 2), steel)

# ---------------------------------------------------------------- the hunters' hall
func _guild() -> void:
	var blue: Color = HUE.guild
	var navy := Color(0.10, 0.14, 0.22)
	var pale2 := Color(0.52, 0.57, 0.66)
	var m := _shell(Color(0.17, 0.20, 0.27), TILES, Color(0.22, 0.27, 0.36), PANEL, Color(0.16, 0.19, 0.26))
	for q in [-1.0, 1.0]:
		for i in 4:
			var p := Vector3(10.6 * q, 0, 11.5 - i * 7.6)
			_thing(m, p, Vector3(1.3, room.y, 1.3), pale2)
			_strip(m, p + Vector3(-0.68 * q, 0.6, 0), Vector3(0.05, room.y - 1.6, 0.16), blue)
			_thing(m, p, Vector3(1.8, 0.5, 1.8), navy, STONE, false)
		# a gallery above the side aisles
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(13.4 * q, 5.6, -0.6)), Vector3(5.2, 0.4, 36.8), navy)
		solids.add(Vector3(13.4 * q, 5.8, -0.6), Vector3(5.2, 0.4, 36.8))
		_strip(m, Vector3(10.78 * q, 5.72, -0.6), Vector3(0.05, 0.12, 36.8), blue)
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(10.85 * q, 6.0, -0.6)), Vector3(0.08, 1.0, 36.8), Color(0.24, 0.36, 0.50))
		for i in 3: # sofas in the aisles
			var z := 7.6 - i * 7.6
			_thing(m, Vector3(14.6 * q, 0, z), Vector3(1.3, 0.5, 3.6), Color(0.12, 0.17, 0.30))
			_thing(m, Vector3(15.25 * q, 0, z), Vector3(0.5, 1.15, 3.6), Color(0.12, 0.17, 0.30))
	for i in 5: # lights under the roof
		_strip(m, Vector3(0, room.y - 0.12, 14.0 - i * 7.0), Vector3(14, 0.1, 0.5), Color(0.75, 0.88, 1.0))
	# boards with the tasks of the day
	for i in 3:
		var z := 7.6 - i * 7.6
		_box(m, _spin(Vector3(-15.9, 1.5, z), PI / 2), Vector3(5.2, 3.2, 0.1), blue, [SCREEN, -1.0, -1.0, -1.0], -1.0)
		words.append([Vector3(-15.75, 5.8, z), PI / 2, [Sym.GATE_OPEN, Sym.CITY, Sym.WANTED][i], 1.7, blue])
		_rack(m, Vector3(15.95, 0.6, z), -PI / 2, 6, Color(0.20, 0.13, 0.10))
	places.append([Vector3(-12.6, 0, 0), "กระดานภารกิจ"])
	# the desk
	_thing(m, Vector3(0, 0, -13.2), Vector3(15, 1.15, 1.3), navy)
	_strip(m, Vector3(0, 0.25, -12.52), Vector3(14.6, 0.08, 0.05), blue)
	_thing(m, Vector3(0, 1.15, -13.2), Vector3(15.4, 0.08, 1.6), pale2, TILES, false)
	for q in [-1.0, 1.0]:
		_thing(m, Vector3(7.0 * q, 0, -15.4), Vector3(1.0, 1.15, 5.6), navy)
	_box(m, Transform3D(Basis.IDENTITY, Vector3(0, 2.6, -18.9)), Vector3(17, 5.6, 0.1), Color(0.30, 0.70, 1.0), [SCREEN, -1.0, -1.0, -1.0], -1.0)
	words.append([Vector3(0, 9.35, -18.75), 0.0, Sym.HUNTERS, 2.5, Color(0.75, 0.95, 1.0)])
	for i in 3:
		_man(Vector3(-4.6 + i * 4.6, 0, -14.8), PI, [Color(0.12, 0.24, 0.46), Color(0.55, 0.60, 0.70), Color(0.12, 0.24, 0.46)][i])
		_strip(m, Vector3(-4.6 + i * 4.6, 1.24, -13.0), Vector3(0.9, 0.02, 0.5), blue)
	for i in 3: # what each of them does, on the front of the desk
		words.append([Vector3(-4.6 + i * 4.6, 0.68, -12.48), 0.0, [Sym.SCROLL, Sym.PARTY, Sym.PRESENT][i], 0.72, blue])
	places.append([Vector3(-4.6, 0, -11.6), "รับภารกิจ"])
	places.append([Vector3(0, 0, -11.6), "เปลี่ยนตัวละคร"])
	places.append([Vector3(4.6, 0, -11.6), "ส่งของรางวัล"])
	# the round table with the picture of the gate
	_turn(m, Vector3(0, 0, 0), [Vector2(3.0, 0), Vector2(2.6, 0.25), Vector2(2.4, 0.9), Vector2(2.9, 1.05), Vector2(2.9, 1.15), Vector2(0.01, 1.15)], 20, navy, STONE)
	_turn(m, Vector3(0, 1.16, 0), [Vector2(2.7, 0), Vector2(2.7, 0.03), Vector2(2.45, 0.03)], 28, blue, LIGHT)
	solids.post(Vector3.ZERO, 2.9, 1.15)
	for q in [[Vector3(-3.6, 0, 2.6), 2.4, Color(0.60, 0.14, 0.12)], [Vector3(4.2, 0, 1.4), 1.3, Color(0.18, 0.34, 0.28)], [Vector3(-13.0, 0, 9.4), 1.6, Color(0.70, 0.66, 0.58)], [Vector3(-12.2, 0, -6.4), 1.5, Color(0.45, 0.24, 0.48)], [Vector3(12.6, 0, 3.4), -1.7, Color(0.10, 0.10, 0.12)]]:
		_man(q[0], q[1], q[2])
	bulbs = [[Vector3(0, 7.5, -12), Color(0.70, 0.86, 1.0), 20.0, 2.6, false], [Vector3(0, 7.5, 7), Color(0.80, 0.90, 1.0), 20.0, 2.4, false], [Vector3(0, 2.8, 0), blue, 8.0, 2.4, false]]
	glints.append([Vector3(0, 2.7, 0), 5.0, Color(0.30, 0.70, 1.0, 0.45)])

# ---------------------------------------------------------------- the forge
func _forge() -> void:
	var m := _shell(Color(0.20, 0.17, 0.16), TILES, Color(0.34, 0.20, 0.15), BRICK, Color(0.10, 0.07, 0.06))
	var wood := Color(0.24, 0.13, 0.07)
	var iron := Color(0.11, 0.11, 0.13)
	for i in 4:
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, room.y - 0.6, 8.0 - i * 5.4)), Vector3(room.x, 0.5, 0.5), wood)
	# the hearth
	_thing(m, Vector3(0, 0, -9.4), Vector3(6.4, 1.1, 3.0), Color(0.26, 0.22, 0.22), BRICK)
	for q in [-1.0, 1.0]:
		_thing(m, Vector3(2.8 * q, 1.1, -9.4), Vector3(0.8, 2.6, 3.0), Color(0.26, 0.22, 0.22), BRICK)
	_thing(m, Vector3(0, 3.7, -9.4), Vector3(6.4, 0.7, 3.0), Color(0.22, 0.18, 0.18), BRICK)
	_thing(m, Vector3(0, 4.4, -9.8), Vector3(3.2, 3.1, 2.2), Color(0.22, 0.18, 0.18), BRICK, false)
	_strip(m, Vector3(0, 1.1, -9.5), Vector3(4.6, 0.08, 2.4), Color(1.0, 0.30, 0.05))
	for i in 5:
		flames.append([Vector3(-1.7 + i * 0.85, 2.0 + 0.15 * (i % 2), -9.3), Vector2(1.5, 2.3)])
	# the anvil and the work on it
	_turn(m, Vector3(0, 0, -3.4), [Vector2(0.65, 0), Vector2(0.55, 0.5), Vector2(0.55, 0.55)], 9, wood)
	_thing(m, Vector3(0, 0.5, -3.4), Vector3(0.5, 0.25, 0.4), iron, STONE, false)
	_thing(m, Vector3(0, 0.75, -3.4), Vector3(1.5, 0.28, 0.5), iron, STONE, false)
	solids.add(Vector3(0, 0.5, -3.4), Vector3(1.5, 1.0, 1.0))
	_blade(m, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), Vector3(-0.6, 1.05, -3.4)), 1.7, Color(1.0, 0.42, 0.10), true)
	glints.append([Vector3(0.3, 1.1, -3.4), 2.2, Color(1.0, 0.45, 0.15, 0.7)])
	glints.append([Vector3(0, 2.2, -8.8), 8.0, Color(1.0, 0.36, 0.10, 0.6)])
	places.append([Vector3(0, 0, -2.0), "ตีบวกอาวุธ"])
	_man(Vector3(0, 0, -5.0), PI, Color(0.42, 0.16, 0.08))
	# water, coal, counter
	_thing(m, Vector3(5.6, 0, -8.6), Vector3(3.0, 0.9, 1.6), wood, PLANKS)
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(5.6, 0.88, -8.6)), Vector3(2.7, 0.04, 1.3), Color(0.05, 0.12, 0.18), TILES)
	_thing(m, Vector3(-6.0, 0, -8.4), Vector3(3.2, 0.8, 2.2), iron)
	for i in 16:
		_plain(m, Transform3D(Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 3, 0)), Vector3(-6.0 + rng.randf_range(-1.2, 1.2), 0.85, -8.4 + rng.randf_range(-0.8, 0.8))), Vector3.ONE * rng.randf_range(0.25, 0.5), Color(0.03, 0.03, 0.035))
	_thing(m, Vector3(6.6, 0, 1.0), Vector3(1.4, 1.1, 7.0), wood, PLANKS)
	_thing(m, Vector3(6.6, 1.1, 1.0), Vector3(1.7, 0.08, 7.3), Color(0.34, 0.20, 0.11), PLANKS, false)
	_man(Vector3(8.4, 0, 1.0), PI / 2, Color(0.72, 0.50, 0.20))
	places.append([Vector3(4.8, 0, 1.0), "ซื้อขายอาวุธ"])
	words.append([Vector3(9.9, 4.6, 1.0), -PI / 2, Sym.PURSE, 2.1, Color(1.0, 0.82, 0.32)])
	for i in 5: # stones for the hammer
		var c: Color = [Color(0.3, 0.7, 1.0), Color(1.0, 0.4, 0.8), Color(0.5, 1.0, 0.6), Color(1.0, 0.8, 0.3), Color(0.8, 0.5, 1.0)][i]
		_plain(m, Transform3D(Basis.from_euler(Vector3(0.7, i, 0.6)), Vector3(6.6, 1.36, -1.6 + i * 1.3)), Vector3.ONE * 0.26, c, LIGHT)
	for q in [[-9.95, PI / 2, 5.6], [-9.95, PI / 2, 0.0], [9.95, -PI / 2, -4.6], [9.95, -PI / 2, 6.8]]:
		_rack(m, Vector3(q[0], 0.5, q[2]), q[1], 7, wood)
	for q in [Vector3(-4.6, 0, 3.6), Vector3(-4.6, 0, -0.6)]: # suits of armour on stands
		_turn(m, q, [Vector2(0.5, 0), Vector2(0.45, 0.12), Vector2(0.08, 0.16), Vector2(0.08, 0.9)], 7, iron)
		_turn(m, q + Vector3(0, 0.85, 0), [Vector2(0.34, 0), Vector2(0.30, 0.3), Vector2(0.44, 0.75), Vector2(0.40, 0.95), Vector2(0.12, 1.02)], 8, Color(0.45, 0.50, 0.60))
		_turn(m, q + Vector3(0, 1.88, 0), [Vector2(0.15, 0), Vector2(0.19, 0.14), Vector2(0.15, 0.32), Vector2(0.02, 0.44)], 7, Color(0.62, 0.45, 0.20))
		solids.post(q, 0.5, 2.2)
	for q in [Vector3(-5, 5.2, 2), Vector3(5, 5.2, 4), Vector3(0, 5.2, 7)]:
		_strip(m, q, Vector3(0.36, 0.5, 0.36), Color(1.0, 0.66, 0.30))
		_plain(m, Transform3D(Basis.IDENTITY, q + Vector3(0, 0.5, 0)), Vector3(0.05, 2.0, 0.05), iron)
		glints.append([q + Vector3(0, 0.2, 0), 3.0, Color(1.0, 0.60, 0.28, 0.5)])
	words.append([Vector3(0, 5.9, -8.65), 0.0, Sym.ANVIL, 2.1, HUE.forge])
	bulbs = [[Vector3(0, 2.4, -7.0), Color(1.0, 0.42, 0.14), 15.0, 6.0, true], [Vector3(-3, 5.0, 3), Color(1.0, 0.68, 0.40), 13.0, 2.4, false], [Vector3(5, 4.6, 3), Color(1.0, 0.68, 0.40), 11.0, 1.8, false]]

# ---------------------------------------------------------------- the sword school
func _dojo() -> void:
	var wood := Color(0.20, 0.10, 0.055)
	var m := _shell(Color(0.44, 0.26, 0.14), PLANKS, Color(0.62, 0.54, 0.42), PANEL, Color(0.20, 0.12, 0.08))
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 0, -1)), Vector3(14, 0.06, 14), Color(0.42, 0.46, 0.27), TILES)
	for q in [-1.0, 1.0]:
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(7.1 * q, 0, -1)), Vector3(0.2, 0.08, 14.4), Color(0.06, 0.10, 0.08))
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 0, -1 + 7.1 * q)), Vector3(14.4, 0.08, 0.2), Color(0.06, 0.10, 0.08))
		for i in 5:
			_thing(m, Vector3(11.5 * q, 0, 12.0 - i * 6.0), Vector3(0.6, room.y, 0.6), wood, STONE)
			if i < 4:
				_box(m, _spin(Vector3(11.93 * q, 0.9, 9.0 - i * 6.0), -PI / 2 * q), Vector3(5.2, 5.0, 0.1), Color(1.0, 0.80, 0.52), [PAPER, -1.0, -1.0, -1.0], -1.0)
	for i in 6:
		_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, room.y - 0.7, 12.0 - i * 4.8)), Vector3(room.x, 0.45, 0.4), wood)
	# the master's end
	_thing(m, Vector3(0, 0, -12.6), Vector3(12, 0.45, 4.6), Color(0.34, 0.19, 0.10), PLANKS)
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 1.6, -14.9)), Vector3(3.2, 5.2, 0.06), Color(0.86, 0.80, 0.68))
	words.append([Vector3(0, 4.2, -14.8), 0.0, Sym.BLADE, 4.2, Color(0.05, 0.03, 0.03)])
	words.append([Vector3(0, 7.45, -14.8), 0.0, Sym.SWORDS, 1.5, Color(0.30, 0.10, 0.05)])
	for q in [-1.0, 1.0]:
		_rack(m, Vector3(4.2 * q, 0.9, -14.95), 0.0, 5, wood)
		_turn(m, Vector3(4.6 * q, 0.45, -11.4), [Vector2(0.4, 0), Vector2(0.55, 0.4), Vector2(0.3, 0.9), Vector2(0.36, 1.0)], 9, Color(0.16, 0.24, 0.36))
	_man(Vector3(0, 0.45, -12.4), PI, Color(0.10, 0.10, 0.12))
	places.append([Vector3(0, 0, -9.0), "เรียนท่าดาบ"])
	for q in [Vector3(-5, 0, 2.4), Vector3(5, 0, 2.4), Vector3(-5, 0, -4.4), Vector3(5, 0, -4.4)]: # straw men
		_turn(m, q, [Vector2(0.5, 0), Vector2(0.42, 0.14), Vector2(0.07, 0.18), Vector2(0.07, 0.8)], 7, wood)
		_turn(m, q + Vector3(0, 0.72, 0), [Vector2(0.10, 0), Vector2(0.30, 0.16), Vector2(0.24, 0.5), Vector2(0.33, 0.85), Vector2(0.10, 1.0)], 8, Color(0.62, 0.46, 0.22))
		_turn(m, q + Vector3(0, 1.72, 0), [Vector2(0.08, 0), Vector2(0.19, 0.14), Vector2(0.17, 0.30), Vector2(0.02, 0.42)], 7, Color(0.62, 0.46, 0.22))
		_plain(m, _spin(q + Vector3(0, 1.32, 0), 0.0), Vector3(1.5, 0.09, 0.09), wood)
		solids.post(q, 0.45, 2.1)
	places.append([Vector3(0, 0, 0), "ลานซ้อม"])
	for q in [[Vector3(-9.0, 0, 5.0), -1.6, Color(0.62, 0.62, 0.66)], [Vector3(9.2, 0, 0.6), 1.6, Color(0.62, 0.62, 0.66)], [Vector3(9.0, 0, 6.8), 1.3, Color(0.50, 0.10, 0.10)]]:
		_man(q[0], q[1], q[2])
	for q in [Vector3(-6, 5.6, 6), Vector3(6, 5.6, 6), Vector3(-6, 5.6, -7), Vector3(6, 5.6, -7)]:
		_turn(m, q, [Vector2(0.25, 0), Vector2(0.5, 0.25), Vector2(0.5, 0.75), Vector2(0.25, 1.0)], 9, Color(1.0, 0.50, 0.24), LIGHT)
		_plain(m, Transform3D(Basis.IDENTITY, q + Vector3(0, 1, 0)), Vector3(0.04, 1.6, 0.04), wood)
		glints.append([q + Vector3(0, 0.5, 0), 4.2, Color(1.0, 0.52, 0.24, 0.4)])
	bulbs = [[Vector3(0, 5.6, 5), Color(1.0, 0.76, 0.50), 18.0, 2.4, false], [Vector3(0, 5.2, -8), Color(1.0, 0.76, 0.50), 17.0, 2.4, false]]

# ---------------------------------------------------------------- the hidden treasure room
func _vault() -> void:
	var m := _shell(Color(0.17, 0.15, 0.24), TILES, Color(0.20, 0.17, 0.29), BRICK, Color(0.08, 0.06, 0.13))
	var gold := Color(0.95, 0.62, 0.16)
	for j in 3:
		_turn(m, Vector3(0, j * 0.35, -3.6), [Vector2(4.6 - j * 0.9, 0), Vector2(4.6 - j * 0.9, 0.35), Vector2(0.01, 0.35)], 20, Color(0.30, 0.26, 0.42))
		solids.post(Vector3(0, j * 0.35, -3.6), 4.6 - j * 0.9, 0.35)
	for q in [-1.0, 1.0]:
		for i in 3:
			var p := Vector3(7.2 * q, 0, 6.0 - i * 6.0)
			_turn(m, p, [Vector2(0.9, 0), Vector2(0.6, 0.6), Vector2(0.5, 5.6), Vector2(0.95, 6.6), Vector2(0.95, 8)], 8, Color(0.30, 0.26, 0.42))
			solids.post(p, 0.7, 8)
			_box(m, _spin(p + Vector3(-0.62 * q, 2.6, 0), -PI / 2 * q), Vector3(0.24, 1.0, 0.1), HUE.vault, [LIGHT, LIGHT, LIGHT, LIGHT], LIGHT)
			glints.append([p + Vector3(-0.8 * q, 3.1, 0), 3.2, Color(0.70, 0.42, 1.0, 0.6)])
	for q in [Vector3(-5.2, 0, -8.0), Vector3(5.4, 0, -7.6), Vector3(6.2, 0, 3.2), Vector3(-6.4, 0, 2.6)]: # heaps of coins
		_turn(m, q, [Vector2(1.7, 0), Vector2(1.25, 0.32), Vector2(0.6, 0.72), Vector2(0.05, 0.95)], 11, gold * 0.55)
		solids.post(q, 1.1, 0.7)
		for i in 26:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.2, 2.1)
			_plain(m, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), a, rng.randf_range(-0.5, 0.5))), q + Vector3(sin(a) * r, maxf(0.02, 0.9 - r * 0.50), cos(a) * r)), Vector3(0.20, 0.04, 0.20), gold)
		glints.append([q + Vector3(0, 0.8, 0), 3.0, Color(1.0, 0.70, 0.25, 0.35)])
	bulbs = [[Vector3(0, 5.0, -3.6), Color(0.80, 0.60, 1.0), 14.0, 3.6, false], [Vector3(0, 3.4, 5), Color(1.0, 0.78, 0.50), 12.0, 2.0, false]]

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	mat.shader = load("res://shaders/world/room.gdshader")
	mat.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	for k in hard:
		_commit(hard[k], mat, false)
	hard.clear()
	_hang_doors()
	for w in words:
		_symbol(w[0], w[1], w[2], w[3], w[4], 90.0)
	if not folk.is_empty():
		var l := []
		for q in folk:
			l.append([_spin(q[0], q[1]), Color(q[2].r, q[2].g, q[2].b, 0.02 + 0.96 * rng.randf())])
		var pm := ShaderMaterial.new()
		pm.shader = load("res://shaders/world/person.gdshader")
		var n := _many(Crowd._body(), l, pm)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	if not flames.is_empty():
		var fm := ShaderMaterial.new()
		fm.shader = load("res://shaders/world/fire.gdshader")
		fm.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
		for q in flames:
			var c := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = q[1]
			c.mesh = qm
			c.material_override = fm
			c.position = q[0]
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(c)
	for q in bulbs:
		var o := OmniLight3D.new()
		o.position = q[0]
		o.light_color = q[1]
		o.omni_range = q[2]
		o.light_energy = q[3]
		add_child(o)
		_lamps.append([o, q[3], q[4]])
	for q in glints:
		_ranged(_many(QuadMesh.new(), [Transform3D(Basis.from_scale(Vector3.ONE * q[1]), q[0])], halo, q[2]), 0.0, 90.0, false)
	if called == "guild":
		_picture()
	await get_tree().process_frame

## The turning picture of the gate over the round table.
func _picture() -> void:
	var st := _start()
	var c := Color(0.35, 0.78, 1.0, 1.0)
	for i in 18:
		var a := TAU * i / 18
		_prim(st, BoxMesh.new(), Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(cos(a) * 0.85, 1.45 + sin(a) * 1.25, 0)).scaled_local(Vector3(0.06, 0.34, 0.06)), c * 0.6)
	for q in [Vector3(-1.3, 0.3, -0.7), Vector3(-1.5, 0.45, 0.5), Vector3(1.4, 0.55, -0.4), Vector3(1.2, 0.3, 0.8), Vector3(0.4, 0.2, 1.3), Vector3(-0.5, 0.22, -1.4)]:
		for e in [[Vector3(-0.16, 0, -0.16)], [Vector3(0.16, 0, -0.16)], [Vector3(-0.16, 0, 0.16)], [Vector3(0.16, 0, 0.16)]]:
			_cube(st, q * Vector3(1, 0, 1) + e[0] + Vector3(0, q.y, 0), Vector3(0.02, q.y * 2.0, 0.02), c * 0.4)
		_cube(st, q * Vector3(1, 0, 1) + Vector3(0, q.y * 2.0, 0), Vector3(0.34, 0.02, 0.34), c * 0.4)
	var m := MeshInstance3D.new()
	m.mesh = _end(st)
	m.material_override = prop
	m.position.y = 1.25
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gem = m
	add_child(m)

func tick(dt: float) -> void:
	_t += dt
	for q in _lamps:
		if q[2]:
			q[0].light_energy = q[1] * (0.88 + 0.12 * sin(_t * 9.0) * sin(_t * 5.3))
	if gem:
		gem.rotation.y = _t * 0.35

## [{pos, name}] where the game can offer something.
func spots() -> Array:
	return places.map(func(q): return {"pos": q[0], "name": q[1]})

func chests() -> Array:
	return [[Vector3(0, 1.05, -3.6), 0.0, 2], [Vector3(-3.6, 0, -8.6), 0.0, 1], [Vector3(3.6, 0, -8.6), 0.0, 1]] if called == "vault" else []

func reach() -> float:
	return maxf(room.x, room.z) * 0.5 + 2.0

func top() -> float:
	return room.y - 2.2 if called != "guild" else 7.6

func bound(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -room.x * 0.5 + 0.3, room.x * 0.5 - 0.3), p.y, clampf(p.z, -room.z * 0.5 + 0.3, room.z * 0.5 - 0.3))

func spawn() -> Transform3D:
	return doors[0].out
