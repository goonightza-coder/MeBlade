extends "res://scripts/world/map_fair.gd"
## Dungeon: the drowned capital. A way as wide as a square, between pillars with pearls of light and riders of stone, leads to
## a palace on two terraces whose spire is a shell as high as a hill; towers stand round it, joined by bridges. Whales are
## its clouds. Three black pearls keep the veil. Nobody needs air: it is a spell.
const GATE := Vector3(0, 1.0, 112)
const SUN := Vector3(-0.30, 1.0, 0.25)
const PALACE := Vector2(0, -92)
const T1 := 7.0 # heights of the two terraces
const T2 := 13.0
const PEARL := Color(0.66, 0.62, 0.60)
const CORAL := [Color(0.92, 0.30, 0.30), Color(0.98, 0.50, 0.24), Color(0.90, 0.34, 0.62), Color(0.58, 0.32, 0.86), Color(0.98, 0.74, 0.28), Color(0.22, 0.66, 0.74)]
var swimmers: Array = []
var lamps_at: Array = []

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + hills.get_noise_2d(x * 1.6 + 60.0, z * 1.6) * 12.0
	var y := 2.0 + hills.get_noise_2d(x, z) * 7.0 + hills.get_noise_2d(x * 3.2, z * 3.2 + 40.0) * 1.3
	y += 9.0 * exp(-Vector2(x - 88, z + 30).length_squared() / 700.0) + 8.0 * exp(-Vector2(x + 92, z - 40).length_squared() / 800.0)
	return y + 30.0 * smoothstep(114.0, 158.0, r)

func _taken(x: float, z: float, _room: float) -> bool:
	return Vector2(x, z).length() > 108.0 or Vector2(x - PALACE.x, z - PALACE.y).length() < 52.0 or absf(x) < 26.0 and z > -4.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 19
	hills.seed = 21
	hills.frequency = 0.013
	hills.fractal_octaves = 2
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 126.0
	sky_top = 118.0
	ring = 14.0
	hue = Color(0.85, 0.45, 1.0)
	veil_hue = Vector3(0.30, 0.80, 1.0)
	white = PEARL
	window = Color(1.0, 0.86, 0.52)
	tones = [[Color(0.10, 0.40, 0.36), Color(0.42, 0.86, 0.60)], [Color(0.60, 0.16, 0.40), Color(1.0, 0.60, 0.72)], [Color(0.42, 0.20, 0.66), Color(0.86, 0.62, 1.0)], [Color(0.72, 0.28, 0.12), Color(1.0, 0.76, 0.40)]]
	golden = Color(0.92, 0.66, 0.26)
	paths = [[Vector2(0, 120), Vector2(0, -4), 9.0, 1.0, 1.0], [Vector2(0, -4), Vector2(0, -44), 11.0, 1.0, 1.0],
		[Vector2(0, 50), Vector2(56, 60), 3.2, 1.0, 1.6], [Vector2(56, 60), Vector2(84, 14), 3.2, 1.6, 2.0], [Vector2(84, 14), Vector2(0, 14), 3.2, 2.0, 1.0], [Vector2(0, 14), Vector2(-60, 28), 3.2, 1.0, 2.0], [Vector2(-60, 28), Vector2(-84, -32), 3.2, 2.0, 2.6], [Vector2(84, 14), Vector2(76, -52), 3.2, 2.0, 2.4], [Vector2(0, 74), Vector2(-60, 74), 3.2, 1.0, 1.6], [Vector2(-60, 74), Vector2(-60, 28), 3.2, 1.6, 2.0]]
	level_ground = [[0, 106, 15, 1.0, 1.0], [84, 14, 12, 2.0, 0.8], [-84, -34, 12, 2.6, 0.8], [56, 62, 12, 1.6, 0.8], [0, 14, 22, 1.0, 1.0], [0, -24, 22, 1.0, 1.0], [PALACE.x, PALACE.y, 44, 1.0, 0.9], [-60, 28, 9, 2.0, 0.8], [76, -56, 11, 2.4, 0.8], [-60, 74, 10, 1.6, 0.8]]
	_raise()
	lord = on(0, -24)
	roots_at = [on(84, 14), on(-84, -34), on(56, 62)]
	_palace()
	_great_gate(on(0, 92))
	for i in 7: # the way of pearls
		var z := 80.0 - i * 13.0
		if i == 5:
			continue
		for q in [-1.0, 1.0]:
			_pillar_of_light(on(14.5 * q, z), 17.0 if i % 2 else 21.0)
	for z in [73.5, 34.5]:
		for q in [-1.0, 1.0]:
			_sea_horse(on(23.0 * q, z), -PI / 2 * q)
	for q in [[-34, 20, 1.75, 8.0, 8.0], [44, 14, 1.55, 8.0, 8.0], [-60, 50, 0.1, 8.0, 8.0], [81, -18, 0.1, 8.0, 8.0]]:
		_coral_arch(on(q[0], q[1]), q[2], q[3], q[4])
	_fence()
	_plan_seals(2.3, 2.8)
	_homes_of_shell()
	_ring_way()
	_garden()
	foes = [on(0, 78), on(0, 48), on(-6, 14), on(50, 58), on(76, 18), on(-54, 28), on(-78, -28), on(76, -48), on(34, 14), on(-56, 70)]
	stones = [[_spot(9, 100, 1.6), 2.6, "ปากทางใต้ทะเล"], [_spot(-9, 24, 1.6), 0.4, "ถนนเสาไข่มุก"], [Vector3(-12.4, 1.0 + T1, PALACE.y + 29.0), PI, "ลานวังบาดาล"]]
	finds = [[Vector3(9.0, 1.0 + T2, PALACE.y + 18.4), -0.6, 2], [_spot(94, 8), -1.0, 0], [_spot(-92, -42), 0.9, 0], [_spot(62, 72), -2.5, 0], [_spot(-68, 82), 1.0, 1], [_spot(82, -64), -0.6, 1], [_spot(-52, -72), 0.5, 0], [_spot(104, 40), 0.5, 0]]

