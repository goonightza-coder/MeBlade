extends "res://scripts/world/map_land.gd"
## Dungeon: a railway station under the city, left in a hurry. Ticket hall, moving stairs that stand still,
## the platform with a train that never left, and a great hole at the end where the street has fallen in.
const GATE := Vector3(0, 0, 87)
const TILES := 0.2
const WALL := 0.5
const PANEL := 0.6
const SCREEN := 0.8
const Y0 := 0.0 # ticket hall
const Y1 := -9.0 # platform
const Y2 := -10.4 # rails, tunnels and the great hole
const HOLE := Vector3(0, -10.4, -98)
const R := 31.0
const MANA := Color(0.22, 0.55, 1.0)
const VIOLET := Color(0.55, 0.28, 1.0)
const GREEN := Color(0.25, 1.0, 0.55)
var room := ShaderMaterial.new()
var gems: Array = []
var pools: Array = [] # [transform, colour]: light on the wet floor
var bulbs: Array = [] # [place, colour, range, strength, trembles]
var words: Array = []
var cables: Array = []
var here := Vector3(0, 0, 80)
var _lamps3: Array = []

func plan(s: Solids) -> void:
	solids = s
	solids.flat = false
	rng.seed = 41
	GATE_SCALE = 0.25
	limit = 200.0
	ring = 14.0
	hue = Color(0.30, 0.62, 1.0)
	veil_hue = Vector3(0.14, 0.40, 0.95)
	pale = Color(0.44, 0.47, 0.54)
	lord = HOLE
	roots_at = [Vector3(-31, Y0, 73), Vector3(10.6, Y2, -14), Vector3(51, Y2, -41)]
	_hall()
	_arcade()
	_stairs()
	_platform()
	_train()
	_service()
	_hole()
	_plan_seals(1.5, 3.6)
	_growth()
	foes = [Vector3(0, Y0, 56), Vector3(-26, Y0, 78), Vector3(0, Y1, 5.6), Vector3(0, Y1, -18), Vector3(0, Y1, -40), Vector3(10.6, Y2, -30), Vector3(46, Y2, -34), Vector3(28, Y2, -41)]
	stones = [[Vector3(11, Y0, 79), -2.2, "โถงขายตั๋ว"], [Vector3(-1.2, Y1, -56), 0.0, "ปลายชานชาลา"]]
	finds = [[Vector3(-37, Y0, 80.5), 2.2, 1], [Vector3(-11.4, Y1, -10), PI / 2, 0], [Vector3(-11.4, Y1, -30.4), PI / 2, 0], [Vector3(59, Y2, -52), -0.8, 1], [Vector3(15.6, Y0, 42), -2.0, 0], [Vector3(0, Y2, -124.5), 0.0, 2]]
	_door(Vector3(44, Y2, -26.55), PI, "vault", Color(0.45, 0.60, 1.0))

func _part(p: Vector3) -> Array: # small pieces, because a phone lets only a few lamps touch one mesh
	var k := Vector2i(floori((p.x + 14.0) / 28.0), floori(p.z / 18.0))
	if not hard.has(k):
		hard[k] = _lists()
	return hard[k]

# ---------------------------------------------------------------- building blocks
func _thing(p: Vector3, s: Vector3, c: Color, k := STONE, wall := true, yaw := 0.0) -> void:
	_plain(_part(p), _spin(p, yaw), s, c, k)
	if wall:
		solids.add(p + Vector3(0, s.y * 0.5, 0), s, yaw)

func _strip(p: Vector3, s: Vector3, c: Color) -> void:
	_plain(_part(p), Transform3D(Basis.IDENTITY, p), s, c, LIGHT)

## A long flat surface, cut in pieces of 18 m so that every piece gets its own lamps. up = floor, else ceiling.
func _slab(x0: float, x1: float, z0: float, z1: float, y: float, c: Color, k: float, up := true) -> void:
	var n := maxi(1, ceili((z1 - z0) / 18.0))
	for i in n:
		var a := lerpf(z0, z1, float(i) / n)
		var b := lerpf(z0, z1, float(i + 1) / n)
		var m := _part(Vector3((x0 + x1) * 0.5, y, (a + b) * 0.5))
		if up:
			_quad(m, Vector3(x0, y, b), Vector3(x0, y, a), Vector3(x1, y, a), Vector3(x1, y, b), c, k)
		else:
			_quad(m, Vector3(x0, y, a), Vector3(x0, y, b), Vector3(x1, y, b), Vector3(x1, y, a), c, k)

## A wall seen from the side that lies to the left when one walks from a to b.
func _wall(a: Vector3, b: Vector3, h: float, c: Color, k := WALL) -> void:
	var d := (b - a).normalized()
	var into := Vector3(-d.z, 0, d.x) # the side of the room
	var n := maxi(1, ceili(a.distance_to(b) / 18.0))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		_quad(_part((p + q) * 0.5), p, p + Vector3(0, h, 0), q + Vector3(0, h, 0), q, c, k)
	var mid := (a + b) * 0.5 - into * 0.6 + Vector3(0, h * 0.5, 0)
	solids.add(mid, Vector3(a.distance_to(b) + 0.4, h, 1.2), -atan2(d.z, d.x))

## A strip lamp under a ceiling, its shine on the floor and, for some, a true light.
func _lamp(p: Vector3, l: float, floor_y: float, c: Color, power := 0.0, shaky := false) -> void:
	_plain(_part(p), Transform3D(Basis.IDENTITY, p), Vector3(l, 0.14, 0.42), Color(0.10, 0.11, 0.13), STONE)
	_strip(p + Vector3(0, -0.05, 0), Vector3(l - 0.3, 0.06, 0.26), c)
	pools.append([Transform3D(Basis.from_scale(Vector3(l * 2.2, 1, 7.0)), Vector3(p.x, floor_y + 0.035, p.z)), Color(c, 0.30)])
	if power > 0.0:
		bulbs.append([p - Vector3(0, 1.0, 0), c, 17.0, power, shaky])

