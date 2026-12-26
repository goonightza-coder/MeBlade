extends "res://scripts/world/map_fair.gd"
## Dungeon: the coral city. Houses of shell and mother of pearl on bright sand, gardens of soft coral, whales overhead,
## and a palace of white domes before a scallop as big as a hill. Three black pearls keep the veil. Nobody needs air: it is a spell.
const GATE := Vector3(0, 1.0, 112)
const SUN := Vector3(-0.30, 1.0, 0.25)
const PALACE := Vector2(0, -82)
const PEARL := Color(0.66, 0.61, 0.58)
const CORAL := [Color(0.92, 0.30, 0.30), Color(0.98, 0.50, 0.24), Color(0.90, 0.34, 0.62), Color(0.58, 0.32, 0.86), Color(0.98, 0.74, 0.28), Color(0.22, 0.66, 0.74)]
var swimmers: Array = []
var lamps_at: Array = []

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + hills.get_noise_2d(x * 1.6 + 60.0, z * 1.6) * 12.0
	var y := 2.0 + hills.get_noise_2d(x, z) * 7.0 + hills.get_noise_2d(x * 3.2, z * 3.2 + 40.0) * 1.3
	y += 9.0 * exp(-Vector2(x - 88, z + 30).length_squared() / 700.0) + 8.0 * exp(-Vector2(x + 92, z - 40).length_squared() / 800.0)
	return y + 30.0 * smoothstep(114.0, 158.0, r)

func _taken(x: float, z: float, _room: float) -> bool:
	return Vector2(x, z).length() > 104.0 or Vector2(x - PALACE.x, z - PALACE.y).length() < 40.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 19
	hills.seed = 21
	hills.frequency = 0.013
	hills.fractal_octaves = 2
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 124.0
	sky_top = 66.0
	ring = 14.0
	hue = Color(0.85, 0.45, 1.0)
	veil_hue = Vector3(0.30, 0.80, 1.0)
	white = PEARL
	window = Color(1.0, 0.86, 0.52)
	tones = [[Color(0.10, 0.40, 0.36), Color(0.42, 0.86, 0.60)], [Color(0.60, 0.16, 0.40), Color(1.0, 0.60, 0.72)], [Color(0.42, 0.20, 0.66), Color(0.86, 0.62, 1.0)], [Color(0.72, 0.28, 0.12), Color(1.0, 0.76, 0.40)]]
	paths = [[Vector2(0, 118), Vector2(-6, 80), 4.0, 1.0, 1.4], [Vector2(-6, 80), Vector2(6, 48), 4.0, 1.4, 1.6], [Vector2(6, 48), Vector2(0, 18), 4.0, 1.6, 1.0], [Vector2(0, 18), Vector2(0, -56), 5.0, 1.0, 1.0],
		[Vector2(6, 48), Vector2(54, 58), 2.8, 1.6, 1.4], [Vector2(54, 58), Vector2(80, 14), 2.8, 1.4, 2.0], [Vector2(80, 14), Vector2(0, 14), 2.8, 2.0, 1.0], [Vector2(0, 14), Vector2(-58, 26), 2.8, 1.0, 2.0], [Vector2(-58, 26), Vector2(-80, -34), 2.8, 2.0, 2.6], [Vector2(80, 14), Vector2(68, -58), 2.8, 2.0, 2.4]]
	level_ground = [[0, 106, 12, 1.0, 0.7], [80, 14, 12, 2.0, 0.7], [-80, -34, 12, 2.6, 0.7], [54, 60, 12, 1.4, 0.7], [0, 16, 14, 1.0, 0.9], [0, -30, 21, 1.0, 0.8], [PALACE.x, PALACE.y, 30, 1.0, 0.4], [-58, 28, 9, 2.0, 0.7], [68, -60, 11, 2.4, 0.7]]
	_raise()
	lord = on(0, -30)
	roots_at = [on(80, 14), on(-80, -34), on(54, 60)]
	_palace()
	for q in [[-4, 90, 0.2, 10.0, 9.0], [2, 60, 0.35, 10.0, 9.0], [2, 32, -0.2, 10.0, 9.0], [0, -8, 0.0, 11.0, 9.5], [-32, 20, 1.75, 8.0, 7.5], [40, 14, 1.55, 8.0, 7.5]]:
		_coral_arch(on(q[0], q[1]), q[2], q[3], q[4])
	_homes_of_shell()
	_fence()
	_plan_seals(2.3, 2.8)
	_garden()
	foes = [on(-5, 82), on(4, 50), on(0, 16), on(48, 54), on(72, 18), on(-52, 24), on(-74, -28), on(68, -52), on(34, 14), on(-30, 20)]
	stones = [[_spot(9, 98, 1.6), 2.6, "ปากทางใต้ทะเล"], [_spot(-9, 20, 1.6), 0.4, "ลานเมืองปะการัง"], [_spot(-26, -62, 1.6), 0.0, "ข้างวังบาดาล"]]
	finds = [[Vector3(7.0, 4.0, -80), -0.6, 2], [_spot(88, 8), -1.0, 0], [_spot(-88, -40), 0.9, 0], [_spot(60, 68), -2.5, 0], [_spot(-20, 80), 1.0, 1], [_spot(72, -68), -0.6, 1], [_spot(-44, -80), 0.5, 0], [_spot(100, 44), 0.5, 0]]