# ---------------------------------------------------------------- the palace
func _steps(z0: float, y0: float, rise: float, w: float) -> void: # a flight that climbs to the north; z0 = its last step
	var m := _of(stone, Vector3(0, 0, z0))
	var n := int(rise / 0.5)
	for i in n:
		var y := y0 + (i + 1) * 0.5
		var z := z0 + (n - i - 1) * 0.80 + 0.40
		Form.block(m, _at(Vector3(0, y0 - 0.5, z)), Vector3(w, y - y0 + 0.5, 0.80), PEARL * (1.02 if i % 2 else 0.94), Form.PLAIN)
		solids.add(Vector3(0, (y + y0) * 0.5 - 0.3, z), Vector3(w, y - y0 + 0.6, 0.82))
	for q in [-1.0, 1.0]: # great scrolls beside it
		var x: float = q * (w * 0.5 + 1.0)
		Form.sweep(m, [Vector3(x, y0 + 0.4, z0 + n * 0.80 + 0.8), Vector3(x, y0 + rise * 0.55, z0 + n * 0.40), Vector3(x, y0 + rise + 0.9, z0 - 0.6)], [Vector2(1.9, 1.9)], Vector3(0, 1, 0.1), PEARL * 1.06, Form.PLAIN, 8, 3.0)
		Form.sweep(m, [Vector3(x, y0 + 1.4, z0 + n * 0.80 + 0.8), Vector3(x, y0 + rise * 0.55 + 1.0, z0 + n * 0.40), Vector3(x, y0 + rise + 1.9, z0 - 0.6)], [Vector2(0.5, 0.35)], Vector3(0, 1, 0.1), golden, Form.GOLD, 6, 2.0)
		for k in 6:
			var u := (k + 0.5) / 6.0
			solids.add(Vector3(x, y0 + rise * u + 0.4, z0 + n * 0.80 * (1.0 - u)), Vector3(1.8, 3.2, n * 0.80 / 6.0 + 0.1))

func _terrace(c: Vector3, r: float, y0: float, y1: float, seg: int) -> void:
	var m := _of(stone, c)
	Form.loft(m, _at(c), [[y0 - 1.5, r * 1.02, r * 1.02], [y0 + 0.8, r * 0.985, r * 0.985], [y1 - 1.6, r * 0.965, r * 0.965], [y1 - 0.5, r + 0.5, r + 0.5], [y1, r + 0.5, r + 0.5]], seg, PEARL, Form.PLAIN)
	for q in [[y0 + 0.9, 0.988], [y1 - 1.9, 0.969]]:
		Form.loft(m, _at(c), [[q[0], r * q[1] + 0.06, r * q[1] + 0.06], [q[0] + 0.35, r * q[1] + 0.06, r * q[1] + 0.06]], seg, golden, Form.GOLD, false)
	solids.post(c - Vector3(0, 2, 0), r + 0.2, y1 + 2.0)
	var n := int(r * 1.1)
	for i in n: # niches that glow, each between two slim pillars
		var a := TAU * (i + 0.5) / n
		var o := _at(c + Vector3(sin(a) * r * 0.985, y0 + 1.5, cos(a) * r * 0.985), a)
		var h := y1 - y0 - 4.2
		Form.quad(m, o * Vector3(-1.1, 0, 0.05), o * Vector3(-1.1, h, -0.05), o * Vector3(1.1, h, -0.05), o * Vector3(1.1, 0, 0.05), Color(0.42, 0.86, 1.0), Form.STAINED)
		Form.quad(m, o * Vector3(-1.1, h, -0.05), o * Vector3(0, h + 1.1, -0.08), o * Vector3(0, h + 1.1, -0.08), o * Vector3(1.1, h, -0.05), Color(0.42, 0.86, 1.0), Form.STAINED)
		Form.loft(m, o.translated_local(Vector3(1.75, -0.6, 0.2)), [[0.0, 0.42, 0.42], [0.4, 0.28, 0.28], [h + 1.0, 0.24, 0.24], [h + 1.7, 0.5, 0.5]], 7, PEARL * 1.1, Form.PLAIN, false)

