extends "res://scripts/world/map_fair.gd"
## Dungeon: the fallen city of the sun. Sand lies in the rooms, towers lean, a king of stone has sunk to his chin and only
## one hand of him still reaches for the sky. The stepped temple stands, and over it the broken rings of gold still turn.
const GATE := Vector3(0, 1.2, 114)
const SUN := Vector3(-0.88, 0.46, 0.50)
const LAKE := Vector3(-54, 58, 10) # x, z, radius
const TOMB := Vector2(0, -100)
const STEP := 7.0 # height of one garden
const SANDY := Color(0.70, 0.50, 0.32)
const LAPIS := Color(0.05, 0.22, 0.50)
const TEAL := Color(0.06, 0.40, 0.44)
const CLOTH := [Color(0.72, 0.12, 0.10), Color(0.90, 0.56, 0.14), Color(0.08, 0.38, 0.46), Color(0.50, 0.16, 0.42)]
var palms := {}
var hoops: Array = []

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var n := hills.get_noise_2d(x + 14.0 * sin(z * 0.03), z * 0.7)
	var y := (1.0 - absf(n)) * 9.0 - 4.4 + hills.get_noise_2d(x * 3.0, z * 3.0 + 50.0) * 0.8
	y += 16.0 * smoothstep(108.0, 136.0, r) * (0.75 + 0.35 * sin(atan2(x, z) * 5.0))
	return lerpf(maxf(y, 0.9), 0.55, smoothstep(140.0, 156.0, r))

func _carve(x: float, z: float, y: float, road: float) -> Vector2:
	var d := Vector2(x - LAKE.x, (z - LAKE.y) * 1.15).length() + hills.get_noise_2d(x * 5.0, z * 5.0) * 4.0
	return Vector2(lerpf(-3.0, y, smoothstep(LAKE.z - 7.0, LAKE.z + 3.0, d)), road * smoothstep(LAKE.z - 1.0, LAKE.z + 4.0, d))

func _taken(x: float, z: float, room: float) -> bool:
	return Vector2(x, z).length() > 108.0 or Vector2(x - LAKE.x, z - LAKE.y).length() < LAKE.z + room + 1.0 or z < -48.0 and absf(x) < 46.0 or absf(x) < 13.0 + room and z > 24.0 and z < 100.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 12
	hills.seed = 8
	hills.frequency = 0.011
	hills.fractal_octaves = 1
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 130.0
	sky_top = 92.0
	ring = 14.0
	hue = Color(1.0, 0.74, 0.26)
	veil_hue = Vector3(1.0, 0.66, 0.26)
	white = Color(0.68, 0.56, 0.43)
	plaster = [Color(0.66, 0.50, 0.34), Color(0.70, 0.58, 0.44), Color(0.64, 0.42, 0.28), Color(0.72, 0.64, 0.54)]
	tones = [[Color(0.10, 0.22, 0.05), Color(0.44, 0.56, 0.13)], [Color(0.56, 0.12, 0.26), Color(0.98, 0.44, 0.50)], [Color(0.26, 0.17, 0.08), Color(0.58, 0.44, 0.20)]]
	paths = [[Vector2(0, 120), Vector2(0, 26), 5.4, 1.2, 1.0], [Vector2(0, 26), Vector2(0, -52), 7.0, 1.0, 1.0], [Vector2(0, 60), Vector2(62, 50), 2.8, 1.0, 1.6], [Vector2(62, 50), Vector2(76, -12), 2.8, 1.6, 2.4], [Vector2(76, -12), Vector2(12, 2), 2.8, 2.4, 1.0],
		[Vector2(0, 74), Vector2(-52, 76), 2.8, 1.0, 1.6], [Vector2(-52, 76), Vector2(-82, 44), 2.6, 1.6, 1.6], [Vector2(-82, 44), Vector2(-72, -20), 2.8, 1.6, 2.2], [Vector2(-72, -20), Vector2(-12, 2), 2.8, 2.2, 1.0]]
	level_ground = [[0, 108, 11, 1.2, 1.0], [0, -30, 30, 1.0, 1.0], [0, 6, 22, 1.0, 1.0], [76, -12, 12, 2.4, 0.8], [-72, -22, 12, 2.2, 0.8], [62, 54, 12, 1.6, 0.8], [TOMB.x, TOMB.y, 40, 1.0, 0.3], [44, -60, 12, 1.4, 0.3], [LAKE.x, LAKE.y, LAKE.z + 5.0, 1.2, 0.0]]
	_raise()
	lord = on(0, -30)
	roots_at = [on(76, -12), on(-72, -22), on(62, 54)]
	_gardens()
	_gate_of_the_sun(26.0)
	for i in 4:
		for q in [-1.0, 1.0]:
			_cat(on(11.0 * q, [92.0, 74.0, 60.0, 40.0][i]), -PI / 2 * q, [[0, 2], [1, 0], [0, 1], [2, 0]][i][0 if q < 0 else 1])
	for q in [-1.0, 1.0]: # long basins beside the way
		_basin(Vector3(20.5 * q, 1.0, -10), Vector2(7, 30))
		for k in 5:
			_column(on(14.6 * q, 14.0 - k * 11.5), (k * 2 + int(q > 0) * 3) % 5)
	_great_dome(on(-72, -22))
	_waterway()
	_king()
	_rows(0.78, 6.0)
	for i in 34: # quarters beyond the ways, half under the dunes
		var a := rng.randf() * TAU
		var r := rng.randf_range(40.0, 106.0)
		_try_house(sin(a) * r, cos(a) * r, rng.randf() * TAU)
	for q in [[32, 84, 0.10, 0], [-28, 98, 0.0, 1], [40, 24, 0.24, 0], [-36, 14, 0.0, 1], [98, 28, 0.16, 0], [-100, 8, 0.0, 1]]:
		_sun_tower(on(q[0], q[1]), q[2], q[3])
	_fence()
	_plan_seals(1.9, 6.0)
	_oasis()
	foes = [on(0, 84), on(0, 48), on(0, 8), on(56, 48), on(70, -8), on(-46, 74), on(-68, -16), on(32, -2.4), on(-30, -5), _spot(48, -56, 1.6)]
	stones = [[_spot(8, 102, 1.6), 2.6, "ปากทางทะเลทราย"], [_spot(-38, 66, 1.6), 0.4, "บ่อน้ำสุดท้าย"], [Vector3(-2.6, 1.0 + STEP * 5, TOMB.y + 0.6), PI / 2, "ยอดวิหารสุริยัน"]]
	finds = [[Vector3(0, 1.0 + STEP * 5, TOMB.y - 4.6), 0.0, 2], [_spot(-76, 66), 1.0, 0], [_spot(86, -20), -0.8, 0], [_spot(-82, -30), 0.8, 0], [_spot(74, 64), -2.2, 1], [_spot(98, 44), 0.5, 0], [_spot(50, -66), -0.5, 1], [_spot(-104, 24), 0.5, 0]]
	_door(Vector3(-15.0, 1.0, TOMB.y + 32.3), 0.0, "vault", Color(1.0, 0.62, 0.22), 3.0, 4.2)