# ---------------------------------------------------------------- the palace
func _palace() -> void:
	var c := Vector3(PALACE.x, 1.0, PALACE.y)
	var m := _of(stone, c)
	for i in 6: # round steps
		var r := 24.0 - i * 1.0
		Form.loft(m, _at(c), [[i * 0.5 - 0.6, r, r], [i * 0.5 + 0.38, r, r], [i * 0.5 + 0.5, r - 0.14, r - 0.14]], 36, PEARL * (0.92 + 0.02 * i), Form.PLAIN)
		solids.post(c - Vector3(0, 1, 0), r, 1.5 + i * 0.5)
	var y := c.y + 3.0
	var o := Vector3(c.x, y, c.z)
	for i in 12: # pillars that open like flowers
		var a := TAU * (i + 0.5) / 12
		var p := o + Vector3(sin(a) * 16.0, 0, cos(a) * 16.0)
		Form.loft(m, _at(p), [[0.0, 1.3, 1.3], [0.8, 0.85, 0.85], [5.0, 0.62, 0.62], [9.0, 0.80, 0.80], [11.0, 2.2, 2.2], [11.6, 3.4, 3.4]], 12, PEARL, Form.PLAIN, false)
		solids.post(p, 0.95, 11.5)
	Form.loft(m, _at(o), [[11.2, 14.0, 14.0], [11.4, 19.0, 19.0], [12.2, 19.8, 19.8], [13.0, 19.2, 19.2], [13.2, 17.0, 17.0]], 40, PEARL * 1.06, Form.PLAIN)
	Form.loft(m, _at(o), [[12.0, 19.86, 19.86], [12.4, 19.86, 19.86]], 40, golden, Form.GOLD, false)
	solids.post(o + Vector3(0, 11.3, 0), 19.0, 1.9)
	_dome(o + Vector3(0, 13.0, 0), 15.0, 13.5, Color(0.22, 0.62, 0.70))
	for i in 6: # smaller domes round the great one, on drums with windows
		var a := TAU * i / 6 + 0.52
		var p := o + Vector3(sin(a) * 21.5, 0, cos(a) * 21.5)
		if cos(a) > 0.8:
			continue
		Form.loft(m, _at(p - Vector3(0, 4, 0)), [[0.0, 4.2, 4.2], [4.0, 3.9, 3.9], [15.0, 3.5, 3.5], [15.6, 4.4, 4.4]], 18, PEARL, Form.COTTAGE)
		solids.post(p - Vector3(0, 4, 0), 4.0, 15.6)
		_dome(p + Vector3(0, 11.6, 0), 4.3, 4.8, [Color(0.86, 0.42, 0.52), Color(0.54, 0.40, 0.80), Color(0.92, 0.60, 0.36)][i % 3])
	# the back wall with the hidden door, and the great scallop behind it all
	Form.loft(m, _at(o + Vector3(0, 0, -11.0)), [[0.0, 7.0, 1.4, 5.0], [9.6, 6.4, 1.2, 5.0]], 20, PEARL, Form.PLAIN)
	solids.add(o + Vector3(0, 4.8, -11.0), Vector3(14, 9.6, 2.8))
	_door(o + Vector3(0, 0, -9.5), 0.0, "vault", Color(0.45, 0.85, 1.0), 3.0, 4.2)
	_scallop(Vector3(0, -2.0, -112), 0.0, 46.0, Color(0.96, 0.62, 0.60), Color(1.0, 0.88, 0.78), 0.14)
	for q in [-1.0, 1.0]:
		_scallop(Vector3(40 * q, 0.0, -104), -0.35 * q, 24.0, Color(0.72, 0.50, 0.86), Color(0.94, 0.84, 0.98), 0.12)