func _plate(p: Vector3, yaw: float, t: String, size: float, c: Color, w: float) -> void:
	_plain(_part(p), _spin(p - Vector3(0, size * 0.75, 0), yaw), Vector3(w, size * 1.6, 0.16), Color(0.03, 0.05, 0.09), STONE)
	for q in [0.0, PI]:
		words.append([p + Basis(Vector3.UP, yaw + q) * Vector3(0, 0, 0.11), yaw + q, t, size, c])

# ---------------------------------------------------------------- the ticket hall
func _hall() -> void:
	var tile := Color(0.62, 0.68, 0.74)
	_slab(-18, 18, 36, 92, Y0, Color(0.30, 0.33, 0.38), TILES)
	_slab(-18, 18, 36, 92, 9.5, Color(0.10, 0.11, 0.15), STONE, false)
	solids.add(Vector3(0, -0.5, 64), Vector3(38, 1, 56))
	_wall(Vector3(18, 0, 92), Vector3(-18, 0, 92), 9.5, tile)
	_wall(Vector3(-18, 0, 92), Vector3(-18, 0, 77), 9.5, tile)
	_wall(Vector3(-18, 0, 69), Vector3(-18, 0, 36), 9.5, tile)
	_wall(Vector3(18, 0, 36), Vector3(18, 0, 92), 9.5, tile)
	_wall(Vector3(-18, 5.0, 77), Vector3(-18, 5.0, 69), 4.5, tile, STONE)
	_wall(Vector3(-18, 0, 36), Vector3(-8, 0, 36), 9.5, tile)
	_wall(Vector3(8, 0, 36), Vector3(18, 0, 36), 9.5, tile)
	for q in [-1.0, 1.0]:
		for i in 5:
			var p := Vector3(10.5 * q, 0, 84.0 - i * 10.0)
			if i == 2:
				continue
			_thing(p, Vector3(1.3, 9.5, 1.3), Color(0.40, 0.44, 0.50))
			_thing(p, Vector3(1.7, 0.6, 1.7), Color(0.10, 0.12, 0.16))
			_strip(p + Vector3(0, 6.6, 0), Vector3(1.36, 0.10, 1.36), MANA * 0.7)
	for i in 9: # the ticket gates
		var x := -11.2 + i * 2.8
		_thing(Vector3(x, 0, 62), Vector3(0.55, 1.1, 2.4), Color(0.30, 0.33, 0.38))
		_strip(Vector3(x, 1.1, 62), Vector3(0.40, 0.05, 1.9), GREEN if i % 3 else Color(1.0, 0.16, 0.12))
	for q in [-1.0, 1.0]:
		_thing(Vector3(15.1 * q, 0, 62), Vector3(5.8, 1.2, 0.2), Color(0.20, 0.26, 0.34))
	_plate(Vector3(0, 6.6, 64), 0.0, "ชานชาลา 1 และ 2", 0.9, Color(0.85, 0.95, 1.0), 13.0)
	_plate(Vector3(0, 6.4, 40), 0.0, "ทางลง  ชานชาลา", 0.8, Color(1.0, 0.82, 0.30), 11.0)
	for i in 3: # machines that still glow
		for q in [-1.0, 1.0]:
			if q < 0.0 and i == 0:
				continue
			var p := Vector3(17.3 * q, 0, 83.0 - i * 14.0 - (4.0 if q > 0.0 else 7.0))
			_thing(p, Vector3(1.0, 2.3, 2.6), [Color(0.45, 0.06, 0.08), Color(0.06, 0.16, 0.36), Color(0.10, 0.12, 0.16)][i])
			_box(_part(p), _spin(p + Vector3(-0.52 * q, 0.8, 0), -PI / 2 * q), Vector3(2.0, 1.2, 0.06), [Color(1.0, 0.75, 0.45), Color(0.45, 0.80, 1.0), Color(0.5, 1.0, 0.7)][i], [SCREEN, -1.0, -1.0, -1.0], -1.0)
	for i in 3: # shutters
		_box(_part(Vector3(17.9, 0, 50)), _spin(Vector3(17.92, 0, 41.0 + i * 5.2), -PI / 2), Vector3(4.6, 3.6, 0.1), Color(0.26, 0.28, 0.33), [PANEL, -1.0, -1.0, -1.0], -1.0)
	for i in 4:
		_lamp(Vector3(-4.5 if i % 2 else 4.5, 9.3, 86.0 - i * 13.5), 5.0, Y0, Color(0.62, 0.80, 1.0), 5.0 if i % 2 == 0 else 4.2, i == 2)
	for q in [[Vector3(16.0, 3.0, 72), Color(1.0, 0.55, 0.28), 4.0], [Vector3(-14.5, 3.0, 45), VIOLET, 5.0], [Vector3(15.0, 4.0, 46), Color(1.0, 0.62, 0.30), 3.6], [Vector3(-15.5, 3.0, 88), VIOLET, 4.0]]:
		bulbs.append([q[0], q[1], 13.0, q[2], false])
	for i in 5: # what fell from the ceiling
		var a := rng.randf() * TAU
		_thing(Vector3(-13.2 + sin(a), 0, 46 + cos(a) * 1.8), Vector3(rng.randf_range(1.0, 2.6), rng.randf_range(0.4, 1.1), rng.randf_range(0.8, 2.0)), Color(0.22, 0.23, 0.27), STONE, true, a)

