extends "res://scripts/world/map_stone.gd"
## Dungeon 1: a fairy-tale city above the clouds, held fast by cursed thorns.
## Three thorn roots keep a veil before the great hall; cut all three and the way to the queen is open.
signal roots_cleared
const WALL := 108.0
const TOP := 90.0
const GATE := Vector3(0, 0, 99)
const GATE_SCALE := 0.34
const GATE_CALM := true
const HALL := Vector3(0, 0, -50)
const BOSS := Vector3(0, 0, -16)
## the round squares of the city: x, z, radius
const SQ := [Vector3(40, 38, 24), Vector3(-66, 6, 11), Vector3(30, -62, 12), Vector3(-34, 66, 12)]
const ROOTS := [Vector3(40, 0, 38), Vector3(-66, 0, 6), Vector3(-34, 0, 66)]
const PLASTER := [Color(0.66, 0.58, 0.45), Color(0.62, 0.50, 0.38), Color(0.66, 0.64, 0.60), Color(0.48, 0.58, 0.62), Color(0.68, 0.52, 0.46)]
const TILES := [Color(0.62, 0.17, 0.10), Color(0.14, 0.30, 0.48), Color(0.66, 0.30, 0.12), Color(0.12, 0.38, 0.38), Color(0.58, 0.13, 0.16)]

var roses: Array = []
var vines: Array = [] # [points, thickness]
var root_node: Array = [] # [node, solid, alive]
var veil := ShaderMaterial.new()
var veil_mesh: MeshInstance3D
var veil_walls: Array = []
var veil_k := 1.0
var petals := GPUParticles3D.new()
var clouds: MultiMeshInstance3D
var heart: Array = []
var finds: Array = []
var shrubs: Array = []
var stones: Array = []

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 11
	_town()
	_wall()
	_hall()
	_fountain()
	_market()
	_door(Vector3(14.06, 4.4, -47), PI / 2, "vault", Color(1.0, 0.45, 0.70))
	stones = [[_spot(9, 82, 1.5, 1.0), 2.6, "ประตูเมือง"], [_spot(16, 11, 1.5, 1.0), -2.2, "ลานน้ำพุดาบ"], [_spot(-52, -46, 1.5, 1.0), 0.6, "ตรอกหลังหอโดม"]]
	finds = [[_spot(0, -78, 1.1, 1.0), PI, 2]]
	for q in [[58, 46, 0], [-74, 12, 0], [38, -66, 1], [-26, 72, 0], [92, -14, 1], [-64, 78, 0]]:
		finds.append([_spot(q[0], q[1], 1.1, 1.0), rng.randf() * TAU, q[2]])
	_green()
	_vines()
	for p in ROOTS:
		root_node.append([null, solids.post(p, 2.4, 5.0), true])
	# the veil: four walls round the hall, higher than anyone can fly
	for q in [[Vector3(0, 50, -26), Vector3(56, 100, 1.2)], [Vector3(0, 50, -84), Vector3(56, 100, 1.2)], [Vector3(-28, 50, -55), Vector3(1.2, 100, 59)], [Vector3(28, 50, -55), Vector3(1.2, 100, 59)]]:
		veil_walls.append(solids.add(q[0], q[1]))

# ---------------------------------------------------------------- the pieces of the city
func _part(p: Vector3) -> Array:
	var k := int(fposmod(atan2(p.x, p.z), TAU) / TAU * 8.0) % 8
	if Vector2(p.x, p.z).length() < 24.0 or (absf(p.x) < 24.0 and p.z < -24.0 and p.z > -80.0):
		k = 9
	if not hard.has(k):
		hard[k] = _lists()
	return hard[k]