## A smooth dome with a pearl on it.
func _dome(p: Vector3, r: float, h: float, c: Color) -> void:
	var m := _of(stone, p)
	var rows := []
	for i in 9:
		var u := i / 8.0
		rows.append([sin(u * PI / 2) * h, maxf(0.05, r * (cos(u * PI / 2) * 0.94 + 0.10 * sin(u * PI))), maxf(0.05, r * (cos(u * PI / 2) * 0.94 + 0.10 * sin(u * PI)))])
	Form.loft(m, _at(p), rows, 28 if r > 8.0 else 16, c, Form.TILE, false)
	Form.loft(m, _at(p), [[0.0, r * 1.02, r * 1.02], [r * 0.06, r * 1.04, r * 1.04]], 28 if r > 8.0 else 16, golden, Form.GOLD, false)
	var b := r * 0.10
	Form.loft(m, _at(p + Vector3(0, h - b * 0.2, 0)), [[0.0, b * 0.9, b * 0.9], [b * 0.8, b * 0.4, b * 0.4], [b * 1.4, b * 1.1, b * 1.1], [b * 2.3, b * 1.45, b * 1.45], [b * 3.2, b * 1.1, b * 1.1], [b * 3.8, 0.05, 0.05]], 12, Color(1.0, 0.92, 0.84), Form.LIGHT, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * r * 0.9), p + Vector3(0, h + b * 2.0, 0)))
	solids.post(p, r * 0.92, h * 0.5)
	solids.post(p + Vector3(0, h * 0.5, 0), r * 0.62, h * 0.36)

## A fan of ribs. It leans back by "lean".
func _scallop(p: Vector3, yaw: float, r: float, inner: Color, rim: Color, lean: float) -> void:
	var m := _of(stone, p)
	var xf := _at(p, yaw) * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3.ZERO)
	var n := 15
	var at := func(i: int, k: int) -> Vector3: # i counts half ribs, k goes outward
		var a := (float(i) / (n * 2) - 0.5) * 2.75
		var u := k / 6.0
		var bump := (0.045 if i % 2 else -0.030) * r * u
		var d := r * u * (1.0 + (0.035 if i % 2 else 0.0) * u) * (0.86 + 0.14 * cos(a))
		return xf * Vector3(sin(a) * d, cos(a) * d + r * 0.06, sin(u * PI * 0.85) * r * 0.20 + bump)
	for side in 2:
		var from: int = m[0].size()
		for i in n * 2 + 1:
			for k in 7:
				var v: Vector3 = at.call(i, k)
				var ax: Vector3 = at.call(mini(i + 1, n * 2), k) - at.call(maxi(i - 1, 0), k)
				var ay: Vector3 = at.call(i, mini(k + 1, 6)) - at.call(i, maxi(k - 1, 0))
				var nn := ax.cross(ay).normalized() if ax.length() > 0.001 else xf.basis.z
				m[0].append(v)
				m[1].append(nn if side == 0 else -nn)
				m[2].append(Form.ink(inner.lerp(rim, clampf(k / 6.0 + 0.12 * (i % 2), 0, 1)), Form.PLAIN))
				m[3].append(Vector2.ZERO)
				m[4].append(Vector2(i, k))
		for i in n * 2:
			for k in 6:
				var q := from + i * 7 + k
				m[5].append_array(PackedInt32Array([q, q + 1, q + 7, q + 7, q + 1, q + 8] if side == 0 else [q, q + 7, q + 1, q + 7, q + 8, q + 1]))