func _arcade() -> void:
	var tile := Color(0.50, 0.55, 0.62)
	_slab(-42, -18, 62, 84, Y0, Color(0.24, 0.26, 0.31), TILES)
	_slab(-42, -18, 62, 84, 6.0, Color(0.09, 0.10, 0.13), STONE, false)
	solids.add(Vector3(-30, -0.5, 73), Vector3(26, 1, 24))
	_wall(Vector3(-19.2, 0, 84), Vector3(-42, 0, 84), 6.0, tile)
	_wall(Vector3(-42, 0, 84), Vector3(-42, 0, 62), 6.0, tile)
	_wall(Vector3(-42, 0, 62), Vector3(-19.2, 0, 62), 6.0, tile)
	for q in [[-19.2, 84.0, 77.0], [-19.2, 69.0, 62.0]]: # the far side of the hall wall
		_quad(_part(Vector3(q[0], 0, q[1])), Vector3(q[0], 0, q[1]), Vector3(q[0], 6, q[1]), Vector3(q[0], 6, q[2]), Vector3(q[0], 0, q[2]), tile, WALL)
	for i in 3:
		var x := -23.5 - i * 6.6
		for q in [-1.0, 1.0]:
			var z: float = 73.0 + 10.9 * q
			_box(_part(Vector3(x, 0, z)), _spin(Vector3(x, 0.5, z), 0.0 if q < 0.0 else PI), Vector3(5.0, 2.6, 0.1), [Color(1.0, 0.62, 0.32), Color(0.45, 0.70, 1.0), Color(1.0, 0.40, 0.65)][(i + int(q)) % 3], [SCREEN, -1.0, -1.0, -1.0], -1.0)
			_strip(Vector3(x, 3.5, z - 0.1 * q), Vector3(5.2, 0.5, 0.12), [Color(1.0, 0.25, 0.45), Color(0.25, 0.75, 1.0), Color(1.0, 0.70, 0.20)][(i + int(q) + 1) % 3] * 0.8)
	for q in [Vector3(-25, 0, 79), Vector3(-26, 0, 66.5), Vector3(-37.5, 0, 67)]:
		_thing(q, Vector3(2.6, 0.5, 0.9), Color(0.18, 0.13, 0.10), PANEL)
	_lamp(Vector3(-24, 5.8, 73), 4.0, Y0, Color(0.62, 0.80, 1.0), 0.0)
	bulbs.append([Vector3(-31, 4.2, 73), MANA, 15.0, 3.0, true])

func _stairs() -> void:
	var tile := Color(0.56, 0.62, 0.68)
	var n := 30
	for i in n:
		var y := Y0 - (i + 1) * 0.3
		var z := 36.0 - (i + 0.5) * 22.0 / n
		var d := 22.0 / n
		var m := _part(Vector3(0, y, z))
		_quad(m, Vector3(-8, y, z + d * 0.5), Vector3(-8, y, z - d * 0.5), Vector3(8, y, z - d * 0.5), Vector3(8, y, z + d * 0.5), Color(0.34, 0.37, 0.43), STONE)
		_quad(m, Vector3(8, y, z + d * 0.5), Vector3(8, y + 0.3, z + d * 0.5), Vector3(-8, y + 0.3, z + d * 0.5), Vector3(-8, y, z + d * 0.5), Color(0.20, 0.22, 0.27), STONE)
		if i % 3 == 0:
			_strip(Vector3(0, y + 0.0, z + d * 0.42), Vector3(2.6, 0.02, 0.05), Color(1.0, 0.78, 0.20) * 0.7)
		solids.add(Vector3(0, y - 1.0, z), Vector3(16.4, 2.0, d + 0.02))
	for x in [-5.4, -2.0, 2.0, 5.4]: # sides of the moving stairs, with a line of light
		for i in 6:
			var y := Y0 - i * 1.5
			var z := 36.0 - (i + 0.5) * 22.0 / 6
			var m := _part(Vector3(x, y, z))
			var a := Vector3(x, y - 1.5, z - 11.0 / 6)
			var b := Vector3(x, y, z + 11.0 / 6)
			for q in [-0.16, 0.16]:
				var e := Vector3(q, 0, 0)
				if q > 0.0:
					_quad(m, b + e, b + e + Vector3(0, 1.1, 0), a + e + Vector3(0, 1.1, 0), a + e, Color(0.14, 0.17, 0.22), STONE)
				else:
					_quad(m, a + e, a + e + Vector3(0, 1.1, 0), b + e + Vector3(0, 1.1, 0), b + e, Color(0.14, 0.17, 0.22), STONE)
			var u := Vector3(0, 1.12, 0)
			_quad(m, b + u + Vector3(-0.16, 0, 0), a + u + Vector3(-0.16, 0, 0), a + u + Vector3(0.16, 0, 0), b + u + Vector3(0.16, 0, 0), MANA * 0.8, LIGHT)
			solids.add((a + b) * 0.5 + Vector3(0, 0.1, 0), Vector3(0.36, 2.6, 22.0 / 6))
	_wall(Vector3(8, Y1, 14), Vector3(8, Y1, 36), 18.5, tile)
	_wall(Vector3(-8, Y1, 36), Vector3(-8, Y1, 14), 18.5, tile)
	for i in 4: # the ceiling comes down in steps
		var z1 := 36.0 - i * 5.5
		var y := 9.5 - (i + 1) * 10.3 / 4.0 * 0.96
		_slab(-8, 8, z1 - 5.5, z1, y, Color(0.10, 0.11, 0.15), STONE, false)
		var up := 9.5 if i == 0 else 9.5 - i * 10.3 / 4.0 * 0.96
		_quad(_part(Vector3(0, y, z1)), Vector3(-8, y, z1), Vector3(-8, up, z1), Vector3(8, up, z1), Vector3(8, y, z1), Color(0.14, 0.15, 0.19), STONE)
	bulbs.append([Vector3(0, -1.0, 25), Color(0.55, 0.74, 1.0), 16.0, 2.6, false])