# ---------------------------------------------------------------- the hanging gardens
func _gardens() -> void:
	var c := Vector3(TOMB.x, 1.0, TOMB.y)
	var m := _of(stone, c)
	for i in 5:
		var w: float = [32.0, 25.5, 19.0, 12.8, 8.0][i]
		var y := i * STEP
		Form.loft(m, _at(c), [[y - (1.0 if i == 0 else 0.0), w, w, 9.0], [y + STEP - 0.8, w - 0.7, w - 0.7, 9.0]], 24, SANDY * (1.0 + 0.04 * i), Form.CARVED, false)
		Form.loft(m, _at(c), [[y + STEP - 1.0, w - 0.65, w - 0.65, 9.0], [y + STEP - 0.6, w + 0.35, w + 0.35, 9.0], [y + STEP, w + 0.35, w + 0.35, 9.0]], 24, SANDY * 1.15, Form.PLAIN)
		Form.loft(m, _at(c), [[y + STEP - 1.6, w - 0.62, w - 0.62, 9.0], [y + STEP - 1.05, w - 0.62, w - 0.62, 9.0]], 24, LAPIS, Form.PLAIN, false)
		solids.add(c + Vector3(0, y + STEP * 0.5 - 0.5, 0), Vector3(w * 2.0, STEP + 1.0, w * 2.0))
		if i == 4:
			break
		for k in 7: # what grew here is dry, and sand runs down from storey to storey
			var a := TAU * (k + 0.5) / 7 + i
			var e := Form._edge(a, w - 1.9, w - 1.9, 9.0)
			if e.y > 0.0 and absf(e.x) < 6.6:
				continue
			if k % 3 == 0:
				_leaf(c + Vector3(e.x, y + STEP + 0.7, e.y), Vector3(1.5, 0.8, 1.5), 5, 2.2, 0, 2)
			else:
				_drift(c + Vector3(e.x, y + STEP, e.y), 3.6, 1.6)
		for q in [-1.0, 1.0]:
			falls.append([c + Vector3(q * w * 0.52, y + STEP - 0.2, w + 0.45), 1.6 + 0.8 * i, STEP + 0.2, 0.0])
	var steps := 70
	var far := 39.0 # the stair begins in front of the first storey
	var run := (far - 8.0) / steps
	for i in steps:
		var y := (i + 1) * STEP * 5.0 / steps
		var z := far - (i + 0.5) * run
		var o := c + Vector3(0, y, z)
		Form.quad(m, o + Vector3(-4, 0, run * 0.5), o + Vector3(-4, 0, -run * 0.5), o + Vector3(4, 0, -run * 0.5), o + Vector3(4, 0, run * 0.5), SANDY * 1.25, Form.PLAIN)
		Form.quad(m, o + Vector3(-4, -0.5, run * 0.5), o + Vector3(-4, 0, run * 0.5), o + Vector3(4, 0, run * 0.5), o + Vector3(4, -0.5, run * 0.5), SANDY * 0.9, Form.PLAIN)
		solids.add(o - Vector3(0, 0.6, 0), Vector3(8.0, 1.2, run + 0.02))
	for q in [-1.0, 1.0]:
		var pts := [c + Vector3(4.6 * q, 0.6, far + 0.5), c + Vector3(4.6 * q, STEP * 5.0 + 0.6, 8.2)]
		Form.sweep(m, pts, [Vector2(1.3, 3.4)], Vector3(0, 1, 0.1), SANDY * 1.1, Form.PLAIN, 6, 8.0)
		for i in 14:
			var u := (i + 0.5) / 14.0
			var o: Vector3 = (pts[0] as Vector3).lerp(pts[1], u)
			solids.add(o, Vector3(1.2, 4.6, (far - 8.0) / 14.0 + 0.1))
	# the pavilion under the sun
	var t := c + Vector3(0, STEP * 5.0, 0)
	for k in 6:
		var a := TAU * (k + 0.5) / 6
		var p := t + Vector3(sin(a) * 6.4, 0, cos(a) * 6.4)
		var h: float = [6.0, 6.0, 2.2, 3.6, 6.0, 1.2][k]
		Form.loft(m, _at(p), [[0.0, 0.62, 0.62], [0.4, 0.42, 0.42], [h, 0.37, 0.37]], 10, SANDY * 1.25, Form.PLAIN)
		solids.post(p, 0.45, h)

func _dome(p: Vector3, r: float, h: float, c: Color) -> void:
	var rows := []
	for i in 8: # it swells a little before it closes to a point
		var u := i / 7.0
		var w := r * maxf(0.012, (cos(u * PI / 2) * 0.90 + 0.34 * sin(u * PI) * (1.0 - u)))
		rows.append([h * pow(u, 0.86), w, w])
	var hole := rng.randf() * TAU
	Form.broken(_of(stone, p), _at(p), rows, 16, c.lerp(SANDY, 0.35), Form.TILE, r * 0.10, func(i, j):
		var d := absf(angle_difference(TAU * j / 16.0, hole))
		return d > 0.35 + i * 0.26 + 0.35 * sin(j * 5.3 + i * 2.1))
	Form.loft(_of(stone, p), _at(p), [[-0.02 * r, r * 1.0, r * 1.0], [r * 0.07, r * 1.03, r * 1.03]], 16, golden, Form.GOLD, false)
	solids.post(p, r * 0.9, h * 0.35)

## Blocks that lie where they fell.
func _rubble(p: Vector3, r: float, n: int, c := SANDY) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var d := r * sqrt(rng.randf())
		var g := on(p.x + sin(a) * d, p.z + cos(a) * d)
		if _on_road(g.x, g.z, 0.2):
			continue
		var s := rng.randf_range(0.5, 1.7)
		Form.block(_of(stone, g), Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), g - Vector3(0, s * 0.35, 0)), Vector3(s * 1.5, s, s), c * rng.randf_range(0.85, 1.1), Form.PLAIN)
		if s > 0.9:
			solids.post(g - Vector3(0, 1, 0), s * 0.7, 1.0 + s * 0.6)