func _coral_arch(p: Vector3, yaw: float, w: float, h: float) -> void:
	var c: Color = CORAL[rng.randi() % 5]
	_arch(p, yaw, w, h, c, Form.PLAIN, 1.2, -1)
	var m := _of(stone, p)
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		var o: Vector3 = _at(p, yaw) * Vector3(-cos(a) * (w * 0.5 + 0.9), sin(a) * h + 0.6, 0)
		var u: Vector3 = _at(p, yaw).basis * Vector3(-cos(a), sin(a) * 0.9, sin(i * 2.4) * 0.6)
		_branch(m, o, u.normalized(), 1.6 + 0.8 * sin(i * 3.0), 0.26, c.lerp(Color(1, 0.9, 0.85), 0.15 * (i % 3)), 1)
	for q in [-1.0, 1.0]:
		_leaf(_at(p, yaw) * Vector3(q * (w * 0.5 + 1.6), 0.5, 0.6), Vector3(1.4, 0.8, 1.4), 9, 1.6, 1, 1 + (rng.randi() % 3))

## An arm of coral that forks. Every tip is pale.
func _branch(m: Array, p: Vector3, dir: Vector3, l: float, r: float, c: Color, deep: int) -> void:
	var side := dir.cross(Vector3(0.3, 0.2, 0.93)).normalized()
	var e := p + dir * l + side * l * 0.12
	Form.sweep(m, [p, p.lerp(e, 0.5) - side * l * 0.05, e], [Vector2.ONE * r * 2.0, Vector2.ONE * r * 1.7, Vector2.ONE * r * (1.3 if deep > 0 else 0.7)], Vector3(0.1, 0.2, 1), c.lerp(Color(1.0, 0.90, 0.84), 0.0 if deep > 0 else 0.30), Form.PLAIN, 4, 2.0)
	if deep <= 0:
		return
	for i in 2:
		var a := i * 2.4 + p.x * 3.0 + l
		var d := (dir + (side * cos(a) + dir.cross(side) * sin(a)) * 0.62 + Vector3(0, 0.12, 0)).normalized()
		_branch(m, e - dir * r * 0.4, d, l * 0.72, r * 0.72, c, deep - 1)

func _coral(p: Vector3, s: float, c: Color) -> void:
	var m := _of(stone, p)
	for i in 2:
		var a := i * 2.6 + p.x
		_branch(m, p + Vector3(sin(a), 0, cos(a)) * s * 0.25 - Vector3(0, 0.3, 0), Vector3(sin(a) * 0.35, 1.0, cos(a) * 0.35).normalized(), s, s * 0.17, c, 2)
	solids.post(p - Vector3(0, 1, 0), s * 0.5, s * 2.0 + 1.0)

# ---------------------------------------------------------------- houses of shell
func _homes_of_shell() -> void:
	for i in 12:
		var a := TAU * (i + 0.5) / 12
		_try_house(sin(a) * 21.0, 16 + cos(a) * 21.0, a + PI)
	_rows(0.66, 6.0)

