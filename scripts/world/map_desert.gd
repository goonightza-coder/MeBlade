extends "res://scripts/world/map_land.gd"
## Dungeon: a temple that the desert has half swallowed. Three sun obelisks hold the veil round the inner court;
## behind it a stepped pyramid that one can climb, with a view over the dunes.
const GATE := Vector3(0, 0, 118)
const SUN := Vector3(-0.75, 0.72, 0.62)
const CARVED := 0.8
const TOMB := Vector2(0, -100)
var dunes := FastNoiseLite.new()
var palms: Array = []
var rocks: Array = []
var banners: Array = []
var hoops: Array = []

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var n := dunes.get_noise_2d(x + 14.0 * sin(z * 0.03), z * 0.7)
	return (1.0 - absf(n)) * 11.0 - 6.0 + dunes.get_noise_2d(x * 3.0, z * 3.0 + 50.0) * 1.0 + smoothstep(116.0, 158.0, r) * 17.0 * (0.8 + 0.4 * sin(atan2(x, z) * 5.0))

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 12
	dunes.seed = 8
	dunes.frequency = 0.011
	dunes.fractal_octaves = 1
	limit = 132.0
	sky_top = 85.0
	ring = 14.0
	hue = Color(1.0, 0.72, 0.22)
	veil_hue = Vector3(0.85, 0.46, 0.12)
	pale = Color(1.10, 0.84, 0.58)
	slate = Color(0.10, 0.34, 0.42)
	lit = Color(1.0, 0.75, 0.32)
	paths = [[Vector2(0, 122), Vector2(0, 30), 5.0], [Vector2(0, 30), Vector2(0, -60), 7.0], [Vector2(0, 58), Vector2(62, 46), 2.8], [Vector2(62, 46), Vector2(74, -12), 2.8], [Vector2(74, -12), Vector2(20, 2), 2.8], [Vector2(0, 58), Vector2(-58, 58), 2.8], [Vector2(-58, 58), Vector2(-70, -22), 2.8], [Vector2(-70, -22), Vector2(-20, 2), 2.8]]
	level_ground = [[0, 110, 11, 0.8], [0, -30, 34, 0.0], [0, 6, 26, 0.0], [0, 44, 8, 0.2], [74, -12, 12, 1.2], [-70, -22, 12, 1.0], [62, 52, 12, 0.6], [-58, 62, 19, -1.6], [TOMB.x, TOMB.y, 40, 0.0], [40, -62, 12, 0.4]]
	_raise()
	lord = on(0, -34)
	roots_at = [on(74, -12), on(-70, -22), on(62, 52)]
	_temple()
	_tomb()
	_ruins()
	_fence()
	_plan_seals(1.9, 9.0)
	_oasis()
	_colossus(on(34, 26) - Vector3(0, 0.6, 0), 0.0)
	_colossus(on(-34, 26) - Vector3(0, 0.6, 0), 0.0)
	foes = [on(0, 84), on(0, 50), on(0, 10), on(56, 42), on(68, -6), on(-48, 58), on(-64, -14), on(34, 0), on(-34, 0), _spot(54, -54, 1.6)]
	stones = [[_spot(10, 104, 1.6), 2.6, "ปากทางทะเลทราย"], [_spot(-46, 48, 1.6), 0.4, "โอเอซิส"], [Vector3(-2.4, 34, -95.6), 0.0, "ยอดพีระมิด"]]
	finds = [[Vector3(0, 34, -103.4), 0.0, 2], [_spot(-72, 70), 1.0, 0], [_spot(82, -20), -0.8, 0], [_spot(-78, -30), 0.8, 0], [_spot(74, 62), -2.2, 1], [_spot(98, 44), 0.5, 0], [_spot(44, -68), -0.5, 1], [_spot(-104, 20), 0.5, 0]]
	_door(on(0, -100 + 31.2) + Vector3(0, 0, 0), 0.0, "vault", Color(1.0, 0.62, 0.22), 3.0, 4.2)

func _slab(p: Vector3, s: Vector3, c := Color(1, 1, 1), k := STONE, yaw := 0.0, wall := true) -> void:
	var m := _part(p)
	_box(m, _spin(p, yaw), s, pale * c, [k, k, k, k], STONE)
	if wall:
		solids.add(p + Vector3(0, s.y * 0.5, 0), s, yaw)