# ---------------------------------------------------------------- the platform
func _platform() -> void:
	var tile := Color(0.58, 0.64, 0.70)
	var grey := Color(0.30, 0.33, 0.38)
	_slab(-7.5, 7.5, -60, 14, Y1, grey, TILES)
	solids.add(Vector3(0, Y1 - 0.7, -23), Vector3(15, 1.4, 74))
	_slab(-14, -7.5, -66, 14, Y2, Color(0.13, 0.12, 0.13), STONE)
	_slab(7.5, 14, -66, 14, Y2, Color(0.13, 0.12, 0.13), STONE)
	_slab(-7.5, 7.5, -66, -60, Y2, Color(0.13, 0.12, 0.13), STONE)
	_slab(-14, 14, -66, 14, -0.8, Color(0.09, 0.10, 0.14), STONE, false)
	_wall(Vector3(-14, Y2, 14), Vector3(-14, Y2, -66), 9.6, tile)
	_wall(Vector3(14, Y2, -38), Vector3(14, Y2, 14), 9.6, tile)
	_wall(Vector3(14, Y2, -66), Vector3(14, Y2, -44), 9.6, tile)
	_wall(Vector3(14, Y2 + 5.0, -44), Vector3(14, Y2 + 5.0, -38), 4.6, tile, STONE)
	_wall(Vector3(14, Y2, 14), Vector3(8, Y2, 14), 9.6, tile)
	_wall(Vector3(-8, Y2, 14), Vector3(-14, Y2, 14), 9.6, tile)
	for q in [-1.0, 1.0]:
		_quad(_part(Vector3(7.5 * q, 0, -10)), Vector3(7.5 * q, Y2, 14.0 if q > 0.0 else -60.0), Vector3(7.5 * q, Y1, 14.0 if q > 0.0 else -60.0), Vector3(7.5 * q, Y1, -60.0 if q > 0.0 else 14.0), Vector3(7.5 * q, Y2, -60.0 if q > 0.0 else 14.0), Color(0.24, 0.25, 0.29), STONE)
		for i in 5: # the warning line, a piece for every lamp
			var z0 := 14.0 - i * 14.8
			var m := _part(Vector3(6.4 * q, 0, z0 - 7.4))
			_quad(m, Vector3(6.4 * q - 0.3, Y1 + 0.02, z0), Vector3(6.4 * q - 0.3, Y1 + 0.02, z0 - 14.8), Vector3(6.4 * q + 0.3, Y1 + 0.02, z0 - 14.8), Vector3(6.4 * q + 0.3, Y1 + 0.02, z0), Color(0.86, 0.62, 0.10), PANEL)
		for x in [9.8, 11.4]: # rails
			for i in 5:
				_plain(_part(Vector3(x * q, 0, 6.0 - i * 16.0)), Transform3D(Basis.IDENTITY, Vector3(x * q, Y2, 6.0 - i * 16.0)), Vector3(0.12, 0.16, 16), Color(0.42, 0.45, 0.52), STONE)
		for i in 40:
			_plain(_part(Vector3(10.6 * q, 0, 13.0 - i * 2.0)), Transform3D(Basis.IDENTITY, Vector3(10.6 * q, Y2 - 0.02, 13.0 - i * 2.0)), Vector3(2.8, 0.08, 0.42), Color(0.20, 0.15, 0.12), STONE)
		for i in 7: # columns
			var p := Vector3(4.0 * q, Y1, 7.0 - i * 9.6)
			_thing(p, Vector3(0.9, 8.2, 0.9), Color(0.42, 0.46, 0.52))
			_thing(p, Vector3(1.2, 0.5, 1.2), Color(0.10, 0.12, 0.16), STONE, false)
			_strip(p + Vector3(0, 2.6, 0), Vector3(0.94, 0.34, 0.94), Color(0.10, 0.34, 0.80))
		for i in 3: # steps down to the rails at both ends
			for z in [-57.0, 10.0]:
				if q > 0.0 or z > 0.0: # a carriage lies in the way at the fourth corner
					_thing(Vector3((7.9 + i * 0.7) * q, Y2, z), Vector3(0.8, 1.05 - i * 0.35, 3.0), grey)
	for i in 3: # and at the far end, toward the hole
		_thing(Vector3(0, Y2, -60.4 - i * 0.8), Vector3(12, 1.05 - i * 0.35, 0.82), grey)
	_quad(_part(Vector3(0, 0, -60)), Vector3(7.5, Y2, -60), Vector3(7.5, Y1, -60), Vector3(-7.5, Y1, -60), Vector3(-7.5, Y2, -60), grey, STONE)
	for i in 4:
		var z := 2.0 - i * 16.0
		_thing(Vector3(0, Y1, z), Vector3(0.9, 0.48, 3.4), Color(0.14, 0.19, 0.30), PANEL)
		_thing(Vector3(0, Y1 + 0.48, z), Vector3(0.12, 0.6, 3.4), Color(0.14, 0.19, 0.30), PANEL)
		_plate(Vector3(0, Y1 + 5.7, z - 7.0), 0.0, ["สถานีจัตุรัสกลาง", "ปลายทาง  ไม่มีบริการ", "สถานีจัตุรัสกลาง", "ห้ามเข้า  อันตราย"][i], 0.62, [Color(0.85, 0.95, 1.0), Color(1.0, 0.62, 0.20), Color(0.85, 0.95, 1.0), Color(1.0, 0.22, 0.15)][i], 7.6)
	for i in 5:
		_lamp(Vector3(0, -1.0, 8.0 - i * 14.6), 6.0, Y1, Color(0.62, 0.82, 1.0) if i != 3 else Color(1.0, 0.25, 0.18), 3.4, i in [2, 3])
	for q in [-1.0, 1.0]:
		for i in 4:
			_strip(Vector3(13.9 * q, Y2 + 3.7, 4.0 - i * 18.0), Vector3(0.1, 0.3, 1.0), GREEN)
			pools.append([Transform3D(Basis.from_scale(Vector3(5, 1, 7)), Vector3(12.0 * q, Y2 + 0.10, 4.0 - i * 18.0)), Color(GREEN, 0.20)])

## Carriages with open doors; the last one has left the rails.
func _train() -> void:
	for c in 2:
		var z := -10.0 - c * 20.4
		_car(Transform3D(Basis.IDENTITY, Vector3(-10.6, Y1, z)), true)
		bulbs.append([Vector3(-10.4, Y1 + 2.4, z), Color(1.0, 0.86, 0.62) if c == 0 else Color(0.55, 0.75, 1.0), 9.0, 2.6, c == 1])
	_car(Transform3D(Basis(Vector3.UP, 0.13) * Basis(Vector3(0, 0, 1), -0.13), Vector3(-10.0, Y1 - 0.6, -51.0)), false)
	solids.add(Vector3(-10.0, Y1 + 1.2, -51.0), Vector3(3.5, 5.0, 19.0), 0.13)