func _house(p: Vector3, yaw: float, w: float, _d: float, h: float) -> void:
	var m := _of(stone, p)
	var kind := rng.randi() % 3
	var r := w * 0.56
	var c: Color = [Color(0.88, 0.42, 0.34), Color(0.84, 0.62, 0.40), Color(0.50, 0.40, 0.82), Color(0.92, 0.62, 0.26), Color(0.26, 0.60, 0.66)][rng.randi() % 5]
	var xf := _at(p, yaw)
	var top := 0.0
	if kind == 0: # a spiral shell standing on its mouth
		var rows := []
		top = h * 1.75
		for i in 15:
			var u := i / 14.0
			var k := pow(1.0 - u, 0.82) * (1.0 + (0.10 if i % 2 else -0.05))
			rows.append([-1.5 + (top + 1.5) * u, maxf(0.05, r * k), maxf(0.05, r * k), 2.0, u * 2.0, r * 0.35 * u * u, 0.0])
		Form.loft(m, xf, rows, 16, c, Form.PLAIN, false)
	elif kind == 1: # a drum with a dome
		top = h * 0.80
		Form.loft(m, xf, [[-1.5, r * 1.06, r * 1.06], [0.3, r, r], [top, r * 0.94, r * 0.94]], 18, PEARL, Form.COTTAGE, false)
		_dome(p + Vector3(0, top, 0), r * 1.04, r * 0.95, c * 0.85)
	else: # an urchin: round and low, with a chimney of coral
		top = r * 1.35
		var rows := []
		for i in 9:
			var u := i / 8.0
			rows.append([-1.0 + (top + 1.0) * u, maxf(0.05, r * 1.08 * sin(PI * (0.30 + 0.70 * u))), maxf(0.05, r * 1.08 * sin(PI * (0.30 + 0.70 * u)))])
		Form.loft(m, xf, rows, 18, c, Form.PLAIN, false)
		_branch(m, xf * Vector3(r * 0.4, top * 0.8, -r * 0.2), Vector3(0.2, 1, 0).normalized(), 1.5, 0.3, CORAL[rng.randi() % 5], 1)
	for i in 3: # round windows and a round door
		if kind == 1 and i != 1:
			continue
		var a := yaw + (i - 1) * 0.95
		var k := r * (0.97 if kind == 1 else (0.93 if kind == 0 else 1.05))
		var y := 1.15 if i == 1 else 2.0
		var s := 1.15 if i == 1 else 0.55
		var o := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(sin(a) * k, y, cos(a) * k))
		Form.loft(m, o, [[-0.4, s * 1.22, s * 1.22], [0.20, s * 1.22, s * 1.22]], 14, golden if i == 1 else PEARL, Form.GOLD if i == 1 else Form.PLAIN)
		Form.loft(m, o, [[0.0, s, s], [0.24, s, s]], 14, window if i != 1 else Color(0.40, 0.90, 1.0), Form.LIGHT)
	_leaf(xf * Vector3(r * 0.9, 0.4, r * 0.7), Vector3(0.9, 0.5, 0.9), 6, 1.3, 1, 1 + rng.randi() % 3)
	solids.post(p - Vector3(0, 2, 0), r * 1.02, minf(top, 7.0) + 2.0)
	homes.append([p.x, p.z, w * 0.72])

