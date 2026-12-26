extends "res://scripts/world/map_fair.gd"
## Dungeon: the golden city at the oasis. Houses with domes of lapis round a green lake, cats of stone along the way of the sun,
## and hanging gardens that climb to a pavilion where rings of gold turn in the air. Three sun stones hold the veil.
const GATE := Vector3(0, 1.2, 114)
const SUN := Vector3(-0.75, 0.80, 0.55)
const LAKE := Vector3(-52, 46, 19) # x, z, radius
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
	tones = [[Color(0.10, 0.22, 0.05), Color(0.44, 0.56, 0.13)], [Color(0.56, 0.12, 0.26), Color(0.98, 0.44, 0.50)]]
	paths = [[Vector2(0, 120), Vector2(0, 26), 5.4, 1.2, 1.0], [Vector2(0, 26), Vector2(0, -52), 7.0, 1.0, 1.0], [Vector2(0, 60), Vector2(62, 50), 2.8, 1.0, 1.6], [Vector2(62, 50), Vector2(76, -12), 2.8, 1.6, 2.4], [Vector2(76, -12), Vector2(12, 2), 2.8, 2.4, 1.0],
		[Vector2(0, 74), Vector2(-52, 76), 2.8, 1.0, 1.6], [Vector2(-52, 76), Vector2(-82, 44), 2.6, 1.6, 1.6], [Vector2(-82, 44), Vector2(-72, -20), 2.8, 1.6, 2.2], [Vector2(-72, -20), Vector2(-12, 2), 2.8, 2.2, 1.0]]
	level_ground = [[0, 108, 11, 1.2, 1.0], [0, -30, 30, 1.0, 1.0], [0, 6, 22, 1.0, 1.0], [76, -12, 12, 2.4, 0.8], [-72, -22, 12, 2.2, 0.8], [62, 54, 12, 1.6, 0.8], [TOMB.x, TOMB.y, 40, 1.0, 0.3], [44, -60, 12, 1.4, 0.3], [LAKE.x, LAKE.y, LAKE.z + 6.0, 1.2, 0.0]]
	_raise()
	lord = on(0, -30)
	roots_at = [on(76, -12), on(-72, -22), on(62, 54)]
	_gardens()
	_gate_of_the_sun(26.0)
	for z in [92.0, 74.0, 56.0, 38.0]:
		for q in [-1.0, 1.0]:
			_cat(on(10.6 * q, z), -PI / 2 * q, 1.0)
	for q in [-1.0, 1.0]: # long basins beside the way
		_basin(Vector3(20.5 * q, 1.0, -10), Vector2(7, 30))
		for k in 5:
			_column(on(14.6 * q, 14.0 - k * 11.5))
	_rows(0.72, 6.0)
	for q in [[32, 84, 0.4], [-28, 98, 2.6], [40, 24, -1.6], [-34, 12, 1.4], [96, 30, -1.8], [-98, 10, 1.6]]:
		_sun_tower(on(q[0], q[1]))
	_fence()
	_plan_seals(1.9, 6.0)
	_oasis()
	foes = [on(0, 84), on(0, 48), on(0, 8), on(56, 48), on(70, -8), on(-46, 74), on(-68, -16), on(32, -2.4), on(-30, -5), _spot(48, -56, 1.6)]
	stones = [[_spot(8, 102, 1.6), 2.6, "ปากทางทะเลทราย"], [_spot(-30, 60, 1.6), 0.4, "โอเอซิส"], [Vector3(-2.6, 1.0 + STEP * 5, TOMB.y + 0.6), PI / 2, "สวนลอยชั้นบนสุด"]]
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
		var n := [22, 18, 14, 10][i] as int # woods on every storey, ivy down its face
		for k in n:
			var a := TAU * (k + 0.5) / n
			var e := Form._edge(a, w - 1.9, w - 1.9, 9.0)
			if e.y > 0.0 and absf(e.x) < 6.6:
				continue
			_leaf(c + Vector3(e.x, y + STEP + 1.1, e.y), Vector3(2.0, 1.4, 2.0), 8, 3.0, [0, 1, 0, 2][k % 4], 1 if k % 4 == 1 else 0)
			var f := Form._edge(a, w + 0.5, w + 0.5, 9.0)
			if k % 2 == 0:
				_leaf(c + Vector3(f.x, y + STEP - 1.7, f.y), Vector3(1.6, 0.5, 1.6), 5, 4.0, 3)
		for q in [-1.0, 1.0]:
			_palm(c + Vector3(q * (w - 2.2), y + STEP, w - 2.4), 0.8)
			falls.append([c + Vector3(q * w * 0.52, y + STEP - 0.2, w + 0.45), 2.2, STEP + 0.2, 0.0])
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
		Form.loft(m, _at(p), [[0.0, 0.62, 0.62], [0.4, 0.42, 0.42], [5.2, 0.36, 0.36], [6.0, 0.85, 0.85]], 10, SANDY * 1.25, Form.PLAIN, false)
		solids.post(p, 0.45, 6.0)
	Form.loft(m, _at(t), [[5.9, 6.2, 6.2], [6.0, 7.6, 7.6], [6.8, 7.6, 7.6]], 24, SANDY * 1.25, Form.PLAIN)
	_dome(t + Vector3(0, 6.8, 0), 6.6, 6.2, LAPIS)
	solids.post(t + Vector3(0, 5.9, 0), 7.4, 0.9)