## A wall that leans back: a box with a smaller top, carved all over.
func _pylon(p: Vector3, w: float, d: float, h: float) -> void:
	var m := _part(p)
	var a := Vector3(w * 0.5, 0, d * 0.5)
	var b := Vector3(w * 0.40, h, d * 0.30)
	var c := [Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)]
	for i in 4:
		var u: Vector3 = c[i]
		var v: Vector3 = c[(i + 1) % 4]
		_quad(m, p + a * u, p + b * u, p + b * v, p + a * v, pale * 0.95, CARVED)
	_box(m, Transform3D(Basis.IDENTITY, p + Vector3(0, h, 0)), Vector3(w * 0.88, 1.2, d * 0.72), pale, [STONE, STONE, STONE, STONE], STONE)
	_box(m, Transform3D(Basis.IDENTITY, p + Vector3(0, h - 1.4, 0)), Vector3(w * 0.84, 0.5, d * 0.66), Color(0.10, 0.42, 0.50), [WOOD, WOOD, WOOD, WOOD], -1.0)
	solids.add(p + Vector3(0, h * 0.5 + 0.5, 0), Vector3(w * 0.92, h + 1.2, d * 0.86))

func _pillar(p: Vector3, r: float, h: float, broken := false) -> void:
	var m := _part(p)
	if broken:
		h *= rng.randf_range(0.3, 0.65)
		_turn(m, p - Vector3(0, 2, 0), [Vector2(r * 1.3, 0), Vector2(r * 1.3, 2.4), Vector2(r, 2.6), Vector2(r * 0.94, h + 2.0), Vector2(r * 0.4, h + 2.5), Vector2(0.01, h + 2.3)], 11, pale, CARVED)
	else:
		_turn(m, p - Vector3(0, 2, 0), [Vector2(r * 1.3, 0), Vector2(r * 1.3, 2.4), Vector2(r, 2.6), Vector2(r * 0.9, h * 0.82 + 2.0)], 11, pale, CARVED)
		_turn(m, p, [Vector2(r * 0.9, h * 0.82), Vector2(r * 1.1, h * 0.90), Vector2(r * 1.75, h * 0.97), Vector2(r * 1.7, h), Vector2(0.01, h)], 11, pale * Color(0.95, 0.90, 0.82))
	solids.post(p - Vector3(0, 2, 0), r * 1.08, h + 2.0)

## A guardian: a lying beast with folded paws and a proud head.
func _beast(p: Vector3, yaw: float) -> void:
	var m := _part(p)
	var xf := _spin(p, yaw)
	var c := pale * 0.92
	_plain(m, xf, Vector3(3.2, 1.3, 7.4), pale * 0.85)
	_plain(m, xf.translated_local(Vector3(0, 1.3, -0.9)), Vector3(2.0, 1.7, 4.4), c)
	_plain(m, xf.translated_local(Vector3(0, 1.3, -2.4)), Vector3(2.6, 1.9, 1.7), c)
	for q in [-1.0, 1.0]:
		_plain(m, xf.translated_local(Vector3(0.75 * q, 1.3, 2.1)), Vector3(0.66, 0.7, 2.4), c)
		_quad(m, xf * Vector3(0.95 * q, 6.0, 0.9), xf * Vector3(1.0 * q, 7.3, 0.7), xf * Vector3(0.42 * q, 6.4, 0.7), xf * Vector3(0.42 * q, 6.0, 0.9), c, STONE)
		_quad(m, xf * Vector3(0.42 * q, 6.0, 0.9), xf * Vector3(0.42 * q, 6.4, 0.7), xf * Vector3(1.0 * q, 7.3, 0.7), xf * Vector3(0.95 * q, 6.0, 0.9), c, STONE)
		_box(m, xf.translated_local(Vector3(0.42 * q, 5.1, 1.62)), Vector3(0.34, 0.16, 0.2), Color(0.20, 0.90, 1.0), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	_box(m, xf.translated_local(Vector3(0, 2.8, 0.7)) * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3.ZERO), Vector3(1.7, 2.0, 1.5), c, [CARVED, STONE, STONE, STONE], STONE)
	_plain(m, xf.translated_local(Vector3(0, 4.2, 0.75)), Vector3(1.9, 1.9, 1.8), c)
	_plain(m, xf.translated_local(Vector3(0, 4.25, 1.95)), Vector3(0.95, 0.75, 1.0), c * 0.92)
	solids.add(p + Vector3(0, 1.5, 0), Vector3(3.2, 3.0, 7.4), yaw)
	solids.add(p + Basis(Vector3.UP, yaw) * Vector3(0, 3.0, 0.8), Vector3(1.9, 6.4, 2.2), yaw)