func _garden() -> void:
	for i in 520:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 120.0
		var x := sin(a) * r
		var z := cos(a) * r
		if not _soil(x, z, 1.5, 1.8, -50.0):
			continue
		var p := on(x, z)
		var s := rng.randf_range(0.8, 1.9)
		match i % 8:
			0:
				_coral(p, s * 0.85, CORAL[rng.randi() % 6])
			2, 3: # sea trees that sway
				_put(slim if i % 3 else blossom, p, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(s, s * 1.2, s) * 0.9), p))
				solids.post(p - Vector3(0, 1, 0), 0.35 * s, 4.0)
			4:
				lamps_at.append(p + Vector3(0, rng.randf_range(5.0, 20.0), 0))
			_:
				_leaf(p + Vector3(0, 0.4 * s, 0), Vector3(1.2, 0.7, 1.2) * s, 9, 1.6 * s, [1, 0, 1][i % 3], rng.randi() % 4)
	for i in 5:
		var q: Vector2 = [Vector2(36, 78), Vector2(-40, 62), Vector2(-96, 4), Vector2(98, -34), Vector2(40, -44)][i]
		_scallop(on(q.x, q.y) - Vector3(0, 0.8, 0), atan2(-q.x, -q.y), 7.5, CORAL[i].lerp(PEARL, 0.45), Color(1.0, 0.90, 0.84), 0.5)
		solids.post(on(q.x, q.y) - Vector3(0, 2, 0), 2.4, 7.0)

# ---------------------------------------------------------------- building it
func build() -> void:
	var noise := _begin(Vector3(0.40, 0.86, 0.95), Vector3(0.10, 0.46, 0.72))
	for q in [["one", Vector3(0.32, 0.40, 0.33)], ["two", Vector3(0.52, 0.50, 0.34)], ["path", Vector3(0.42, 0.38, 0.34)], ["rock", Vector3(0.28, 0.40, 0.50)], ["sand", Vector3(0.62, 0.62, 0.50)], ["bloom_a", Vector3(0.92, 0.50, 0.62)], ["bloom_b", Vector3(0.62, 0.50, 0.92)], ["shore", -90.0], ["caustic", 0.9]]:
		land.set_shader_parameter(q[0], q[1])
	fm.set_shader_parameter("caustic", 0.55)
	fm.set_shader_parameter("mossy", Vector3(0.20, 0.52, 0.46))
	await get_tree().process_frame
	var leaf := _leaf_material(Vector3(0.98, 0.34, 0.44), 0.10)
	await _raise_walls(leaf)
	_groves(slim, leaf, 0, Color(0.06, 0.34, 0.30), Color(0.50, 0.90, 0.50), Color(0.20, 0.44, 0.34), true)
	_groves(blossom, leaf, 1, Color(0.42, 0.18, 0.62), Color(0.96, 0.46, 0.80), Color(0.60, 0.36, 0.50))
	_meadow({"root": Vector3(0.08, 0.30, 0.24), "tip": Vector3(0.30, 0.78, 0.50), "dry": Vector3(0.72, 0.60, 0.80), "bloom_a": Vector3(1.0, 0.92, 0.70), "bloom_b": Vector3(1.0, 0.55, 0.75), "flowers": 0.16, "tall": 1.15, "shine": 0.5})
	await get_tree().process_frame
	_hang_doors(Color(0.66, 0.66, 0.66, 0.0))
	for i in roots_at.size():
		_seal(i, _pearl_bed(), 1.9, 1.05)
	_curtain(noise)
	_life(noise)
	_lit(Color(0.62, 0.86, 1.0, 0.24))
	_shafts([[on(0, 84), 66.0, 10.0], [on(4, 44), 68.0, 15.0], [on(0, 10), 68.0, 12.0], [on(74, 20), 66.0, 11.0], [on(-70, -26), 66.0, 11.0], [on(4, -30), 70.0, 17.0], [on(-10, -76), 70.0, 15.0], [on(-50, 50), 66.0, 10.0]], Color(0.12, 0.30, 0.32))
	_air(100, Color(0.80, 0.97, 1.0, 0.8), 0.14, Vector3(0.0, 0.8, 0.0), 0.5, 7.0)
	petals.queue_free()