# ---------------------------------------------------------------- the city
func _house(p: Vector3, a: float, w: float, h: float, d: float) -> void:
	var m := _part(p)
	var xf := _spin(p, a)
	var pc: Color = PLASTER[rng.randi() % PLASTER.size()] * rng.randf_range(0.9, 1.08)
	var tc: Color = TILES[rng.randi() % TILES.size()] * rng.randf_range(0.85, 1.15)
	var low := h * 0.5 + 0.6
	_box(m, xf, Vector3(w + 0.24, 0.9, d + 0.24), pale * 0.72, [STONE, STONE, STONE, STONE], -1.0)
	_box(m, xf, Vector3(w, low, d), pc, [DOOR, BARE, BARE, BARE], -1.0)
	var up := Vector3(0, low, 0)
	_box(m, xf.translated_local(up), Vector3(w + 0.7, h * 0.5, d + 0.7), pc, [UPPER, UPPER, UPPER, UPPER], -1.0)
	var x := w * 0.5 + 0.35
	var z := d * 0.5 + 0.35
	_quad(m, xf * (up + Vector3(-x, 0, -z)), xf * (up + Vector3(-x, 0, z)), xf * (up + Vector3(x, 0, z)), xf * (up + Vector3(x, 0, -z)), Color(0.10, 0.06, 0.05), WOOD)
	var y := low + h * 0.5
	var g := w * 0.62
	var ex := x + 0.65
	var ez := z + 0.6
	var ey := y - 0.65 * g / x
	var top := y + g
	# two slopes, seen from above and from below
	_quad(m, xf * Vector3(ex, ey, ez), xf * Vector3(0, top, ez), xf * Vector3(0, top, -ez), xf * Vector3(ex, ey, -ez), tc, ROOF)
	_quad(m, xf * Vector3(-ex, ey, -ez), xf * Vector3(0, top, -ez), xf * Vector3(0, top, ez), xf * Vector3(-ex, ey, ez), tc, ROOF)
	var under := Color(0.10, 0.06, 0.05)
	_quad(m, xf * Vector3(ex, ey - 0.1, -ez), xf * Vector3(0, top - 0.12, -ez), xf * Vector3(0, top - 0.12, ez), xf * Vector3(ex, ey - 0.1, ez), under, WOOD)
	_quad(m, xf * Vector3(-ex, ey - 0.1, ez), xf * Vector3(0, top - 0.12, ez), xf * Vector3(0, top - 0.12, -ez), xf * Vector3(-ex, ey - 0.1, -ez), under, WOOD)
	for q in [1.0, -1.0]: # gables
		_quad(m, xf * Vector3(-x * q, y, z * q), xf * Vector3(0, top - 0.1, z * q), xf * Vector3(0, top - 0.1, z * q), xf * Vector3(x * q, y, z * q), pc, BARE)
	_box(m, xf.translated_local(Vector3(w * 0.26, y, -d * 0.2)), Vector3(0.9, g * 0.95 + 0.8, 0.9), pale * 0.6, [STONE, STONE, STONE, STONE], STONE)
	solids.add(p + Vector3(0, y * 0.5, 0), Vector3(w + 0.7, y, d + 0.7), a, g - 0.1)
	for q in [-1.0, 1.0]: # flowers under the windows, shrubs beside the door
		var o := xf.translated_local(Vector3(w * 0.25 * q, low + h * 0.09, z + 0.18))
		_box(m, o, Vector3(1.5, 0.26, 0.34), Color(0.26, 0.14, 0.09), [WOOD, -1.0, WOOD, WOOD], WOOD)
		for k in 5:
			var t := Transform3D(Basis.from_euler(Vector3(0.5 * k, 1.3 * k, 0.4)), Vector3((k - 2) * 0.28, 0.32 + 0.05 * (k % 2), 0.03))
			_box(m, o * t, Vector3(0.24, 0.20, 0.24), [Color(0.95, 0.22, 0.34), Color(1.0, 0.72, 0.28), Color(0.95, 0.60, 0.85), Color(0.98, 0.92, 0.88)][(k + int(w * 10.0)) % 4], [BARE, BARE, BARE, BARE], BARE)
		shrubs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), xf * Vector3((w * 0.5 - 0.4) * q, 0, d * 0.5 + 0.75)))

func _clear(p: Vector3, r: float) -> bool:
	for q in SQ:
		if Vector2(p.x - q.x, p.z - q.y).length() < q.z + r:
			return false
	if minf(absf(p.x), absf(p.z)) < 3.6 + r:
		return false
	return not (p.z < -18 and p.z > -90 and absf(p.x) < 29 + r)

func _town() -> void:
	for row in [[33.0, 1.0], [43.5, -1.0], [61.0, 1.0], [70.0, -1.0], [91.0, -1.0]]:
		var r: float = row[0]
		var n := int(TAU * r / 10.2)
		for j in n:
			var a := TAU * (j + rng.randf_range(-0.12, 0.12)) / n
			var p := Vector3(sin(a) * r, 0, cos(a) * r)
			if not _clear(p, 4.6):
				if _clear(p, 1.5) and rng.randf() < 0.6:
					_tree(p, rng.randf_range(0.8, 1.2))
				continue
			if rng.randf() < 0.13:
				for q in 3:
					_tree(p + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)), rng.randf_range(0.8, 1.35))
				continue
			_house(p, a + (PI if row[1] > 0.0 else 0.0), rng.randf_range(5.0, 6.8), rng.randf_range(5.4, 8.2), rng.randf_range(6.0, 7.6))