func _temple() -> void:
	for i in 5: # the avenue of guardians
		for q in [-1.0, 1.0]:
			var z := 92.0 - i * 12.0
			var p := on(10.5 * q, z) - Vector3(0, 0.3, 0)
			if (i == 3 and q > 0.0) or (i == 1 and q < 0.0):
				_pillar(p, 1.2, 7.0, true)
			else:
				_beast(p, -PI / 2 * q)
	for q in [-1.0, 1.0]:
		_pylon(Vector3(16.0 * q, -0.5, 28), 20, 8.0, 25)
		_plain(_part(Vector3(12 * q, 0, 36)), Transform3D(Basis.IDENTITY, Vector3(12.0 * q, -0.5, 33.2)), Vector3(0.4, 30, 0.4), Color(0.20, 0.11, 0.07), WOOD)
		banners.append([Vector3(12.0 * q + 0.2, 28.6, 33.2), Color(0.85, 0.16, 0.08) if q > 0.0 else Color(0.08, 0.40, 0.50)])
		solids.post(Vector3(12.0 * q, -1, 33.2), 0.3, 30)
	_slab(Vector3(0, 13.0, 28), Vector3(13, 3.4, 5.4), Color(0.95, 0.95, 0.95), CARVED)
	_box(_part(Vector3(0, 0, 28)), Transform3D(Basis.IDENTITY, Vector3(0, 13.7, 28)), Vector3(3.0, 2.0, 5.6), Color(1.0, 0.70, 0.22), [LIGHT, LIGHT, -1.0, -1.0], -1.0)
	# the hall of pillars, open to the sky
	for q in [-1.0, 1.0]:
		for i in 4:
			for k in 2:
				_pillar(Vector3((9.0 + k * 8.0) * q, 0, 17.0 - i * 8.0), 1.35, 13.0, (i + k * 3 + int(q)) % 5 == 0)
		for i in 3: # what is left of the roof
			if not (i == 1 and q > 0.0):
				_plain(_part(Vector3(9 * q, 0, 13 - i * 8)), Transform3D(Basis.IDENTITY, Vector3(9.0 * q, 13.0, 13.0 - i * 8.0)), Vector3(2.4, 1.5, 9.9), pale)
				solids.add(Vector3(9.0 * q, 13.75, 13.0 - i * 8.0), Vector3(2.4, 1.5, 9.9))
		# side walls of the courts, with a breach in each
		for w in [[Vector3(25.0 * q, -0.5, 12), Vector3(2.4, 11, 24)], [Vector3(25.0 * q, -0.5, -24), Vector3(2.4, 11, 30)], [Vector3(25.0 * q, -0.5, -46.5), Vector3(2.4, 7, 13)]]:
			_slab(w[0], w[1], Color(0.94, 0.92, 0.9), CARVED)
		for i in 5: # torches round the inner court
			var p := Vector3(21.0 * q, 0, -14.0 - i * 8.0)
			_put(lamps, p, Transform3D(Basis.IDENTITY, p))
			solids.post(p, 0.16, 4.4)

## The stepped pyramid with its stair, and the little house on top.
func _tomb() -> void:
	var c := Vector3(TOMB.x, -1.0, TOMB.y)
	for i in 7:
		var w := 62.0 - i * 8.0
		var y := i * 5.0
		_box(_part(c), Transform3D(Basis.IDENTITY, c + Vector3(0, y, 0)), Vector3(w, 5.0, w), pale * (0.92 + 0.03 * (i % 2)), [CARVED if i % 2 else STONE, STONE, STONE, STONE], STONE)
		solids.add(c + Vector3(0, y + 2.5, 0), Vector3(w, 5.0, w))
	var n := 68 # two stairs, left and right of the door of the tomb
	for q in [-1.0, 1.0]:
		for i in n:
			var y := (i + 1) * 34.0 / n
			var z := 31.0 + 4.0 - (i + 1) * 28.0 / n
			var p := Vector3(4.8 * q, 0, TOMB.y + z)
			var under := maxf(-1.0, y - 5.6)
			_box(_part(c), Transform3D(Basis.IDENTITY, Vector3(p.x, under, p.z)), Vector3(3.8, y - under, 28.0 / n + 0.01), pale, [STONE, -1.0, -1.0, -1.0], STONE)
			solids.add(Vector3(p.x, y - 0.5, p.z), Vector3(3.8, 1.0, 28.0 / n + 0.02))
		for e in [-2.2, 2.2]:
			for i in 7:
				var y := i * 5.0 - 1.0
				var z := 31.0 + 4.0 - (i * 5.0) * 28.0 / 34.0
				_plain(_part(c), Transform3D(Basis.IDENTITY, Vector3(4.8 * q + e, y, TOMB.y + z - 2.4)), Vector3(0.7, 5.8, 4.6), pale * 0.9)
				solids.add(Vector3(4.8 * q + e, y + 2.9, TOMB.y + z - 2.4), Vector3(0.7, 5.8, 4.6))
	var t := c + Vector3(0, 35.0, 0)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_pillar(t + Vector3(4.6 * x, 0, -2.4 + 3.4 * z), 0.6, 5.0)
	_plain(_part(c), Transform3D(Basis.IDENTITY, t + Vector3(0, 5.0, -2.4)), Vector3(12.4, 1.0, 9), pale)
	solids.add(t + Vector3(0, 5.5, -2.4), Vector3(12.4, 1.0, 9))
	_turn(_part(c), t + Vector3(0, 6.0, -2.4), [Vector2(4.4, 0), Vector2(0.01, 4.6)], 4, Color(1.0, 0.62, 0.20), LIGHT)