func _dome(p: Vector3, r: float, h: float, c: Color) -> void:
	var m := _of(stone, p)
	var seg := 20 if r > 4.0 else 14
	var rows := []
	for i in 8: # it swells a little before it closes to a point
		var u := i / 7.0
		var w := r * maxf(0.012, (cos(u * PI / 2) * 0.90 + 0.34 * sin(u * PI) * (1.0 - u)))
		rows.append([h * pow(u, 0.86), w, w])
	Form.loft(m, _at(p), rows, seg, c, Form.TILE, false)
	Form.loft(m, _at(p), [[-0.02 * r, r * 1.0, r * 1.0], [r * 0.07, r * 1.03, r * 1.03]], seg, golden, Form.GOLD, false)
	Form.loft(m, _at(p + Vector3(0, h * 0.97, 0)), [[0.0, 0.05, 0.05], [r * 0.10, r * 0.07, r * 0.07], [r * 0.20, 0.03, 0.03], [r * 0.26, r * 0.045, r * 0.045], [r * 0.50, 0.01, 0.01]], 8, golden, Form.GOLD, false)
	solids.post(p, r * 0.9, h * 0.55)

## Two leaning towers with a disc of the sun between them.
func _gate_of_the_sun(z: float) -> void:
	var c := on(0, z)
	var m := _of(stone, c)
	for q in [-1.0, 1.0]:
		var p := c + Vector3(13.4 * q, -1.0, 0)
		Form.loft(m, _at(p), [[0.0, 7.4, 4.0, 9.0], [21.0, 5.9, 2.7, 9.0]], 20, SANDY * 1.05, Form.CARVED, false)
		Form.loft(m, _at(p), [[20.4, 6.0, 2.8, 9.0], [21.4, 7.2, 4.0, 9.0], [22.4, 7.2, 4.0, 9.0]], 20, SANDY * 1.25, Form.PLAIN)
		Form.loft(m, _at(p), [[19.0, 6.12, 2.9, 9.0], [20.0, 6.06, 2.84, 9.0]], 20, LAPIS, Form.PLAIN, false)
		solids.add(p + Vector3(0, 11.0, 0), Vector3(13.6, 22.6, 7.0))
		for x in [-3.0, 3.0]: # flags
			Form.block(m, _at(p + Vector3(x, 0.5, 4.3)), Vector3(0.3, 28.0, 0.3), Color(0.42, 0.24, 0.13))
			for s in [1.0, -1.0]:
				var l := [Vector3(0.0, 25.0, 0.0), Vector3(0.0, 28.0, 0.0), Vector3(3.4, 27.2, 0.7), Vector3(3.2, 24.6, 0.7)]
				if s < 0.0:
					l.reverse()
				Form.quad(m, p + Vector3(x, 0.5, 4.3) + l[0], p + Vector3(x, 0.5, 4.3) + l[1], p + Vector3(x, 0.5, 4.3) + l[2], p + Vector3(x, 0.5, 4.3) + l[3], CLOTH[0] if x < 0.0 else CLOTH[2])
	Form.loft(m, _at(c), [[14.0, 7.6, 2.2, 8.0], [17.4, 7.4, 2.0, 8.0]], 16, SANDY * 1.15, Form.CARVED)
	Form.quad(m, c + Vector3(-7.4, 14.0, -2.1), c + Vector3(-7.4, 14.0, 2.1), c + Vector3(7.4, 14.0, 2.1), c + Vector3(7.4, 14.0, -2.1), SANDY * 0.8)
	solids.add(c + Vector3(0, 15.7, 0), Vector3(15.0, 3.4, 4.2))
	var o := Transform3D(Basis(Vector3.RIGHT, PI / 2), c + Vector3(0, 20.6, 0.4))
	Form.loft(m, o, [[-0.5, 3.5, 3.5], [0.5, 3.5, 3.5]], 28, golden, Form.GOLD)
	Form.loft(m, o, [[-0.4, 2.7, 2.7], [0.6, 2.7, 2.7]], 28, Color(1.0, 0.74, 0.30), Form.LIGHT)
	for q in [-1.0, 1.0]:
		var pts := []
		for i in 7: # wings
			var u := i / 6.0
			pts.append(c + Vector3(q * (3.2 + 7.0 * u), 20.6 + 2.4 * sin(u * 2.4), 0.2))
		Form.sweep(m, pts, [Vector2(2.6, 0.5), Vector2(2.4, 0.5), Vector2(2.0, 0.45), Vector2(1.6, 0.4), Vector2(1.2, 0.35), Vector2(0.8, 0.3), Vector2(0.2, 0.2)], Vector3(0, 0, 1), LAPIS.lerp(TEAL, 0.4), Form.PLAIN, 8, 3.0)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 15.0), c + Vector3(0, 20.6, 1.0)))