func _palace() -> void:
	var c := Vector3(PALACE.x, 1.0, PALACE.y)
	var m := _of(stone, c)
	_terrace(c, 36.0, 0.0, T1, 44)
	_terrace(c, 22.0, T1, T2, 32)
	_steps(c.z + 35.8, 1.0, T1, 17.0)
	_steps(c.z + 21.8, 1.0 + T1, T2 - T1, 11.0)
	var o := c + Vector3(0, T2, 0)
	# the hall: a drum of windows as high as houses, under a dome
	Form.loft(m, _at(o), [[0.0, 15.2, 15.2], [1.2, 14.6, 14.6], [15.0, 14.2, 14.2], [16.0, 16.0, 16.0], [17.2, 16.2, 16.2]], 40, PEARL, Form.PLAIN)
	solids.post(o, 14.8, 17.2)
	for i in 16:
		var a := TAU * (i + 0.5) / 16
		var f := _at(o + Vector3(sin(a) * 14.55, 2.2, cos(a) * 14.55), a)
		if i != 0 and i != 15:
			Form.quad(m, f * Vector3(-1.5, 0, 0.1), f * Vector3(-1.5, 8.6, -0.05), f * Vector3(1.5, 8.6, -0.05), f * Vector3(1.5, 0, 0.1), Color(0.40, 0.80, 1.0), Form.STAINED)
			Form.quad(m, f * Vector3(-1.5, 8.6, -0.05), f * Vector3(0, 11.0, -0.1), f * Vector3(0, 11.0, -0.1), f * Vector3(1.5, 8.6, -0.05), Color(0.40, 0.80, 1.0), Form.STAINED)
		var b := TAU * i / 16
		if i != 0:
			Form.loft(m, _at(o + Vector3(sin(b) * 15.4, 0, cos(b) * 15.4)), [[0.0, 1.1, 1.1], [0.8, 0.72, 0.72], [12.5, 0.60, 0.60], [14.4, 1.7, 1.7], [15.2, 2.0, 2.0]], 10, PEARL * 1.08, Form.PLAIN, false)
			Form.loft(m, _at(o + Vector3(sin(b) * 15.4, 0, cos(b) * 15.4)), [[12.2, 0.78, 0.78], [12.7, 0.78, 0.78]], 10, golden, Form.GOLD, false)
	Form.loft(m, _at(o), [[15.9, 16.06, 16.06], [16.4, 16.2, 16.2]], 40, golden, Form.GOLD, false)
	_dome(o + Vector3(0, 17.0, 0), 14.4, 11.0, Color(0.10, 0.44, 0.56))
	# the porch with the hidden door
	Form.loft(m, _at(o + Vector3(0, 0, 14.6)), [[0.0, 4.2, 2.4, 6.0], [8.6, 3.9, 2.1, 6.0]], 18, PEARL * 1.05, Form.PLAIN, false)
	Form.loft(m, _at(o + Vector3(0, 8.6, 14.6)), [[-0.3, 4.6, 2.8, 5.0], [0.4, 4.6, 2.8, 5.0], [3.6, 0.2, 1.6, 2.0]], 18, golden, Form.GOLD)
	solids.add(o + Vector3(0, 4.6, 14.4), Vector3(8.0, 9.2, 4.2))
	_door(o + Vector3(0, 0, 17.05), 0.0, "vault", Color(0.45, 0.85, 1.0), 3.0, 4.2)
	# the spire: a shell that winds up into the light
	var p := o + Vector3(0, 26.0, 0)
	_spiral(p, 6.4, 52.0, PEARL.lerp(Color(0.96, 0.62, 0.62), 0.25), 5.2)
	solids.post(p, 5.0, 20.0)
	solids.post(p + Vector3(0, 20.0, 0), 3.2, 24.0)
	Form.loft(m, _at(p + Vector3(0, 51.0, 0)), [[0.0, 0.2, 0.2], [0.8, 1.7, 1.7], [2.2, 2.2, 2.2], [3.6, 1.7, 1.7], [4.4, 0.1, 0.1]], 14, Color(1.0, 0.94, 0.82), Form.LIGHT, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 26.0), p + Vector3(0, 53.2, 0)))
	# towers on the terraces, bridges between them
	var last := Vector3.ZERO
	for i in 9:
		var a := 0.62 + (TAU - 1.24) * i / 8.0
		var g := c + Vector3(sin(a) * 30.6, T1, cos(a) * 30.6)
		var h: float = [30.0, 24.0, 38.0, 28.0, 44.0, 28.0, 38.0, 24.0, 30.0][i]
		_pearl_tower(g, 3.1, h, i)
		var e := g + Vector3(0, h * 0.62, 0)
		if i > 0:
			_flying(last, e, 3.0)
		last = e
		if i % 2 == 0:
			_flying(e, o + Vector3(sin(a) * 14.0, 14.6, cos(a) * 14.0), 2.0)
	# the great scallop, and two lesser ones
	_scallop(Vector3(0, 2.0, PALACE.y - 36.0), 0.0, 74.0, Color(0.90, 0.46, 0.50), Color(1.0, 0.86, 0.76), 0.10)
	for q in [-1.0, 1.0]:
		_scallop(Vector3(50 * q, 4.0, PALACE.y - 18.0), -0.42 * q, 40.0, Color(0.52, 0.36, 0.80), Color(0.88, 0.80, 0.98), 0.12)