func _ruins() -> void:
	for q in [[74.0, -12.0], [-70.0, -22.0], [62.0, 52.0]]: # a ring of pillars round every obelisk
		for i in 8:
			var a := TAU * (i + 0.5) / 8
			var p := on(q[0] + sin(a) * 10.5, q[1] + cos(a) * 10.5)
			if _off(Vector2(p.x, p.z), Vector2(q[0], q[1]), Vector2.ZERO) > 3.4 or i % 2:
				_pillar(p, 0.85, 7.0, i % 3 != 0)
	# the head of a giant, sunk to the chin
	var h := on(-30, 82) - Vector3(0, 1.6, 0)
	var m := _part(h)
	var xf := _spin(h, 0.7) * Transform3D(Basis(Vector3(0, 0, 1), 0.20), Vector3.ZERO)
	_plain(m, xf, Vector3(6.0, 8.4, 6.2), pale * 0.95)
	_plain(m, xf.translated_local(Vector3(0, 8.0, -0.2)), Vector3(7.6, 1.5, 7.4), pale * 0.9)
	_plain(m, xf.translated_local(Vector3(0, 9.5, -0.2)), Vector3(5.4, 1.4, 5.4), pale * 0.86)
	_box(m, xf.translated_local(Vector3(0, 9.4, 3.0)), Vector3(1.3, 2.6, 1.3), Color(0.10, 0.42, 0.50), [WOOD, WOOD, WOOD, WOOD], WOOD)
	for q in [-1.0, 1.0]:
		_plain(m, xf.translated_local(Vector3(3.7 * q, 0, -0.6)), Vector3(1.6, 8.6, 4.6), pale * 0.86)
		_plain(m, xf.translated_local(Vector3(1.45 * q, 6.0, 3.05)), Vector3(1.9, 0.5, 0.7), pale)
		_plain(m, xf.translated_local(Vector3(1.45 * q, 5.0, 3.0)), Vector3(1.5, 0.62, 0.34), pale * 0.45)
	_plain(m, xf.translated_local(Vector3(0, 3.6, 3.1)), Vector3(1.1, 2.6, 1.4), pale)
	_plain(m, xf.translated_local(Vector3(0, 2.4, 3.05)), Vector3(2.4, 0.6, 0.6), pale * 0.85)
	solids.add(h + Vector3(0, 5, 0), Vector3(8.6, 11.5, 7.2), 0.7)
	for q in [[40, 78, 0.4], [92, 20, 1.2], [-92, 34, 2.0], [40, -62, 0.7], [-44, -70, 0.2], [96, -56, 1.0], [-100, -60, 0.4], [30, 60, 1.5]]: # lonely corners of houses
		var p := on(q[0], q[1]) - Vector3(0, 1.0, 0)
		_slab(p, Vector3(9, 4.2, 1.2), Color(0.95, 0.92, 0.9), STONE, q[2])
		_slab(p + Basis(Vector3.UP, q[2]) * Vector3(-4.0, 0, 3.4), Vector3(1.2, 6.4, 6), Color(0.95, 0.92, 0.9), CARVED, q[2])
		_pillar(on(q[0] + 6, q[1] + 6), 0.7, 6, true)