## A cat of stone that keeps watch, with a collar of gold.
func _cat(p: Vector3, yaw: float, s: float) -> void:
	var m := _of(stone, p)
	var xf := _at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color(0.20, 0.19, 0.24)
	Form.loft(m, xf, [[-1.0, 1.7, 2.5, 7.0], [1.2, 1.55, 2.3, 7.0]], 16, SANDY * 1.1, Form.CARVED)
	var o := xf.translated_local(Vector3(0, 1.2, 0))
	Form.loft(m, o, [[0.0, 1.05, 1.55, 2.4, 0.0, 0.0, -0.35], [0.9, 1.08, 1.45, 2.3, 0.0, 0.0, -0.30], [2.0, 0.86, 1.0, 2.0, 0.0, 0.0, 0.05], [3.0, 0.62, 0.66, 2.0, 0.0, 0.0, 0.42], [3.5, 0.46, 0.50, 2.0, 0.0, 0.0, 0.52]], 14, c, Form.PLAIN, false)
	for q in [-1.0, 1.0]:
		Form.loft(m, o, [[0.0, 0.26, 0.50, 2.0, 0.0, 0.42 * q, 1.35], [0.3, 0.24, 0.30, 2.0, 0.0, 0.42 * q, 1.18], [2.4, 0.26, 0.28, 2.0, 0.0, 0.36 * q, 0.80]], 8, c, Form.PLAIN, false)
		_shard(m, o * Transform3D(Basis(Vector3(0, 0, 1), -0.16 * q), Vector3(0.34 * q, 4.25, 0.55)), 0.22, 0.85, c, Form.PLAIN, 4)
		Form.loft(m, o, [[4.02, 0.02, 0.02, 2.0, 0.0, 0.24 * q, 1.18], [4.08, 0.11, 0.06, 2.0, 0.0, 0.24 * q, 1.18], [4.14, 0.02, 0.02, 2.0, 0.0, 0.24 * q, 1.18]], 6, Color(1.0, 0.78, 0.30), Form.LIGHT, false)
	Form.loft(m, o, [[3.4, 0.42, 0.44, 2.0, 0.0, 0.0, 0.56], [3.8, 0.60, 0.62, 2.0, 0.0, 0.0, 0.66], [4.2, 0.58, 0.58, 2.0, 0.0, 0.0, 0.64], [4.55, 0.36, 0.36, 2.0, 0.0, 0.0, 0.56], [4.65, 0.05, 0.05, 2.0, 0.0, 0.0, 0.54]], 12, c, Form.PLAIN, false)
	Form.loft(m, o, [[2.86, 0.72, 0.76, 2.0, 0.0, 0.0, 0.36], [3.2, 0.60, 0.62, 2.0, 0.0, 0.0, 0.46]], 14, golden, Form.GOLD, false)
	solids.add(p + Vector3(0, 1.5 * s, 0), Vector3(3.0, 5.4, 4.4) * s, yaw)
	homes.append([p.x, p.z, 3.0])