func _wall() -> void:
	var n := 56
	for j in n:
		var a := TAU * (j + 0.5) / n
		if absf(wrapf(a, -PI, PI)) < 0.09:
			continue
		var p := Vector3(sin(a) * WALL, 0, cos(a) * WALL)
		var m := _part(p)
		_plain(m, _spin(p, a), Vector3(12.3, 8.2, 2.6), pale * 0.8)
		for q in 4:
			_plain(m, _spin(p, a).translated_local(Vector3((q - 1.5) * 3.0, 8.2, 0.9)), Vector3(1.5, 1.4, 0.8), pale * 0.8)
		solids.add(p + Vector3(0, 4.1, 0), Vector3(12.3, 8.2, 2.6), a)
		if j % 7 == 3:
			var b := a + PI / n
			_tower(Vector3(sin(b) * WALL, 0, cos(b) * WALL), 4.0, 17, 12)
	for q in [-1.0, 1.0]:
		_tower(Vector3(9.6 * q, 0, WALL), 4.6, 23, 15, 12)
	var g := _part(Vector3(0, 0, WALL))
	_plain(g, Transform3D(Basis.IDENTITY, Vector3(0, 11.5, WALL)), Vector3(13, 5, 4), pale * 0.8)
	_box(g, Transform3D(Basis.IDENTITY, Vector3(0, 0, WALL + 0.6)), Vector3(12, 11.6, 0.6), Color(0.10, 0.06, 0.05), [WOOD, WOOD, WOOD, WOOD], WOOD)
	solids.add(Vector3(0, 8.2, WALL), Vector3(13, 16.5, 3))