## A shell that turns about itself as it rises.
func _spiral(p: Vector3, r: float, h: float, c: Color, turns: float) -> void:
	var m := _of(stone, p)
	var n := 34 if h > 30.0 else 16
	var at: int = m[0].size()
	var seg := 18 if h > 30.0 else 11
	var rows := []
	for i in n + 1:
		var u := float(i) / n
		var w := r * pow(1.0 - u, 0.78) + 0.05
		rows.append([h * u, w, w])
	Form.loft(m, _at(p), rows, seg, c, Form.PLAIN, false)
	for i in range(at, m[0].size()): # the ridge that winds round it
		var v: Vector3 = m[0][i] - p
		var a := atan2(v.x, v.z)
		var u := v.y / h
		var k := 1.0 + 0.22 * pow(0.5 + 0.5 * sin(a + pow(u, 0.8) * TAU * turns), 1.6)
		m[0][i] = p + Vector3(v.x * k, v.y, v.z * k)
		m[2][i] = Form.ink(c.lerp(Color(1.0, 0.90, 0.80), (k - 1.0) * 3.2), Form.PLAIN)
	var line := []
	var nl := 80 if h > 30.0 else 26
	for i in nl: # and gold along the ridge
		var u := float(i) / (nl - 1)
		var w := (r * pow(1.0 - u, 0.78) + 0.05) * 1.23
		var a := PI / 2 - pow(u, 0.8) * TAU * turns
		line.append(p + Vector3(sin(a) * w, h * u, cos(a) * w))
	Form.sweep(m, line, [Vector2(0.34, 0.34)], Vector3(0.05, 1, 0.05), golden, Form.GOLD, 4, 2.0)

## A slender tower: windows like pearls on a string, a flower of stone on top with a dome in it.
func _pearl_tower(p: Vector3, r: float, h: float, i: int) -> void:
	var m := _of(stone, p)
	var c: Color = [Color(0.10, 0.44, 0.56), Color(0.86, 0.40, 0.46), Color(0.42, 0.34, 0.78), Color(0.92, 0.58, 0.28)][i % 4]
	var rows := []
	for k in 6:
		var u := k / 5.0
		rows.append([h * u - (3.0 if k == 0 else 0.0), r * (1.30 - 0.62 * sin(u * PI * 0.62)), r * (1.30 - 0.62 * sin(u * PI * 0.62)), 2.6, u * 1.5])
	Form.loft(m, _at(p), rows, 12, PEARL, Form.PLAIN, false)
	for u in [0.10, 0.44, 0.80]:
		var w := r * (1.39 - 0.62 * sin(u * PI * 0.62))
		Form.loft(m, _at(p + Vector3(0, h * u, 0)), [[0.0, w, w], [0.45, w, w]], 12, golden, Form.GOLD, false)
	for k in int(h / 3.2): # windows wind up it
		var u := (k + 1.0) / (h / 3.2 + 1.0)
		var a := k * 0.9 + i
		var w := r * (1.30 - 0.62 * sin(u * PI * 0.62)) * 0.97
		var o := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(sin(a) * w, h * u, cos(a) * w))
		Form.loft(m, o, [[0.0, 0.52, 0.52], [0.22, 0.52, 0.52]], 6, window, Form.LIGHT)
	Form.loft(m, _at(p + Vector3(0, h, 0)), [[-2.2, r * 0.70, r * 0.70], [0.0, r * 1.55, r * 1.55], [0.6, r * 1.7, r * 1.7]], 12, PEARL * 1.08, Form.PLAIN)
	_dome(p + Vector3(0, h + 0.6, 0), r * 1.15, r * 1.7, c)
	solids.post(p - Vector3(0, 3, 0), r * 1.15, h + 3.0)

func _flying(a: Vector3, b: Vector3, rise: float) -> void:
	var pts := []
	for i in 9:
		var u := i / 8.0
		pts.append(a.lerp(b, u) + Vector3(0, rise * sin(u * PI), 0))
	var m := _of(stone, a)
	Form.sweep(m, pts, [Vector2(2.2, 0.7)], Vector3.UP, PEARL * 1.05, Form.PLAIN, 6, 4.0)
	Form.sweep(m, pts, [Vector2(2.4, 0.22)], Vector3.UP, golden, Form.GOLD, 6, 4.0)