## Sand that the wind has heaped against a wall.
func _drift(p: Vector3, r: float, h: float) -> void:
	Form.loft(_of(stone, p), _at(p, rng.randf() * TAU), [[-1.6, r * 1.25, r * 0.95], [h * 0.35, r * 0.80, r * 0.62, 2.0, 0.0, r * 0.12], [h * 0.8, r * 0.38, r * 0.30, 2.0, 0.0, r * 0.22], [h, 0.05, 0.05, 2.0, 0.0, r * 0.26]], 12, Color(0.58, 0.41, 0.235), Form.PLAIN, false)

## Two leaning towers. One has lost its head, and the disc of the sun lies cracked before them.
func _gate_of_the_sun(z: float) -> void:
	var c := on(0, z)
	var m := _of(stone, c)
	for q in [-1.0, 1.0]:
		var p := c + Vector3(13.4 * q, -1.0, 0)
		if q < 0.0:
			Form.loft(m, _at(p), [[0.0, 7.4, 4.0, 9.0], [21.0, 5.9, 2.7, 9.0]], 20, SANDY * 1.05, Form.CARVED, false)
			Form.loft(m, _at(p), [[20.4, 6.0, 2.8, 9.0], [21.4, 7.2, 4.0, 9.0], [22.4, 7.2, 4.0, 9.0]], 20, SANDY * 1.25, Form.PLAIN)
			Form.loft(m, _at(p), [[19.0, 6.12, 2.9, 9.0], [20.0, 6.06, 2.84, 9.0]], 20, LAPIS, Form.PLAIN, false)
			solids.add(p + Vector3(0, 11.0, 0), Vector3(13.6, 22.6, 7.0))
			Form.block(m, _at(p + Vector3(3.0, 0.5, 4.3)), Vector3(0.3, 28.0, 0.3), Color(0.42, 0.24, 0.13))
			for s in [1.0, -1.0]: # what the wind has left of a flag
				var l := [Vector3(0.0, 24.0, 0.0), Vector3(0.0, 28.0, 0.0), Vector3(2.6, 27.0, 0.7), Vector3(1.4, 25.4, 0.4)]
				if s < 0.0:
					l.reverse()
				Form.quad(m, p + Vector3(3.0, 0.5, 4.3) + l[0], p + Vector3(3.0, 0.5, 4.3) + l[1], p + Vector3(3.0, 0.5, 4.3) + l[2], p + Vector3(3.0, 0.5, 4.3) + l[3], CLOTH[0] * 0.8)
		else:
			var rows := []
			for i in 6:
				rows.append([i * 3.2, 7.4 - 0.23 * i, 4.0 - 0.20 * i, 9.0])
			Form.broken(m, _at(p), rows, 20, SANDY * 1.05, Form.CARVED, 1.4, func(i, j): return i < 2.4 + 1.9 * sin(j * 0.62 + 0.6) + 0.8 * sin(j * 2.9))
			Form.loft(m, _at(p), [[2.0, 6.0, 2.8, 6.0], [4.4, 5.0, 2.2, 4.0]], 14, Color(0.58, 0.41, 0.235), Form.PLAIN)
			solids.add(p + Vector3(0, 3.4, 0), Vector3(13.6, 6.8, 7.0))
			_rubble(p + Vector3(5, 0, 7), 7.0, 14)
	Form.block(m, Transform3D(Basis(Vector3(0, 0, 1), -0.62) * Basis(Vector3.UP, 0.1), c + Vector3(3.6, 5.6, 0)), Vector3(12.0, 3.0, 3.6), SANDY * 1.15, Form.CARVED, true) # the lintel, caught as it fell
	solids.add(c + Vector3(9.4, 5.0, 0), Vector3(3.0, 12.0, 3.6))
	solids.add(c + Vector3(3.2, 9.6, 0), Vector3(9.0, 3.4, 3.6))
	var d := on(-8.6, z + 13.0) # the disc
	var o := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2 - 0.42), d + Vector3(0, 1.6, 0))
	Form.broken(m, o, [[-0.5, 4.4, 4.4], [0.5, 4.4, 4.4]], 24, golden, Form.GOLD, 0.9, func(_i, j): return j % 11 != 3)
	Form.loft(m, o, [[-0.3, 3.5, 3.5], [0.35, 3.5, 3.5]], 24, Color(0.92, 0.52, 0.16), Form.LIGHT)
	Form.loft(m, o, [[-0.32, 2.3, 2.3], [0.42, 2.3, 2.3]], 20, golden, Form.GOLD)
	solids.post(d - Vector3(0, 1, 0), 3.0, 5.0)
	homes.append([d.x, d.z, 5.0])
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 13.0), d + Vector3(0, 2.0, 0.6)))

## A cat of stone that keeps watch, with a collar of gold.
func _cat(p: Vector3, yaw: float, state: int) -> void: # 0 whole, 1 without a head, 2 sunk and tilted
	var m := _of(stone, p)
	var s := 1.0
	var xf := _at(p, yaw)
	if state == 2:
		xf = _at(p - Vector3(0, 2.0, 0), yaw + 0.25) * Transform3D(Basis(Vector3(0, 0, 1), 0.30) * Basis(Vector3.RIGHT, 0.16), Vector3.ZERO)
	var c := Color(0.20, 0.19, 0.24)
	Form.loft(m, xf, [[-1.0, 1.7, 2.5, 7.0], [1.2, 1.55, 2.3, 7.0]], 16, SANDY * 1.1, Form.CARVED)
	var o := xf.translated_local(Vector3(0, 1.2, 0))
	Form.loft(m, o, [[0.0, 1.05, 1.55, 2.4, 0.0, 0.0, -0.35], [0.9, 1.08, 1.45, 2.3, 0.0, 0.0, -0.30], [2.0, 0.86, 1.0, 2.0, 0.0, 0.0, 0.05], [3.0, 0.62, 0.66, 2.0, 0.0, 0.0, 0.42], [3.5, 0.46, 0.50, 2.0, 0.0, 0.0, 0.52]], 14, c, Form.PLAIN, false)
	for q in [-1.0, 1.0]:
		Form.loft(m, o, [[0.0, 0.26, 0.50, 2.0, 0.0, 0.42 * q, 1.35], [0.3, 0.24, 0.30, 2.0, 0.0, 0.42 * q, 1.18], [2.4, 0.26, 0.28, 2.0, 0.0, 0.36 * q, 0.80]], 8, c, Form.PLAIN, false)
		if state == 1:
			continue
		_shard(m, o * Transform3D(Basis(Vector3(0, 0, 1), -0.16 * q), Vector3(0.34 * q, 4.25, 0.55)), 0.22, 0.85, c, Form.PLAIN, 4)
		Form.loft(m, o, [[4.02, 0.02, 0.02, 2.0, 0.0, 0.24 * q, 1.18], [4.08, 0.11, 0.06, 2.0, 0.0, 0.24 * q, 1.18], [4.14, 0.02, 0.02, 2.0, 0.0, 0.24 * q, 1.18]], 6, Color(1.0, 0.78, 0.30), Form.LIGHT, false)
	if state != 1:
		Form.loft(m, o, [[3.4, 0.42, 0.44, 2.0, 0.0, 0.0, 0.56], [3.8, 0.60, 0.62, 2.0, 0.0, 0.0, 0.66], [4.2, 0.58, 0.58, 2.0, 0.0, 0.0, 0.64], [4.55, 0.36, 0.36, 2.0, 0.0, 0.0, 0.56], [4.65, 0.05, 0.05, 2.0, 0.0, 0.0, 0.54]], 12, c, Form.PLAIN, false)
	Form.loft(m, o, [[2.86, 0.72, 0.76, 2.0, 0.0, 0.0, 0.36], [3.2, 0.60, 0.62, 2.0, 0.0, 0.0, 0.46]], 14, golden, Form.GOLD, false)
	solids.add(p + Vector3(0, 1.5 * s, 0), Vector3(3.0, 5.4, 4.4) * s, yaw)
	homes.append([p.x, p.z, 3.0])