func _colossus(p: Vector3, yaw: float) -> void:
	var m := _part(p)
	var xf := _spin(p, yaw)
	var c := pale * 0.95
	var teal := Color(0.08, 0.36, 0.44)
	var gold := Color(0.86, 0.56, 0.16)
	_box(m, xf, Vector3(11, 1.6, 13), pale * 0.85, [CARVED, CARVED, CARVED, CARVED], STONE)
	_box(m, xf.translated_local(Vector3(0, 1.6, -2.4)), Vector3(9.4, 6.4, 7.0), pale * 0.9, [CARVED, CARVED, CARVED, CARVED], STONE)
	_plain(m, xf.translated_local(Vector3(0, 8.0, -5.2)), Vector3(9.4, 7.0, 1.4), pale * 0.9, CARVED)
	for q in [-1.0, 1.0]:
		_plain(m, xf.translated_local(Vector3(1.9 * q, 1.6, 3.2)), Vector3(2.2, 7.4, 2.4), c)
		_plain(m, xf.translated_local(Vector3(1.9 * q, 1.6, 4.9)), Vector3(2.0, 0.9, 2.2), c)
		_plain(m, xf.translated_local(Vector3(1.9 * q, 7.4, 0.6)), Vector3(2.4, 2.0, 6.6), c)
		_plain(m, xf.translated_local(Vector3(4.0 * q, 9.6, -0.6)), Vector3(1.5, 1.4, 5.6), c)
		_plain(m, xf.translated_local(Vector3(4.0 * q, 9.8, -3.0)), Vector3(1.7, 6.6, 1.9), c)
		_plain(m, xf.translated_local(Vector3(4.0 * q, 13.0, -3.0)), Vector3(1.9, 0.8, 2.1), gold, WOOD)
	_plain(m, xf.translated_local(Vector3(0, 8.4, -2.8)), Vector3(5.6, 8.0, 3.0), c)
	_plain(m, xf.translated_local(Vector3(0, 8.4, 0.2)), Vector3(4.4, 1.0, 3.4), teal, WOOD)
	_plain(m, xf.translated_local(Vector3(0, 14.6, -1.2)), Vector3(5.0, 1.2, 0.5), gold, WOOD)
	_plain(m, xf.translated_local(Vector3(0, 16.4, -2.6)), Vector3(3.0, 3.6, 3.0), c)
	_plain(m, xf.translated_local(Vector3(0, 15.4, -3.1)), Vector3(5.2, 4.8, 2.4), teal, WOOD)
	_plain(m, xf.translated_local(Vector3(0, 19.4, -2.7)), Vector3(4.4, 1.5, 3.6), teal, WOOD)
	_plain(m, xf.translated_local(Vector3(0, 19.5, -0.85)), Vector3(4.5, 0.55, 0.2), gold, WOOD)
	_plain(m, xf.translated_local(Vector3(0, 14.2, -0.9)), Vector3(0.8, 2.2, 0.8), gold, WOOD)
	for q in [-1.0, 1.0]:
		_box(m, xf.translated_local(Vector3(0.72 * q, 18.1, -1.08)), Vector3(0.75, 0.24, 0.1), Color(0.35, 0.95, 1.0), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	solids.add(p + Vector3(0, 5, 0), Vector3(10.4, 10, 13), yaw)
	solids.add(p + Basis(Vector3.UP, yaw) * Vector3(0, 15, -2.8), Vector3(9.6, 11, 4), yaw)

func turf(x: float, z: float) -> float:
	var d := Vector2(x + 58.0, z - 64.0).length()
	return clampf(minf((d - 12.0) * 0.5, (27.0 - d) * 0.22), 0.0, 1.0) * (1.0 - clampf(_path(x, z) * 2.0, 0.0, 1.0))

## Rings of gold turn over the pyramid, stones hang round it, tents stand by the water, kites circle.
func _wonders() -> void:
	var D = load(Decor)
	_meadow({"root": Vector3(0.30, 0.28, 0.10), "tip": Vector3(0.38, 0.54, 0.14), "dry": Vector3(0.80, 0.70, 0.34), "bloom_a": Vector3(1.0, 0.95, 0.85), "bloom_b": Vector3(1.0, 0.48, 0.30), "flowers": 0.16, "tall": 1.15})
	var top_ := Vector3(TOMB.x, 52.0, TOMB.y)
	for i in 3:
		var st := _start()
		var r := 9.0 + i * 5.0
		for k in 40:
			var a := TAU * k / 40
			var glow := k % 5 == 0
			_prim(st, BoxMesh.new(), Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(TAU * r / 40.0 * (1.02 if not glow else 0.7), 0.55, 1.1 + 0.3 * i)), Vector3(sin(a) * r, 0, cos(a) * r)), Color(1.0, 0.80, 0.36, 1.0) if glow else Color(0.80, 0.50, 0.14, 0.12))
		var m := MeshInstance3D.new()
		m.mesh = _end(st)
		m.material_override = prop
		m.position = top_
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		hoops.append(m)
	_ranged(_many(QuadMesh.new(), [Transform3D(Basis.from_scale(Vector3.ONE * 58.0), top_)], halo, Color(1.0, 0.72, 0.30, 0.45)), 0.0, 900.0, false)
	var l := []
	for i in 16:
		var a := TAU * i / 16
		var r := 30.0 + 9.0 * sin(i * 2.3)
		l.append(Transform3D(Basis.from_euler(Vector3(i, i * 1.7, i * 0.6)).scaled(Vector3.ONE * rng.randf_range(1.0, 2.8)), Vector3(TOMB.x + sin(a) * r, 26.0 + 14.0 * sin(i * 1.7) + 8.0, TOMB.y + cos(a) * r)))
	_scenery_of(_boulder(Color(0.62, 0.42, 0.26, 0.0)), l)
	var st := _start() # striped tents
	for q in [[-76.0, 66.0, 0.6], [-70.0, 82.0, 2.2], [-46.0, 82.0, 3.8], [-39.0, 70.0, 4.6]]:
		var p := _spot(q[0], q[1], 2.4)
		for k in 8:
			var a: float = TAU * k / 8 + q[2]
			var b: float = TAU * (k + 1) / 8 + q[2]
			var u := Vector3(sin(a), 0, cos(a))
			var v := Vector3(sin(b), 0, cos(b))
			var c: Color = [Color(0.72, 0.13, 0.10, 0), Color(0.92, 0.82, 0.62, 0)][k % 2] if int(q[2]) % 2 == 0 else [Color(0.08, 0.36, 0.46, 0), Color(0.92, 0.82, 0.62, 0)][k % 2]
			D._tri(st, p + u * 2.5 + Vector3(0, 2.1, 0), p + Vector3(0, 4.3, 0), p + v * 2.5 + Vector3(0, 2.1, 0), Vector3(0, 1, 0) + u, c)
			if k != 0:
				D._tri(st, p + u * 2.2 - Vector3(0, 0.3, 0), p + u * 2.4 + Vector3(0, 2.1, 0), p + v * 2.4 + Vector3(0, 2.1, 0), u + v, c * 0.8)
				D._tri(st, p + u * 2.2 - Vector3(0, 0.3, 0), p + v * 2.4 + Vector3(0, 2.1, 0), p + v * 2.2 - Vector3(0, 0.3, 0), u + v, c * 0.8)
		_cube(st, p + Vector3(0, 4.5, 0), Vector3(0.12, 0.9, 0.12), Color(0.86, 0.56, 0.16, 0.1))
		solids.post(p, 2.3, 3.2)
	var t := MeshInstance3D.new()
	t.mesh = _end(st)
	t.material_override = prop
	t.visibility_range_end = 240.0
	add_child(t)
	_flock(Color(0.20, 0.13, 0.10, 0), 9, Vector3(0, 58, -40), 46.0, 2.2)