func _great_gate(p: Vector3) -> void:
	var m := _of(stone, p)
	for q in [-1.0, 1.0]:
		var o := p + Vector3(15.0 * q, 0, 0)
		Form.loft(m, _at(o), [[-2.0, 4.0, 4.0, 4.0], [1.4, 3.7, 3.7, 4.0], [1.6, 2.7, 2.7, 3.0], [20.0, 2.2, 2.2, 3.0], [21.4, 3.6, 3.6, 3.0], [22.4, 3.6, 3.6, 3.0]], 20, PEARL, Form.PLAIN)
		for y in [2.0, 10.6, 19.4]:
			Form.loft(m, _at(o), [[y, 2.80 - y * 0.026, 2.80 - y * 0.026, 3.0], [y + 0.6, 2.80 - y * 0.026, 2.80 - y * 0.026, 3.0]], 20, golden, Form.GOLD, false)
		solids.post(o - Vector3(0, 2, 0), 3.3, 24.0)
		_spiral(o + Vector3(0, 22.2, 0), 2.6, 15.0, CORAL[0].lerp(PEARL, 0.5), 3.0)
		glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 8.0), o + Vector3(0, 37.0, 0)))
	var pts := []
	for i in 17:
		var a := PI * i / 16.0
		pts.append(p + Vector3(-cos(a) * 14.0, 17.0 + sin(a) * 10.0, 0))
	Form.sweep(m, pts, [Vector2(4.0, 2.4)], Vector3(0, 1, 0.01), PEARL * 1.05, Form.PLAIN, 10, 3.2)
	Form.sweep(m, pts, [Vector2(4.3, 0.7)], Vector3(0, 1, 0.01), golden, Form.GOLD, 8, 3.0)
	_scallop(p + Vector3(0, 27.0, 1.4), 0.0, 8.5, Color(0.94, 0.50, 0.56), Color(1.0, 0.88, 0.80), 0.0)
	Form.loft(m, _at(p + Vector3(0, 27.6, 3.0)), [[-1.6, 0.1, 0.1], [-0.9, 1.3, 1.3], [0.0, 1.6, 1.6], [0.9, 1.3, 1.3], [1.6, 0.1, 0.1]], 14, Color(1.0, 0.94, 0.82), Form.LIGHT, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 13.0), p + Vector3(0, 27.6, 3.4)))

## A pillar of the way, with a pearl of light in an open shell.
func _pillar_of_light(p: Vector3, h: float) -> void:
	var m := _of(stone, p)
	Form.loft(m, _at(p), [[-1.5, 2.3, 2.3, 4.0], [0.9, 2.2, 2.2, 4.0], [1.0, 1.5, 1.5], [1.6, 1.15, 1.15], [h * 0.5, 1.0, 1.0], [h - 1.6, 0.92, 0.92], [h, 2.3, 2.3], [h + 0.5, 2.4, 2.4]], 14, PEARL, Form.PLAIN)
	for k in 2:
		var line := []
		for i in 15:
			var u := i / 14.0
			var a := u * TAU * 2.0 + PI * k
			var w := lerpf(1.24, 0.98, u)
			line.append(p + Vector3(sin(a) * w, 1.6 + (h - 3.4) * u, cos(a) * w))
		Form.sweep(m, line, [Vector2(0.24, 0.24)], Vector3(0.05, 1, 0.05), golden, Form.GOLD, 4, 2.0)
	for i in 6:
		var a := TAU * i / 6
		var u := Vector3(sin(a), 0, cos(a))
		Form.sweep(m, [p + Vector3(0, h, 0) + u * 1.6, p + Vector3(0, h + 1.8, 0) + u * 2.7, p + Vector3(0, h + 3.8, 0) + u * 2.2], [Vector2(1.5, 0.5), Vector2(1.5, 0.35), Vector2(0.1, 0.1)], u, Color(0.92, 0.56, 0.58), Form.PLAIN, 6, 2.4)
	Form.loft(m, _at(p + Vector3(0, h + 2.0, 0)), [[-1.4, 0.1, 0.1], [-0.8, 1.1, 1.1], [0.0, 1.4, 1.4], [0.8, 1.1, 1.1], [1.4, 0.1, 0.1]], 12, Color(1.0, 0.90, 0.68), Form.LIGHT, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 9.0), p + Vector3(0, h + 2.0, 0)))
	solids.post(p - Vector3(0, 2, 0), 1.9, h + 2.6)