func _car(xf: Transform3D, open: bool) -> void:
	var m := _part(xf.origin)
	var skin := Color(0.50, 0.56, 0.64)
	var dark := Color(0.12, 0.14, 0.18)
	_plain(m, xf.translated_local(Vector3(0, -0.9, 0)), Vector3(3.0, 0.9, 19.4), dark)
	_plain(m, xf.translated_local(Vector3(0, 2.9, 0)), Vector3(3.2, 0.35, 19.4), skin * 0.8)
	_strip_x(m, xf.translated_local(Vector3(0, 2.82, 0)), Vector3(0.5, 0.06, 17.0), Color(1.0, 0.92, 0.75) if open else Color(0.7, 0.10, 0.08))
	for q in [-1.0, 1.0]:
		_plain(m, xf.translated_local(Vector3(0, 0, 9.62 * q)), Vector3(3.0, 2.9, 0.16), skin * 0.9)
		_plain(m, xf.translated_local(Vector3(0, 1.1, 9.72 * q)), Vector3(2.2, 1.2, 0.04), Color(0.04, 0.06, 0.10))
		for d in 4: # wall between the doors, with a window
			var l := 3.2 if d in [0, 3] else 3.9
			var at := [-8.0, -2.9, 2.9, 8.0][d] as float
			for y in [[0.0, 0.95], [2.15, 0.75]]:
				_plain(m, xf.translated_local(Vector3(1.44 * q, y[0], at)), Vector3(0.12, y[1], l), skin)
			_plain(m, xf.translated_local(Vector3(1.44 * q, 0.55, at)), Vector3(0.15, 0.2, l), Color(0.08, 0.30, 0.75))
			for e in [-1.0, 0.0, 1.0]:
				_plain(m, xf.translated_local(Vector3(1.44 * q, 0.95, at + e * (l * 0.5 - 0.08))), Vector3(0.12, 1.2, 0.16), skin)
			_plain(m, xf.translated_local(Vector3(1.05 * q, 0.0, at)), Vector3(0.62, 0.45, l - 0.2), Color(0.10, 0.20, 0.42), PANEL)
			if open:
				solids.add(xf * Vector3(1.44 * q, 1.45, at), Vector3(0.16, 2.9, l))
				solids.add(xf * Vector3(1.05 * q, 0.22, at), Vector3(0.62, 0.45, l - 0.2))
		if q < 0.0 or not open: # doors on the wall side stay shut
			for at in [-5.6, 0.0, 5.6]:
				_plain(m, xf.translated_local(Vector3(1.44 * q, 0, at)), Vector3(0.10, 2.9, 1.9), skin * 0.72)
				_plain(m, xf.translated_local(Vector3(1.44 * q, 1.0, at)), Vector3(0.12, 1.2, 1.3), Color(0.04, 0.06, 0.10))
			if open:
				solids.add(xf * Vector3(1.44 * q, 1.45, 0), Vector3(0.16, 2.9, 19.2))
	if open:
		solids.add(xf * Vector3(0, -0.7, 0), Vector3(3.0, 1.4, 19.4))
		solids.add(xf * Vector3(0, 3.1, 0), Vector3(3.2, 0.4, 19.4))
		solids.add(xf * Vector3(0, 1.45, 9.62), Vector3(3.0, 2.9, 0.2))
		solids.add(xf * Vector3(0, 1.45, -9.62), Vector3(3.0, 2.9, 0.2))
		for at in [-5.6, 0.0, 5.6]: # plates from the platform into the train
			_thing(xf * Vector3(2.3, -0.12, at), Vector3(1.9, 0.12, 1.8), Color(0.34, 0.36, 0.40), STONE)

func _strip_x(m: Array, xf: Transform3D, s: Vector3, c: Color) -> void:
	_plain(m, xf, s, c, LIGHT)

# ---------------------------------------------------------------- pipes and power
func _service() -> void:
	var c := Color(0.28, 0.30, 0.35)
	_slab(14, 38, -44, -38, Y2, Color(0.18, 0.19, 0.22), STONE)
	_slab(14, 38, -44, -38, Y2 + 5.0, c * 0.4, STONE, false)
	_wall(Vector3(15.2, Y2, -44), Vector3(38, Y2, -44), 5.0, c, PANEL)
	_wall(Vector3(38, Y2, -38), Vector3(15.2, Y2, -38), 5.0, c, PANEL)
	_slab(38, 64, -56, -26, Y2, Color(0.20, 0.21, 0.25), TILES)
	_slab(38, 64, -56, -26, Y2 + 9.0, c * 0.35, STONE, false)
	_wall(Vector3(38, Y2, -56), Vector3(64, Y2, -56), 9.0, c, PANEL)
	_wall(Vector3(64, Y2, -56), Vector3(64, Y2, -26), 9.0, c, PANEL)
	_wall(Vector3(64, Y2, -26), Vector3(38, Y2, -26), 9.0, c, PANEL)
	_wall(Vector3(38, Y2, -26), Vector3(38, Y2, -38), 9.0, c, PANEL)
	_wall(Vector3(38, Y2, -44), Vector3(38, Y2, -56), 9.0, c, PANEL)
	_wall(Vector3(38, Y2 + 5.0, -38), Vector3(38, Y2 + 5.0, -44), 4.0, c, STONE)
	for i in 3: # sleeping engines
		var p := Vector3(61.4, Y2, -32.0 - i * 6.6)
		_thing(p, Vector3(3.2, 3.0, 4.4), Color(0.16, 0.20, 0.27), PANEL)
		_strip(p + Vector3(-1.63, 1.9, 0), Vector3(0.06, 0.14, 3.6), MANA)
		_turn(_part(p), p + Vector3(0, 3.0, 0), [Vector2(1.0, 0), Vector2(1.0, 1.4), Vector2(0.7, 1.8), Vector2(0.01, 1.8)], 9, Color(0.22, 0.26, 0.33))
	for i in 3:
		var p := Vector3(41.5 + i * 3.4, Y2, -54.9)
		_thing(p, Vector3(2.8, 3.4, 1.6), Color(0.12, 0.15, 0.20))
		_box(_part(p), _spin(p + Vector3(0, 1.4, 0.82), 0.0), Vector3(2.2, 1.4, 0.05), [GREEN, MANA, Color(1.0, 0.35, 0.2)][i], [SCREEN, -1.0, -1.0, -1.0], -1.0)
	for y in [3.9, 4.4]:
		_plain(_part(Vector3(26, 0, -43)), Transform3D(Basis.IDENTITY, Vector3(26, Y2 + y, -43.4)), Vector3(24, 0.3, 0.3), Color(0.35, 0.22, 0.12))
	_strip(Vector3(20, Y2 + 4.8, -41), Vector3(1.6, 0.08, 0.3), Color(1.0, 0.30, 0.18))
	_strip(Vector3(32, Y2 + 4.8, -41), Vector3(1.6, 0.08, 0.3), Color(1.0, 0.30, 0.18))
	pools.append([Transform3D(Basis.from_scale(Vector3(11, 1, 6)), Vector3(26, Y2 + 0.05, -41)), Color(1.0, 0.25, 0.15, 0.25)])
	pools.append([Transform3D(Basis.from_scale(Vector3(16, 1, 16)), Vector3(51, Y2 + 0.05, -41)), Color(MANA, 0.35)])
	bulbs.append([Vector3(25, Y2 + 3.8, -41), Color(1.0, 0.32, 0.20), 13.0, 2.6, true])
	bulbs.append([Vector3(51, Y2 + 5.5, -41), MANA, 20.0, 4.0, false])