func _column(p: Vector3, state: int) -> void: # 0 whole, 1-2 broken off, 3 fallen, 4 a stump
	var m := _of(stone, p)
	var h: float = [11.0, 7.2, 4.6, 2.4, 1.6][state]
	Form.loft(m, _at(p), [[-1.0, 1.5, 1.5], [0.5, 1.5, 1.5], [0.6, 1.05, 1.05]], 16, SANDY * 1.12, Form.PLAIN, false)
	if state == 0:
		Form.loft(m, _at(p), [[0.6, 1.05, 1.05], [2.0, 1.2, 1.2], [8.6, 0.92, 0.92], [9.4, 1.0, 1.0], [11.0, 1.9, 1.9], [11.3, 1.9, 1.9]], 16, SANDY * 1.12, Form.CARVED)
		Form.loft(m, _at(p), [[8.4, 1.13, 1.13], [8.75, 1.13, 1.13]], 16, golden, Form.GOLD, false)
	else:
		var rows := []
		for i in 5:
			rows.append([0.6 + (h - 0.6) * i / 4.0 + (0.0 if i < 4 else 0.9), lerpf(1.16, 0.98, i / 4.0), lerpf(1.16, 0.98, i / 4.0)])
		Form.broken(m, _at(p), rows, 12, SANDY * 1.12, Form.CARVED, 0.9, func(i, j): return i < 3 or sin(j * 1.3 + p.x) > -0.1)
	Form.loft(m, _at(p), [[0.7, 1.13, 1.13], [1.05, 1.13, 1.13]], 16, TEAL.lerp(SANDY, 0.3), Form.PLAIN, false)
	solids.post(p - Vector3(0, 1, 0), 1.15, h + 1.4)
	if state == 3 or state == 1: # its other half on the sand
		var a := p.x + p.z
		var u := Vector3(sin(a), 0, cos(a))
		var o := p + Vector3(signf(p.x) * 4.6, 0, 0)
		var e := [on(o.x - u.x * 3.4, o.z - u.z * 3.4) + Vector3(0, 0.45, 0), on(o.x + u.x * 3.4, o.z + u.z * 3.4) + Vector3(0, 0.75, 0)]
		Form.sweep(m, [e[0], (e[0] as Vector3).lerp(e[1], 0.5), e[1]], [Vector2.ONE * 2.1, Vector2.ONE * 2.0, Vector2.ONE * 1.9], Vector3.UP, SANDY * 1.1, Form.CARVED, 12, 2.0)
		for k in 4:
			solids.post((e[0] as Vector3).lerp(e[1], (k + 0.5) / 4.0) - Vector3(0, 1.4, 0), 0.95, 2.3)

func _basin(c: Vector3, s: Vector2) -> void:
	var m := _of(stone, c)
	for q in [-1.0, 1.0]:
		Form.block(m, _at(c + Vector3(q * s.x * 0.5, 0, 0)), Vector3(0.8, 0.7, s.y + 0.8), SANDY * 1.2)
		Form.block(m, _at(c + Vector3(0, 0, q * s.y * 0.5)), Vector3(s.x + 0.8, 0.7, 0.8), SANDY * 1.2)
		for i in 5:
			_drift(c + Vector3(q * s.x * 0.18, 0.1, (i - 2) * s.y * 0.2), 3.4, 0.9) if i % 2 == 0 else null
	solids.add(c + Vector3(0, 0.1, 0), Vector3(s.x + 0.8, 1.2, s.y + 0.8))
	Form.quad(m, c + Vector3(-s.x * 0.5, 0.35, s.y * 0.5), c + Vector3(-s.x * 0.5, 0.35, -s.y * 0.5), c + Vector3(s.x * 0.5, 0.35, -s.y * 0.5), c + Vector3(s.x * 0.5, 0.35, s.y * 0.5), Color(0.58, 0.41, 0.235))
var pools: Array = []