## A sea horse of stone and gold, as tall as a house. It looks along +Z when yaw is 0.
func _sea_horse(p: Vector3, yaw: float) -> void:
	var m := _of(stone, p)
	var c := Color(0.30, 0.56, 0.66)
	Form.loft(m, _at(p, yaw), [[-2.0, 4.0, 4.6, 5.0], [1.6, 3.8, 4.4, 5.0], [1.8, 3.3, 3.9, 5.0], [2.6, 3.3, 3.9, 5.0]], 20, PEARL, Form.PLAIN)
	Form.loft(m, _at(p, yaw), [[1.62, 3.55, 4.15, 5.0], [1.95, 3.55, 4.15, 5.0]], 20, golden, Form.GOLD, false)
	var xf := _at(p + Vector3(0, 2.6, 0), yaw)
	var b := [Vector3(0, 1.6, 1.9), Vector3(0, 0.7, 1.1), Vector3(0, 0.9, -0.1), Vector3(0, 2.3, -0.9), Vector3(0, 4.6, -0.5), Vector3(0, 7.0, 0.7), Vector3(0, 9.4, 1.1), Vector3(0, 11.6, 0.3), Vector3(0, 13.4, -0.2), Vector3(0, 14.8, 0.5)]
	var w := [0.35, 0.6, 0.85, 1.2, 1.9, 2.9, 3.2, 2.3, 1.5, 1.5]
	var pts := []
	var size := []
	for i in b.size():
		pts.append(xf * b[i])
		size.append(Vector2(w[i] * 0.86, w[i]))
	var f := xf.basis * Vector3(0, 0.1, 1)
	Form.sweep(m, pts, size, f, c, Form.PLAIN, 12, 2.0)
	for i in range(3, 8): # rings of its armour
		var t: Vector3 = (pts[i + 1] - pts[i - 1]).normalized() * 0.18
		Form.sweep(m, [pts[i] - t, pts[i] + t], [size[i] * 1.12], f, golden, Form.GOLD, 12, 2.0)
	Form.sweep(m, [xf * Vector3(0, 14.9, 0.0), xf * Vector3(0, 15.1, 1.2), xf * Vector3(0, 14.3, 2.6), xf * Vector3(0, 13.9, 3.8), xf * Vector3(0, 13.8, 4.2)], [Vector2(1.5, 1.6), Vector2(1.7, 1.9), Vector2(0.9, 0.9), Vector2(0.8, 0.8), Vector2(0.5, 0.5)], xf.basis * Vector3(0, 1, 0.1), c, Form.PLAIN, 10, 2.0)
	for i in 6: # crest and fin
		var u := i / 5.0
		var o := xf * Vector3(0, lerpf(15.7, 8.2, u), lerpf(0.4, -1.0, u))
		Form.sweep(m, [o, o + xf.basis * Vector3(0, lerpf(1.6, 0.3, u), -1.9 - 1.2 * sin(u * PI))], [Vector2(0.4, 1.3), Vector2(0.05, 0.1)], xf.basis * Vector3(0, 1, 0.2), golden, Form.GOLD, 5, 2.0)
	for q in [-1.0, 1.0]:
		var o := xf * Vector3(0.80 * q, 15.2, 1.1)
		Form.loft(m, _at(o), [[-0.24, 0.03, 0.03], [0.0, 0.26, 0.26], [0.24, 0.03, 0.03]], 8, Color(1.0, 0.86, 0.50), Form.LIGHT, false)
	solids.post(p - Vector3(0, 2, 0), 4.0, 5.0)
	solids.post(p + Vector3(0, 3, 0), 1.8, 15.0)
	homes.append([p.x, p.z, 6.5])

# ---------------------------------------------------------------- the city round it
func _homes_of_shell() -> void:
	_rows(0.86, 9.0)
	for i in 60:
		var a := rng.randf() * TAU
		var r := rng.randf_range(50.0, 106.0)
		_try_house(sin(a) * r, cos(a) * r, rng.randf() * TAU)