# ---------------------------------------------------------------- the great hole
func _hole() -> void:
	var c := Color(0.33, 0.35, 0.42)
	var n := 20
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := HOLE + Vector3(sin(a), 0, cos(a)) * R
		var q := HOLE + Vector3(sin(b), 0, cos(b)) * R
		var low := 0.0
		if absf(wrapf((a + b) * 0.5, -PI, PI)) < 0.48: # where the platform opens into it
			low = 9.6
		_wall(q + Vector3(0, low, 0), p + Vector3(0, low, 0), 12.0 - low if low < 1.0 else 7.0, c, WALL if i % 3 else STONE)
		_wall(q + Vector3(0, 12.0 if low < 1.0 else 16.6, 0), p + Vector3(0, 12.0 if low < 1.0 else 16.6, 0), 16.0, Color(0.20, 0.17, 0.17), STONE)
		# the broken street above, seen from below
		var r0 := R - rng.randf_range(6, 13)
		var u := HOLE + Vector3(0, 28, 0)
		var x := Vector3(sin(a), 0, cos(a))
		var y := Vector3(sin(b), 0, cos(b))
		_quad(_part(HOLE), u + x * r0, u + x * R, u + y * R, u + y * r0, Color(0.10, 0.10, 0.12), STONE)
		_quad(_part(HOLE), u + y * r0, u + y * r0 + Vector3(0, 1.5, 0), u + x * r0 + Vector3(0, 1.5, 0), u + x * r0, Color(0.28, 0.27, 0.30), STONE)
		if i % 2 == 0:
			var o := u + x * (r0 + 0.5)
			var l := rng.randf_range(6, 17)
			cables.append([[o, o + Vector3(rng.randf_range(-1, 1), -l * 0.5, rng.randf_range(-1, 1)), o + Vector3(rng.randf_range(-1, 1), -l * 0.8, 0), o + Vector3(0, -l, 0)], 0.10])
	# jambs between the platform and the round hall
	for q in [-1.0, 1.0]:
		var a := Vector3(14 * q, Y2, -66)
		var b := HOLE + Vector3(sin(0.63) * R * q, 0, cos(0.63) * R)
		if q > 0.0:
			_wall(b, a, 9.6, c, STONE)
		else:
			_wall(a, b, 9.6, c, STONE)
	for i in 3:
		_slab(-31.5 + i * 21, -10.5 + i * 21, -130, -66, Y2, Color(0.30, 0.31, 0.38), STONE)
	_slab(-19, 19, -74, -66, -0.8, Color(0.09, 0.10, 0.14), STONE, false)
	for i in 34: # rubble along the wall
		var a := rng.randf() * TAU
		if absf(wrapf(a, -PI, PI)) < 0.62 or absf(absf(wrapf(a, -PI, PI)) - PI) < 0.22:
			continue
		var r := rng.randf_range(R - 9.0, R - 1.5)
		var s := Vector3(rng.randf_range(1.2, 4.2), rng.randf_range(0.8, 3.4), rng.randf_range(1.2, 4.0)) * lerpf(0.5, 1.0, (r - 22.0) / 8.0)
		_thing(HOLE + Vector3(sin(a) * r, 0, cos(a) * r), s, [Color(0.22, 0.23, 0.27), Color(0.30, 0.31, 0.36), Color(0.16, 0.15, 0.17)][i % 3], STONE, true, rng.randf() * TAU)
	# a bus that came down with the street, and the last carriage, standing on its nose
	var bus := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3(1, 0, 0), 0.42), HOLE + Vector3(-20.5, 0.6, -14))
	var m := _part(HOLE)
	_plain(m, bus, Vector3(2.8, 3.1, 10.5), Color(0.62, 0.20, 0.10))
	_plain(m, bus.translated_local(Vector3(0, 1.4, 0)), Vector3(2.9, 1.1, 9.6), Color(0.04, 0.06, 0.09))
	for q in [-0.9, 0.9]:
		_plain(m, bus.translated_local(Vector3(q, 0.6, 5.26)), Vector3(0.5, 0.3, 0.06), Color(1.0, 0.85, 0.55), LIGHT)
	solids.add(bus * Vector3(0, 1.5, 0), Vector3(3.2, 6.6, 10.0), 0.7)
	_car(Transform3D(Basis(Vector3.UP, -0.6) * Basis(Vector3(1, 0, 0), -1.12), HOLE + Vector3(20.5, 8.2, -13)), false)
	solids.add(HOLE + Vector3(20.5, 8, -13), Vector3(5, 18, 9), -0.6)
	bulbs.append([HOLE + Vector3(0, 17, 0), Color(0.62, 0.74, 1.0), 46.0, 15.0, false])
	bulbs.append([HOLE + Vector3(0, 7, -21), Color(0.45, 0.35, 1.0), 34.0, 13.0, false])
	bulbs.append([HOLE + Vector3(-20, 6, 8), VIOLET, 24.0, 8.0, false])
	bulbs.append([HOLE + Vector3(21, 6, 9), Color(0.25, 0.60, 1.0), 24.0, 7.0, false])
	# the wall of magic before it
	veil_walls.append(solids.add(Vector3(0, Y2 + 20, -64.6), Vector3(29, 40, 0.8)))

