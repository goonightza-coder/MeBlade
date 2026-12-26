extends "res://scripts/world/map_fair.gd"
## Dungeon: the forest of giants. Trunks as wide as houses under a roof of bright leaves, a village of round huts high up,
## joined by hanging bridges; a stair of mushrooms leads there. Behind the veil stands the heart tree with its shining crown.
const GATE := Vector3(0, 1.5, 112)
const SUN := Vector3(-0.55, 0.95, 0.45)
const HEART := Vector2(0, -74)
const POND := Vector2(56, -2)
const CLIMB := Vector2(-30, 46) # the tree one can walk up
const UP := 11.6 # how high the village hangs
var gold := {} # leaves that shine
var village: Array = [] # [middle, trunk]
var nest := Vector3.ZERO

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + hills.get_noise_2d(x * 1.5 + 80.0, z * 1.5) * 12.0
	var y := 2.6 + hills.get_noise_2d(x, z) * 5.4 + hills.get_noise_2d(x * 3.0 + 40.0, z * 3.0) * 1.0
	y += 11.0 * smoothstep(112.0, 138.0, r)
	return lerpf(y, -8.0, smoothstep(142.0, 156.0, r))

func _brook(x: float, z: float) -> float:
	var p := Vector2(x, z)
	return minf(_off(p, Vector2(14, -66), Vector2(38, -34)), minf(_off(p, Vector2(38, -34), POND), minf(_off(p, POND, Vector2(100, 16)), _off(p, Vector2(100, 16), Vector2(160, 10)))))

func _carve(x: float, z: float, y: float, road: float) -> Vector2:
	var d := _brook(x, z) + hills.get_noise_2d(x * 4.0, z * 4.0) * 2.0
	var bed := lerpf(-1.4, y, maxf(smoothstep(2.6, 7.5, d), road))
	bed = lerpf(-1.8, bed, smoothstep(8.0, 14.5, Vector2(x - POND.x, z - POND.y).length() + hills.get_noise_2d(x * 5.0, z * 5.0) * 2.0))
	return Vector2(bed, road)

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 31
	hills.seed = 4
	hills.frequency = 0.012
	hills.fractal_octaves = 2
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 126.0
	sky_top = 74.0
	ring = 14.0
	hue = Color(0.45, 1.0, 0.62)
	veil_hue = Vector3(0.30, 0.95, 0.60)
	white = Color(0.60, 0.62, 0.56)
	tiles = [Color(0.56, 0.24, 0.10), Color(0.12, 0.36, 0.30), Color(0.58, 0.38, 0.10), Color(0.50, 0.14, 0.16)]
	paths = [[Vector2(0, 118), Vector2(4, 84), 3.6, 1.5, 2.0], [Vector2(4, 84), Vector2(-10, 60), 3.4, 2.0, 2.4], [Vector2(-10, 60), Vector2(0, 26), 3.4, 2.4, 2.0], [Vector2(0, 26), Vector2(0, -16), 3.6, 2.0, 3.0],
		[Vector2(4, 84), Vector2(46, 72), 2.6, 2.0, 2.4], [Vector2(46, 72), Vector2(66, 36), 2.6, 2.4, 3.0], [Vector2(0, 26), Vector2(66, 36), 2.6, 2.0, 3.0], [Vector2(0, 26), Vector2(-42, 12), 2.6, 2.0, 3.0], [Vector2(-42, 12), Vector2(-76, -8), 2.6, 3.0, 4.0],
		[Vector2(66, 36), Vector2(82, -22), 2.6, 3.0, 3.0], [Vector2(82, -22), Vector2(58, -72), 2.6, 3.0, 4.6], [Vector2(-76, -8), Vector2(-62, -58), 2.6, 4.0, 5.0], [Vector2(-10, 60), Vector2(-38, 62), 2.4, 2.4, 2.6]]
	level_ground = [[0, 108, 13, 1.5, 0.8], [66, 36, 11, 3.0, 0.8], [-76, -8, 11, 4.0, 0.8], [58, -72, 11, 4.6, 0.8], [0, 26, 11, 2.0, 0.9], [0, -34, 20, 3.0, 0.9], [-62, -62, 9, 5.0, 0.7], [46, 72, 7, 2.4, 0.8], [HEART.x, HEART.y, 15, 4.0, 0.0], [CLIMB.x, CLIMB.y, 15, 2.4, 0.0]]
	_raise()
	lord = on(0, -34)
	roots_at = [on(66, 36), on(-76, -8), on(58, -72)]
	_giants()
	_village()
	_shrine(on(-62, -68), white, tiles[1], Color(0.45, 1.0, 0.55))
	for q in [[0, 96, 0.0, 9.0, 8.0], [1.5, 70, -0.5, 9.0, 7.5], [0, 4, 0.0, 9.0, 8.0], [-58, 3, 1.1, 7.0, 7.0], [76, 8, 0.2, 7.0, 7.0]]:
		_arch(on(q[0], q[1]), q[2], q[3], q[4], white, Form.PLAIN, 1.1, 1)
	_fence()
	_plan_seals(1.9, 5.0)
	_floor_of_the_wood()
	foes = [on(4, 80), on(-6, 50), on(0, 24), on(44, 68), on(60, 32), on(-42, 12), on(-70, -4), on(80, -18), on(56, -66), on(-62, -58)]
	stones = [[_spot(9, 99, 1.6), 2.6, "ปากทางป่ายักษ์"], [_spot(-9, 26, 1.6), 0.0, "ลานกลางป่า"], [nest + Vector3(0, 0, 7.7), PI / 2, "หมู่บ้านบนยอดไม้"]]
	finds = [[nest + Vector3(6.6, 0, -4.6), -2.2, 2], [_spot(73, 42), -2.4, 0], [_spot(-83, -12), 1.2, 0], [_spot(64, -78), -0.6, 1], [_spot(-70, -54), 0.6, 1], [_spot(100, -50), 0.6, 0], [_spot(-100, 60), 0.6, 0]]

