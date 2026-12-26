extends "res://scripts/world/map_land.gd"
## Dungeon 1: a fairy-tale valley on an island. Crooked houses climb from the river to the queen's palace on its cliff;
## black roses have grown over it all. Three of their hearts hold the veil before the palace gate.
const Form = preload("res://scripts/world/form.gd")
const GATE := Vector3(0, 3.0, 106)
const SUN := Vector3(-0.80, 0.80, 0.55)
const WHITE := Color(0.66, 0.63, 0.61)
const GOLDEN := Color(0.88, 0.62, 0.26)
const ROSE := Color(0.50, 0.085, 0.17) # the roofs of the queen
const PALACE := Vector2(0, -84)
const HIGH := 30.0 # the rock of the palace
const PLASTER := [Color(0.62, 0.53, 0.40), Color(0.60, 0.46, 0.36), Color(0.62, 0.60, 0.55), Color(0.44, 0.52, 0.55), Color(0.62, 0.42, 0.38), Color(0.58, 0.52, 0.34)]
const TILES := [Color(0.58, 0.17, 0.10), Color(0.11, 0.33, 0.40), Color(0.60, 0.28, 0.09), Color(0.30, 0.15, 0.36), Color(0.52, 0.12, 0.17), Color(0.15, 0.27, 0.46)]
var fm := ShaderMaterial.new()
var sea := ShaderMaterial.new()
var stone := {}
var green := {}
var dark := {} # roses of the curse
var blossom := {}
var slim := {}
var homes: Array = [] # [x, z, room]
var roses: Array = []
var vines: Array = []
var falls: Array = []
var glows: Array = []
var sails: Array = []
var hover: Array = []
var petals := GPUParticles3D.new()
var hills := FastNoiseLite.new()

# ---------------------------------------------------------------- the lie of the land
func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var y := 3.4 + hills.get_noise_2d(x, z) * 5.0 + 8.0 * smoothstep(40.0, -30.0, z)
	y += 9.0 * exp(-Vector2(x + 84, z - 12).length_squared() / 900.0) # the hill of the mill
	y += 7.0 * exp(-Vector2(x - 66, z + 48).length_squared() / 700.0)
	var d := Vector2(x - PALACE.x, (z - PALACE.y) * 1.15).length()
	y = lerpf(y, HIGH, 1.0 - smoothstep(27.0, 37.0, d + hills.get_noise_2d(x * 3.0, z * 3.0) * 6.0))
	return lerpf(y, -7.0, smoothstep(118.0, 136.0, r + hills.get_noise_2d(x * 1.7 + 50.0, z * 1.7) * 14.0))

static func _river(x: float) -> float:
	return 79.0 + 6.0 * sin(x * 0.045)