## Crystals of the other world break through everywhere, thickest near the seals and the hole.
func _growth() -> void:
	var put := func(p: Vector3, s: float, c: Color, tilt := 0.0, yaw := 0.0) -> void:
		gems.append([Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3.ONE * s), p), Color(c.r, c.g, c.b, rng.randf_range(0.6, 1.0))])
	for q in roots_at:
		for i in 7:
			var a := TAU * i / 7 + rng.randf_range(-0.2, 0.2)
			put.call(q + Vector3(sin(a) * 2.3, 0, cos(a) * 1.9), rng.randf_range(0.35, 0.8), MANA, 0.3, a)
	for i in 15: # the great cluster behind the lord
		var a := PI + (i - 7) * 0.115
		if absf(a - PI) < 0.10:
			continue
		var s := lerpf(8.6, 3.2, absf(i - 7) / 7.0) * rng.randf_range(0.8, 1.15)
		var p := HOLE + Vector3(sin(a) * (R - 1.6), -0.3, cos(a) * (R - 1.6))
		put.call(p, s, MANA if i % 2 else VIOLET, 0.22, a + PI)
		solids.post(p, s * 0.35, s * 1.6)
	for i in 40:
		var a := rng.randf() * TAU
		if absf(wrapf(a, -PI, PI)) < 0.6:
			continue
		var r := rng.randf_range(R - 8.0, R - 0.6)
		put.call(HOLE + Vector3(sin(a) * r, 0, cos(a) * r), rng.randf_range(0.4, 1.7), MANA if rng.randf() < 0.7 else VIOLET, rng.randf_range(-0.3, 0.3), rng.randf() * TAU)
	for q in [[Vector3(-13.0, Y2, 8), 1.4], [Vector3(13.2, Y2, -4), 1.2], [Vector3(13.2, Y2, -24), 1.7], [Vector3(-13.3, Y2, -62), 1.5], [Vector3(13.0, Y2, -58), 1.9], [Vector3(-16.4, Y0, 44), 1.7], [Vector3(-15.0, Y0, 48.5), 1.0], [Vector3(16.8, Y0, 89.5), 1.3], [Vector3(-16.8, Y0, 90), 1.5], [Vector3(39.4, Y2, -28), 1.6], [Vector3(62.6, Y2, -54.6), 1.3], [Vector3(-40.6, Y0, 63.4), 1.8], [Vector3(36.5, Y2, -43.2), 0.8]]:
		put.call(q[0], q[1], MANA if rng.randf() < 0.75 else VIOLET, 0.1, rng.randf() * TAU)
		solids.post(q[0], q[1] * 0.4, q[1] * 1.6)
	for i in 12: # some hang from the ceiling
		put.call(Vector3(rng.randf_range(-12, 12), -0.75, rng.randf_range(-62, 8)), rng.randf_range(0.4, 1.0), MANA, PI, rng.randf() * TAU)

## Since people left, a garden of light has grown in: along the walls, down from the ceilings, and a wood in the hole.
var garden := {}
func _overgrown() -> void:
	var tone := [[Color(0.02, 0.16, 0.16), Color(0.16, 0.62, 0.42)], [Color(0.10, 0.10, 0.42), Color(0.46, 0.62, 1.0)], [Color(0.22, 0.08, 0.40), Color(0.80, 0.52, 1.0)]]
	var leaf := _leaf_material(Vector3(0.45, 0.85, 1.0), 0.55)
	var parts := {}
	var of := func(p: Vector3) -> Array:
		var k := Vector2i(floori((p.x + 14.0) / 28.0), floori(p.z / 18.0))
		if not parts.has(k):
			parts[k] = Shapes.lists()
		return parts[k]
	for i in 1500:
		var x := rng.randf_range(-41.0, 63.0)
		var z := rng.randf_range(-128.0, 91.0)
		var y: float = [Y0, Y1, Y2][i % 3]
		if absf(solids.floor_at(x, y + 0.2, z, Y2) - y) > 0.05 or solids.blocked(x, y, z, 0.45) or not solids.blocked(x, y, z, 1.25):
			continue
		if foes.any(func(o): return o.distance_to(Vector3(x, y, z)) < 3.0) or doors.any(func(o): return o.pos.distance_to(Vector3(x, y, z)) < 5.0) or rng.randf() < 0.45:
			continue
		var p := Vector3(x, y, z)
		var s := rng.randf_range(0.7, 1.3)
		var t: int = [0, 0, 1, 2][i % 4]
		Shapes.puff(of.call(p), p + Vector3(0, 0.35 * s, 0), Vector3(0.9, 0.5, 0.9) * s, 7, 1.4 * s, [0, 2, 1, 1][i % 4], tone[t][0], tone[t][1], 0.10)
	for i in 34: # ivy from the ceiling of the platform and the hall
		var low := i % 2 == 0
		var p := Vector3(rng.randf_range(-13.0, 13.0), -1.2, rng.randf_range(-62.0, 8.0)) if low else Vector3(rng.randf_range(-17.0, 17.0), 9.0, rng.randf_range(38.0, 90.0))
		if words.any(func(w): return Vector2(w[0].x - p.x, w[0].z - p.z).length() < 7.0):
			continue
		Shapes.puff(of.call(p), p, Vector3(1.2, 0.2, 0.7), 5, 2.4, 3, tone[0][0], tone[0][1], 0.35)
	for k in parts:
		_ranged(_show(Shapes.mesh(parts[k], leaf), false), 0.0, 95.0, false)
	for i in 26: # the wood round the ring of the lord, where the daylight falls in
		var a := TAU * i / 26 + 0.1
		if absf(wrapf(a, -PI, PI)) < 0.65:
			continue
		var r := rng.randf_range(R - 11.0, R - 4.0)
		var p := HOLE + Vector3(sin(a) * r, 0, cos(a) * r)
		if solids.blocked(p.x, p.y, p.z, 0.8):
			continue
		_put(garden, p, Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3.ONE * rng.randf_range(0.9, 1.7)), p))
	_groves(garden, _leaf_material(Vector3(0.52, 0.66, 1.0), 0.40), 1, Color(0.10, 0.12, 0.46), Color(0.50, 0.66, 1.0), Color(0.16, 0.16, 0.24))

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	room.shader = load("res://shaders/world/room.gdshader")
	room.set_shader_parameter("noise", noise)
	for k in hard:
		_commit(hard[k], room, false)
	hard.clear()
	await get_tree().process_frame
	_hang_doors()
	_overgrown()
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/world/crystal.gdshader")
	_sow(_crystal_mesh(), gems, cm, 130.0)
	var by := {}
	for q in gems:
		var s: float = q[0].basis.x.length()
		if s > 0.9:
			_put(by, q[0].origin, Transform3D(Basis.from_scale(Vector3.ONE * s * 4.4), q[0] * Vector3(0, 0.9, 0)))
	for k in by:
		_ranged(_many(QuadMesh.new(), by[k], halo, Color(0.20, 0.48, 1.0, 0.24)), 0.0, 130.0, false)
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/world/shine.gdshader")
	pm.set_shader_parameter("glow", load("res://assets/world/glow.png"))
	pm.set_shader_parameter("noise", noise)
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE
	for q in pools:
		_ranged(_many(pl, [q[0]], pm, q[1]), 0.0, 75.0, false)
	await get_tree().process_frame
	thorn.albedo_color = Color(0.05, 0.05, 0.06)
	for q in cables:
		_stem(q[0], q[1])
	var font: Font = load("res://assets/world/chonburi.ttf")
	for w in words:
		var l := Label3D.new()
		l.text = w[2]
		l.font = font
		l.font_size = 80
		l.pixel_size = w[3] / 80.0
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.modulate = w[4]
		l.transform = _spin(w[0], w[1])
		l.visibility_range_end = 60.0
		add_child(l)
	for q in bulbs:
		var o := OmniLight3D.new()
		o.position = q[0]
		o.light_color = q[1]
		o.omni_range = q[2]
		o.light_energy = q[3]
		o.omni_attenuation = 0.8
		o.distance_fade_enabled = true
		o.distance_fade_begin = 80.0
		o.distance_fade_length = 15.0
		add_child(o)
		_lamps3.append([o, q[3], q[4]])
	await get_tree().process_frame
	for i in roots_at.size():
		_seal(i, _heart(), 1.9, 0.6)
	_front(noise)
	_shafts([[HOLE + Vector3(1, 0, 2), 42.0, 13.0], [HOLE + Vector3(-7, 0, -8), 42.0, 8.0], [HOLE + Vector3(9, 0, -4), 42.0, 7.0]], Color(0.11, 0.15, 0.32))
	_air(64, Color(0.35, 0.65, 1.0), 0.17, Vector3(0.0, 0.25, 0.0), 0.5, 6.0)