func _sun_tower(p: Vector3, tilt: float, state: int) -> void: # 0 leans, 1 has broken in two
	var m := _of(stone, p)
	var a := p.x * 1.7
	var xf := _at(p - Vector3(0, tilt * 8.0, 0)) * Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), tilt), Vector3.ZERO)
	if state == 0:
		Form.loft(m, xf, [[-4.0, 3.0, 3.0, 5.0], [1.0, 2.5, 2.5, 5.0], [17.0, 1.8, 1.8, 5.0]], 16, SANDY * 1.1, Form.CARVED, false)
		Form.loft(m, xf, [[16.6, 1.8, 1.8, 5.0], [17.4, 3.0, 3.0, 4.0], [18.0, 3.0, 3.0, 4.0]], 16, SANDY * 1.25, Form.PLAIN)
		for k in 3:
			var b := PI / 4 + k * PI / 2
			Form.loft(m, xf.translated_local(Vector3(sin(b) * 2.2, 18.0, cos(b) * 2.2)), [[0.0, 0.25, 0.25], [3.0 - k * 0.9, 0.22, 0.22]], 6, SANDY * 1.25, Form.PLAIN)
		for k in 6:
			var o := xf * Vector3(0, k * 3.2, 0)
			solids.post(o, 2.3, 3.4)
	else:
		var rows := []
		for i in 6:
			rows.append([-1.0 + i * 2.6, 2.6 - i * 0.12, 2.6 - i * 0.12, 5.0])
		Form.broken(m, _at(p), rows, 14, SANDY * 1.1, Form.CARVED, 0.6, func(i, j): return i < 2.6 + 2.2 * sin(j * 0.85 + p.x))
		solids.post(p - Vector3(0, 2, 0), 2.4, 9.0)
		var u := Vector3(sin(a), 0, cos(a)) # the upper half lies beside it, dome and all
		var o := p + u * 9.0
		var g := on(o.x, o.z)
		var e := on(o.x + u.x * 8.0, o.z + u.z * 8.0)
		Form.sweep(m, [g + Vector3(0, 0.9, 0), g.lerp(e, 0.5) + Vector3(0, 0.8, 0), e + Vector3(0, 1.0, 0)], [Vector2(4.2, 4.2), Vector2(4.0, 4.0), Vector2(3.7, 3.7)], Vector3.UP, SANDY * 1.08, Form.CARVED, 14, 4.0)
		var f := on(e.x + u.x * 4.0, e.z + u.z * 4.0)
		_dome(f - Vector3(0, 0.6, 0), 3.0, 3.6, TEAL)
		for k in 4:
			solids.post(g.lerp(e, k / 3.0) - Vector3(0, 1.4, 0), 1.9, 3.9)
		homes.append([(g.x + e.x) * 0.5, (g.z + e.z) * 0.5, 7.0])
	_drift(p + Vector3(1.5, 0, 1.0), 6.0, 2.6)
	homes.append([p.x, p.z, 5.0])

## What is left of a house: walls broken off at any height, sand inside, a dome that has caved in.
func _house(p: Vector3, yaw: float, w: float, d: float, h: float) -> void:
	p.y -= rng.randf_range(0.2, 1.6)
	var m := _of(stone, p)
	var xf := _at(p, yaw) * Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.05, 0.05)), Vector3.ZERO)
	var c: Color = plaster[rng.randi() % plaster.size()] * rng.randf_range(0.88, 1.04)
	var x := w * 0.60
	var z := d * 0.58
	var seed_ := rng.randf() * 40.0
	var state := rng.randi() % 5
	h = h * (0.95 if state < 3 else 0.62)
	var rows := []
	for i in 6:
		rows.append([-1.5 + (h + 1.5) * i / 5.0, x + 0.12 - 0.03 * i, z + 0.12 - 0.03 * i, 6.0])
	if state == 0: # still whole, but for its dome
		Form.loft(m, xf, [rows[0], rows[5]], 16, c, Form.COTTAGE, false)
		Form.loft(m, xf, [[h - 0.1, x - 0.1, z - 0.1, 6.0], [h + 0.15, x + 0.2, z + 0.2, 6.0], [h + 0.8, x + 0.2, z + 0.2, 6.0]], 16, c * 1.10, Form.PLAIN)
		_dome(xf * Vector3(0, h + 0.8, 0), minf(x, z) * 0.8, minf(x, z) * 0.85, [LAPIS, TEAL, Color(0.62, 0.30, 0.13)][rng.randi() % 3])
		solids.add(p + Vector3(0, h * 0.5 - 0.9, 0), Vector3(x * 1.92, h + 2.6, z * 1.92), yaw)
	else:
		var stand := func(i, j) -> bool: return i < 2.0 + 2.1 * sin(j * 0.55 + seed_) + 1.2 * sin(j * 1.9 + seed_ * 2.0)
		Form.broken(m, xf, rows, 18, c, Form.COTTAGE, 0.55, stand)
		Form.loft(m, xf, [[0.9, x - 0.5, z - 0.5, 4.0], [1.5, x * 0.6, z * 0.6, 3.0, 0.0, x * 0.15], [1.9, x * 0.2, z * 0.2, 2.0, 0.0, x * 0.2]], 12, Color(0.58, 0.41, 0.235), Form.PLAIN)
		solids.add(p + Vector3(0, 0.2, 0), Vector3(x * 1.92, 3.4, z * 1.92), yaw)
		_rubble(p, maxf(x, z) * 1.7, 5, c)
		if state == 1:
			for q in [-1.0, 1.0]: # beams of the roof
				Form.block(m, xf * Transform3D(Basis(Vector3(0, 0, 1), 0.7 * q) * Basis(Vector3.UP, 0.3), Vector3(-1.4 * q, 0.8, 0.4 * q)), Vector3(0.26, 5.0, 0.26), Color(0.30, 0.19, 0.12), Form.WOOD)
	_drift(xf * Vector3(x * 0.9 * (1 if rng.randf() < 0.5 else -1), 0.6, z * 0.6), rng.randf_range(3.4, 5.4), rng.randf_range(1.2, 2.6))
	homes.append([p.x, p.z, maxf(w, d) * 0.80])

# ---------------------------------------------------------------- the great ruins
## The half of a dome as wide as a square. One of the sun stones stands in it, in a shaft of light.
func _great_dome(p: Vector3) -> void:
	var rows := []
	for i in 9:
		var u := i / 8.0
		rows.append([-2.0 + 27.0 * sin(u * PI / 2), maxf(0.3, 19.5 * cos(u * PI / 2)), maxf(0.3, 19.5 * cos(u * PI / 2))])
	var stand := func(i: int, j: int) -> bool:
		var a := TAU * (j + 0.5) / 36.0
		if i < 3 and (absf(angle_difference(a, 0.75)) < 0.42 or absf(angle_difference(a, 2.1)) < 0.36 or absf(angle_difference(a, -2.6)) < 0.3): # ways in
			return false
		return absf(angle_difference(a, 1.2)) > 0.30 * i - 0.55 + 0.30 * sin(j * 2.3) + 0.2 * sin(i * 3.1 + j)
	Form.broken(_of(stone, p), _at(p), rows, 36, LAPIS.lerp(SANDY, 0.42), Form.TILE, 0.9, stand)
	for i in 8:
		var a := TAU * i / 8
		Form.broken(_of(stone, p), _at(p), [[0.2, 19.7, 19.7], [1.0, 19.7, 19.7]], 36, golden, Form.GOLD, 0.2, func(_k, j): return stand.call(0, j)) if i == 0 else null
	for j in 36:
		if stand.call(0, j):
			var a := TAU * (j + 0.5) / 36.0
			solids.post(p + Vector3(sin(a) * 18.6, -2, cos(a) * 18.6), 1.75, 8.0)
	homes.append([p.x, p.z, 22.0])
	_rubble(p + Vector3(17, 0, 9), 8.0, 16, LAPIS.lerp(SANDY, 0.5))