func _raise() -> void:
	solids.flat = false
	var n := HALF * 2 + 1
	_h.resize(n * n)
	_road.resize(n * n)
	for j in n:
		for i in n:
			var x := (i - HALF) * CELL
			var z := (j - HALF) * CELL
			var y := _wild(x, z)
			var road := 0.0
			for q in level_ground:
				y = lerpf(y, q[3], 1.0 - smoothstep(q[2] + 1.0, q[2] + 13.0, Vector2(x - q[0], z - q[1]).length()))
			for p in paths: # ways climb evenly from one end to the other
				var a: Vector2 = p[0]
				var b: Vector2 = p[1]
				var u := clampf((Vector2(x, z) - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				var d := Vector2(x, z).distance_to(a.lerp(b, u))
				road = maxf(road, 1.0 - smoothstep(p[2] - 1.5, p[2] + 2.0, d))
				y = lerpf(y, lerpf(p[3], p[4], u), 1.0 - smoothstep(p[2] + 1.0, p[2] + 9.0, d))
			for q in level_ground:
				road = maxf(road, (1.0 - smoothstep(q[2] - 2.0, q[2] + 1.0, Vector2(x - q[0], z - q[1]).length())) * q[4])
			var w := absf(z - _river(x))
			y = lerpf(-3.4, y, smoothstep(3.5, 9.5, w))
			road *= smoothstep(6.0, 9.0, w)
			_h[j * n + i] = y
			_road[j * n + i] = road

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 11
	hills.seed = 9
	hills.frequency = 0.011
	hills.fractal_octaves = 2
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 122.0
	sky_top = 100.0
	ring = 13.0
	hue = Color(1.0, 0.16, 0.42)
	veil_hue = Vector3(1.0, 0.32, 0.60)
	paths = [[Vector2(0, 118), Vector2(0, 66), 3.8, 3.0, 3.4], [Vector2(0, 66), Vector2(0, 40), 3.8, 3.4, 5.0], [Vector2(0, 40), Vector2(-7, 14), 3.6, 5.0, 9.0], [Vector2(-7, 14), Vector2(0, -12), 3.6, 9.0, 14.0],
		[Vector2(0, 40), Vector2(-44, 50), 2.8, 5.0, 5.0], [Vector2(-44, 50), Vector2(-74, 18), 2.8, 5.0, 11.0], [Vector2(-74, 18), Vector2(-64, -34), 2.6, 11.0, 11.5],
		[Vector2(0, 40), Vector2(46, 50), 2.8, 5.0, 4.4], [Vector2(46, 50), Vector2(76, 12), 2.8, 4.4, 5.0], [Vector2(76, 12), Vector2(62, -44), 2.6, 5.0, 15.0], [Vector2(-7, 14), Vector2(44, 4), 2.6, 9.0, 8.0], [Vector2(44, 4), Vector2(76, 12), 2.6, 8.0, 5.0]]
	level_ground = [[0, 38, 14, 5.0, 1.0], [-74, 18, 10, 11.0, 0.8], [76, 12, 10, 5.0, 0.8], [62, -44, 10, 15.0, 0.8], [0, -28, 17, 14.0, 1.0], [-64, -36, 9, 11.5, 0.7], [-46, 52, 7, 5.0, 0.9], [46, 50, 7, 4.4, 0.9], [0, 106, 9, 3.0, 1.0]]
	_raise()
	lord = on(0, -28)
	roots_at = [on(-74, 18), on(76, 12), on(62, -44)]
	_palace()
	_door(on(0, -40.2), 0.0, "vault", Color(1.0, 0.45, 0.70))
	_bridge()
	_plaza()
	_streets()
	_mill(on(-90, 2), 1.0, 0.5)
	_mill(on(94, 48), 0.9, -0.7)
	_lantern_tower(on(104, -8))
	_thorns()
	_fence()
	_plan_seals(1.7, 5.0)
	_woods()
	foes = [on(0, 64), on(-8, 36), on(-44, 50), on(-70, 24), on(46, 50), on(70, 14), on(44, 4), on(-5, 12), on(62, -38), on(-64, -34)]
	stones = [[_spot(8, 98, 1.6), 2.6, "ปากทางหุบเขา"], [_spot(8, 28, 1.6), -0.4, "ลานต้นไม้ใหญ่"], [_spot(-56, -40, 1.6), 0.6, "สวนกุหลาบตะวันตก"]]
	finds = [[_spot(-70, -42), 0.8, 2], [_spot(-82, 24), 1.2, 0], [_spot(84, 18), -1.2, 0], [_spot(70, -50), -0.6, 1], [_spot(-52, 58), 2.0, 0], [_spot(54, 56), -2.0, 0], [_spot(98, 40), 1.0, 1], [_spot(-30, -8), 0.5, 1]]

func _at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)

func _of(d: Dictionary, p: Vector3) -> Array:
	var k := Vector2i(floori((p.x + 40.0) / 80.0), floori((p.z + 40.0) / 80.0))
	if not d.has(k):
		d[k] = Form.lists()
	return d[k]

func _leaf(p: Vector3, r: Vector3, n: int, size: float, tile := 0, tone := 0) -> void:
	Form.puff(_of(green, p), p, r, n, size, tile, [Color(0.07, 0.19, 0.05), Color(0.52, 0.17, 0.27)][tone], [Color(0.36, 0.52, 0.12), Color(0.98, 0.60, 0.70)][tone], 0.25)

# ---------------------------------------------------------------- houses
## A crooked house: stone foot, a fat upper floor, a roof that sweeps up to a bent point.
func _house(p: Vector3, yaw: float, w: float, d: float, h: float) -> void:
	var m := _of(stone, p)
	var xf := _at(p, yaw)
	var c: Color = PLASTER[rng.randi() % PLASTER.size()] * rng.randf_range(0.94, 1.08)
	var t: Color = TILES[rng.randi() % TILES.size()] * rng.randf_range(0.92, 1.12)
	var x := w * 0.5
	var z := d * 0.5
	var low := 3.2
	Form.loft(m, xf, [[-2.5, x + 0.25, z + 0.25, 5.0], [0.7, x + 0.12, z + 0.12, 5.0]], 16, Color(0.40, 0.36, 0.35), Form.MASON, false)
	Form.loft(m, xf, [[0.0, x, z, 6.0], [low, x, z, 6.0]], 16, c, Form.COTTAGE, false)
	Form.loft(m, xf, [[low - 0.25, x + 0.05, z + 0.05, 6.0], [low + 0.1, x + 0.55, z + 0.55, 6.0], [low + 0.45, x + 0.55, z + 0.55, 6.0]], 16, Color(0.26, 0.15, 0.10), Form.WOOD, false)
	var up := h - low
	Form.loft(m, xf.translated_local(Vector3(0, low, 0)), [[0.2, x + 0.42, z + 0.42, 6.0], [up, x + 0.62, z + 0.62, 6.0]], 16, c * 1.06, Form.COTTAGE, false)
	var g := w * rng.randf_range(0.95, 1.25)
	var lean := rng.randf_range(-0.7, 0.7)
	Form.loft(m, xf.translated_local(Vector3(0, h, 0)), [[-0.55, x + 1.5, z + 1.5, 5.0], [-0.25, x + 1.45, z + 1.45, 5.0], [g * 0.20, x * 0.86 + 0.4, z * 0.92 + 0.4, 4.0], [g * 0.52, x * 0.42, z * 0.66, 3.0, 0.0, lean * 0.2], [g * 0.86, x * 0.13, z * 0.42, 2.4, 0.0, lean * 0.6], [g, 0.03, z * 0.30, 2.0, 0.0, lean]], 16, t, Form.TILE, false)
	Form.loft(m, xf.translated_local(Vector3(0, h, 0)), [[-0.6, x + 0.5, z + 0.5, 5.0], [-0.56, x + 1.5, z + 1.5, 5.0]], 16, Color(0.24, 0.14, 0.09), Form.WOOD, false)
	# chimney, dormer, door
	Form.block(m, xf.translated_local(Vector3(x * 0.55, h, -z * 0.4)), Vector3(0.9, g * 0.72, 0.9), Color(0.42, 0.34, 0.32), Form.MASON)
	var o := xf.translated_local(Vector3(0, h + g * 0.09, z * 0.98))
	Form.block(m, o, Vector3(1.7, 1.5, 1.8), c, Form.PLAIN)
	Form.quad(m, o * Vector3(-0.5, 0.35, 0.93), o * Vector3(-0.5, 1.3, 0.93), o * Vector3(0.5, 1.3, 0.93), o * Vector3(0.5, 0.35, 0.93), Color(1.0, 0.72, 0.36), Form.LIGHT)
	Form.loft(m, o.translated_local(Vector3(0, 1.45, 0)), [[-0.15, 1.35, 1.4, 4.0], [0.55, 0.65, 1.0, 3.0], [1.35, 0.03, 0.6, 2.0]], 10, t, Form.TILE, false)
	var e := xf.translated_local(Vector3(w * 0.18, 0, z + 0.02))
	Form.block(m, e, Vector3(1.5, 2.3, 0.3), Color(0.30, 0.17, 0.10), Form.WOOD)
	Form.loft(m, Transform3D(e.basis * Basis(Vector3.RIGHT, PI / 2), e * Vector3(0, 2.3, -0.02)), [[0.0, 0.75, 0.75], [0.18, 0.75, 0.75]], 12, Color(0.30, 0.17, 0.10), Form.PLAIN)
	Form.block(m, e.translated_local(Vector3(0, 0, 0.6)), Vector3(2.2, 0.25, 1.2), Color(0.44, 0.40, 0.38), Form.MASON)
	for q in [-1.0, 1.0]: # flowers at the door and under the windows, ivy on a corner
		_leaf(e * Vector3(1.5 * q, 0.45, 0.5), Vector3(0.7, 0.4, 0.5), 5, 1.2, 2, 0 if q > 0 else 1)
	for q in 3:
		_leaf(xf * Vector3((q - 1) * w * 0.32, low + 1.05, z + 0.75), Vector3(0.6, 0.12, 0.15), 3, 0.75, 1 if q % 2 else 2, 1)
	if rng.randf() < 0.6:
		_leaf(xf * Vector3(-x - 0.4, h * 0.72, z * 0.5), Vector3(0.35, 0.5, 1.4), 5, 3.0, 3)
	solids.add(p + Vector3(0, h * 0.5 - 1.0, 0), Vector3(w + 0.9, h + 2.0, d + 0.9), yaw, g * 0.9)
	homes.append([p.x, p.z, maxf(w, d) * 0.72])

func _free(x: float, z: float, room: float) -> bool:
	if _on_road(x, z, room * 0.72) or absf(z - _river(x)) < 9.0 + room or Vector2(x, z).length() > 106.0 or Vector2(x - PALACE.x, z - PALACE.y).length() < 44.0:
		return false
	for h in homes:
		if Vector2(h[0] - x, h[1] - z).length() < h[2] + room:
			return false
	return true

func _streets() -> void:
	for i in 15: # round the square
		var a := TAU * (i + 0.5) / 15
		_try_house(sin(a) * 21.5, 38 + cos(a) * 21.5, a + PI)
	for p in paths:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var t := (b - a).normalized()
		var n := Vector2(-t.y, t.x)
		var l := a.distance_to(b)
		var u := 4.0
		while u < l:
			for q in [-1.0, 1.0]:
				var c: Vector2 = a + t * u + n * q * (p[2] + rng.randf_range(4.6, 6.4))
				var f: Vector2 = -n * q
				if rng.randf() < 0.80:
					_try_house(c.x, c.y, atan2(f.x, f.y))
			u += rng.randf_range(8.0, 10.5)

func _try_house(x: float, z: float, yaw: float) -> void:
	var w := rng.randf_range(5.4, 7.0)
	var d := rng.randf_range(5.6, 7.4)
	if _free(x, z, maxf(w, d) * 0.72):
		_house(on(x, z), yaw + rng.randf_range(-0.12, 0.12), w, d, 3.2 + 3.2 * (2 if rng.randf() < 0.28 else 1))

# ---------------------------------------------------------------- landmarks
## A slender tower: flared foot, gold belts, a crown that leans out, a roof that runs up to a needle.
func _spire(p: Vector3, r: float, h: float, roof: float, tint := ROSE, lit := true) -> void:
	var m := _of(stone, p)
	var xf := _at(p)
	var seg := 16 if r > 3.0 else 12
	Form.loft(m, xf, [[-6.0, r * 1.35, r * 1.35], [h * 0.05, r * 1.18, r * 1.18], [h * 0.16, r, r], [h * 0.80, r * 0.90, r * 0.90], [h * 0.90, r * 1.24, r * 1.24], [h, r * 1.28, r * 1.28]], seg, WHITE, Form.MASON)
	for y in [0.17, 0.79, 0.985]:
		var w: float = r * (1.02 if y < 0.5 else (0.94 if y < 0.9 else 1.32))
		Form.loft(m, xf, [[h * y, w, w], [h * y + 0.55, w, w]], seg, GOLDEN, Form.GOLD)
	var top := roof
	Form.loft(m, xf.translated_local(Vector3(0, h, 0)), [[0.2, r * 1.55, r * 1.55], [top * 0.10, r * 1.22, r * 1.22], [top * 0.26, r * 0.88, r * 0.88], [top * 0.50, r * 0.46, r * 0.46], [top * 0.76, r * 0.17, r * 0.17], [top, 0.04, 0.04]], seg, tint, Form.TILE, false)
	Form.loft(m, xf.translated_local(Vector3(0, h + top * 0.93, 0)), [[0.0, 0.05, 0.05], [0.35 + r * 0.10, 0.22 + r * 0.06, 0.22 + r * 0.06], [0.7 + r * 0.2, 0.05, 0.05], [3.0 + r * 0.4, 0.02, 0.02]], 8, GOLDEN, Form.GOLD, false)
	if lit:
		for i in 6:
			var a := TAU * i / 6 + 0.26
			for y in ([0.36, 0.60, 0.93] if h > 22.0 else [0.5, 0.93]):
				var k := r * (0.965 if y < 0.8 else 1.27)
				var o := _at(p + Vector3(sin(a) * k, h * y, cos(a) * k), a)
				var ww: float = clampf(r * 0.16, 0.28, 0.8)
				Form.quad(m, o * Vector3(-ww, -ww * 1.6, 0.06), o * Vector3(-ww, ww * 1.6, 0.06), o * Vector3(ww, ww * 1.6, 0.06), o * Vector3(ww, -ww * 1.6, 0.06), Color(1.0, 0.74, 0.42), Form.LIGHT)
				Form.quad(m, o * Vector3(-ww, ww * 1.6, 0.06), o * Vector3(0, ww * 2.7, 0.06), o * Vector3(0, ww * 2.7, 0.06), o * Vector3(ww, ww * 1.6, 0.06), Color(1.0, 0.74, 0.42), Form.LIGHT)
	solids.post(p - Vector3(0, 6, 0), r * 1.2, h + 6.0)

func _palace() -> void:
	var c := Vector3(PALACE.x, HIGH, PALACE.y)
	var m := _of(stone, c)
	# the great body, three storeys that step back
	for q in [[0.0, 15.0, 11.5, 15.0], [15.0, 11.5, 9.0, 11.0], [26.0, 8.0, 6.8, 9.0]]:
		Form.loft(m, _at(c), [[q[0] - (6.0 if q[0] == 0.0 else 0.0), q[1], q[2], 4.5], [q[0] + q[3], q[1] * 0.97, q[2] * 0.97, 4.5]], 28, WHITE, Form.MASON, false)
		Form.loft(m, _at(c), [[q[0] + q[3] - 0.9, q[1], q[2], 4.5], [q[0] + q[3], q[1] + 0.9, q[2] + 0.9, 4.5], [q[0] + q[3] + 0.7, q[1] + 0.9, q[2] + 0.9, 4.5]], 28, WHITE * 1.08, Form.PLAIN)
		Form.loft(m, _at(c), [[q[0] + q[3] - 1.7, q[1] + 0.04, q[2] + 0.04, 4.5], [q[0] + q[3] - 1.1, q[1] + 0.04, q[2] + 0.04, 4.5]], 28, GOLDEN, Form.GOLD, false)
		solids.add(c + Vector3(0, q[0] + q[3] * 0.5 + 0.3, 0), Vector3(q[1] * 1.94, q[3] + 0.7, q[2] * 1.94))
	# tall windows of coloured glass and a rose over the door
	for q in [[0.0, 7.6, 11.55, 1.5, 5.6], [-6.6, 5.6, 11.5, 0.9, 4.0], [6.6, 5.6, 11.5, 0.9, 4.0], [-3.6, 19.5, 9.0, 0.8, 3.0], [0.0, 19.5, 9.05, 0.8, 3.0], [3.6, 19.5, 9.0, 0.8, 3.0], [-2.2, 30.0, 6.8, 0.6, 2.2], [2.2, 30.0, 6.8, 0.6, 2.2]]:
		var o := _at(c + Vector3(q[0], q[1], q[2] + 0.05))
		var col := Color(0.95, 0.45, 0.62)
		Form.quad(m, o * Vector3(-q[3], -q[4] * 0.5, 0), o * Vector3(-q[3], q[4] * 0.5, 0), o * Vector3(q[3], q[4] * 0.5, 0), o * Vector3(q[3], -q[4] * 0.5, 0), col, Form.STAINED)
		Form.quad(m, o * Vector3(-q[3], q[4] * 0.5, 0), o * Vector3(0, q[4] * 0.5 + q[3] * 1.8, 0), o * Vector3(0, q[4] * 0.5 + q[3] * 1.8, 0), o * Vector3(q[3], q[4] * 0.5, 0), col, Form.STAINED)
	_spire(c + Vector3(0, 35.0, 0), 5.6, 24.0, 30.0) # the heart of it
	for q in [[-15.5, 8.5, 3.4, 27, 17], [15.5, 8.5, 3.4, 27, 17], [-14.5, -9.5, 3.8, 38, 20], [14.5, -9.5, 3.8, 42, 21], [-8.6, 1.5, 2.6, 44, 16], [8.6, 1.5, 2.6, 48, 17], [-22.5, -1.5, 2.7, 20, 13], [22.5, -1.5, 2.7, 17, 13], [-4.4, 10.0, 1.7, 22, 9], [4.4, 10.0, 1.7, 22, 9], [0, -13, 3.0, 52, 18]]:
		_spire(c + Vector3(q[0], 0, q[1]), q[2], q[3], q[4], ROSE if q[2] > 2.0 else Color(0.62, 0.30, 0.13))
	for q in [[Vector3(-22.5, 14, -1.5), Vector3(-14.5, 22, -9.5)], [Vector3(22.5, 12, -1.5), Vector3(14.5, 22, -9.5)], [Vector3(-15.5, 19, 8.5), Vector3(-8.6, 27, 1.5)], [Vector3(15.5, 19, 8.5), Vector3(8.6, 27, 1.5)]]: # flying bridges
		var pts := []
		for i in 9:
			var u := i / 8.0
			pts.append(c + (q[0] as Vector3).lerp(q[1], u) + Vector3(0, 2.6 * sin(u * PI), 0))
		Form.sweep(m, pts, [Vector2(1.7, 0.9)], Vector3.UP, WHITE, Form.PLAIN, 6, 4.0)
	# the wall on the rock, and the gate house at the foot of it
	for i in 13:
		var a := -2.05 + 4.1 * i / 12.0
		var p := c + Vector3(sin(a) * 25.0, 0, cos(a) * 22.5 - 1.0)
		if i % 3 == 0:
			_spire(p - Vector3(0, 2, 0), 1.9, 10.0, 6.5, ROSE, false)
		if i < 12:
			var b := a + 4.1 / 12.0
			var e := c + Vector3(sin(b) * 25.0, 0, cos(b) * 22.5 - 1.0)
			var mid := (p + e) * 0.5
			var yaw := atan2(e.x - p.x, e.z - p.z) - PI / 2
			Form.block(m, _at(mid - Vector3(0, 8, 0), yaw), Vector3(p.distance_to(e) + 0.4, 12.4, 1.5), WHITE, Form.MASON)
			solids.add(mid - Vector3(0, 1.8, 0), Vector3(p.distance_to(e) + 0.4, 12.4, 1.5), yaw)
	var g := on(0, -43.6)
	var n := _of(stone, g)
	Form.loft(n, _at(g), [[-2.0, 8.5, 3.0, 7.0], [11.0, 8.2, 2.9, 7.0]], 24, WHITE, Form.MASON, false)
	Form.loft(n, _at(g), [[10.3, 8.3, 3.0, 7.0], [11.2, 9.1, 3.8, 7.0], [11.9, 9.1, 3.8, 7.0]], 24, WHITE * 1.08, Form.PLAIN)
	Form.loft(n, _at(g + Vector3(0, 11.9, 0)), [[0.0, 7.6, 3.0, 5.0], [1.6, 5.8, 2.2, 4.0], [4.6, 3.4, 0.9, 3.0], [6.6, 2.6, 0.05, 2.0]], 20, ROSE, Form.TILE, false)
	solids.add(g + Vector3(0, 5.0, 0), Vector3(16.6, 14.0, 5.8))
	var r := Transform3D(Basis(Vector3.RIGHT, PI / 2), g + Vector3(0, 7.9, 2.9)) # a round window over the door
	Form.loft(n, r, [[0.0, 2.0, 2.0], [0.22, 2.0, 2.0]], 24, GOLDEN, Form.GOLD)
	Form.loft(n, r, [[0.1, 1.7, 1.7], [0.27, 1.7, 1.7]], 24, Color(0.95, 0.45, 0.62), Form.STAINED, false)
	for q in [-1.0, 1.0]:
		_spire(g + Vector3(8.6 * q, 0, 0.6), 2.0, 14.0, 9.0)
		falls.append([Vector3(27.5 * q, HIGH - 1.0, -65.0), 5.0, HIGH - 13.0, 0.45 * q])

func _bridge() -> void:
	var z := _river(0.0)
	var m := _of(stone, Vector3(0, 0, z))
	var deck := func(d: float) -> float: return 3.15 + 1.5 * (0.5 + 0.5 * cos(clampf(d / 12.0, -1.0, 1.0) * PI))
	var pts := []
	for i in 17:
		var d := -12.0 + i * 1.5
		pts.append(Vector3(0, deck.call(d) - 0.45, z + d))
		if i < 16:
			var y: float = deck.call(d + 0.75)
			solids.add(Vector3(0, y - 0.6, z + d + 0.75), Vector3(8.4, 1.2, 1.5))
			for q in [-1.0, 1.0]:
				solids.add(Vector3(4.0 * q, y + 0.4, z + d + 0.75), Vector3(0.5, 1.3, 1.5))
	Form.sweep(m, pts, [Vector2(8.6, 0.9)], Vector3.UP, Color(0.50, 0.45, 0.42), Form.MASON, 8, 8.0)
	for q in [-1.0, 1.0]:
		var rail := []
		for p in pts:
			rail.append(p + Vector3(4.05 * q, 1.0, 0))
		Form.sweep(m, rail, [Vector2(0.5, 1.2)], Vector3.UP, WHITE, Form.PLAIN, 6, 5.0)
		for d in [-11.5, 11.5]:
			var o := Vector3(4.05 * q, 2.4, z + d)
			Form.loft(m, _at(o), [[-2.0, 0.7, 0.7], [2.4, 0.55, 0.55], [2.6, 0.8, 0.8], [2.9, 0.8, 0.8]], 10, WHITE, Form.PLAIN)
			Form.loft(m, _at(o), [[2.9, 0.10, 0.10], [3.1, 0.26, 0.26], [3.5, 0.32, 0.32], [3.9, 0.18, 0.18], [4.1, 0.03, 0.03]], 8, Color(1.0, 0.78, 0.42), Form.LIGHT, false)
			solids.post(o - Vector3(0, 2, 0), 0.6, 5.0)
			glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 5.0), o + Vector3(0, 3.6, 0)))
	for d in [-4.6, 4.6]: # piers
		Form.loft(m, _at(Vector3(0, -4, z + d)), [[0.0, 4.6, 1.5, 3.0], [7.6, 4.2, 0.9, 3.0]], 12, Color(0.46, 0.42, 0.40), Form.MASON, false)