## The veil stands across the end of the platform; the ring lies in the hole.
func _front(noise: Texture2D) -> void:
	lord = HOLE
	_curtain(noise)
	veil_mesh.queue_free()
	veil.set_shader_parameter("base", Y2)
	veil.set_shader_parameter("tall", 22.0)
	var m := _lists()
	_quad(m, Vector3(-14, Y2, -64.6), Vector3(-14, -0.8, -64.6), Vector3(14, -0.8, -64.6), Vector3(14, Y2, -64.6), Color.WHITE, STONE)
	veil_mesh = _commit(m, veil, false)

func _heart() -> Node3D:
	var o := Node3D.new()
	var m := _lists()
	_turn(m, Vector3.ZERO, [Vector2(2.0, 0), Vector2(1.7, 0.3), Vector2(1.0, 0.4), Vector2(0.01, 0.4)], 9, Color(0.16, 0.18, 0.24))
	_commit(m, room, false).reparent(o, false)
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/world/crystal.gdshader")
	var l := []
	for i in 6:
		var a := TAU * i / 6
		l.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.34) * Basis.from_scale(Vector3.ONE * (1.1 + 0.3 * (i % 2))), Vector3(sin(a) * 1.0, 0.2, cos(a) * 1.0)), Color(0.30, 0.55, 1.0, 1.0)])
	o.add_child(_many(_crystal_mesh(4), l, cm))
	return o

func tick(dt: float) -> void:
	super.tick(dt)
	for q in _lamps3:
		if q[2]: # a lamp that is about to die
			var u := sin(_t * 13.0) * sin(_t * 7.3) * sin(_t * 1.9)
			q[0].light_energy = q[1] * (0.25 if u > 0.32 else 1.0)

func focus(p: Vector3, v: Vector3) -> void:
	super.focus(p, v)
	here = p

# ---------------------------------------------------------------- answers
func height(_x: float, _z: float) -> float:
	return Y2

func bound(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -41.6, 63.6), p.y, clampf(p.z, -129.0, 91.6))

## The roof is low in the tunnels and high in the hole.
func top() -> float:
	if here.z < -66.0:
		return 14.0 if here.z < -75.0 else -2.9
	if here.x > 14.0 and here.z < 0.0:
		return Y2 + (3.0 if here.x < 38.0 else 7.0)
	if here.z < 14.0:
		return -2.9
	if here.z < 36.0:
		return 9.5 - (floorf((36.0 - here.z) / 5.5) + 1.0) * 2.47 - 2.1
	return 3.9 if here.x < -18.0 else 7.3

func reach() -> float:
	return 132.0

func chart_ground(p: Vector3) -> Color:
	var on_floor := Color(0.24, 0.29, 0.38)
	if Vector2(p.x - HOLE.x, p.z - HOLE.z).length() < R:
		return Color(0.20, 0.24, 0.40)
	if absf(p.x) < 18.0 and p.z > 36.0 and p.z < 92.0 or absf(p.x) < 8.0 and p.z > -66.0 and p.z <= 36.0 or p.x > -42.0 and p.x < -18.0 and p.z > 62.0 and p.z < 84.0:
		return on_floor
	if absf(p.x) < 14.0 and p.z > -72.0 and p.z < 14.0 or p.x > 14.0 and p.x < 38.0 and p.z > -44.0 and p.z < -38.0 or p.x >= 38.0 and p.x < 64.0 and p.z > -56.0 and p.z < -26.0:
		return on_floor * 0.7
	return Color(0.04, 0.05, 0.09)

func spawn() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 79))