## A waterway on arches that once crossed the city; the way goes under it.
func _waterway() -> void:
	for i in 15:
		var x := -91.0 + i * 13.0
		var z := 50.0 + 5.0 * sin(x * 0.03)
		var gone := i in [3, 6, 11] or Vector2(x - LAKE.x, z - LAKE.y).length() < 11.0
		var g := on(x, z)
		if Vector2(x, z).length() > 116.0:
			continue
		if not _on_road(x - 6.5, z, 0.6):
			var o := on(x - 6.5, z)
			var h: float = 15.0 - g.y if not gone else rng.randf_range(4.0, 9.0)
			Form.loft(_of(stone, o), _at(Vector3(o.x, o.y - 2.0, o.z)), [[0.0, 2.1, 2.6, 7.0], [2.0 + h * 0.9 + g.y - o.y, 1.6, 2.1, 7.0]], 12, SANDY * 1.05, Form.MASON)
			solids.add(Vector3(o.x, o.y + h * 0.45, o.z), Vector3(3.4, h + 2.0, 4.4))
			homes.append([o.x, o.z, 3.6])
		if gone:
			_rubble(g, 6.0, 8)
			continue
		var pts := []
		for k in 9:
			var a := PI * k / 8.0
			pts.append(Vector3(x - cos(a) * 5.4, 9.0 + sin(a) * 4.4, z))
		Form.sweep(_of(stone, g), pts, [Vector2(3.6, 1.7)], Vector3(0, 1, 0.01), SANDY * 1.05, Form.MASON, 8, 6.0)
		Form.block(_of(stone, g), _at(Vector3(x, 13.6, z)), Vector3(13.1, 1.7, 4.6), SANDY * 1.12, Form.MASON, true)
		for q in [-1.0, 1.0]:
			Form.block(_of(stone, g), _at(Vector3(x, 15.3, z + 2.0 * q)), Vector3(13.1, 1.1, 0.6), SANDY * 1.2, Form.PLAIN)
		solids.add(Vector3(x, 14.6, z), Vector3(13.1, 3.4, 4.6))
		if i % 4 == 1: # sand runs out where water ran
			falls.append([Vector3(x + 2.0, 15.2, z + 2.6), 1.8, 14.0 - g.y, 0.0])

## The king who built it all: his head in the sand, and far off his open hand.
func _king() -> void:
	var p := on(48, 82) - Vector3(0, 3.0, 0)
	var m := _of(stone, p)
	var c := Color(0.60, 0.43, 0.29)
	var xf := _at(p, -1.25) * Transform3D(Basis(Vector3(0, 0, 1), 0.34) * Basis(Vector3.RIGHT, -0.24), Vector3.ZERO)
	Form.loft(m, xf, [[-2.0, 3.6, 3.8, 2.6], [1.0, 4.3, 4.4, 2.6], [4.0, 5.0, 4.9, 2.6], [7.5, 5.3, 5.1, 2.5], [10.5, 5.0, 4.9, 2.4], [12.5, 4.0, 4.0, 2.2], [13.6, 2.2, 2.2, 2.0]], 24, c, Form.PLAIN)
	Form.loft(m, xf, [[10.0, 5.35, 5.2, 2.4], [11.2, 5.35, 5.15, 2.4]], 24, golden, Form.GOLD, false)
	Form.broken(m, xf, [[11.0, 5.3, 5.1, 2.4], [13.0, 5.5, 5.3, 2.4], [15.0, 6.0, 5.8, 2.4], [17.0, 6.6, 6.4, 2.4]], 24, LAPIS.lerp(SANDY, 0.25), Form.PLAIN, 0.6, func(i, j): return i < 1.6 + 1.5 * sin(j * 0.9) + 0.7 * sin(j * 2.7)) # a broken crown
	Form.sweep(m, [xf * Vector3(0, 9.0, 4.9), xf * Vector3(0, 7.2, 5.7), xf * Vector3(0, 5.7, 6.4), xf * Vector3(0, 5.2, 5.2)], [Vector2(1.0, 0.8), Vector2(1.2, 1.1), Vector2(1.9, 1.5), Vector2(0.6, 0.4)], xf.basis * Vector3(0, 0, 1), c * 1.04, Form.PLAIN, 8, 2.4)
	for q in [-1.0, 1.0]:
		Form.sweep(m, [xf * Vector3(0.9 * q, 9.3, 5.0), xf * Vector3(2.4 * q, 9.7, 4.8), xf * Vector3(3.9 * q, 9.0, 3.7)], [Vector2(0.5, 0.7), Vector2(0.6, 0.8), Vector2(0.2, 0.3)], xf.basis * Vector3(0, 0, 1), c * 0.92, Form.PLAIN, 6, 2.0)
		Form.sweep(m, [xf * Vector3(1.1 * q, 8.1, 4.95), xf * Vector3(2.4 * q, 8.3, 4.75), xf * Vector3(3.6 * q, 8.0, 3.8)], [Vector2(0.1, 0.1), Vector2(0.9, 0.5), Vector2(0.1, 0.1)], xf.basis * Vector3(0, 0, 1), Color(0.16, 0.11, 0.10), Form.PLAIN, 6, 2.0)
		Form.sweep(m, [xf * Vector3(5.1 * q, 9.4, 0.4), xf * Vector3(5.9 * q, 8.2, 0.0), xf * Vector3(5.4 * q, 6.4, 0.4)], [Vector2(0.7, 1.0), Vector2(1.3, 1.5), Vector2(0.6, 0.8)], Vector3(q, 0, 0.1), c, Form.PLAIN, 7, 2.0)
	Form.sweep(m, [xf * Vector3(-1.9, 3.75, 4.85), xf * Vector3(0, 3.9, 5.35), xf * Vector3(1.9, 3.75, 4.85)], [Vector2(0.2, 0.2), Vector2(1.1, 0.8), Vector2(0.2, 0.2)], xf.basis * Vector3(0, 0, 1), c * 0.90, Form.PLAIN, 6, 2.0)
	solids.post(p, 5.6, 15.0)
	homes.append([p.x, p.z, 9.0])
	_drift(p + Vector3(-4, 3.0, 3), 8.0, 2.4)
	_drift(p + Vector3(5, 3.0, -3), 8.0, 3.4)
	var h := on(-84, 88) - Vector3(0, 2.0, 0) # the hand
	var n := _of(stone, h)
	var hf := _at(h, 2.3) * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3.ZERO)
	Form.loft(n, hf, [[-3.0, 2.6, 2.2, 2.6], [3.0, 2.5, 2.0, 2.6], [5.0, 2.7, 1.8, 2.8], [8.0, 3.9, 1.7, 3.2], [11.5, 4.3, 1.6, 3.4], [12.6, 3.9, 1.3, 3.0]], 18, c, Form.PLAIN)
	Form.loft(n, hf, [[3.0, 2.75, 2.25, 2.6], [4.4, 2.85, 2.1, 2.6]], 18, golden, Form.GOLD, false)
	for i in 4:
		var x := -3.0 + i * 2.0
		var l: float = [5.4, 6.8, 7.2, 2.6][i] # one finger is broken
		Form.sweep(n, [hf * Vector3(x, 11.4, 0), hf * Vector3(x * 1.10, 11.6 + l * 0.5, 0.5), hf * Vector3(x * 1.16, 11.8 + l * 0.85, 1.6), hf * Vector3(x * 1.18, 11.9 + l, 2.5)], [Vector2(1.9, 1.8), Vector2(1.75, 1.7), Vector2(1.5, 1.45), Vector2(0.9, 0.9)], hf.basis * Vector3(0, 0, 1), c, Form.PLAIN, 8, 2.4)
	Form.sweep(n, [hf * Vector3(3.2, 6.4, 0.2), hf * Vector3(5.6, 8.4, 0.8), hf * Vector3(6.6, 10.8, 1.4), hf * Vector3(6.7, 12.4, 1.8)], [Vector2(2.2, 2.0), Vector2(2.0, 1.8), Vector2(1.6, 1.5), Vector2(0.9, 0.9)], hf.basis * Vector3(0, 0, 1), c, Form.PLAIN, 8, 2.4)
	solids.post(h, 3.2, 14.0)
	_drift(h + Vector3(2, 2.0, 2), 7.0, 2.6)
	homes.append([h.x, h.z, 8.0])