## The old blossom tree in the middle of the town, ringed with water.
func _plaza() -> void:
	var c := on(0, 38)
	var m := _of(stone, c)
	Form.loft(m, _at(c), [[0.0, 6.0, 6.0], [0.25, 6.4, 6.4], [1.0, 6.4, 6.4], [1.0, 5.7, 5.7], [0.6, 5.7, 5.7]], 28, WHITE, Form.PLAIN, false)
	Form.loft(m, _at(c), [[0.0, 3.6, 3.6], [1.2, 3.3, 3.3], [1.5, 2.2, 2.2]], 20, Color(0.22, 0.36, 0.09), Form.PLAIN)
	solids.post(c, 6.3, 1.0)
	var bark := Color(0.30, 0.20, 0.17)
	for q in [[Vector3(0, 0.6, 0), Vector3(0.6, 5.0, 0.3), Vector3(-0.2, 9.5, 0.0), 3.4, 1.9], [Vector3(0, 8.0, 0), Vector3(-4.0, 11.0, 1.5), Vector3(-8.5, 13.5, 3.0), 1.5, 0.5], [Vector3(0, 8.4, 0), Vector3(4.2, 11.5, -1.0), Vector3(8.0, 14.5, -2.8), 1.5, 0.5], [Vector3(0, 9.0, 0), Vector3(1.0, 13.0, 3.0), Vector3(1.6, 16.0, 6.8), 1.2, 0.4], [Vector3(0, 9.0, 0), Vector3(-0.8, 13.0, -3.0), Vector3(-1.6, 16.5, -6.4), 1.2, 0.4], [Vector3(0, 9.0, 0), Vector3(0.3, 13.5, 0), Vector3(0, 18.5, 0), 1.5, 0.5]]:
		var pts := []
		for i in 7:
			var u := i / 6.0
			pts.append(c + (q[0] as Vector3).lerp(q[1], u).lerp((q[1] as Vector3).lerp(q[2], u), u))
		var s := []
		for i in 7:
			var u := i / 6.0
			s.append(Vector2.ONE * (lerpf(q[3], q[4], pow(u, 0.6))))
		Form.sweep(m, pts, s, Vector3(0, 0.1, 1), bark, Form.PLAIN, 9, 2.2)
	for i in 6:
		var a := TAU * i / 6
		Form.sweep(m, [c + Vector3(sin(a) * 1.1, 2.4, cos(a) * 1.1), c + Vector3(sin(a + 0.2) * 2.1, 1.5, cos(a + 0.2) * 2.1), c + Vector3(sin(a + 0.3) * 3.4, 0.9, cos(a + 0.3) * 3.4)], [Vector2(1.2, 1.2), Vector2(0.8, 0.8), Vector2(0.2, 0.2)], Vector3(0, 1, 0.1), bark, Form.PLAIN, 6, 2.0)
	for q in [[Vector3(0, 19.5, 0), 6.0, 36], [Vector3(-8.0, 14.6, 3.0), 4.8, 26], [Vector3(7.8, 15.8, -2.8), 5.0, 26], [Vector3(1.6, 17.0, 7.0), 4.6, 24], [Vector3(-1.8, 17.4, -6.8), 4.8, 24], [Vector3(-5.0, 18.0, -3.0), 4.2, 20], [Vector3(5.4, 18.4, 3.6), 4.2, 20]]:
		_leaf(c + q[0], Vector3(q[1], q[1] * 0.62, q[1]), q[2], 4.6, 1, 1)
	for i in 14: # lanterns in the boughs
		var a := i * 2.4
		var r := 2.5 + 7.0 * fposmod(i * 0.37, 1.0)
		var p := c + Vector3(sin(a) * r, 10.0 + 2.6 * fposmod(i * 0.61, 1.0), cos(a) * r)
		Form.loft(m, _at(p), [[0.0, 0.12, 0.12], [0.25, 0.40, 0.40], [0.75, 0.40, 0.40], [1.0, 0.12, 0.12]], 8, Color(1.0, 0.76, 0.40), Form.LIGHT, false)
		glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 4.0), p + Vector3(0, 0.5, 0)))
		Form.block(m, _at(p + Vector3(0, 1.0, 0)), Vector3(0.04, 3.2, 0.04), Color(0.2, 0.14, 0.12))
	solids.post(c, 1.9, 16.0)