func _column(p: Vector3) -> void: # a bundle of reeds that opens on top
	var m := _of(stone, p)
	Form.loft(m, _at(p), [[-1.0, 1.5, 1.5], [0.5, 1.5, 1.5], [0.6, 1.05, 1.05], [2.0, 1.2, 1.2], [8.6, 0.92, 0.92], [9.4, 1.0, 1.0], [11.0, 1.9, 1.9], [11.3, 1.9, 1.9]], 16, SANDY * 1.12, Form.CARVED)
	for y in [0.7, 8.4, 9.2]:
		Form.loft(m, _at(p), [[y, 1.13, 1.13], [y + 0.35, 1.13, 1.13]], 16, golden if y > 1.0 else TEAL, Form.GOLD if y > 1.0 else Form.PLAIN, false)
	Form.loft(m, _at(p + Vector3(0, 11.3, 0)), [[0.0, 0.3, 0.3], [0.7, 0.95, 0.95], [1.2, 0.9, 0.9], [1.2, 0.6, 0.6]], 12, golden, Form.GOLD, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 5.0), p + Vector3(0, 12.8, 0)))
	Form.loft(m, _at(p + Vector3(0, 12.3, 0)), [[0.0, 0.6, 0.6], [0.7, 0.42, 0.42], [1.7, 0.04, 0.04]], 8, Color(1.0, 0.62, 0.22), Form.LIGHT, false)
	solids.post(p - Vector3(0, 1, 0), 1.15, 12.6)

func _basin(c: Vector3, s: Vector2) -> void:
	var m := _of(stone, c)
	for q in [-1.0, 1.0]:
		Form.block(m, _at(c + Vector3(q * s.x * 0.5, 0, 0)), Vector3(0.8, 0.7, s.y + 0.8), SANDY * 1.2)
		Form.block(m, _at(c + Vector3(0, 0, q * s.y * 0.5)), Vector3(s.x + 0.8, 0.7, 0.8), SANDY * 1.2)
		for i in 5:
			_leaf(c + Vector3(q * (s.x * 0.5 + 1.5), 0.4, (i - 2) * s.y * 0.22), Vector3(1.0, 0.6, 1.8), 7, 1.7, 2 if i % 2 else 1, i % 2)
	solids.add(c + Vector3(0, 0.1, 0), Vector3(s.x + 0.8, 1.2, s.y + 0.8))
	pools.append([c + Vector3(0, 0.55, 0), s])
var pools: Array = []

func _sun_tower(p: Vector3) -> void:
	var m := _of(stone, p)
	Form.loft(m, _at(p), [[-2.0, 2.9, 2.9, 5.0], [1.0, 2.5, 2.5, 5.0], [17.0, 1.8, 1.8, 5.0]], 16, SANDY * 1.1, Form.CARVED, false)
	Form.loft(m, _at(p), [[16.6, 1.8, 1.8, 5.0], [17.4, 3.0, 3.0, 4.0], [18.0, 3.0, 3.0, 4.0]], 16, SANDY * 1.25, Form.PLAIN)
	for k in 4:
		var a := PI / 4 + k * PI / 2
		Form.loft(m, _at(p + Vector3(sin(a) * 2.2, 18.0, cos(a) * 2.2)), [[0.0, 0.25, 0.25], [3.0, 0.22, 0.22]], 6, SANDY * 1.25, Form.PLAIN, false)
	Form.loft(m, _at(p), [[20.9, 2.2, 2.2, 4.0], [21.0, 2.8, 2.8, 4.0], [21.5, 2.8, 2.8, 4.0]], 16, SANDY * 1.25, Form.PLAIN)
	Form.loft(m, _at(p + Vector3(0, 18.6, 0)), [[0.0, 0.1, 0.1], [0.5, 0.8, 0.8], [1.4, 0.5, 0.5], [2.0, 0.05, 0.05]], 8, Color(1.0, 0.66, 0.26), Form.LIGHT, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 8.0), p + Vector3(0, 19.6, 0)))
	_dome(p + Vector3(0, 21.5, 0), 2.6, 3.8, TEAL)
	solids.post(p - Vector3(0, 2, 0), 2.4, 23.0)
	homes.append([p.x, p.z, 4.4])