func _palm(p: Vector3, s: float) -> void:
	_put(palms, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))

func _oasis() -> void:
	for i in 90:
		var a := rng.randf() * TAU
		var r := LAKE.z + 0.5 + rng.randf() * 7.0
		var x := LAKE.x + sin(a) * r
		var z := LAKE.y + cos(a) * r
		if not _soil(x, z, 1.0, 1.0, 0.15):
			continue
		var p := on(x, z)
		if i % 5 == 0:
			_palm(p, rng.randf_range(0.85, 1.4))
			solids.post(p - Vector3(0, 1, 0), 0.35, 5.0)
		elif i % 5 < 3:
			_leaf(p + Vector3(0, 0.5, 0), Vector3(1.3, 0.8, 1.3), 7, 2.0, [2, 0, 1][i % 3], 1 if i % 3 == 2 else 0)
	for i in 40: # a few in the dunes
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 122.0
		var x := sin(a) * r
		var z := cos(a) * r
		if _soil(x, z, 1.4, 1.6, 0.8) and not (z < -46.0 and absf(x) < 40.0):
			var p := on(x, z)
			_palm(p, rng.randf_range(0.8, 1.3))
			solids.post(p - Vector3(0, 1, 0), 0.35, 5.0)
			_leaf(p + Vector3(0.8, 0.35, 0.3), Vector3(0.9, 0.5, 0.9), 5, 1.4, 2, 0)
	for i in 7:
		var a := i * 2.4
		var d := 1.0 + 1.9 * sqrt(i)
		var p := Vector3(LAKE.x + sin(a) * d, 0.06, LAKE.y + cos(a) * d)
		Form.loft(_of(stone, p), _at(p, a), [[0.0, 0.8, 0.8], [0.04, 0.75, 0.75]], 10, Color(0.18, 0.36, 0.10), Form.PLAIN)
		if i % 2 == 0:
			_leaf(p + Vector3(0, 0.3, 0), Vector3(0.2, 0.15, 0.2), 3, 1.0, 1, 1)

# ---------------------------------------------------------------- building it
static func _palm_mesh(fine: bool) -> Array:
	var m := Form.lists()
	var pts := []
	for i in 7:
		var u := i / 6.0
		pts.append(Vector3(1.3 * u * u, -0.4 + 7.4 * u, 0.4 * u))
	Form.sweep(m, pts, [Vector2(0.62, 0.62), Vector2(0.46, 0.46), Vector2(0.40, 0.40), Vector2(0.36, 0.36), Vector2(0.34, 0.34), Vector2(0.34, 0.34), Vector2(0.50, 0.50)], Vector3(0, 0.1, 1), Color(0.44, 0.30, 0.19), Form.WOOD, 7 if fine else 3, 2.0)
	var top: Vector3 = pts[6]
	var n := 11 if fine else 7
	for i in n:
		var a := i * 2.4
		var up := 0.75 - 0.95 * (float(i) / n)
		var u := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var line := []
		for k in 5:
			var t := k / 4.0
			line.append(top + u * 3.9 * t * (1.0 - 0.12 * t) + Vector3(0, up * 2.4 * t - 2.6 * t * t, 0))
		for k in ([0, 1, 2, 3] if fine else [1, 3]):
			var w0: float = [0.10, 0.62, 0.70, 0.50, 0.03][k]
			var w1: float = [0.10, 0.62, 0.70, 0.50, 0.03][k + 1]
			for q in [-1.0, 1.0]:
				var a0: Vector3 = line[k if fine else (0 if k == 1 else 2)]
				var a1: Vector3 = line[k + 1]
				var b0: Vector3 = a0 + side * q * w0 - Vector3(0, w0 * 0.55, 0)
				var b1: Vector3 = a1 + side * q * w1 - Vector3(0, w1 * 0.55, 0)
				var c := Color(0.12, 0.28, 0.06).lerp(Color(0.44, 0.56, 0.13), 0.25 + 0.55 * k / 3.0)
				if q > 0.0:
					Form.quad(m, a0, a1, b1, b0, c)
					Form.quad(m, b0, b1, a1, a0, c * 0.6)
				else:
					Form.quad(m, b0, b1, a1, a0, c)
					Form.quad(m, a0, a1, b1, b0, c * 0.6)
	for i in (5 if fine else 0):
		var a := TAU * i / 5
		Form.loft(m, Transform3D(Basis.IDENTITY, top + Vector3(sin(a) * 0.3, -0.45, cos(a) * 0.3)), [[-0.2, 0.05, 0.05], [0.0, 0.2, 0.2], [0.2, 0.05, 0.05]], 5, Color(0.70, 0.34, 0.10), Form.PLAIN, false)
	return m