func _mill(p: Vector3, s: float, yaw: float) -> void:
	var m := _of(stone, p)
	Form.loft(m, _at(p, yaw), [[-3.0, 5.0 * s, 5.0 * s], [0.0, 4.7 * s, 4.7 * s], [13.0 * s, 3.2 * s, 3.2 * s]], 18, Color(0.64, 0.58, 0.48), Form.COTTAGE, false)
	Form.loft(m, _at(p + Vector3(0, 13.0 * s, 0), yaw), [[-0.3, 3.9 * s, 3.9 * s], [0.6 * s, 3.5 * s, 3.5 * s], [2.6 * s, 2.6 * s, 2.6 * s], [4.4 * s, 1.1 * s, 1.1 * s], [5.6 * s, 0.05, 0.05]], 18, TILES[0], Form.TILE, false)
	Form.loft(m, _at(p, yaw), [[4.4 * s, 4.2 * s, 4.2 * s], [4.5 * s, 5.6 * s, 5.6 * s], [4.8 * s, 5.6 * s, 5.6 * s]], 18, Color(0.32, 0.19, 0.12), Form.WOOD)
	solids.post(p - Vector3(0, 3, 0), 4.7 * s, 16.0 * s + 3.0)
	sails.append([_at(p + Vector3(0, 13.6 * s, 0), yaw).translated_local(Vector3(0, 0, 4.4 * s)), s])
	homes.append([p.x, p.z, 7.0])
	for i in 6:
		_leaf(p + Vector3(sin(i * 1.05) * 5.4 * s, 0.5, cos(i * 1.05) * 5.4 * s), Vector3(1.2, 0.7, 1.2), 6, 1.8, 2, i % 2)