func _house(p: Vector3, yaw: float, w: float, _d: float, _h: float) -> void:
	var k := homes.size()
	var room := w * 0.78
	match k % 5:
		0, 1: # towers in twos and threes
			_pearl_tower(p, 2.4, rng.randf_range(16.0, 34.0), k)
			var u := Vector3(sin(yaw + 1.2), 0, cos(yaw + 1.2)) * 4.6
			_pearl_tower(on(p.x + u.x, p.z + u.z), 1.7, rng.randf_range(9.0, 17.0), k + 1)
		2: # a shell that someone lives in
			var h := rng.randf_range(13.0, 24.0)
			_spiral(p - Vector3(0, 1.5, 0), 4.4, h, [Color(0.88, 0.42, 0.40), Color(0.86, 0.60, 0.34), Color(0.52, 0.42, 0.84), Color(0.24, 0.60, 0.66)][k / 5 % 4], 4.0)
			solids.post(p - Vector3(0, 2, 0), 3.9, h * 0.45 + 2.0)
			_ports(p, yaw, 4.1)
		_: # a round hall with a ring of pillars and a dome
			var m := _of(stone, p)
			var r := 4.0
			Form.loft(m, _at(p), [[-2.0, r + 1.5, r + 1.5], [0.5, r + 1.4, r + 1.4]], 20, PEARL * 0.96, Form.PLAIN)
			Form.loft(m, _at(p), [[0.5, r, r], [6.4, r * 0.96, r * 0.96]], 18, PEARL, Form.COTTAGE, false)
			for i in 8:
				var a := TAU * (i + 0.5) / 8 + yaw
				Form.loft(m, _at(p + Vector3(sin(a) * (r + 0.95), 0.5, cos(a) * (r + 0.95))), [[0.0, 0.32, 0.32], [4.8, 0.25, 0.25], [5.9, 0.62, 0.62]], 7, PEARL * 1.1, Form.PLAIN, false)
			Form.loft(m, _at(p), [[6.3, r + 0.4, r + 0.4], [6.4, r + 1.6, r + 1.6], [7.1, r + 1.6, r + 1.6]], 20, PEARL * 1.08, Form.PLAIN)
			Form.loft(m, _at(p), [[6.55, r + 1.66, r + 1.66], [6.9, r + 1.66, r + 1.66]], 20, golden, Form.GOLD, false)
			_dome(p + Vector3(0, 7.0, 0), r * 1.05, r * 1.0, [Color(0.10, 0.44, 0.56), Color(0.86, 0.40, 0.46), Color(0.42, 0.34, 0.78), Color(0.92, 0.58, 0.28)][k / 5 % 4])
			solids.post(p - Vector3(0, 2, 0), r + 1.2, 9.0)
	homes.append([p.x, p.z, room + 1.2])
	_leaf(on(p.x + sin(yaw) * 6.0, p.z + cos(yaw) * 6.0) + Vector3(0, 0.4, 0), Vector3(1.4, 0.7, 1.4), 8, 1.7, 1, 1 + k % 3)

func _ports(p: Vector3, yaw: float, k: float) -> void: # a round door and two round windows
	var m := _of(stone, p)
	for i in 3:
		var a := yaw + (i - 1) * 0.95
		var y := 1.35 if i == 1 else 2.8
		var s := 1.35 if i == 1 else 0.6
		var o := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(sin(a), 0, cos(a)) * k * (0.90 if i == 1 else 0.76) + Vector3(0, y, 0))
		Form.loft(m, o, [[-0.8, s * 1.22, s * 1.22], [0.45, s * 1.22, s * 1.22]], 14, golden, Form.GOLD)
		Form.loft(m, o, [[0.0, s, s], [0.5, s, s]], 14, window if i != 1 else Color(0.40, 0.90, 1.0), Form.LIGHT)

## A way of glass on slender feet that circles the city high over the roofs.
func _ring_way() -> void:
	var pts := []
	for i in 41:
		var a := 2.62 - 5.24 * i / 40.0
		pts.append(Vector3(sin(a) * 100.0, 24.0 + 2.5 * sin(i * 0.5), cos(a) * 100.0 - 4.0))
	for i in 40:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var m := _of(stone, a)
		Form.sweep(m, [a, b], [Vector2(3.6, 3.0)], Vector3.UP, Color(0.10, 0.46, 0.62), Form.ICE, 8, 2.0)
		var u := (b - a).normalized() * 0.35
		Form.sweep(m, [a - u, a + u], [Vector2(4.1, 3.5)], Vector3.UP, golden, Form.GOLD, 10, 2.0)
		var mid := (a + b) * 0.5
		solids.add(mid, Vector3(3.2, 2.8, a.distance_to(b)), atan2(b.x - a.x, b.z - a.z))
		if i % 4 == 2 and not _on_road(a.x, a.z, 1.5):
			var g := on(a.x, a.z)
			Form.loft(m, _at(Vector3(a.x, g.y - 2.0, a.z)), [[0.0, 1.5, 1.5], [4.0, 0.8, 0.8], [a.y - g.y - 3.0, 0.7, 0.7], [a.y - g.y + 0.6, 2.2, 2.2]], 10, PEARL, Form.PLAIN, false)
			solids.post(Vector3(a.x, g.y - 2.0, a.z), 0.9, a.y - g.y)

## A smooth dome with a pearl on it.
func _dome(p: Vector3, r: float, h: float, c: Color) -> void:
	var m := _of(stone, p)
	var rows := []
	var nr := 8 if r > 8.0 else 5
	for i in nr + 1:
		var u := float(i) / nr
		rows.append([sin(u * PI / 2) * h, maxf(0.05, r * (cos(u * PI / 2) * 0.94 + 0.10 * sin(u * PI))), maxf(0.05, r * (cos(u * PI / 2) * 0.94 + 0.10 * sin(u * PI)))])
	Form.loft(m, _at(p), rows, 28 if r > 8.0 else 12, c, Form.TILE, false)
	Form.loft(m, _at(p), [[0.0, r * 1.02, r * 1.02], [r * 0.06, r * 1.04, r * 1.04]], 28 if r > 8.0 else 12, golden, Form.GOLD, false)
	var b := r * 0.10
	Form.loft(m, _at(p + Vector3(0, h - b * 0.2, 0)), [[0.0, b * 0.9, b * 0.9], [b * 0.8, b * 0.4, b * 0.4], [b * 1.4, b * 1.1, b * 1.1], [b * 2.3, b * 1.45, b * 1.45], [b * 3.2, b * 1.1, b * 1.1], [b * 3.8, 0.05, 0.05]], 12 if r > 8.0 else 6, Color(1.0, 0.92, 0.84), Form.LIGHT, false)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * r * 0.9), p + Vector3(0, h + b * 2.0, 0)))
	solids.post(p, r * 0.92, h * 0.5)
	solids.post(p + Vector3(0, h * 0.5, 0), r * 0.62, h * 0.36)