func _hall() -> void:
	var m := _part(HALL)
	for i in 8: # low steps, so nobody has to jump
		var s := Vector3(46 - i * 2.0, 0.55, 44 - i * 2.0)
		var p := HALL + Vector3(0, i * 0.55, 0)
		_plain(m, Transform3D(Basis.IDENTITY, p), s, pale)
		solids.add(p + Vector3(0, 0.275 - i * 0.275, 0), Vector3(s.x, (i + 1) * 0.55, s.z))
	var y := 4.4
	var c := HALL + Vector3(0, y, -4)
	_plain(m, Transform3D(Basis.IDENTITY, c), Vector3(28, 14, 22), pale * 0.9)
	solids.add(c + Vector3(0, 7, 0), Vector3(28, 14, 22), 0.0, 5.5)
	for i in 8:
		var p := HALL + Vector3(-12.6 + i * 3.6, y, 11.4)
		_turn(m, p, [Vector2(1.1, 0), Vector2(0.86, 0.5), Vector2(0.74, 11.8), Vector2(1.15, 12.6), Vector2(1.15, 13)], 9, pale)
		solids.post(p, 0.85, 13)
	_plain(m, Transform3D(Basis.IDENTITY, HALL + Vector3(0, y + 13, 1.5)), Vector3(31, 1.8, 23), pale)
	solids.add(HALL + Vector3(0, y + 13.9, 1.5), Vector3(31, 1.8, 23), 0.0, 6.4)
	var f := HALL + Vector3(0, y + 14.8, 0)
	_quad(m, f + Vector3(-15.5, 0, 12.6), f + Vector3(0, 6.4, 12.6), f + Vector3(0, 6.4, 12.6), f + Vector3(15.5, 0, 12.6), pale * 0.9, STONE)
	_quad(m, f + Vector3(16.6, -0.4, 13.4), f + Vector3(0, 6.6, 13.4), f + Vector3(0, 6.6, -16), f + Vector3(16.6, -0.4, -16), slate, ROOF)
	_quad(m, f + Vector3(-16.6, -0.4, -16), f + Vector3(0, 6.6, -16), f + Vector3(0, 6.6, 13.4), f + Vector3(-16.6, -0.4, 13.4), slate, ROOF)
	for q in [-1.0, 1.0]:
		_tower(HALL + Vector3(18.8 * q, 0, -8), 4.2, 34, 18, 12)
	var o := HALL + Vector3(0, y + 14, -11)
	_turn(m, o, [Vector2(9.0, 0), Vector2(9.0, 9), Vector2(9.9, 9.6), Vector2(9.9, 10.4)], 18, pale)
	_turn(m, o + Vector3(0, 10.3, 0), [Vector2(9.6, 0), Vector2(9.0, 3.4), Vector2(7.0, 6.8), Vector2(3.8, 9.2), Vector2(1.1, 10.2), Vector2(0.9, 12.5), Vector2(1.5, 13), Vector2(0.03, 19)], 18, slate, ROOF)
	solids.post(o, 9.4, 15)
	for i in 9:
		var a := TAU * i / 9
		_box(m, _spin(o + Vector3(sin(a) * 8.9, 2.4, cos(a) * 8.9), a), Vector3(1.3, 4.6, 0.3), Color(1.0, 0.60, 0.30), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	_box(m, Transform3D(Basis.IDENTITY, HALL + Vector3(0, y, 6.9)), Vector3(4.6, 9.0, 0.3), Color(0.95, 0.42, 0.40), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	for x in [-9.0, -5.4, 5.4, 9.0]: # banners
		_box(m, Transform3D(Basis.IDENTITY, HALL + Vector3(x, y + 5.2, 12.7)), Vector3(1.7, 7.4, 0.08), Color(0.05, 0.10, 0.30), [WOOD, WOOD, -1.0, -1.0], -1.0)

func _fountain() -> void:
	var m := _part(Vector3.ZERO)
	_turn(m, Vector3.ZERO, [Vector2(8.4, 0), Vector2(8.4, 1.3), Vector2(7.6, 1.3), Vector2(7.6, 0.8)], 24, pale)
	_turn(m, Vector3.ZERO, [Vector2(3.2, 0), Vector2(1.5, 1.6), Vector2(1.2, 4.0), Vector2(3.0, 5.0), Vector2(3.1, 5.4), Vector2(0.4, 5.3)], 14, pale)
	solids.post(Vector3.ZERO, 8.4, 1.3)
	solids.post(Vector3.ZERO, 2.4, 5.4)
	var b := Transform3D(Basis.IDENTITY, Vector3(0, 5.3, 0))
	_plain(m, b, Vector3(3.6, 0.5, 0.7), Color(0.70, 0.42, 0.18), WOOD)
	for q in [1.0, -1.0]: # the blade, two bright faces
		_quad(m, Vector3(-0.9 * q, 5.8, 0.12 * q), Vector3(-0.7 * q, 15.4, 0.1 * q), Vector3(0.7 * q, 15.4, 0.1 * q), Vector3(0.9 * q, 5.8, 0.12 * q), Color(0.42, 0.62, 0.95), LIGHT)
		_quad(m, Vector3(-0.7 * q, 15.4, 0.1 * q), Vector3(0, 17.4, 0), Vector3(0, 17.4, 0), Vector3(0.7 * q, 15.4, 0.1 * q), Color(0.42, 0.62, 0.95), LIGHT)

func _market() -> void:
	var cl := [Color(0.62, 0.08, 0.10), Color(0.12, 0.22, 0.50), Color(0.70, 0.40, 0.12), Color(0.45, 0.14, 0.42)]
	for q in SQ.slice(1):
		for i in 7:
			var a := TAU * i / 7 + 0.3
			var p := Vector3(q.x + sin(a) * (q.z - 2.6), 0, q.y + cos(a) * (q.z - 2.6))
			var m := _part(p)
			var xf := _spin(p, a + PI)
			for x in [-1.5, 1.5]:
				_box(m, xf.translated_local(Vector3(x, 0, 1.0)), Vector3(0.16, 2.7, 0.16), Color(0.14, 0.08, 0.06), [WOOD, WOOD, WOOD, WOOD], -1.0)
				_box(m, xf.translated_local(Vector3(x, 0, -1.0)), Vector3(0.16, 3.2, 0.16), Color(0.14, 0.08, 0.06), [WOOD, WOOD, WOOD, WOOD], -1.0)
			_quad(m, xf * Vector3(-1.9, 2.6, 1.7), xf * Vector3(-1.9, 3.3, -1.4), xf * Vector3(1.9, 3.3, -1.4), xf * Vector3(1.9, 2.6, 1.7), cl[i % 4], WOOD)
			_quad(m, xf * Vector3(1.9, 2.55, 1.7), xf * Vector3(1.9, 3.25, -1.4), xf * Vector3(-1.9, 3.25, -1.4), xf * Vector3(-1.9, 2.55, 1.7), cl[i % 4] * 0.5, WOOD)
			_plain(m, xf.translated_local(Vector3(0, 0, 0.5)), Vector3(3.0, 1.1, 0.9), Color(0.16, 0.09, 0.06), WOOD)
			solids.add(p + Basis(Vector3.UP, a + PI) * Vector3(0, 0.55, 0.5), Vector3(3.0, 1.1, 0.9), a + PI)
	for i in 26:
		var a := TAU * (i + 0.5) / 26
		var p := Vector3(sin(a) * 23.6, 0, cos(a) * 23.6)
		if minf(absf(p.x), absf(p.z)) < 4.6:
			continue
		_put(lamps, p, Transform3D(Basis.IDENTITY, p))
		solids.post(p, 0.16, 4.4)

func _green() -> void:
	for i in 260:
		var a := rng.randf() * TAU
		var r := rng.randf_range(26, 104)
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		if _clear(p, 1.0) and (absf(r - 84.5) < 2.0 or absf(r - 74.5) < 1.0 or absf(r - 97) < 1.5 or absf(r - 27) < 1.5):
			_tree(p, rng.randf_range(0.7, 1.15))

# ---------------------------------------------------------------- the curse
func _vine(pts: Array, r: float, solid := true) -> void:
	vines.append([pts, r])
	for i in pts.size():
		var u := float(i) / (pts.size() - 1)
		var t := lerpf(r, r * 0.18, u)
		var p: Vector3 = pts[i]
		if solid and t > 0.3 and p.y + t > 0.2:
			solids.post(p - Vector3(0, t, 0), t * 0.95, t * 2.0)
		if i % 3 == 1 and i < pts.size() - 1 and p.y > 0.4:
			roses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * clampf(r * 1.1, 0.7, 2.1) * rng.randf_range(0.7, 1.15)), p + Vector3(0, t * 0.9, 0)))