# ---------------------------------------------------------------- the giants
func _giant(x: float, z: float, r: float, h: float, tone := 0) -> void:
	var p := on(x, z)
	var m := _of(stone, p)
	var bark := Color(0.36, 0.25, 0.17) if tone != 2 else Color(0.62, 0.56, 0.46)
	var lean := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * r * 0.45
	var rows := []
	for q in [[-2.5, 1.55], [0.6, 1.34], [3.0, 1.12], [7.5, 1.0], [h * 0.42, 0.90], [h * 0.70, 0.80], [h * 0.92, 0.62], [h * 1.02, 0.3]]:
		var u: float = maxf(q[0], 0.0) / h
		rows.append([q[0], r * q[1], r * q[1] * 0.96, 2.0, u * 0.8, lean.x * u * u, lean.y * u * u])
	Form.loft(m, _at(p, rng.randf() * TAU * 0.0), rows, 14 if r < 9.0 else 22, bark, Form.BARK, false)
	solids.post(p - Vector3(0, 4, 0), r * 1.06, h + 4.0)
	homes.append([x, z, r * 1.6])
	var n := 5 if r < 9.0 else 8
	for i in n: # roots that run out over the ground
		var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / n
		var l := r * rng.randf_range(1.5, 2.3)
		var bend := rng.randf_range(-0.5, 0.5)
		var pts := []
		var size := []
		for k in 6:
			var u := k / 5.0
			var b := a + bend * u * u
			var d := r * 0.85 + l * u
			var g := on(x + sin(b) * d, z + cos(b) * d)
			if k > 1 and _on_road(g.x, g.z, 0.6):
				break
			pts.append(g + Vector3(0, r * 0.66 * pow(1.0 - u, 2.0) - 0.45 * u, 0))
			size.append(Vector2.ONE * lerpf(r * 0.62, r * 0.12, u))
		if pts.size() < 3:
			continue
		Form.sweep(m, pts, size, Vector3(0.1, 1, 0.1), bark, Form.BARK, 6, 2.0)
		for k in range(1, pts.size()):
			solids.post(pts[k] - Vector3(0, 3.0, 0), size[k].x * 0.42, 3.0 + size[k].x * 0.42)
	var top := p + Vector3(lean.x, h, lean.y)
	var crown: Dictionary = gold if tone == 2 else green
	var c: Array = [[Color(0.055, 0.19, 0.055), Color(0.36, 0.56, 0.11)], [Color(0.12, 0.24, 0.05), Color(0.58, 0.62, 0.13)], [Color(0.10, 0.42, 0.34), Color(0.82, 0.95, 0.52)]][tone]
	var big := r * (2.5 if r < 9.0 else 2.6)
	for i in 5: # boughs, each with a cloud of leaves
		var a := TAU * i / 5 + rng.randf() * 0.5
		var out := big * rng.randf_range(0.85, 1.15)
		var e := top + Vector3(sin(a) * out, rng.randf_range(-0.05, 0.12) * h, cos(a) * out)
		Form.sweep(m, [p + Vector3(lean.x * 0.4, h * 0.62, lean.y * 0.4), p.lerp(e, 0.5) + Vector3(0, h * 0.36, 0), e], [Vector2.ONE * r * 0.62, Vector2.ONE * r * 0.42, Vector2.ONE * r * 0.16], Vector3(0.1, 0, 1), bark, Form.BARK, 5, 2.0)
		Form.puff(_of(crown, p), e + Vector3(0, r * 0.4, 0), Vector3(big * 0.80, big * 0.42, big * 0.80), 13, big * 0.92, 0, c[0], c[1], 0.12)
	Form.puff(_of(crown, p), top + Vector3(0, big * 0.42, 0), Vector3(big * 1.05, big * 0.56, big * 1.05), 20, big, 0, c[0].lerp(c[1], 0.3), c[1] * 1.08, 0.12)