func _lantern_tower(p: Vector3) -> void:
	_spire(p, 3.0, 24.0, 9.0, TILES[1])
	Form.loft(_of(stone, p), _at(p), [[21.8, 3.95, 3.95], [23.6, 3.95, 3.95]], 16, Color(1.0, 0.84, 0.50), Form.LIGHT, false)
	homes.append([p.x, p.z, 6.0])

func _woods() -> void:
	for i in 520:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 120.0
		var x := sin(a) * r
		var z := cos(a) * r
		var p := on(x, z)
		if p.y < 1.6 or _on_road(x, z, 2.4) or solids.blocked(x, p.y, z, 1.7) or absf(height(x + 2, z) - height(x - 2, z)) + absf(height(x, z + 2) - height(x, z - 2)) > 3.4:
			continue
		var grove := hills.get_noise_2d(x * 2.2 + 300.0, z * 2.2)
		if grove < -0.05 and rng.randf() < 0.75:
			continue
		var s := rng.randf_range(0.9, 1.45)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p)
		_put([trees, blossom, slim][0 if grove > 0.14 else (1 if grove > 0.02 else 2)], p, t)
		solids.post(p - Vector3(0, 1, 0), 0.36 * s, 4.0)

# ---------------------------------------------------------------- the curse
func _vine(pts: Array, r: float) -> void:
	vines.append([pts, r])
	for i in pts.size():
		var u := float(i) / (pts.size() - 1)
		var t := lerpf(r, r * 0.18, u)
		var p: Vector3 = pts[i]
		if t > 0.3 and p.y + t > height(p.x, p.z) and not _on_road(p.x, p.z, 0.4):
			solids.post(p - Vector3(0, t, 0), t * 0.9, t * 1.9)
		if i % 2 == 1 and p.y > height(p.x, p.z) + 0.4:
			roses.append([p + Vector3(0, t * 0.8, 0), clampf(r * 0.9, 0.6, 1.7)])