func _vines() -> void:
	for q in [-1.0, 1.0]: # round the towers of the hall
		var pts := []
		for i in 30:
			var u := i / 29.0
			var a: float = u * TAU * 2.4 * q + 1.0
			pts.append(HALL + Vector3(18.8 * q + sin(a) * lerpf(6.6, 4.8, u), -0.5 + u * 40.0, -8 + cos(a) * lerpf(6.6, 4.8, u)))
		_vine(pts, 1.3, false)
	for q in [[0.55, 104.0, 62.0, 30.0], [-0.75, 106.0, 56.0, 34.0], [-2.1, 104.0, 50.0, 30.0], [2.0, 106.0, 58.0, 32.0], [-0.24, 100.0, 66.0, 17.0], [1.25, 104.0, 74.0, 24.0], [-1.45, 105.0, 74.0, 26.0], [2.75, 106.0, 90.0, 26.0]]:
		var pts := []
		for i in 24: # arches that break over the wall into the streets
			var u := i / 23.0
			var a: float = q[0] + u * 0.42 + sin(u * 7.0) * 0.03
			var r := lerpf(q[1] + 6.0, q[2], u)
			pts.append(Vector3(sin(a) * r, sin(u * PI * 0.94) * q[3] - 1.5 + sin(u * 11.0) * 1.2, cos(a) * r))
		_vine(pts, 2.0)
	for w in [[Vector3(-7.5, -1, 33), Vector3(7, -1, 29), 11.0, 0.7], [Vector3(7.5, -1, 62), Vector3(-7, -1, 57), 12.0, 0.7], [Vector3(-33, -1, 5), Vector3(-29, -1, -5), 9.0, 0.6], [Vector3(-20, -1, -20), Vector3(-9, 12, -28), 12.0, 1.2], [Vector3(20, -1, -20), Vector3(9, 12, -28), 12.0, 1.2]]:
		var pts := []
		for i in 18:
			var u := i / 17.0
			pts.append((w[0] as Vector3).lerp(w[1], u) + Vector3(sin(u * 9.0) * 0.6, sin(u * PI) * w[2], cos(u * 8.0) * 0.6))
		_vine(pts, w[3])

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	thorn.albedo_color = Color(0.095, 0.050, 0.105)
	thorn.roughness = 0.6
	_earth(noise)
	await get_tree().process_frame
	for k in hard:
		_commit(hard[k], mat, true)
		await get_tree().process_frame
	hard.clear()
	for v in vines:
		_stem(v[0], v[1])
	vines.clear()
	await get_tree().process_frame
	_grow(Color(0.20, 0.13, 0.12, 0), Color(0.62, 0.22, 0.36, 0), Color(1.0, 0.66, 0.74, 0))
	_meadow({"root": Vector3(0.085, 0.165, 0.040), "tip": Vector3(0.36, 0.56, 0.13), "dry": Vector3(0.70, 0.66, 0.26), "bloom_a": Vector3(1.0, 0.95, 0.90), "bloom_b": Vector3(1.0, 0.42, 0.62), "flowers": 0.22})
	_light_lamps(_torch_mesh(), Vector3(0, 4.35, 0), 4.0, Color(1.0, 0.60, 0.34, 0.42))
	var by := {}
	for x in roses:
		_put(by, x.origin, x)
	for k in by:
		_ranged(_many(_rose_mesh(), by[k]), 0.0, 210.0, false)
	await get_tree().process_frame
	for i in ROOTS.size():
		_root(i)
	_veil(noise)
	_hang_doors(Color(0.42, 0.34, 0.38, 0.0))
	_sky_things()
	_wonders()