func _giants() -> void:
	_giant(HEART.x, HEART.y, 11.0, 62, 2)
	for q in [[CLIMB.x, CLIMB.y, 5.0, 40], [-30, 2, 5.0, 42], [27, 6, 4.8, 40], [30, 52, 5.0, 41], [-26, 82, 4.4, 36], [28, 98, 4.8, 38], [-34, 106, 5.2, 40], [-56, 34, 4.6, 40], [92, 60, 5.2, 42], [102, -4, 4.6, 38], [36, -52, 5.0, 42], [-40, -38, 5.2, 42], [-100, 22, 5.2, 40], [-100, -40, 5.2, 42], [34, -96, 5.0, 42], [-32, -106, 5.4, 44], [92, -62, 4.8, 38], [-84, -88, 5.0, 40], [72, 96, 5.0, 38], [-76, 78, 5.2, 42]]:
		_giant(q[0], q[1], q[2], q[3], 1 if rng.randf() < 0.28 else 0)
	for i in 22: # the rim of the wood
		var a := TAU * (i + 0.5) / 22
		var r := rng.randf_range(132, 138)
		if absf(wrapf(a, -PI, PI)) > 0.10:
			_giant(sin(a) * r, cos(a) * r, rng.randf_range(4.2, 5.2), rng.randf_range(30, 40), 1 if rng.randf() < 0.3 else 0)

# ---------------------------------------------------------------- the village in the boughs
func _deck(x: float, z: float, trunk: float, hut: float) -> Vector3:
	var c := Vector3(x, height(x, z) + UP, z)
	c.y = 2.4 + UP
	var m := _of(stone, c)
	var plank := Color(0.48, 0.32, 0.19)
	Form.loft(m, _at(c), [[-3.4, trunk * 1.0, trunk * 1.0], [-1.0, 9.0, 9.0], [-0.5, 10.0, 10.0], [0.0, 10.0, 10.0]], 24, plank, Form.WOOD)
	solids.post(c - Vector3(0, 0.6, 0), 9.9, 0.6)
	for i in 20: # a rail with gaps where one comes and goes
		var a := TAU * i / 20
		village.append([c, a])
	var o := c + Vector3(sin(hut) * 7.4, 0, cos(hut) * 7.4) # a round hut that leans on the trunk
	Form.loft(m, _at(o), [[0.0, 2.5, 2.5], [3.0, 2.6, 2.6]], 14, plaster[0], Form.COTTAGE, false)
	Form.loft(m, _at(o + Vector3(0, 2.9, 0)), [[-0.3, 3.5, 3.5], [0.9, 2.5, 2.5], [2.6, 1.1, 1.1], [4.4, 0.05, 0.05]], 14, tiles[village.size() / 20 % 4], Form.TILE, false)
	solids.post(o, 2.6, 5.0)
	_leaf(o + Vector3(0, 0.4, 0) + Vector3(cos(hut), 0, -sin(hut)) * 2.9, Vector3(0.7, 0.5, 0.7), 5, 1.3, 2, 1)
	for i in 6:
		var a := TAU * i / 6 + 0.4
		glows.append(c + Vector3(sin(a) * 9.4, -1.6, cos(a) * 9.4))
		Form.loft(m, _at(c + Vector3(sin(a) * 9.4, -2.0, cos(a) * 9.4)), [[0.0, 0.1, 0.1], [0.2, 0.32, 0.32], [0.6, 0.32, 0.32], [0.8, 0.1, 0.1]], 8, Color(1.0, 0.76, 0.40), Form.LIGHT, false)
	return c