## A bed of shell for the black pearl.
func _pearl_bed() -> Node3D:
	var o := Node3D.new()
	var was := stone
	stone = {}
	Form.loft(_of(stone, Vector3.ZERO), Transform3D.IDENTITY, [[-0.8, 3.0, 3.0], [0.4, 2.8, 2.8], [0.8, 2.3, 2.3]], 20, PEARL, Form.PLAIN)
	_scallop(Vector3(0, 0.5, -1.4), 0.0, 4.6, Color(0.92, 0.50, 0.62), Color(1.0, 0.88, 0.82), 0.35)
	_scallop(Vector3(0, 0.9, -1.6), 0.0, 3.6, Color(0.92, 0.50, 0.62), Color(1.0, 0.88, 0.82), -1.42)
	for k in stone:
		_show(Form.mesh(stone[k], fm), true, o)
	stone = was
	return o

func _life(noise: Texture2D) -> void:
	var fs := ShaderMaterial.new()
	fs.shader = load("res://shaders/world/swim.gdshader")
	var l := []
	for q in [[Vector3(0, 9, 60), 14.0, 26], [Vector3(24, 16, 10), 18.0, 30], [Vector3(-30, 12, 30), 13.0, 24], [Vector3(0, 24, -60), 26.0, 40], [Vector3(60, 12, 40), 12.0, 22], [Vector3(-66, 14, -20), 13.0, 24]]:
		for i in q[2]:
			var s := rng.randf_range(0.7, 1.7)
			l.append([Transform3D(Basis.from_scale(Vector3.ONE * s), q[0] + Vector3(0, rng.randf_range(-3, 3), 0)), Color(i * 0.013 + 0.02 * rng.randf(), (q[1] + rng.randf_range(-2.5, 2.5)) / s, 0.8 / s, 0.0)])
	var f := _many(_fish(), l, fs, Color.WHITE)
	f.custom_aabb = AABB(Vector3(-100, 0, -100), Vector3(200, 50, 200))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	l = []
	for p in lamps_at:
		l.append([Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 2.2)), p), Color(rng.randf(), 0, 1.6, 1.0)])
	_ranged(_many(_jelly(), l, fs, Color.WHITE), 0.0, 190.0, false)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/world/surface.gdshader")
	sm.set_shader_parameter("noise", noise)
	var s := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	s.mesh = pm
	s.material_override = sm
	s.position.y = 84.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	var st := _start()
	var prof := [[-11.5, 0.05, 0.05, 0.0], [-10.6, 1.7, 1.2, -0.1], [-7.5, 2.6, 2.1, 0.0], [-3.0, 2.9, 2.5, 0.1], [2.0, 2.3, 2.1, 0.2], [6.5, 1.2, 1.3, 0.4], [10.0, 0.42, 0.55, 0.7]]
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * j / 12
		return Vector3(sin(a) * prof[i][1], cos(a) * prof[i][2] + prof[i][3], prof[i][0])
	for i in 6:
		for j in 12:
			var lowside := cos(TAU * (j + 0.5) / 12) < -0.25
			var c := Color(0.62, 0.78, 0.84, 0.10) if lowside else Color(0.07, 0.20, 0.32, 0.10)
			for v in [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1)]:
				st.set_color(c)
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3(v.x, v.y, 0).normalized())
				st.add_vertex(v)
	for q in [-1.0, 1.0]:
		for t in [[Vector3(0.1 * q, 0.7, 9.6), Vector3(4.6 * q, 0.9, 13.4), Vector3(0.2 * q, 0.8, 11.6)], [Vector3(2.4 * q, -0.9, -5.5), Vector3(7.4 * q, -2.0, -1.6), Vector3(2.3 * q, -1.0, -3.0)]]:
			for v in [t[0], t[1], t[2], t[2], t[1], t[0]]:
				st.set_color(Color(0.07, 0.20, 0.32, 0.10))
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/world/swim.gdshader")
	wm.set_shader_parameter("speed", 0.55)
	var w := _many(_end(st), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.8), Vector3(6, 50, -10)), Color(0.35, 30.0, 1.2, 0.0)], [Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(2, 45, -6)), Color(0.40, 57.0, 1.6, 0.0)]], wm, Color.WHITE)
	w.custom_aabb = AABB(Vector3(-90, 30, -90), Vector3(180, 40, 180))
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)