func _oasis() -> void:
	for i in 24:
		var a := TAU * i / 24 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(15.0, 23.0)
		var x := -58 + sin(a) * r
		var z := 64 + cos(a) * r
		if _off(Vector2(x, z), Vector2(0, 58), Vector2(-58, 58)) < 3.6 or _off(Vector2(x, z), Vector2(-58, 58), Vector2(-70, -22)) < 3.6:
			continue
		var p := on(x, z)
		if solids.blocked(p.x, p.y, p.z, 1.0):
			continue
		var s := rng.randf_range(0.8, 1.35)
		palms.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p), Color.WHITE])
		solids.post(p, 0.35 * s, 7.0 * s)
	for q in [[12, 74], [16, 40], [-38, 42], [34, -44], [-36, -48], [60, 30], [-40, 30]]:
		var p := _spot(q[0] + 14.0, q[1], 1.2)
		if _on_road(p.x, p.z, 1.5):
			continue
		palms.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Color.WHITE])
		solids.post(p, 0.35, 7.0)
	for p in _scatter(90, 30, 128, 2.0, 1.6):
		var s := rng.randf_range(0.5, 1.9) * (1.7 if rng.randf() < 0.12 else 1.0)
		rocks.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.1), s)), p - Vector3(0, 0.25 * s, 0)), Color.WHITE])
		solids.post(p - Vector3(0, 1, 0), 0.95 * s, 1.0 + 0.8 * s)