func _village() -> void:
	var a := _deck(CLIMB.x, CLIMB.y, 5.0, -2.3)
	var b := _deck(-30, 2, 5.0, -1.4)
	var c := _deck(27, 6, 4.8, 1.8)
	var d := _deck(30, 52, 5.0, 1.0)
	nest = a
	for q in [[a, b], [b, c], [c, d], [d, a]]:
		_span(q[0], q[1])
	_climb_up(a)
	var rail := Color(0.40, 0.26, 0.16)
	for q in village:
		var p: Vector3 = q[0] + Vector3(sin(q[1]) * 9.6, 0, cos(q[1]) * 9.6)
		if solids.blocked(p.x, p.y + 0.3, p.z, 0.2) or _open.any(func(o): return o.distance_to(p) < 3.2):
			continue
		Form.block(_of(stone, p), _at(p, q[1]), Vector3(0.22, 1.1, 0.22), rail, Form.PLAIN)
		Form.block(_of(stone, p), _at(p + Vector3(0, 0.95, 0), q[1]), Vector3(2.9, 0.14, 0.16), rail, Form.PLAIN)
var _open: Array = [] # where bridges and the stair meet the decks

func _span(a: Vector3, b: Vector3) -> void:
	var t := (b - a).normalized()
	var p := a + t * 9.2
	var e := b - t * 9.2
	_open.append(p)
	_open.append(e)
	var l := p.distance_to(e)
	var n := ceili(l / 1.3)
	var yaw := atan2(t.x, t.z)
	var pts := []
	for i in n + 1:
		var u := float(i) / n
		pts.append(p.lerp(e, u) - Vector3(0, sin(u * PI) * l * 0.055 + 0.12, 0))
		if i < n:
			var v := (i + 0.5) / n
			solids.add(p.lerp(e, v) - Vector3(0, sin(v * PI) * l * 0.055 + 0.30, 0), Vector3(3.0, 0.5, l / n + 0.1), yaw)
	var m := _of(stone, p.lerp(e, 0.5))
	Form.sweep(m, pts, [Vector2(3.0, 0.22)], Vector3.UP, Color(0.48, 0.32, 0.19), Form.WOOD, 6, 6.0)
	var side := Vector3(t.z, 0, -t.x)
	for q in [-1.45, 1.45]:
		var rope := []
		for i in n + 1:
			rope.append(pts[i] + side * q + Vector3(0, 1.1, 0))
			if i % 3 == 1:
				Form.block(m, _at(pts[i] + side * q, yaw), Vector3(0.09, 1.1, 0.09), Color(0.34, 0.24, 0.16), Form.PLAIN)
		Form.sweep(m, rope, [Vector2(0.13, 0.13)], Vector3(0.1, 1, 0), Color(0.62, 0.50, 0.32), Form.PLAIN, 4, 2.0)