## A house of clay: thick smooth walls, a dome or a roof garden, an awning over the door.
func _house(p: Vector3, yaw: float, w: float, d: float, h: float) -> void:
	var m := _of(stone, p)
	var xf := _at(p, yaw)
	var c: Color = plaster[rng.randi() % plaster.size()] * rng.randf_range(0.95, 1.08)
	var x := w * 0.56
	var z := d * 0.54
	h = h * 0.86
	Form.loft(m, xf, [[-2.5, x + 0.2, z + 0.2, 6.0], [0.0, x + 0.1, z + 0.1, 6.0], [h, x - 0.15, z - 0.15, 6.0]], 16, c, Form.COTTAGE, false)
	Form.loft(m, xf, [[h - 0.1, x - 0.1, z - 0.1, 6.0], [h + 0.15, x + 0.2, z + 0.2, 6.0], [h + 0.8, x + 0.2, z + 0.2, 6.0], [h + 0.8, x - 0.25, z - 0.25, 6.0], [h + 0.2, x - 0.25, z - 0.25, 6.0]], 16, c * 1.10, Form.PLAIN)
	solids.add(p + Vector3(0, h * 0.5 - 0.9, 0), Vector3(x * 1.92, h + 2.2, z * 1.92), yaw)
	match rng.randi() % 3:
		0, 1:
			var r := minf(x, z) * 0.80
			Form.loft(m, xf.translated_local(Vector3(0, h + 0.2, 0)), [[0.0, r * 1.02, r * 1.02], [1.2, r, r]], 16, c * 1.05, Form.PLAIN, false)
			_dome(p + Vector3(0, h + 1.3, 0), r, r * 1.05, [LAPIS, TEAL, Color(0.62, 0.30, 0.13), Color(0.70, 0.62, 0.50)][rng.randi() % 4])
		_:
			for q in 3:
				_leaf(xf * Vector3((q - 1) * x * 0.6, h + 0.9, -z * 0.4), Vector3(0.9, 0.7, 0.9), 6, 1.6, [2, 0, 1][q], 1 if q == 2 else 0)
			for s in [1.0, -1.0]: # a sail for shade
				var l := [Vector3(-x, h + 2.6, z), Vector3(-x, h + 3.6, -z * 0.2), Vector3(x, h + 3.2, -z * 0.2), Vector3(x, h + 2.3, z)]
				if s < 0.0:
					l.reverse()
				Form.quad(m, xf * l[0], xf * l[1], xf * l[2], xf * l[3], CLOTH[(homes.size()) % 4] * (1.0 if s > 0 else 0.6))
			for q in [-1.0, 1.0]:
				Form.block(m, xf.translated_local(Vector3(x * 0.96 * q, h, z * 0.96)), Vector3(0.14, 2.6, 0.14), Color(0.40, 0.24, 0.14))
	var e := xf.translated_local(Vector3(w * 0.14, 0, z + 0.05)) # door and awning
	Form.block(m, e, Vector3(1.5, 2.3, 0.3), Color(0.10, 0.34, 0.40), Form.WOOD)
	var col: Color = CLOTH[homes.size() % 4]
	for i in 5:
		var a := -1.6 + i * 0.64
		for s in [1.0, -1.0]:
			var l := [e * Vector3(a, 2.35, 1.9), e * Vector3(a, 3.2, 0.0), e * Vector3(a + 0.64, 3.2, 0.0), e * Vector3(a + 0.64, 2.35, 1.9)]
			if s < 0.0:
				l.reverse()
			Form.quad(m, l[0], l[1], l[2], l[3], (col if i % 2 == 0 else Color(0.78, 0.70, 0.58)) * (1.0 if s > 0 else 0.6))
	for q in [-1.0, 1.0]: # jars
		Form.loft(m, e.translated_local(Vector3(1.5 * q, 0, 0.6)), [[0.0, 0.22, 0.22], [0.35, 0.42, 0.42], [0.75, 0.34, 0.34], [0.95, 0.18, 0.18], [1.1, 0.26, 0.26]], 8, Color(0.60, 0.28, 0.16) if q > 0 else TEAL, Form.PLAIN, false)
	homes.append([p.x, p.z, maxf(w, d) * 0.74])