func _earth(noise: Texture2D) -> void:
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/world/tale_ground.gdshader")
	gm.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	gm.set_shader_parameter("noise", noise)
	gm.set_shader_parameter("squares", PackedVector3Array(SQ))
	var fn := FastNoiseLite.new()
	fn.seed = 5
	fn.frequency = 0.02
	var rows := [[0.01, 0.0], [60.0, 0.0], [114.0, 0.0], [118.0, -0.6], [121.0, -8.0], [112.0, -26.0], [84.0, -52.0], [40.0, -88.0], [5.0, -112.0]]
	_ring(rows, 72, gm, func(i: int, u: Vector3, p: Vector3) -> Vector3:
		return p if i < 4 else p + u * (fn.get_noise_3d(p.x * 1.2, p.y * 0.5, p.z * 1.2) * 32.0))
	var mm := StandardMaterial3D.new()
	mm.vertex_color_use_as_albedo = true
	mm.roughness = 1.0
	var ridge := FastNoiseLite.new()
	ridge.seed = 12
	ridge.frequency = 0.0042
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 3
	var far := []
	for r in 10:
		far.append([430.0 + r * 50.0, -95.0])
	var m := _ring(far, 110, mm, func(i: int, u: Vector3, p: Vector3) -> Vector3:
		var e := sin(PI * clampf(i / 8.5, 0.0, 1.0))
		return p + Vector3(0, e * (70.0 + 170.0 * maxf(0.0, ridge.get_noise_2d(p.x, p.z) * 0.5 + 0.5)) * (0.75 + 0.4 * sin(atan2(u.x, u.z) * 3.0 + 1.0)), 0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _rose_mesh() -> Mesh:
	var st := _start()
	for ring in [[6, 0.52, 0.18, 0.55, Color(0.20, 0.022, 0.062, 1)], [5, 0.34, 0.32, 0.42, Color(0.27, 0.040, 0.095, 1)], [3, 0.16, 0.42, 0.30, Color(0.33, 0.085, 0.14, 1)]]:
		for i in ring[0]:
			var a: float = TAU * i / ring[0]
			var u := Vector3(sin(a), 0, cos(a))
			var v := Vector3(cos(a), 0, -sin(a))
			var o: Vector3 = Vector3(0, ring[2] * 0.4, 0)
			var tip: Vector3 = u * ring[1] * 1.5 + Vector3(0, ring[2] + ring[3] * 0.55, 0)
			for q in [o, tip + v * ring[1] * 0.75, tip - v * ring[1] * 0.75, o, tip - v * ring[1] * 0.75, tip + v * ring[1] * 0.75]:
				st.set_color(ring[4])
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3.UP)
				st.add_vertex(q)
	return _end(st)

func _veil(noise: Texture2D) -> void:
	veil.shader = load("res://shaders/world/veil.gdshader")
	veil.set_shader_parameter("noise", noise)
	var m := _lists()
	_box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0, -55)), Vector3(56, 60, 58), Color.WHITE, [STONE, STONE, STONE, STONE], -1.0)
	veil_mesh = _commit(m, veil, false)

func _root(i: int) -> void:
	var o := Node3D.new()
	add_child(o)
	o.position = ROOTS[i]
	for q in 7:
		var a := TAU * q / 7
		var pts := []
		for j in 11:
			var u := j / 10.0
			var r := lerpf(5.0, 0.5, pow(u, 0.7))
			pts.append(Vector3(sin(a + u * 2.6) * r, -0.5 + sin(u * 2.0) * 5.2, cos(a + u * 2.6) * r))
		_stem(pts, 0.62, o)
	var ball := SphereMesh.new()
	ball.radius = 1.5
	ball.height = 3.0
	ball.radial_segments = 12
	ball.rings = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.02, 0.10)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.10, 0.36)
	var b := MeshInstance3D.new()
	b.mesh = ball
	b.material_override = m
	b.position.y = 2.7
	o.add_child(b)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.18, 0.45)
	l.omni_range = 13.0
	l.position.y = 4.0
	o.add_child(l)
	heart.append([m, l, b])
	root_node[i][0] = o
	if not root_node[i][2]:
		o.visible = false