func _thorns() -> void:
	for q in [[0.75, 27.0, 1.5, 15.0], [-0.75, 27.0, 1.5, 15.0], [1.9, 24.0, 1.3, 13.0], [-1.9, 24.0, 1.3, 13.0]]: # claws round the place of the lord
		var pts := []
		for i in 15:
			var u := i / 14.0
			var a: float = q[0] + u * 0.55 * signf(q[0])
			var r := lerpf(q[1], 17.5, sin(u * PI * 0.5))
			pts.append(Vector3(lord.x + sin(a) * r, lord.y - 2.0 + sin(u * PI * 0.62) * q[3], lord.z + cos(a) * r))
		_vine(pts, q[2])
	for q in [-1.0, 1.0]: # up the rock and round the towers of the palace
		var pts := []
		for i in 26:
			var u := i / 25.0
			var a: float = q * (0.6 + u * 5.0)
			pts.append(Vector3(15.5 * q + sin(a) * lerpf(9.0, 4.4, minf(u * 2.0, 1.0)), HIGH - 12.0 + u * 36.0, -75.5 + cos(a) * lerpf(9.0, 4.4, minf(u * 2.0, 1.0))))
		_vine(pts, 1.1)
	for q in [[Vector2(-34, 28), Vector2(-24, 6), 9.0], [Vector2(30, 24), Vector2(24, -6), 10.0], [Vector2(88, -20), Vector2(78, -52), 13.0], [Vector2(-88, -14), Vector2(-80, -52), 12.0]]: # arches over the roofs
		var pts := []
		for i in 17:
			var u := i / 16.0
			var g: Vector2 = q[0].lerp(q[1], u)
			pts.append(Vector3(g.x + sin(u * 8.0), lerpf(on(q[0].x, q[0].y).y, on(q[1].x, q[1].y).y, u) - 1.0 + sin(u * PI) * q[2], g.y))
		_vine(pts, 1.1)

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	fm.shader = load("res://shaders/world/form.gdshader")
	fm.set_shader_parameter("noise", noise)
	fm.set_shader_parameter("sky_low", Vector3(1.0, 0.86, 0.80))
	fm.set_shader_parameter("sky_high", Vector3(0.20, 0.42, 0.80))
	thorn.albedo_color = Color(0.090, 0.045, 0.085)
	thorn.roughness = 0.6
	_earth(noise)
	await get_tree().process_frame
	for k in stone:
		_show(Form.mesh(stone[k], fm), true)
		await get_tree().process_frame
	stone.clear()
	var leaf := _leaf_material(Vector3(1.0, 0.56, 0.68))
	for v in vines:
		_stem(v[0], v[1])
	vines.clear()
	for q in roses:
		Form.puff(_of(dark, q[0]), q[0], Vector3(q[1], q[1] * 0.6, q[1]), 5, q[1] * 1.7, 1, Color(0.16, 0.05, 0.10), Color(0.30, 0.08, 0.13), 0.15)
	var red := _leaf_material(Vector3(0.66, 0.035, 0.13), 0.14)
	for k in dark:
		_show(Form.mesh(dark[k], red), false)
	dark.clear()
	for k in green:
		_show(Form.mesh(green[k], leaf), false)
	green.clear()
	await get_tree().process_frame
	_groves(trees, leaf, 0, Color(0.05, 0.16, 0.05), Color(0.34, 0.50, 0.11))
	_groves(blossom, leaf, 1, Color(0.46, 0.15, 0.24), Color(0.96, 0.54, 0.64))
	_groves(slim, leaf, 0, Color(0.03, 0.12, 0.06), Color(0.17, 0.36, 0.12), Color(0.30, 0.21, 0.17), true)
	_meadow({"root": Vector3(0.115, 0.25, 0.045), "tip": Vector3(0.42, 0.58, 0.12), "dry": Vector3(0.68, 0.68, 0.22), "bloom_a": Vector3(1.0, 0.95, 0.92), "bloom_b": Vector3(1.0, 0.45, 0.62), "flowers": 0.34, "tall": 0.85})
	await get_tree().process_frame
	for i in roots_at.size():
		_seal(i, _heart(), 2.7, 1.3)
	_curtain(noise)
	_hang_doors(Color(0.62, 0.58, 0.56, 0.0))
	sea.shader = load("res://shaders/world/sea.gdshader")
	sea.set_shader_parameter("noise", noise)
	sea.set_shader_parameter("near", Vector3(0.12, 0.50, 0.55))
	sea.set_shader_parameter("deep", Vector3(0.05, 0.26, 0.46))
	sea.set_shader_parameter("sky", Vector3(0.92, 0.80, 0.86))
	sea.set_shader_parameter("sun", SUN)
	sea.set_shader_parameter("spark", Vector3(1.0, 0.86, 0.66))
	for q in [[Vector3(0, 0.0, 0), Vector2(2200, 2200)], [on(0, 38) + Vector3(0, 0.82, 0), Vector2(8.0, 8.0)]]:
		var w := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = q[1]
		w.mesh = pm
		w.material_override = sea
		w.position = q[0]
		add_child(w)
	_ridges(fm, -4.0, [Color(0.16, 0.30, 0.17), Color(0.34, 0.38, 0.50), Color(0.56, 0.50, 0.68)], [Color(0.36, 0.46, 0.18), Color(0.52, 0.54, 0.62), Color(0.86, 0.74, 0.82)])
	_ranged(_many(QuadMesh.new(), glows, halo, Color(1.0, 0.70, 0.36, 0.34)), 0.0, 200.0, false)
	_turning_sails()
	_isles(leaf)
	_cascades(falls, Vector3(0.92, 0.95, 1.0))
	_petals()