func tick(dt: float) -> void:
	super.tick(dt)
	for i in hoops.size():
		hoops[i].basis = Basis(Vector3(1, 0, 0), 0.35 * sin(_t * 0.13 + i * 2.0)) * Basis(Vector3.UP, _t * [0.20, -0.14, 0.09][i])

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	mat.set_shader_parameter("bright", 1.4)
	_earth(noise)
	land.set_shader_parameter("one", Vector3(0.60, 0.37, 0.19))
	land.set_shader_parameter("two", Vector3(0.78, 0.52, 0.29))
	land.set_shader_parameter("path", Vector3(0.42, 0.30, 0.20))
	land.set_shader_parameter("ripple", 1.0)
	land.set_shader_parameter("paved", 0.8)
	await get_tree().process_frame
	for k in hard:
		_commit(hard[k], mat, true)
		await get_tree().process_frame
	hard.clear()
	_light_lamps(_torch_mesh(), Vector3(0, 4.35, 0), 4.4, Color(1.0, 0.58, 0.24, 0.45))
	_hang_doors(Color(0.30, 0.21, 0.13, 0.0))
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://shaders/world/sway.gdshader")
	leaf.set_shader_parameter("wind", 0.22)
	_sow(_palm(), palms, leaf, 230.0, true)
	_sow(_boulder(Color(0.46, 0.29, 0.18, 0.0)), rocks, leaf, 170.0, true)
	var reed := []
	for i in 130:
		var a := rng.randf() * TAU
		var r := rng.randf_range(10.6, 14.0)
		var p := on(-58 + sin(a) * r, 64 + cos(a) * r)
		reed.append([Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), p), Color(1, 1, 1)])
	_sow(_reed(), reed, leaf, 90.0)
	_pool(noise)
	_flags()
	for i in roots_at.size():
		_seal(i, _obelisk(), 10.6, 0.7)
	_curtain(noise)
	_far()
	_wonders()
	_air(60, Color(1.0, 0.78, 0.50, 0.35), 0.20, Vector3(2.6, 0.1, 1.0), 2.4, 4.0)

static func _palm() -> Mesh:
	var st := _start()
	var prev := Vector3.ZERO
	for i in 6:
		var u := (i + 1) / 6.0
		var p := Vector3(u * u * 1.3, u * 7.2, 0)
		var c := CylinderMesh.new()
		c.radial_segments = 6
		c.rings = 0
		c.cap_top = false
		c.cap_bottom = false
		c.top_radius = lerpf(0.30, 0.17, u)
		c.bottom_radius = lerpf(0.38, 0.22, u)
		c.height = prev.distance_to(p) + 0.05
		var y := (p - prev).normalized()
		var x := y.cross(Vector3(0, 0, 1)).normalized()
		_prim(st, c, Transform3D(Basis(x, y, x.cross(y)), (p + prev) * 0.5), Color(0.26, 0.17, 0.10, 0.0))
		prev = p
	for i in 11:
		var a := TAU * i / 11 + 0.2 * (i % 2)
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(cos(a), 0, -sin(a))
		var rise := 0.9 if i % 2 else 0.2
		var last := [prev, prev]
		for k in 4:
			var t := (k + 1) / 4.0
			var mid := prev + u * (3.4 * t) + Vector3(0, rise * sin(t * PI * 0.8) + 0.5 * t - 2.4 * t * t, 0)
			var w: float = [0.42, 0.50, 0.36, 0.02][k]
			var now := [mid - v * w - Vector3(0, w * 0.5, 0), mid + v * w - Vector3(0, w * 0.5, 0)]
			for q in [last[0], now[0], now[1], last[0], now[1], last[1]]:
				st.set_color(Color(0.13, 0.24, 0.06, 0.0).lerp(Color(0.34, 0.40, 0.10, 0.0), t))
				st.set_uv(Vector2(0, 0.4 + t))
				st.set_normal((Vector3.UP + u * 0.5).normalized())
				st.add_vertex(q)
			last = now
	return _end(st)