func _sky_things() -> void:
	var l := []
	for i in 54:
		var a := rng.randf() * TAU
		var r := rng.randf_range(190, 560)
		var s := rng.randf_range(110, 210)
		l.append([Vector3(sin(a) * r, rng.randf_range(-70, -40), cos(a) * r), s, Color(0.80, 0.36, 0.44, 0.75).lerp(Color(0.34, 0.20, 0.48, 0.9), rng.randf())])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(l[i][1], l[i][1] * 0.42, 1)), l[i][0]))
		mm.set_instance_color(i, l[i][2])
	clouds = MultiMeshInstance3D.new()
	clouds.multimesh = mm
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/world/cloud.gdshader")
	cm.set_shader_parameter("puff", load("res://assets/world/puff.png"))
	clouds.material_override = cm
	add_child(clouds)
	petals.amount = 90
	petals.lifetime = 9.0
	petals.preprocess = 8.0
	petals.visibility_aabb = AABB(Vector3(-30, -16, -30), Vector3(60, 34, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 5, 24)
	pm.gravity = Vector3(0.25, -0.35, 0.1)
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.spread = 180.0
	pm.angle_max = 360.0
	pm.angular_velocity_max = 90.0
	pm.scale_min = 0.5
	petals.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.20, 0.13)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.0, 0.50, 0.68)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = sm
	petals.draw_pass_1 = q
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)

## Shrubs in bloom, flags over the streets, islands with waterfalls round the city, and a bow of colours.
func _wonders() -> void:
	var D = load(Decor)
	var by := [{}, {}]
	for i in shrubs.size():
		_put(by[i % 2], shrubs[i].origin, shrubs[i])
	for i in 2:
		var me: Mesh = D.bush(Color(0.07, 0.17, 0.05, 0), Color(0.26, 0.42, 0.11, 0), [Color(0.95, 0.30, 0.45, 0.0), Color(0.98, 0.90, 0.80, 0.0)][i])
		for k in by[i]:
			_ranged(_many(me, by[i][k]), 0.0, 90.0, false)
	var l := [[], []]
	var water := []
	for i in 15:
		var a := TAU * i / 15 + rng.randf_range(-0.12, 0.12)
		var r := rng.randf_range(165, 330)
		var s := rng.randf_range(13, 34)
		var p := Vector3(sin(a) * r, rng.randf_range(6, 118), cos(a) * r)
		l[i % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.95, s)), p))
		if i % 2 == 0:
			var to := Vector3(-sin(a), 0, -cos(a))
			water.append([p + to * s * 0.97, s * 0.34, s * 3.2, a + PI])
	for i in 2:
		_scenery_of(D.isle(5 + i, Color(0.16, 0.34, 0.09), Color(0.40, 0.58, 0.18), Color(0.34, 0.27, 0.34), Color(0.56, 0.46, 0.50), [Color(0.62, 0.22, 0.36, 0), Color(0.10, 0.26, 0.08, 0)][i], [Color(1.0, 0.66, 0.74, 0), Color(0.42, 0.60, 0.20, 0)][i], 6), l[i])
	_cascades(water)
	var bow := MeshInstance3D.new()
	bow.mesh = D.bow(250.0, 34.0)
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/world/rainbow.gdshader")
	bow.material_override = bm
	bow.position = Vector3(-90, -20, -300)
	bow.rotation.y = 0.3
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bow)
	var st := _start() # flags on strings across the four streets
	for q in 4:
		for i in 5:
			var r := 30.0 + i * 13.5
			var b := Basis(Vector3.UP, q * PI / 2)
			if q == 2 and r < 90.0:
				continue
			for k in 13:
				var u := (k + 0.5) / 13.0
				var p := Vector3(lerpf(-6.4, 6.4, u), 6.6 - 1.3 * sin(u * PI), r)
				var c: Color = [Color(0.95, 0.30, 0.36), Color(0.98, 0.78, 0.30), Color(0.30, 0.66, 0.86), Color(0.96, 0.92, 0.88), Color(0.86, 0.46, 0.80)][k % 5]
				for v in [Vector3(-0.30, 0, 0), Vector3(0.30, 0, 0), Vector3(0, -0.72, 0.1), Vector3(0.30, 0, 0), Vector3(-0.30, 0, 0), Vector3(0, -0.72, 0.1)]:
					st.set_color(Color(c.r, c.g, c.b, 0.0))
					st.set_uv(Vector2.ZERO)
					st.set_normal(b * Vector3(0, 0.5, 0.8))
					st.add_vertex(b * (p + v))
			_prim(st, BoxMesh.new(), Transform3D(b * Basis.from_scale(Vector3(13.2, 0.03, 0.03)), b * Vector3(0, 6.1, r)), Color(0.2, 0.14, 0.12, 0.0))
	var fm := MeshInstance3D.new()
	fm.mesh = _end(st)
	fm.material_override = prop
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fm)