func _palm(p: Vector3, s: float) -> void:
	_put(palms, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))

func _oasis() -> void:
	for i in 260:
		var a := rng.randf() * TAU
		var r := LAKE.z + 1.0 + rng.randf() * 15.0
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
	for i in 90: # a few along the ways and in the dunes
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 122.0
		var x := sin(a) * r
		var z := cos(a) * r
		if _soil(x, z, 1.4, 1.6, 0.8) and not (z < -46.0 and absf(x) < 40.0):
			var p := on(x, z)
			_palm(p, rng.randf_range(0.8, 1.3))
			solids.post(p - Vector3(0, 1, 0), 0.35, 5.0)
			_leaf(p + Vector3(0.8, 0.35, 0.3), Vector3(0.9, 0.5, 0.9), 5, 1.4, 2, 0)
	for i in 16:
		var a := i * 2.4
		var d := 1.5 + 2.6 * sqrt(i)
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
	for q in [["one", Vector3(0.52, 0.335, 0.175)], ["two", Vector3(0.64, 0.45, 0.26)], ["path", Vector3(0.52, 0.38, 0.26)], ["rock", Vector3(0.56, 0.34, 0.23)], ["sand", Vector3(0.42, 0.36, 0.17)], ["oasis", Vector3(LAKE.x, LAKE.y, LAKE.z + 13.0)], ["bloom_a", Vector3(0.80, 0.60, 0.38)], ["bloom_b", Vector3(0.68, 0.47, 0.28)], ["shore", 0.0]]:
		land.set_shader_parameter(q[0], q[1])
	fm.set_shader_parameter("mossy", Vector3(0.62, 0.45, 0.28))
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
	_sheet(Vector3(LAKE.x, 0.0, LAKE.y), Vector2(60, 60), Vector3(0.10, 0.56, 0.52), Vector3(0.03, 0.34, 0.44), Vector3(0.80, 0.86, 0.90))
	for q in pools:
		_sheet(q[0], q[1], Vector3(0.10, 0.56, 0.56), Vector3(0.03, 0.34, 0.48), Vector3(0.80, 0.86, 0.90))
	var m := Form.lists() # sand to the end of sight
	for q in [[-1300.0, -1300.0, 1300.0, -157.0], [-1300.0, 157.0, 1300.0, 1300.0], [-1300.0, -157.0, -157.0, 157.0], [157.0, -157.0, 1300.0, 157.0]]:
		Form.quad(m, Vector3(q[0], 0.5, q[3]), Vector3(q[0], 0.5, q[1]), Vector3(q[2], 0.5, q[1]), Vector3(q[2], 0.5, q[3]), Color(0, 0, 0))
	_show(Form.mesh(m, land), false)
	_ridges(fm, -2.0, [Color(0.72, 0.48, 0.28), Color(0.66, 0.42, 0.34), Color(0.62, 0.48, 0.54)], [Color(0.86, 0.62, 0.38), Color(0.80, 0.56, 0.44), Color(0.84, 0.68, 0.66)])
	_cascades(falls, Vector3(0.80, 0.96, 1.0))
	_hoops()
	_lit(Color(1.0, 0.70, 0.32, 0.32))
	_air(60, Color(1.0, 0.86, 0.60, 0.8), 0.12, Vector3(0.7, 0.1, 0.2), 0.8, 6.0)
	_flock(Color(0.92, 0.90, 0.86, 0), 11, Vector3(0, 60, -50), 44.0, 1.8)
	petals.queue_free()

func _hoops() -> void:
	for i in 3:
		var m := Form.lists()
		var pts := []
		for k in 49:
			var a := TAU * k / 48
			pts.append(Vector3(sin(a), 0, cos(a)) * (10.0 + i * 4.5))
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
	return clampf((LAKE.z + 9.0 - Vector2(x - LAKE.x, z - LAKE.y).length()) * 0.25, 0.0, 1.0) * (1.0 - clampf(_path(x, z) * 2.0, 0.0, 1.0))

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