## A cap of a mushroom on a bent stem.
func _shroom(p: Vector3, r: float, ground: float, c: Color, glow := true, dome := 0.52) -> void:
	var m := _of(stone, p)
	var foot := Vector3(p.x + r * 0.35 * sin(p.x), ground - 0.4, p.z + r * 0.35 * cos(p.z))
	Form.sweep(m, [foot, foot.lerp(p, 0.5) + Vector3(-r * 0.12, 0, r * 0.1), p - Vector3(0, r * 0.25, 0)], [Vector2.ONE * r * 0.50, Vector2.ONE * r * 0.32, Vector2.ONE * r * 0.40], Vector3(0.1, 0.1, 1), Color(0.70, 0.64, 0.52), Form.PLAIN, 7, 2.0)
	Form.loft(m, _at(p), [[-r * 0.30, r * 0.22, r * 0.22], [-r * 0.24, r * 0.80, r * 0.80], [-r * 0.22, r * 1.02, r * 1.02]], 14, Color(0.60, 0.95, 0.80) if glow else Color(0.80, 0.70, 0.55), Form.LIGHT if glow else Form.PLAIN, false)
	Form.loft(m, _at(p), [[-r * 0.24, r * 1.03, r * 1.03], [-r * 0.12, r * 1.05, r * 1.05], [r * (dome * 0.55 - 0.05), r * 0.80, r * 0.80], [r * dome * 0.92, r * 0.42, r * 0.42], [r * dome, r * 0.05, r * 0.05]] if dome > 0.1 else [[-r * 0.22, r * 1.03, r * 1.03], [-r * 0.10, r * 1.05, r * 1.05], [0.0, r * 0.85, r * 0.85], [r * 0.04, r * 0.4, r * 0.4]], 14, c, Form.PLAIN)

func _climb_up(c: Vector3) -> void:
	var n := 27
	var end := 0.80
	for i in n:
		var a := end - (n - 1 - i) * 0.168
		var y := c.y - 0.42 - (n - 1 - i) * 0.43
		var p := Vector3(c.x + sin(a) * 11.4, y, c.z + cos(a) * 11.4)
		var g := height(p.x, p.z)
		if y < g + 0.1:
			continue
		solids.post(p - Vector3(0, 0.5, 0), 1.5, 0.5)
		_shroom(p, 1.45, g, [Color(0.62, 0.17, 0.12), Color(0.66, 0.36, 0.10), Color(0.16, 0.42, 0.46), Color(0.48, 0.20, 0.44)][i % 4], i % 2 == 0, 0.04)
	_open.append(c + Vector3(sin(end) * 9.6, 0, cos(end) * 9.6))

# ---------------------------------------------------------------- what grows below
func _floor_of_the_wood() -> void:
	for i in 60:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 118.0
		var x := sin(a) * r
		var z := cos(a) * r
		if not _soil(x, z, 1.6, 1.6):
			continue
		var p := on(x, z)
		var s := rng.randf_range(0.7, 2.6)
		_shroom(p + Vector3(0, s * 1.5, 0), s, p.y, [Color(0.62, 0.17, 0.12), Color(0.16, 0.42, 0.46), Color(0.48, 0.20, 0.44), Color(0.66, 0.40, 0.12)][i % 4], true)
		solids.post(p - Vector3(0, 1, 0), s * 0.3, s * 1.3 + 1.0)
		if s > 1.6:
			_shroom(p + Vector3(s * 0.9, s * 0.8, s * 0.6), s * 0.5, p.y, Color(0.62, 0.17, 0.12), true)
			glows.append(p + Vector3(0, s * 1.2, 0))
	for i in 170:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 120.0
		var x := sin(a) * r
		var z := cos(a) * r
		if not _soil(x, z, 1.2, 1.4, 0.4):
			continue
		var p := on(x, z)
		var s := rng.randf_range(0.8, 1.7)
		if i % 5 == 0:
			_put(blossom if i % 2 else trees, p, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s * 0.9), p))
			solids.post(p - Vector3(0, 1, 0), 0.34 * s, 4.0)
		else:
			_leaf(p + Vector3(0, 0.45 * s, 0), Vector3(1.3, 0.8, 1.3) * s, 9, 1.9 * s, [0, 2, 0, 2][i % 4], 0)
	for i in 18: # lilies on the pond
		var a := i * 2.4
		var d := 1.5 + 1.9 * sqrt(i)
		var p := Vector3(POND.x + sin(a) * d, 0.10, POND.y + cos(a) * d)
		Form.loft(_of(stone, p), _at(p, a), [[0.0, 0.7, 0.7], [0.04, 0.66, 0.66]], 10, Color(0.16, 0.36, 0.10), Form.PLAIN)
		if i % 3 == 0:
			_leaf(p + Vector3(0, 0.3, 0), Vector3(0.2, 0.15, 0.2), 3, 0.9, 1, 1)