# ---------------------------------------------------------------- living in it
func tick(dt: float) -> void:
	_t += dt
	var beat := pow(maxf(0.0, sin(_t * 3.2)), 6.0)
	for h in heart:
		h[0].emission_energy_multiplier = 1.2 + 2.2 * beat
		h[1].light_energy = 2.0 + 2.5 * beat
		h[2].scale = Vector3.ONE * (1.0 + 0.08 * beat)
	for i in root_node.size():
		var n: Node3D = root_node[i][0]
		if n and n.visible and not root_node[i][2]: # a cut root sinks into the ground
			n.position.y -= dt * 3.2
			n.scale *= 1.0 - dt * 0.5
			if n.position.y < -7.0:
				n.visible = false
	if roots_left() == 0 and veil_k > 0.0:
		veil_k = maxf(0.0, veil_k - dt / 2.6)
		veil.set_shader_parameter("k", veil_k)
		if veil_k <= 0.0 and veil_mesh:
			veil_mesh.visible = false

## The same edges as the painted ground: no grass on streets, squares and water.
func turf(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	if r > 105.0 or r < 25.0:
		return 0.0
	var e := minf(minf(absf(x), absf(z)) - 4.4, minf(absf(r - 52.0) - 3.4, minf(absf(r - 79.0) - 3.8, absf(r - 101.0) - 3.9)))
	for q in SQ:
		e = minf(e, Vector2(x - q.x, z - q.y).length() - q.z - 0.3)
	return clampf(e * 0.8, 0.0, 1.0)

func focus(p: Vector3, _v: Vector3) -> void:
	petals.global_position = p + Vector3(0, 7, 0)

func set_quality(level: int) -> void:
	super.set_quality(level)
	petals.emitting = level > 0
	petals.visible = level > 0

func roots() -> Array:
	return ROOTS.duplicate()

func root_alive(i: int) -> bool:
	return root_node[i][2]

func roots_left() -> int:
	return root_node.filter(func(q): return q[2]).size()

## The fighting half of the game says when a root has been cut.
func break_root(i: int) -> void:
	if i < 0 or i >= root_node.size() or not root_node[i][2]:
		return
	root_node[i][2] = false
	solids.remove(root_node[i][1])
	if roots_left() == 0:
		for w in veil_walls:
			solids.remove(w)
		roots_cleared.emit()

func boss_pos(_floor := -1) -> Vector3:
	return BOSS

func top() -> float:
	return TOP

func exits() -> Array:
	return [{"pos": GATE, "size": Vector3(5.0, 9.0, 1.6), "to": "metro"}] + doors

func chests() -> Array:
	return finds

func warps() -> Array:
	return stones

func reach() -> float:
	return WALL + 8.0

func chart_ground(p: Vector3) -> Color:
	var r := Vector2(p.x, p.z).length()
	if r > WALL + 4.0:
		return Color(0.20, 0.13, 0.24)
	var d := minf(absf(p.x), absf(p.z))
	if absf(r - 79.0) < 3.0 and d > 5.0:
		return Color(0.12, 0.24, 0.42)
	return Color(0.42, 0.36, 0.38) if d < 4.0 or r < 24.0 or absf(r - 52.0) < 3.0 or absf(r - 101.0) < 3.4 else Color(0.17, 0.24, 0.17)

## Where groups of foes wait, from the gate to the hall.
func camps(_floor := 0) -> Array:
	return [Vector3(0, 0, 58), Vector3(-34, 0, 60), Vector3(40, 0, 45), Vector3(-60, 0, 6), Vector3(52, 0, 0), Vector3(0, 0, 18), Vector3(-20, 0, 0)]

func bound(p: Vector3) -> Vector3:
	var v := Vector2(p.x, p.z).limit_length(WALL + 4.0)
	return Vector3(v.x, p.y, v.y)

func spawn() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 90))