func _heart() -> Node3D:
	var o := Node3D.new()
	for q in 7:
		var a := TAU * q / 7
		var pts := []
		for j in 11:
			var u := j / 10.0
			var r := lerpf(4.6, 0.5, pow(u, 0.7))
			pts.append(Vector3(sin(a + u * 2.6) * r, -0.5 + sin(u * 2.0) * 5.2, cos(a + u * 2.6) * r))
		_stem(pts, 0.55, o)
	return o

func _turning_sails() -> void:
	for q in sails:
		var m := Form.lists()
		var s: float = q[1]
		for i in 4:
			var b := Transform3D(Basis(Vector3(0, 0, 1), i * PI / 2), Vector3.ZERO)
			Form.block(m, b.translated_local(Vector3(0, 0, 0)), Vector3(0.35, 11.0, 0.3) * s, Color(0.30, 0.18, 0.12), Form.PLAIN)
			for e in [1.0, -1.0]:
				var l := [Vector3(0.1, 2.0, 0.05 * e) * s, Vector3(0.1, 10.8, 0.05 * e) * s, Vector3(2.5, 10.8, 0.35) * s, Vector3(2.0, 2.0, 0.35) * s]
				if e < 0.0:
					l.reverse()
				Form.quad(m, b * l[0], b * l[1], b * l[2], b * l[3], Color(0.72, 0.62, 0.50) if i % 2 else Color(0.66, 0.30, 0.28), Form.PLAIN)
		Form.loft(m, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), [[-1.4 * s, 0.7 * s, 0.7 * s], [0.5 * s, 0.7 * s, 0.7 * s], [1.0 * s, 0.1, 0.1]], 10, GOLDEN, Form.GOLD, false)
		var n := _show(Form.mesh(m, fm), false)
		n.transform = q[0]
		q.append(n)