static func _boulder(c: Color) -> Mesh:
	var st := _start()
	var s := SphereMesh.new()
	s.radial_segments = 7
	s.rings = 3
	var a := s.get_mesh_arrays()
	var v := []
	for i in a[Mesh.ARRAY_INDEX]:
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i] * 2.0
		v.append(p * (1.0 + 0.20 * sin(p.x * 5.0 + p.y * 3.0) + 0.14 * sin(p.z * 7.0 + p.y * 2.0)))
	for i in range(0, v.size(), 3):
		var n: Vector3 = (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		for k in 3:
			st.set_color(Color(c.r, c.g, c.b, c.a) * (0.9 + 0.2 * fposmod(i * 0.37, 1.0)))
			st.set_uv(Vector2.ZERO)
			st.set_normal(n)
			st.add_vertex(v[i + k])
	return _end(st)

static func _reed() -> Mesh:
	var st := _start()
	for i in 5:
		var o := Vector3(sin(i * 2.4) * 0.3, 0, cos(i * 2.4) * 0.3)
		var h := 1.2 + 0.5 * sin(i * 1.7)
		for q in [Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0), Vector3(0.12 * sin(i * 3.0), h, 0.1)]:
			st.set_color(Color(0.16, 0.24, 0.07, 0.0) * (0.6 + 0.5 * q.y))
			st.set_uv(Vector2(0, q.y))
			st.set_normal(Vector3(0, 0.6, 0.8))
			st.add_vertex(o + q)
	return _end(st)

func _pool(noise: Texture2D) -> void:
	var m := MeshInstance3D.new()
	var c := PlaneMesh.new()
	c.size = Vector2(24, 24)
	m.mesh = c
	var w := ShaderMaterial.new()
	w.shader = load("res://shaders/world/pool.gdshader")
	w.set_shader_parameter("noise", noise)
	m.material_override = w
	m.position = Vector3(-58, height(-58, 64) + 0.10, 64)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _flags() -> void:
	for b in banners:
		var st := _start()
		for k in 8:
			var y0 := -k * 1.3
			var y1 := -(k + 1) * 1.3
			for q in [Vector3(0, y0, 0), Vector3(2.2, y0, 0), Vector3(2.2, y1, 0), Vector3(0, y0, 0), Vector3(2.2, y1, 0), Vector3(0, y1, 0)]:
				st.set_color(Color((b[1] as Color) * (1.0 if k % 4 else 0.55), 0.0))
				st.set_uv(Vector2(0, -q.y / 6.0))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(q)
		var l := ShaderMaterial.new()
		l.shader = load("res://shaders/world/sway.gdshader")
		l.set_shader_parameter("wind", 0.5)
		l.set_shader_parameter("slow", 2.2)
		add_child(_many(_end(st), [[Transform3D(Basis.IDENTITY, b[0]), Color.WHITE]], l))

func _obelisk() -> Node3D:
	var o := Node3D.new()
	var m := _lists()
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0)), Vector3(4.2, 1.2, 4.2), pale * 0.9)
	_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), Vector3(3.0, 0.6, 3.0), pale)
	_turn(m, Vector3(0, 1.2, 0), [Vector2(1.45, 0), Vector2(0.95, 7.6), Vector2(0.01, 8.2)], 4, Color(0.42, 0.36, 0.34), CARVED)
	for i in 4: # claws that hold the little sun
		var a := TAU * i / 4
		_box(m, _spin(Vector3(sin(a) * 0.9, 8.4, cos(a) * 0.9), a) * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO), Vector3(0.2, 2.0, 0.2), Color(0.70, 0.46, 0.14), [WOOD, WOOD, WOOD, WOOD], WOOD)
	_commit(m, mat, true).reparent(o, false)
	return o

## Table mountains in the haze.
func _far() -> void:
	var m := _lists()
	for i in 22:
		var a := rng.randf() * TAU
		var r := rng.randf_range(300, 620)
		var w := rng.randf_range(30, 85)
		var h := rng.randf_range(24, 85)
		_turn(m, Vector3(sin(a) * r, -4, cos(a) * r), [Vector2(w * 1.5, 0), Vector2(w * 1.12, h * 0.45), Vector2(w, h * 0.5), Vector2(w * 0.92, h), Vector2(0.01, h * 1.02)], 9, Color(0.62, 0.40, 0.30), BARE)
	_commit(m, mat, false)
	var far := PlaneMesh.new()
	far.size = Vector2(1700, 1700)
	var g := MeshInstance3D.new()
	g.mesh = far
	g.material_override = land
	g.position.y = -5.0
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