static func _tri(st: SurfaceTool, l: Array, c: Array, uv: Array) -> void:
	var n: Vector3 = (l[2] - l[0]).cross(l[1] - l[0]).normalized()
	for k in 3:
		st.set_color(c[k])
		st.set_uv(Vector2(0, uv[k]))
		st.set_normal(n)
		st.add_vertex(l[k])

static func _fish() -> Mesh:
	var st := _start()
	var nose := Vector3(0, 0, -0.62)
	var tail := Vector3(0, 0, 0.42)
	var ringp := [Vector3(0, 0.24, -0.1), Vector3(0.10, 0, -0.1), Vector3(0, -0.22, -0.1), Vector3(-0.10, 0, -0.1)]
	var a := Color(0.95, 0.62, 0.22, 0.12)
	var b := Color(0.75, 0.90, 1.0, 0.12)
	for i in 4:
		var c := b if i in [1, 2] else a
		_tri(st, [nose, ringp[i], ringp[(i + 1) % 4]], [c, c, c], [0, 0, 0])
		_tri(st, [tail, ringp[(i + 1) % 4], ringp[i]], [c, c, c], [0, 0, 0])
	_tri(st, [tail - Vector3(0, 0, 0.05), Vector3(0, 0.26, 0.74), Vector3(0, -0.26, 0.74)], [a, a, a], [0, 0, 0])
	return _end(st)

static func _jelly() -> Mesh:
	var st := _start()
	var prof := [Vector2(0.62, -0.10), Vector2(0.72, 0.12), Vector2(0.52, 0.44), Vector2(0.02, 0.58)]
	for i in 3:
		for j in 9:
			var u := Vector3(sin(j * TAU / 9), 0, cos(j * TAU / 9))
			var v := Vector3(sin((j + 1) * TAU / 9), 0, cos((j + 1) * TAU / 9))
			var c0 := Color(0.62, 0.40, 1.0, 0.95).lerp(Color(0.30, 0.65, 1.0, 0.7), i / 3.0)
			var q := [u * prof[i].x + Vector3(0, prof[i].y, 0), u * prof[i + 1].x + Vector3(0, prof[i + 1].y, 0), v * prof[i + 1].x + Vector3(0, prof[i + 1].y, 0), v * prof[i].x + Vector3(0, prof[i].y, 0)]
			_tri(st, [q[0], q[1], q[2]], [c0, c0 * 0.7, c0 * 0.7], [0, 0, 0])
			_tri(st, [q[0], q[2], q[3]], [c0, c0 * 0.7, c0], [0, 0, 0])
	for i in 7:
		var o := Vector3(sin(i * TAU / 7) * 0.4, -0.05, cos(i * TAU / 7) * 0.4)
		var c := Color(0.75, 0.50, 1.0, 0.8)
		for k in 3:
			var w := 0.05 - k * 0.013
			_tri(st, [o + Vector3(-w, -k * 0.8, 0), o + Vector3(0, -(k + 1) * 0.8, 0.05), o + Vector3(w, -k * 0.8, 0)], [c, c * 0.6, c], [0, 0, 0])
	return _end(st)

func turf(x: float, z: float) -> float:
	if Vector2(x - lord.x, z - lord.z).length() < ring + 4.0 or Vector2(x - PALACE.x, z - PALACE.y).length() < 27.0:
		return 0.0
	return clampf(1.0 - _path(x, z) * 2.4, 0.0, 1.0) * smoothstep(-0.1, 0.4, hills.get_noise_2d(x * 2.0, z * 2.0 + 90.0))

func focus(p: Vector3, _v: Vector3) -> void:
	motes.global_position = p + Vector3(0, 5, 0)

func set_quality(level: int) -> void:
	if grass:
		grass.set_level(level)
	for q in rich:
		q[0].visible = level > 0
		q[1].visibility_range_begin = 66.0 if level > 0 else 0.0
	motes.emitting = level > 0
	motes.visible = level > 0