## A fan of ribs. It leans back by "lean".
func _scallop(p: Vector3, yaw: float, r: float, inner: Color, rim: Color, lean: float) -> void:
	var m := _of(stone, p)
	var xf := _at(p, yaw) * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3.ZERO)
	var n := 15
	var at := func(i: int, k: int) -> Vector3: # i counts quarter ribs, k goes outward
		var a := (float(i) / (n * 4) - 0.5) * 2.75
		var lobe := absf(sin(PI * i / 4.0)) # round ribs, sharp valleys
		var u := k / 6.0
		var bump := (lobe * 0.075 - 0.030) * r * u
		var d := r * u * (1.0 + 0.075 * lobe * u * u) * (0.86 + 0.14 * cos(a))
		return xf * Vector3(sin(a) * d, cos(a) * d + r * 0.06, sin(u * PI * 0.85) * r * 0.20 + bump)
	for side in 2:
		var from: int = m[0].size()
		for i in n * 4 + 1:
			for k in 7:
				var v: Vector3 = at.call(i, k)
				var ax: Vector3 = at.call(mini(i + 1, n * 4), k) - at.call(maxi(i - 1, 0), k)
				var ay: Vector3 = at.call(i, mini(k + 1, 6)) - at.call(i, maxi(k - 1, 0))
				var nn := ax.cross(ay).normalized() if ax.length() > 0.001 else xf.basis.z
				m[0].append(v)
				m[1].append(nn if side == 0 else -nn)
				m[2].append(Form.ink(inner.lerp(rim, clampf(k / 6.0 + 0.14 * absf(sin(PI * i / 4.0)) - 0.02, 0, 1)), Form.PLAIN))
				m[3].append(Vector2.ZERO)
				m[4].append(Vector2(i, k))
		for i in n * 4:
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
func _garden() -> void:
	for i in 460:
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

# ---------------------------------------------------------------- building it
func build() -> void:
	var noise := _begin(Vector3(0.40, 0.86, 0.95), Vector3(0.10, 0.46, 0.72))
	for q in [["one", Vector3(0.30, 0.50, 0.44)], ["two", Vector3(0.58, 0.60, 0.44)], ["path", Vector3(0.42, 0.38, 0.34)], ["rock", Vector3(0.24, 0.44, 0.60)], ["sand", Vector3(0.72, 0.72, 0.58)], ["bloom_a", Vector3(0.92, 0.50, 0.62)], ["bloom_b", Vector3(0.62, 0.50, 0.92)], ["shore", -90.0], ["caustic", 0.9]]:
		land.set_shader_parameter(q[0], q[1])
	fm.set_shader_parameter("caustic", 0.35)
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
	_shafts([[on(0, 84), 120.0, 14.0], [on(4, 44), 120.0, 18.0], [on(-6, 8), 120.0, 13.0], [on(80, 20), 110.0, 13.0], [on(-76, -26), 110.0, 13.0], [on(4, -24), 120.0, 20.0], [on(-16, -84), 130.0, 24.0], [on(20, -96), 130.0, 16.0], [on(-54, 56), 110.0, 12.0]], Color(0.10, 0.28, 0.32))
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
	for q in [[Vector3(0, 9, 60), 14.0, 26], [Vector3(24, 16, 10), 18.0, 30], [Vector3(-30, 12, 30), 13.0, 24], [Vector3(0, 46, -88), 30.0, 44], [Vector3(0, 30, 30), 22.0, 30], [Vector3(60, 12, 40), 12.0, 22], [Vector3(-66, 14, -20), 13.0, 24]]:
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
	pm.size = Vector2(1100, 1100)
	s.mesh = pm
	s.material_override = sm
	s.position.y = 150.0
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
	var w := _many(_end(st), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.8), Vector3(6, 74, -20)), Color(0.35, 30.0, 1.2, 0.0)], [Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(2, 64, -10)), Color(0.40, 57.0, 1.6, 0.0)]], wm, Color.WHITE)
	w.custom_aabb = AABB(Vector3(-90, 45, -90), Vector3(180, 60, 180))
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
	if Vector2(x - lord.x, z - lord.z).length() < ring + 4.0 or Vector2(x - PALACE.x, z - PALACE.y).length() < 42.0:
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