func build() -> void:
	var noise := _begin(Vector3(1.0, 0.88, 0.74), Vector3(0.14, 0.46, 0.86))
	for q in [["one", Vector3(0.52, 0.335, 0.175)], ["two", Vector3(0.64, 0.45, 0.26)], ["path", Vector3(0.52, 0.38, 0.26)], ["rock", Vector3(0.56, 0.34, 0.23)], ["sand", Vector3(0.42, 0.36, 0.17)], ["oasis", Vector3(LAKE.x, LAKE.y, LAKE.z + 4.0)], ["bloom_a", Vector3(0.80, 0.60, 0.38)], ["bloom_b", Vector3(0.68, 0.47, 0.28)], ["shore", 0.0]]:
		land.set_shader_parameter(q[0], q[1])
	fm.set_shader_parameter("mossy", Vector3(0.62, 0.45, 0.28))
	fm.set_shader_parameter("ruin", 1.0)
	await get_tree().process_frame
	var leaf := _leaf_material(Vector3(0.98, 0.36, 0.46))
	await _raise_walls(leaf)
	var fine := {}
	for k in palms:
		for x in palms[k]:
			var c := Vector2i(floori(x.origin.x / 40.0), floori(x.origin.z / 40.0))
			if not fine.has(c):
				fine[c] = []
			fine[c].append(x)
	for i in 2:
		var palm := Form.mesh(_palm_mesh(i == 0), fm)
		for c in fine:
			var n := _many(palm, fine[c])
			n.material_override = null
			_ranged(n, 0.0 if i == 0 else 62.0, 62.0 if i == 0 else 420.0, i == 0)
	_meadow({"root": Vector3(0.13, 0.23, 0.05), "tip": Vector3(0.44, 0.58, 0.14), "dry": Vector3(0.74, 0.68, 0.30), "bloom_a": Vector3(1.0, 0.95, 0.85), "bloom_b": Vector3(1.0, 0.44, 0.42), "flowers": 0.26, "tall": 1.0})
	await get_tree().process_frame
	_hang_doors(Color(0.62, 0.44, 0.27, 0.0))
	for i in roots_at.size():
		_seal(i, _circle(SANDY * 1.15, Form.CARVED, 6.2, SANDY), 3.4, 0.8)
	_curtain(noise)
	_sheet(Vector3(LAKE.x, 0.0, LAKE.y), Vector2(40, 40), Vector3(0.10, 0.56, 0.52), Vector3(0.03, 0.34, 0.44), Vector3(0.80, 0.86, 0.90))
	for q in pools:
		_sheet(q[0], q[1], Vector3(0.10, 0.56, 0.56), Vector3(0.03, 0.34, 0.48), Vector3(0.80, 0.86, 0.90))
	var m := Form.lists() # sand to the end of sight
	for q in [[-1300.0, -1300.0, 1300.0, -157.0], [-1300.0, 157.0, 1300.0, 1300.0], [-1300.0, -157.0, -157.0, 157.0], [157.0, -157.0, 1300.0, 157.0]]:
		Form.quad(m, Vector3(q[0], 0.5, q[3]), Vector3(q[0], 0.5, q[1]), Vector3(q[2], 0.5, q[1]), Vector3(q[2], 0.5, q[3]), Color(0, 0, 0))
	_show(Form.mesh(m, land), false)
	_ridges(fm, -2.0, [Color(0.72, 0.48, 0.28), Color(0.66, 0.42, 0.34), Color(0.62, 0.48, 0.54)], [Color(0.86, 0.62, 0.38), Color(0.80, 0.56, 0.44), Color(0.84, 0.68, 0.66)])
	_cascades(falls, Vector3(0.94, 0.70, 0.42))
	_hoops()
	_lit(Color(1.0, 0.70, 0.32, 0.32))
	_air(120, Color(1.0, 0.76, 0.46, 0.8), 0.16, Vector3(2.6, 0.15, 0.6), 1.2, 6.0)
	_shafts([[on(-72, -22), 40.0, 13.0], [on(-68, -26), 40.0, 7.0], [on(0, -30), 60.0, 14.0]], Color(0.34, 0.22, 0.09))
	_flock(Color(0.12, 0.09, 0.09, 0), 16, Vector3(0, 60, -50), 44.0, 1.8)
	petals.queue_free()

func _hoops() -> void:
	for i in 3:
		var m := Form.lists()
		for part in 3: # each ring has broken in pieces that keep their place in the air
			var pts := []
			for k in [15, 11, 13][(part + i) % 3]:
				var a: float = TAU * (k + part * 16 + i * 3) / 48
				pts.append(Vector3(sin(a), 0, cos(a)) * (10.0 + i * 4.5 + 0.8 * part) + Vector3(0, 0.9 * (part - 1), 0))
			Form.sweep(m, pts, [Vector2(1.5 - 0.3 * i, 0.4)], Vector3.UP, golden, Form.GOLD, 6, 3.0)
		for k in 8:
			var a := TAU * k / 8
			_shard(m, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (10.0 + i * 4.5) + Vector3(0, -0.9, 0)), 0.5, 2.2, Color(1.0, 0.78, 0.36), Form.LIGHT, 4)
		var n := _show(Form.mesh(m, fm), false)
		n.position = Vector3(TOMB.x, 1.0 + STEP * 5.0 + 19.0, TOMB.y)
		hoops.append(n)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 34.0), Vector3(TOMB.x, 1.0 + STEP * 5.0 + 19.0, TOMB.y)))

func tick(dt: float) -> void:
	super.tick(dt)
	for i in hoops.size():
		hoops[i].basis = Basis(Vector3(1, 0, 0), 0.30 + 0.25 * sin(_t * 0.13 + i * 2.0)) * Basis(Vector3.UP, _t * [0.20, -0.14, 0.09][i])

func turf(x: float, z: float) -> float:
	var y := height(x, z)
	if y < 0.25 or y > 1.9:
		return 0.0
	return clampf((LAKE.z + 5.0 - Vector2(x - LAKE.x, z - LAKE.y).length()) * 0.25, 0.0, 1.0) * (1.0 - clampf(_path(x, z) * 2.0, 0.0, 1.0))

func focus(p: Vector3, _v: Vector3) -> void:
	motes.global_position = p + Vector3(0, 5, 0)

func set_quality(level: int) -> void:
	if grass:
		grass.set_level(level)
	for n in ranged:
		n.visibility_range_end = n.get_meta("to") * ([0.65, 0.85, 1.0][level] if n.get_meta("to") != 62.0 else 1.0)
	motes.emitting = level > 0
	motes.visible = level > 0

func chart_ground(p: Vector3) -> Color:
	return Color(0.10, 0.34, 0.44) if height(p.x, p.z) < 0.0 else super.chart_ground(p).lerp(Color(0.44, 0.34, 0.22), 0.5)