## Rocks that hang in the evening air with a house, trees and a fall of water.
func _isles(leaf: Material) -> void:
	for i in 7:
		var a := -2.3 + i * 0.78
		var d := 170.0 + 55.0 * fposmod(i * 0.618, 1.0)
		var r := 11.0 + 9.0 * fposmod(i * 0.41, 1.0)
		var m := Form.lists()
		var g := Form.lists()
		var rows := []
		for k in 8:
			var u := k / 7.0
			var w := r * (0.06 + 0.98 * pow(u, 0.75)) * (1.0 + 0.10 * sin(k * 2.4 + i))
			rows.append([-r * 1.35 * (1.0 - u), w, w * (0.86 + 0.1 * sin(i * 2.0)), 2.6 + 0.5 * sin(k + i), k * 0.35])
		Form.loft(m, Transform3D.IDENTITY, rows, 16, Color(0.46, 0.38, 0.40), Form.MASON, false)
		var last: Array = rows[7]
		Form.loft(m, Transform3D.IDENTITY, [[-0.7, last[1] * 1.02, last[2] * 1.02, last[3], last[4]], [0.0, last[1] * 1.04, last[2] * 1.04, last[3], last[4]], [r * 0.08, last[1] * 0.72, last[2] * 0.72, 2.0, last[4]], [r * 0.12, last[1] * 0.3, last[2] * 0.3, 2.0, last[4]]], 16, Color(0.25, 0.40, 0.09), Form.PLAIN)
		var o := Transform3D(Basis(Vector3.UP, a + PI), Vector3(0, r * 0.08, 0))
		Form.loft(m, o, [[0.0, r * 0.14, r * 0.14], [r * 0.50, r * 0.115, r * 0.115]], 12, WHITE, Form.COTTAGE)
		Form.loft(m, o.translated_local(Vector3(0, r * 0.5, 0)), [[-0.2, r * 0.20, r * 0.20], [r * 0.10, r * 0.12, r * 0.12], [r * 0.5, 0.03, 0.03]], 12, TILES[i % 6], Form.TILE, false)
		for k in 7:
			var b := TAU * k / 7 + i
			var e := r * (0.50 + 0.22 * (k % 2))
			Form.puff(g, Vector3(sin(b) * e, r * 0.24, cos(b) * e * 0.9), Vector3(r * 0.17, r * 0.13, r * 0.17), 11, r * 0.24, k % 2, Color(0.46, 0.15, 0.24) if k % 2 else Color(0.05, 0.16, 0.05), Color(0.96, 0.54, 0.64) if k % 2 else Color(0.34, 0.50, 0.11), 0.2)
			Form.puff(g, Vector3(sin(b) * last[1] * 0.95, -r * 0.09, cos(b) * last[2] * 0.95), Vector3(r * 0.1, r * 0.03, r * 0.1), 3, r * 0.26, 3, Color(0.05, 0.16, 0.05), Color(0.32, 0.48, 0.12), 0.3)
		var n := Node3D.new()
		var p := Vector3(sin(a) * d, 46.0 + 44.0 * fposmod(i * 0.73, 1.0), -cos(a) * d)
		n.position = p
		add_child(n)
		_show(Form.mesh(m, fm), false, n)
		_show(Form.mesh(g, leaf), false, n)
		var yaw := atan2(-p.x, -p.z)
		falls.append([p + Vector3(sin(yaw), 0, cos(yaw)) * last[1] * 1.03, r * 0.40, p.y + 2.0, yaw])
	var bow := MeshInstance3D.new()
	bow.mesh = load(Decor).bow(300.0, 34.0)
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/world/rainbow.gdshader")
	bow.material_override = bm
	bow.position = Vector3(110, -60, -420)
	bow.rotation.y = -0.25
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bow)
	_flock(Color(0.85, 0.84, 0.86, 0), 12, Vector3(0, 66, -60), 40.0, 1.5)

func _petals() -> void:
	petals.amount = 80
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
	q.size = Vector2(0.18, 0.12)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.0, 0.62, 0.74)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = sm
	petals.draw_pass_1 = q
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)

# ---------------------------------------------------------------- living in it
func tick(dt: float) -> void:
	super.tick(dt)
	for q in sails:
		if q.size() > 2:
			q[2].transform = q[0] * Transform3D(Basis(Vector3(0, 0, 1), _t * 0.35), Vector3.ZERO)

func turf(x: float, z: float) -> float:
	var y := height(x, z)
	if y < 1.7 or absf(height(x + 1.5, z) - y) + absf(height(x, z + 1.5) - y) > 1.7 or Vector2(x - lord.x, z - lord.z).length() < ring + 4.0:
		return 0.0
	return clampf(1.15 - _path(x, z) * 2.6, 0.0, 1.0)

func focus(p: Vector3, _v: Vector3) -> void:
	petals.global_position = p + Vector3(0, 7, 0)

func set_quality(level: int) -> void:
	super.set_quality(level)
	petals.emitting = level > 0
	petals.visible = level > 0

func chart_ground(p: Vector3) -> Color:
	var y := height(p.x, p.z)
	if y < 0.2:
		return Color(0.10, 0.26, 0.40)
	return (Color(0.13, 0.25, 0.16) * (1.0 + y * 0.02)).lerp(Color(0.52, 0.45, 0.40), _path(p.x, p.z) * 0.85)