# ---------------------------------------------------------------- building it
func build() -> void:
	var noise := _begin(Vector3(0.86, 0.96, 0.86), Vector3(0.20, 0.50, 0.72))
	land.set_shader_parameter("one", Vector3(0.065, 0.185, 0.045))
	land.set_shader_parameter("two", Vector3(0.200, 0.345, 0.070))
	land.set_shader_parameter("path", Vector3(0.44, 0.36, 0.25))
	land.set_shader_parameter("shore", 0.2)
	land.set_shader_parameter("bloom_a", Vector3(0.62, 0.78, 0.98))
	await get_tree().process_frame
	var leaf := _leaf_material(Vector3(1.0, 0.62, 0.72), 0.10)
	await _raise_walls(leaf)
	var bright := _leaf_material(Vector3(1.0, 0.9, 0.6), 0.42)
	for k in gold:
		_show(Form.mesh(gold[k], bright), false)
	gold.clear()
	_groves(trees, leaf, 0, Color(0.05, 0.18, 0.06), Color(0.32, 0.54, 0.12))
	_groves(blossom, leaf, 1, Color(0.46, 0.15, 0.24), Color(0.96, 0.54, 0.64))
	_meadow({"root": Vector3(0.075, 0.20, 0.045), "tip": Vector3(0.34, 0.58, 0.12), "dry": Vector3(0.60, 0.70, 0.20), "bloom_a": Vector3(0.62, 0.86, 1.0), "bloom_b": Vector3(1.0, 0.92, 0.60), "flowers": 0.22, "tall": 1.15, "shine": 0.25})
	await get_tree().process_frame
	_hang_doors(Color(0.56, 0.58, 0.52, 0.0))
	for i in roots_at.size():
		_seal(i, _circle(white, Form.PLAIN), 3.0, 0.8)
	_curtain(noise)
	_sheet(Vector3.ZERO, Vector2(2200, 2200), Vector3(0.10, 0.50, 0.46), Vector3(0.04, 0.28, 0.34), Vector3(0.74, 0.92, 0.88))
	_ridges(fm, -4.0, [Color(0.10, 0.28, 0.14), Color(0.20, 0.42, 0.36), Color(0.36, 0.56, 0.60)], [Color(0.28, 0.48, 0.15), Color(0.38, 0.58, 0.42), Color(0.62, 0.78, 0.76)])
	falls.append([Vector3(HEART.x + 12.6, 40.0, HEART.y + 9.0), 4.6, 37.0, 0.8])
	falls.append([Vector3(HEART.x - 13.4, 46.0, HEART.y + 8.0), 3.2, 42.0, -0.9])
	_cascades(falls, Vector3(0.80, 1.0, 0.94))
	_isles(leaf, 4)
	_lit(Color(0.72, 1.0, 0.62, 0.30))
	_shafts([[on(4, 82), 52.0, 9.0], [on(0, 24), 54.0, 13.0], [on(62, 38), 52.0, 9.0], [on(-72, -4), 52.0, 9.0], [on(6, -30), 54.0, 15.0], [on(-10, -40), 54.0, 9.0], [on(56, -4), 52.0, 12.0], [on(-34, 62), 52.0, 7.0]], Color(0.24, 0.22, 0.08))
	_air(90, Color(0.95, 1.0, 0.50), 0.26, Vector3(0.05, 0.03, 0.02), 0.7, 7.0)
	_petals(Color(0.62, 0.80, 0.24), Vector2(0.20, 0.12), Vector3(0.2, -0.3, 0.1), 40)

func focus(p: Vector3, v: Vector3) -> void:
	super.focus(p, v)
	motes.global_position = p + Vector3(0, 5, 0)

func chart_ground(p: Vector3) -> Color:
	return Color(0.12, 0.30, 0.40) if height(p.x, p.z) < -0.1 else super.chart_ground(p)
