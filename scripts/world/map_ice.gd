extends "res://scripts/world/map_fair.gd"
## Dungeon: the plain of the ice beasts. No house, no wall: snow to the horizon, frozen lakes, herds that wander,
## giants of ice that once were alive, cliffs of ice that lean over the snow, and one that still breathes: a glacier
## on four legs. A way winds round the white mountain to its flat top, where the lord waits.
const Beasts = preload("res://scripts/world/beasts.gd")
const GATE := Vector3(0, 1.6, 112)
const SUN := Vector3(-0.80, 0.55, 0.52)
const LAKE := Vector3(50, 56, 23) # x, z, radius
const POND := Vector3(-40, 84, 11)
const PEAK := Vector2(0, -58)
const HIGH := 58.0
const ICE := Color(0.13, 0.46, 0.72)
const LILAC := Color(0.16, 0.68, 0.82) # the ice where it is thin
const SNOW := Color(0.64, 0.74, 0.86)
const TITAN := Vector3(-38, 44.5, 9.0) # x, z, size
var herds: Array = [] # [multimesh, animals, home, radius, waddles, room]
var hero := Vector3.ZERO
var rich_air: Array = [] # mist, only where the phone can bear it

static func _slope(d: float) -> float: # height of the mountain by distance from its middle
	return 4.5 + (HIGH - 4.5) * (1.0 - smoothstep(12.0, 62.0, d))

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + hills.get_noise_2d(x * 1.6 + 60.0, z * 1.6) * 12.0
	var y := 3.2 + hills.get_noise_2d(x, z) * 5.0 + hills.get_noise_2d(x * 2.6, z * 2.6 + 40.0) * 1.1
	y += 9.0 * exp(-Vector2(x + 90, z - 4).length_squared() / 500.0) + 7.0 * exp(-Vector2(x - 98, z + 4).length_squared() / 420.0)
	var d := Vector2(x - PEAK.x, z - PEAK.y).length()
	var rough := absf(hills.get_noise_2d(x * 3.4 + 20.0, z * 3.4)) * 15.0 - 3.0
	y = maxf(y, _slope(d) + rough * smoothstep(20.0, 30.0, d) * smoothstep(64.0, 48.0, d))
	return lerpf(y, -7.0, smoothstep(119.0, 134.0, r))

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 27
	hills.seed = 15
	hills.frequency = 0.012
	hills.fractal_octaves = 2
	slim_rows = [[[1.5, 1.75, 12, 0.55, 1.7], [2.7, 1.45, 10, 0.5, 1.6], [3.9, 1.15, 9, 0.5, 1.45], [5.1, 0.82, 7, 0.45, 1.25], [6.2, 0.46, 5, 0.45, 1.0], [7.1, 0.12, 3, 0.4, 0.8]], [[2.0, 1.3, 4, 0.8, 2.8], [4.2, 0.8, 3, 0.8, 2.2], [6.2, 0.2, 2, 0.6, 1.6]]]
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 122.0
	sky_top = 128.0
	ring = 14.0
	hue = Color(0.45, 0.85, 1.0)
	veil_hue = Vector3(0.40, 0.72, 1.0)
	white = Color(0.62, 0.68, 0.80)
	paths = [[Vector2(0, 118), Vector2(0, 84), 4.4, 1.6, 2.2], [Vector2(0, 84), Vector2(-8, 46), 4.0, 2.2, 3.0], [Vector2(-8, 46), Vector2(4, 14), 4.0, 3.0, 4.6], [Vector2(-8, 46), Vector2(-70, 44), 2.8, 3.0, 4.0], [Vector2(-70, 44), Vector2(-74, -24), 2.8, 4.0, 6.0],
		[Vector2(4, 14), Vector2(78, 14), 2.8, 4.6, 4.6]]
	var way := [] # round the mountain, once, from the south-east to the south-west
	for i in 15:
		var u := i / 14.0
		var a := 0.42 + u * 5.35
		var r := lerpf(53.0, 19.0, pow(u, 0.92))
		way.append([PEAK + Vector2(sin(a), cos(a)) * r, minf(_slope(r) + 1.0, HIGH)])
	paths.append([Vector2(4, 14), way[0][0], 3.6, 4.6, way[0][1]])
	for i in 14:
		paths.append([way[i][0], way[i + 1][0], 3.4, way[i][1], way[i + 1][1]])
	paths.append([way[14][0], PEAK, 3.6, HIGH, HIGH])
	level_ground = [[0, 106, 11, 1.6, 0.6], [LAKE.x, LAKE.y, LAKE.z + 1.0, 0.7, 0.0], [POND.x, POND.y, POND.z + 1.0, 1.0, 0.0], [-72, 44, 11, 4.0, 0.6], [80, 14, 11, 4.6, 0.6], [-76, -28, 11, 6.0, 0.6], [PEAK.x, PEAK.y, 17, HIGH, 0.0], [-30, 1, 9, 4.6, 0.2], [4, 14, 8, 4.6, 0.6]]
	_raise()
	lord = on(PEAK.x, PEAK.y)
	roots_at = [on(80, 14), on(-72, 44), on(-76, -28)]
	_giants_of_ice(way)
	_cliffs()
	_den(on(-30, -4))
	_summit()
	_fence()
	_plan_seals(2.0, 4.4)
	_snowfield()
	foes = [on(-2, 74), on(-8, 46), on(2, 18), on(30, 14), on(72, 20), on(-40, 45), on(-66, 38), on(-73, -18), on(way[3][0].x, way[3][0].y), on(way[8][0].x, way[8][0].y)]
	stones = [[_spot(9, 100, 1.6), 2.6, "ปากทางทุ่งน้ำแข็ง"], [_spot(-17, 40, 1.6), 0.6, "กลางทุ่งสัตว์น้ำแข็ง"], [on(way[10][0].x, way[10][0].y), way_yaw(way), "ทางขึ้นยอดเขา"]]
	finds = [[_spot(0, -73, 1.2, HIGH + 1.5), 0.0, 2], [on(LAKE.x + 12.0, LAKE.y - 8.0), -0.8, 1], [_spot(94, 26), -2.2, 0], [_spot(-60, 76), 2.4, 0], [_spot(-84, -36), 0.8, 1], [_spot(-104, 24), 1.0, 0], [_spot(74, 88), -2.4, 0]]
	_people_of_the_plain()

static func way_yaw(way: Array) -> float:
	var d: Vector2 = way[11][0] - way[10][0]
	return atan2(d.x, d.y)

# ---------------------------------------------------------------- the giants
func _giant(body: Array, p: Vector3, yaw: float, s: float, c: Color, tilt := 0.0) -> Transform3D:
	var xf := _at(p, yaw) * Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	Beasts.set_up(_of(stone, p), body, xf, Color(c.r, c.g, c.b, 1.0))
	return xf

func _legs(p: Vector3, yaw: float, l: Array, r: float, h: float) -> void:
	for q in l:
		var o := _at(p, yaw) * Vector3(q.x, 0, q.y)
		solids.post(o - Vector3(0, 3, 0), r, h + 3.0)

func _giants_of_ice(way: Array) -> void:
	# the living one: it stands beside the plain, and the way to the west leads between its legs
	var p := on(TITAN.x, TITAN.y)
	var s := TITAN.z
	_legs(p, 0.32, [Vector2(1.05, 1.08) * s, Vector2(-1.05, 1.08) * s, Vector2(0.95, -1.42) * s, Vector2(-0.95, -1.42) * s], 0.33 * s, 1.8 * s)
	var b := Basis(Vector3.UP, 0.32)
	solids.add(p + b * Vector3(0, 2.95 * s, -0.25 * s), Vector3(2.3 * s, 2.3 * s, 4.1 * s), 0.32)
	solids.add(p + b * Vector3(0, 2.9 * s, 2.45 * s), Vector3(1.4 * s, 1.5 * s, 1.2 * s), 0.32)
	for q in [Vector2(1.05, 1.08), Vector2(-1.05, 1.08), Vector2(0.95, -1.42), Vector2(-0.95, -1.42)]:
		var o := p + b * (Vector3(q.x, 0, q.y) * s)
		homes.append([o.x, o.z, 0.33 * s + 2.4])
	for q in [Vector3(0.36, 3.02, 2.85), Vector3(-0.36, 3.02, 2.85)]:
		glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 3.2), p + b * (q * s)))
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 22.0), p + b * (Vector3(0, 4.2, 0.6) * s)))
	# a whale that froze as it leapt out of the lake
	var w := Vector3(LAKE.x + 3.0, height(LAKE.x, LAKE.y) + 5.0, LAKE.y - 3.0)
	_giant(Beasts.whale(Beasts.GLOW), w, -0.9, 3.0, ICE.lerp(LILAC, 0.25), -0.92)
	solids.post(Vector3(w.x + 2.0, 0, w.z - 2.0), 4.6, 24.0)
	for i in 11: # and the water that leapt with it
		var a := TAU * i / 11
		var o := Vector3(LAKE.x + 3.0 + sin(a) * 7.5, height(LAKE.x, LAKE.y) - 0.6, LAKE.y - 3.0 + cos(a) * 7.5)
		var out := Vector3(sin(a), 0, cos(a))
		var h := 5.0 + 3.0 * sin(i * 2.3)
		Form.sweep(_of(stone, o), [o, o + out * 1.2 + Vector3(0, h * 0.6, 0), o + out * 3.4 + Vector3(0, h, 0), o + out * 5.0 + Vector3(0, h * 0.72, 0)], [Vector2(3.2, 1.1), Vector2(2.4, 0.8), Vector2(1.3, 0.5), Vector2(0.1, 0.1)], out + Vector3(0, 0.2, 0), ICE.lerp(Color(0.8, 0.92, 1.0), 0.35), Form.ICE, 6, 2.4)
		solids.post(o - Vector3(0, 1, 0), 1.2, h)
	# a stag on the ridge, wolves that howl at the foot of the mountain, a bear, owls along the way up
	for q in [["stag", -90, 4, 2.0, 6.5], ["stag", 100, -2, -1.9, 5.0], ["wolf", 25, 6, 0.5, 7.5], ["wolf", 41, -6, 0.2, 6.0], ["bear", -44, 22, 1.2, 4.6], ["bear", 40, 32, -2.4, 3.6], ["wolf", -96, 60, 1.9, 6.0], ["mammoth", 86, 60, -2.2, 3.4], ["mammoth", -98, -44, 1.2, 3.6]]:
		var o := on(q[1], q[2])
		var body: Array = Beasts.stag(Beasts.GLOW) if q[0] == "stag" else (Beasts.fox(true, Beasts.GLOW) if q[0] == "wolf" else (Beasts.bear(Beasts.GLOW) if q[0] == "bear" else Beasts.mammoth(Beasts.GLOW)))
		_giant(body, o - Vector3(0, 0.25, 0), q[3], q[4], ICE.lerp(LILAC, 0.6 * rng.randf()))
		var l: Vector2 = {"stag": Vector2(0.17, 0.65), "wolf": Vector2(0.11, 0.40), "bear": Vector2(0.38, 0.88), "mammoth": Vector2(0.86, 1.2)}[q[0]]
		solids.add(o + Vector3(0, q[4] * 0.8, 0), Vector3(l.x * 2.0 + 0.25, 1.8, l.y * 2.0 + 0.6) * q[4], q[3])
		homes.append([q[1], q[2], q[4] * 1.2])
	for i in [1, 3, 5, 7, 9, 11]:
		var a: Vector2 = way[i][0]
		var out := (a - PEAK).normalized()
		var o := on(a.x + out.x * 5.6, a.y + out.y * 5.6)
		var y := maxf(o.y, way[i][1] - 1.0)
		var m := _of(stone, o)
		_shard(m, _at(Vector3(o.x, y - 5.0, o.z), i), 1.5, 9.4, ICE, Form.ICE, 6)
		Form.loft(m, _at(Vector3(o.x, y + 1.6, o.z)), [[0.0, 1.0, 1.0], [0.5, 1.35, 1.35], [0.9, 1.35, 1.35]], 8, white, Form.PLAIN)
		_giant(Beasts.owl(), Vector3(o.x, y + 2.5, o.z), atan2(-out.x, -out.y), 1.9, ICE.lerp(LILAC, 0.5 * (i % 4) / 3.0))
		solids.post(Vector3(o.x, y - 5.0, o.z), 1.4, 10.6)
		glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 3.4), Vector3(o.x, y + 5.0, o.z)))
	for i in 5: # tusks of ice bend over the way
		var z: float = [82.0, 38.0, 30.0, 22.0, 6.0][i]
		var c := Vector2([-0.6, -5.0, -2.0, 1.0, 8.0][i], z)
		for q in [-1.0, 1.0]:
			var o := on(c.x + 7.4 * q, c.y)
			var h := 8.5 + 1.6 * sin(i * 2.0)
			var t := Beasts._bow([o - Vector3(0, 1.5, 0), o + Vector3(1.3 * q, h * 0.42, 0), o + Vector3(0.2 * q, h * 0.82, 0), o + Vector3(-3.2 * q, h * 1.05, 0)], [1.9, 1.5, 0.9, 0.05])
			Form.sweep(_of(stone, o), t[0], t[1].map(func(v): return Vector2(v, v)), Vector3(0.1, 0, 1), Color(0.10, 0.38, 0.56), Form.ICE, 8, 2.0)
			solids.post(o - Vector3(0, 2, 0), 1.0, h * 0.7 + 2.0)

func _den(p: Vector3) -> void: # a cave in a mound; the hidden way
	var m := _of(stone, p)
	Form.loft(m, _at(p), [[-2.5, 7.4, 6.0, 2.6], [1.5, 6.8, 5.4, 2.8], [4.8, 5.4, 4.2, 2.6], [7.0, 3.2, 2.4], [7.9, 0.05, 0.05]], 18, Color(0.34, 0.44, 0.62), Form.ROCK, false)
	solids.add(p + Vector3(0, 2.4, 0), Vector3(12.0, 7.4, 9.8))
	for i in 7:
		_shard(m, Transform3D(Basis(Vector3(0, 0, 1), (3 - i) * 0.20), p + Vector3((i - 3) * 1.6, 1.0, 4.6)), 0.62, 6.6 - absf(i - 3) * 0.9, ICE.lerp(LILAC, 0.3 * (i % 3))) if absi(i - 3) > 1 else null
	_door(on(p.x, p.z + 5.7), 0.0, "vault", Color(0.45, 0.85, 1.0))
	homes.append([p.x, p.z, 8.0])

## The flat top: a crown of crystals behind the lord, two wolves where the way comes in, ice that hangs down the cliffs.
func _summit() -> void:
	var c := Vector3(PEAK.x, HIGH, PEAK.y)
	for i in 17:
		var a := PI + (i - 8) * 0.19
		var k := 1.0 - absf(i - 8) / 9.0
		var o := c + Vector3(sin(a) * (20.5 + 2.0 * (i % 2)), -3.0, cos(a) * (20.5 + 2.0 * (i % 2)))
		var out := Vector3(sin(a), 0, cos(a))
		_shard(_of(stone, o), Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), 0.10 + 0.12 * (i % 2)) * Basis(Vector3.UP, i), o), 1.7 + 1.9 * k, 10.0 + 22.0 * k * (1.0 - 0.28 * (i % 2)), ICE.lerp(LILAC, 0.75 * float((i * 5) % 7) / 6.0))
		solids.post(o, 1.6 + 1.4 * k, 12.0 + 14.0 * k)
	for q in [-1.0, 1.0]:
		var b: float = 5.77 + 0.62 * q
		var o := on(PEAK.x + sin(b) * 20.0, PEAK.y + cos(b) * 20.0)
		_giant(Beasts.fox(true, Beasts.GLOW), o - Vector3(0, 0.3, 0), b, 5.4, ICE.lerp(LILAC, 0.25))
		solids.add(o + Vector3(0, 3.0, 0), Vector3(1.7, 8.0, 5.0), b)
	for i in 9: # frozen falls
		var a := [0.05, -0.35, 1.2, 1.7, 2.4, 3.1, 3.8, 4.5, 5.2][i] as float
		var pts := []
		var size := []
		for k in 8:
			var r := 20.0 + k * 3.4
			var g := on(PEAK.x + sin(a) * r, PEAK.y + cos(a) * r)
			if _on_road(g.x, g.z, 1.2) and k > 0:
				break
			pts.append(g + Vector3(0, 0.1, 0))
			size.append(Vector2(3.6 + 1.6 * sin(k * 1.7 + i), 1.5))
		if pts.size() > 2:
			Form.sweep(_of(stone, pts[0]), pts, size, Vector3(sin(a), 0.6, cos(a)), Color(0.50, 0.76, 1.0), Form.ICE, 8, 2.4)

# ---------------------------------------------------------------- the cliffs
## A tongue of ice that rose out of the ground and leans over the snow; its edge drips with icicles. yaw = where it points.
func _tongue(p: Vector3, yaw: float, s: float) -> void:
	var xf := _at(p, yaw)
	var pts := []
	for q in [Vector3(0, -5, -12), Vector3(0, 6, -9.5), Vector3(0, 15, -4), Vector3(0.5, 21.5, 4), Vector3(0.8, 24.5, 13), Vector3(0.4, 24, 22), Vector3(-0.4, 21.5, 30), Vector3(-0.8, 19.8, 35)]:
		pts.append(xf * (q * s))
	var size := [Vector2(20, 11), Vector2(18, 11), Vector2(15.5, 9.5), Vector2(13.5, 7.5), Vector2(11, 5.4), Vector2(7.6, 3.6), Vector2(3.6, 1.8), Vector2(0.3, 0.2)].map(func(v): return v * s)
	var m := _of(stone, p)
	var dark := Color(0.040, 0.20, 0.33)
	Form.sweep(m, pts, size, xf.basis * Vector3(0, 0.5, -1), dark, Form.ICE, 9, 3.0)
	var r := RandomNumberGenerator.new()
	r.seed = int(p.x * 7.0 + p.z)
	for i in 22: # it broke in slabs that all point the same way
		var u := r.randf_range(0.6, 5.6)
		var k := int(u)
		var c: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], u - k)
		var w: Vector2 = (size[k] as Vector2).lerp(size[k + 1], u - k)
		var dir: Vector3 = (pts[k + 1] - pts[k]).normalized()
		var side: Vector3 = xf.basis.x
		var up := side.cross(dir)
		up = up if up.dot(xf.basis * Vector3(0, 1, -0.5)) > 0.0 else -up
		var a := r.randf_range(-1.9, 1.9)
		var o := c + side * sin(a) * w.x * 0.44 + up * cos(a) * w.y * 0.42
		var b := Basis(side, dir, side.cross(dir)) * Basis(Vector3(0, 0, 1), r.randf_range(-0.22, 0.22)) * Basis(Vector3(1, 0, 0), r.randf_range(-0.25, 0.10))
		_shard(m, Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, 0.45)), o - dir * 3.0 * s), r.randf_range(1.2, 2.6) * s, r.randf_range(7.0, 13.0) * s, dark.lerp(LILAC, r.randf() * 0.65), Form.ICE, 5)
	for i in 36: # icicles
		var u := r.randf_range(2.4, 6.6)
		var k := int(u)
		var c: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], u - k)
		var w: Vector2 = (size[k] as Vector2).lerp(size[k + 1], u - k)
		var e := (-1.0 if i % 2 else 1.0) * r.randf_range(0.55, 1.0)
		var o := c + xf.basis.x * e * w.x * 0.46 - Vector3(0, w.y * 0.42 * sqrt(maxf(0.0, 1.0 - e * e)) - 0.3, 0)
		var h := r.randf_range(1.6, 8.0) * s * (1.0 if i % 4 else 1.4)
		_shard(m, Transform3D(Basis(Vector3(1, 0, 0), PI), o), 0.055 * h + 0.10, h, LILAC.lerp(Color(0.55, 0.86, 0.95), r.randf()), Form.ICE, 4)
	solids.add(xf * (Vector3(0, 6, -9) * s), Vector3(17, 26, 12) * s, yaw)
	for q in [[Vector3(0, 19, 0.6), Vector3(14, 9, 7)], [Vector3(0.6, 24, 9.2), Vector3(12, 7, 10)], [Vector3(0.5, 24, 19.3), Vector3(8, 4.5, 10)]]:
		var o: Vector3 = xf * (q[0] * s)
		if absf(Vector2(o.x, o.z).length() - limit) > 11.0: # nobody gets wedged between the ice and the end of the world
			solids.add(o, q[1] * s, yaw)
	homes.append([p.x, p.z, 11.0 * s])

## Plates of ice pushed over each other.
func _shelf(p: Vector3, r: float, n: int) -> void:
	var m := _of(stone, p)
	var y := -1.4
	for i in n:
		var a := rng.randf() * TAU
		var w := r * lerpf(1.0, 0.45, float(i) / n)
		var t := rng.randf_range(0.5, 1.1)
		var xf := Transform3D(Basis(Vector3(sin(a), 0, cos(a)), rng.randf_range(0.03, 0.13)) * Basis(Vector3.UP, a), p + Vector3(sin(a) * r * 0.22, y, cos(a) * r * 0.22))
		Form.loft(m, xf, [[0.0, w * 0.86, w * 0.52], [t * 0.7, w, w * 0.62], [t, w * 0.95, w * 0.58]], 7, Color(0.085, 0.36, 0.52).lerp(LILAC, 0.5 * rng.randf()), Form.ICE)
		y += t * 0.80
	solids.post(p - Vector3(0, 2, 0), r * 0.62, 2.0 + maxf(0.4, y))
	homes.append([p.x, p.z, r * 0.62 + 1.6])

func _cliffs() -> void:
	for q in [[-27, 101, 1.15, 0.72], [33, 92, -1.45, 0.80], [104, 90, -2.25, 1.35], [-100, 26, 1.35, 1.15], [104, -16, -1.75, 1.15], [-66, -66, 0.75, 1.05], [62, -78, -0.55, 1.10], [-103, 96, 2.35, 1.30]]:
		_tongue(on(q[0], q[1]), q[2], q[3])
	for q in [[LAKE.x - 25.0, LAKE.y + 8.0, 6.0, 5], [LAKE.x + 23.0, LAKE.y - 13.0, 7.5, 6], [LAKE.x + 4.0, LAKE.y + 26.0, 5.0, 4], [POND.x + 13.0, POND.y - 7.0, 4.2, 4], [18, 30, 4.4, 4], [-22, 14, 5.0, 5], [60, -8, 6.0, 5], [-94, -8, 6.0, 5]]:
		if not _on_road(q[0], q[1], q[2] * 0.8):
			_shelf(on(q[0], q[1]), q[2], q[3])

# ---------------------------------------------------------------- what lives here
func _snowfield() -> void:
	for i in 300:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 118.0
		var x := sin(a) * r
		var z := cos(a) * r
		if not _soil(x, z, 1.8, 2.6, 1.8) or Vector2(x - LAKE.x, z - LAKE.y).length() < LAKE.z + 3.0 or Vector2(x - POND.x, z - POND.y).length() < POND.z + 2.0:
			continue
		var p := on(x, z)
		if i % 4 == 0:
			_crystals(p, rng.randf_range(0.8, 2.2), ICE.lerp(LILAC, rng.randf()), 5)
		elif r > 74.0 and hills.get_noise_2d(x * 3.0, z * 3.0 + 200.0) > 0.0: # pines only at the rim, the plain stays open
			var s := rng.randf_range(0.8, 1.5)
			_put(slim, p, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), p))
			solids.post(p - Vector3(0, 1, 0), 0.5 * s, 4.0)
	for q in [[112, 40, 4.4], [-60, 96, 3.4], [58, 98, 3.6], [-108, -14, 3.8], [106, -36, 4.0], [22, 60, 2.4], [-26, 62, 2.2]]:
		_crystals(on(q[0], q[1]), q[2], ICE.lerp(LILAC, rng.randf()), 8)

func _herd(body: Array, n: int, home: Vector2, r: float, size: Vector2, pace: float, waddle := 0.0, room := 0.0) -> void:
	var l := []
	for i in n:
		var p := home
		for k in 12:
			p = home + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf())
			if _open_snow(p):
				break
		l.append({"p": p, "yaw": rng.randf() * TAU, "to": p, "wait": rng.randf() * 6.0, "s": rng.randf_range(size.x, size.y), "g": 0.0, "id": rng.randf(), "v": pace * rng.randf_range(0.8, 1.2)})
	herds.append([body, l, home, r, waddle, room, null])

func _open_snow(p: Vector2) -> bool:
	return not solids.blocked(p.x, height(p.x, p.y), p.y, 1.6) and height(p.x, p.y) > 0.3 and p.length() < 116.0

func _people_of_the_plain() -> void:
	Beasts.fine = false
	_herd(Beasts.stag(), 9, Vector2(-40, 58), 24.0, Vector2(0.95, 1.3), 1.5, 0.0, 0.7)
	_herd(Beasts.stag(), 5, Vector2(50, 12), 20.0, Vector2(0.95, 1.25), 1.5, 0.0, 0.7)
	_herd(Beasts.mammoth(), 5, Vector2(24, 40), 20.0, Vector2(0.75, 1.15), 0.8, 0.0, 1.6)
	_herd(Beasts.penguin(), 26, Vector2(LAKE.x - 6.0, LAKE.y + 10.0), 17.0, Vector2(0.85, 1.25), 0.7, 1.0, 0.0)
	_herd(Beasts.penguin(), 12, Vector2(POND.x, POND.y), 12.0, Vector2(0.85, 1.2), 0.7, 1.0, 0.0)
	_herd(Beasts.seal(), 7, Vector2(LAKE.x + 6.0, LAKE.y + 12.0), 9.0, Vector2(0.9, 1.4), 0.0, 0.0, 0.6)
	_herd(Beasts.bear(), 3, Vector2(-56, 8), 20.0, Vector2(0.95, 1.2), 0.9, 0.0, 0.9)
	_herd(Beasts.fox(), 7, Vector2(-14, 26), 26.0, Vector2(0.8, 1.05), 2.2, 0.0, 0.0)
	Beasts.fine = true

func _wake() -> void:
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/world/beast.gdshader")
	bm.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	bm.set_shader_parameter("veins", 0.30)
	bm.set_shader_parameter("frost", 0.75)
	var tm: ShaderMaterial = bm.duplicate()
	for q in [["wind", 0.10], ["breath", 0.035], ["veins", 0.0], ["frost", 0.80]]:
		tm.set_shader_parameter(q[0], q[1])
	var o := on(TITAN.x, TITAN.y) - Vector3(0, 0.4, 0)
	var t := _many(Form.mesh(Beasts.titan()), [[Transform3D(Basis(Vector3.UP, 0.32).scaled(Vector3.ONE * TITAN.z), o), Color(0, 0.3, 0, 0)]], tm, Color.WHITE)
	var fur := _many(Form.mesh(Beasts.coat), [[Transform3D(Basis(Vector3.UP, 0.32).scaled(Vector3.ONE * TITAN.z), o), Color(0, 0.3, 0, 0)]], tm, Color.WHITE)
	Beasts.coat = []
	for q in [t, fur]:
		q.custom_aabb = AABB(o - Vector3(40, 5, 55), Vector3(80, 75, 110))
		add_child(q)
	fur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [tm, bm, fm, land]:
		q.set_shader_parameter("dusk", Vector3(0.70, 0.90, 1.0))
	for h in herds:
		var l := []
		for q in h[1]:
			l.append([_stand(q), Color(0.0, q.id, h[4], 1.0 / q.s)])
		var n := _many(Form.mesh(h[0]), l, bm, Color.WHITE)
		var c := on(h[2].x, h[2].y)
		n.custom_aabb = AABB(c - Vector3(h[3] + 8.0, 12, h[3] + 8.0), Vector3(h[3] * 2 + 16.0, 30, h[3] * 2 + 16.0))
		_ranged(n, 0.0, 190.0 if h[5] > 0.0 else 100.0, h[5] > 0.6) # the small ones cast no shadow
		h[6] = n

func _stand(q: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, q.yaw).scaled(Vector3.ONE * q.s), Vector3(q.p.x, height(q.p.x, q.p.y), q.p.y))

func tick(dt: float) -> void:
	super.tick(dt)
	dt = minf(dt, 0.1)
	for h in herds:
		if h[6] == null or Vector2(hero.x - h[2].x, hero.z - h[2].y).length() > h[3] + 90.0:
			continue
		for i in h[1].size():
			var q: Dictionary = h[1][i]
			if q.v <= 0.0:
				continue
			var was: float = q.g
			if q.wait > 0.0:
				q.wait -= dt
				q.g = maxf(0.0, q.g - dt * 3.0)
				if q.wait <= 0.0: # somewhere else, with nothing in between
					var t: Vector2 = h[2] + Vector2.from_angle(rng.randf() * TAU) * h[3] * sqrt(rng.randf())
					for k in 5:
						if not _open_snow(q.p.lerp(t, (k + 1) / 5.0)):
							t = q.p
							q.wait = 0.4
							break
					q.to = t
			else:
				var d: Vector2 = q.to - q.p
				if d.length() < 0.4:
					q.wait = rng.randf_range(2.0, 9.0)
				else:
					q.g = minf(1.0, q.g + dt * 2.0)
					q.yaw = rotate_toward(q.yaw, atan2(d.x, d.y), dt * 1.6)
					q.p += Vector2(sin(q.yaw), cos(q.yaw)) * q.v * q.g * dt * (1.0 if absf(angle_difference(q.yaw, atan2(d.x, d.y))) < 0.8 else 0.25)
			if was != q.g:
				h[6].multimesh.set_instance_custom_data(i, Color(q.g, q.id, h[4], q.v / q.s))
			if q.g > 0.0:
				h[6].multimesh.set_instance_transform(i, _stand(q))

## The great ones do not make way.
func push(p: Vector3, r: float) -> Vector3:
	for h in herds:
		if h[5] <= 0.0 or Vector2(p.x - h[2].x, p.z - h[2].y).length() > h[3] + 4.0:
			continue
		for q in h[1]:
			var d := Vector2(p.x - q.p.x, p.z - q.p.y)
			var w: float = h[5] * q.s + r
			if d.length_squared() < w * w and absf(p.y - height(q.p.x, q.p.y)) < 3.0 * q.s:
				d = q.p + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * w
				p.x = d.x
				p.z = d.y
	return p

# ---------------------------------------------------------------- building it
func build() -> void:
	var noise := _begin(Vector3(0.62, 0.90, 0.98), Vector3(0.05, 0.20, 0.44))
	fm.set_shader_parameter("snow", 0.85)
	fm.set_shader_parameter("mossy", Vector3(SNOW.r, SNOW.g, SNOW.b))
	for q in [["one", Vector3(0.32, 0.43, 0.55)], ["two", Vector3(0.46, 0.56, 0.66)], ["path", Vector3(0.24, 0.36, 0.49)], ["rock", Vector3(0.040, 0.13, 0.225)], ["sand", Vector3(0.50, 0.61, 0.72)], ["bloom_a", Vector3(0.52, 0.66, 0.78)], ["bloom_b", Vector3(0.46, 0.60, 0.74)]]:
		land.set_shader_parameter(q[0], q[1])
	land.set_shader_parameter("trail", 1.0)
	land.set_shader_parameter("snow", 1.0)
	land.set_shader_parameter("overcast", 0.82) # white ground: a dark cloud would lie on it like a lake
	await get_tree().process_frame
	var leaf := _leaf_material(Vector3(0.70, 0.86, 1.0), 0.08)
	await _raise_walls(leaf)
	_groves(slim, leaf, 0, Color(0.035, 0.17, 0.22), Color(0.74, 0.82, 0.94), Color(0.26, 0.20, 0.20), true)
	_meadow({"root": Vector3(0.22, 0.36, 0.64), "tip": Vector3(0.46, 0.68, 0.94), "dry": Vector3(0.66, 0.74, 0.96), "bloom_a": Vector3(0.45, 0.85, 1.0), "bloom_b": Vector3(0.75, 0.60, 1.0), "flowers": 0.10, "tall": 0.75, "shine": 0.7})
	_wake()
	await get_tree().process_frame
	_lake(noise)
	_lights(noise)
	_hang_doors(Color(0.56, 0.64, 0.78, 0.0))
	for i in roots_at.size():
		_seal(i, _circle(ICE, Form.ICE, 4.6, white), 2.6, 0.7)
	_curtain(noise)
	_sheet(Vector3.ZERO, Vector2(2200, 2200), Vector3(0.10, 0.36, 0.48), Vector3(0.02, 0.11, 0.24), Vector3(0.42, 0.72, 0.84), Vector3(0.70, 0.95, 1.0))
	_ridges(fm, -4.0, [Color(0.022, 0.075, 0.16), Color(0.045, 0.14, 0.26), Color(0.10, 0.25, 0.39)], [Color(0.26, 0.41, 0.56), Color(0.25, 0.43, 0.58), Color(0.27, 0.49, 0.63)])
	_lit(Color(0.40, 0.85, 1.0, 0.30))
	_mist(noise)
	_shafts([[on(LAKE.x, LAKE.y), 58.0, 15.0], [on(-54, 60), 56.0, 10.0], [on(3, PEAK.y), 60.0, 16.0]], Color(0.10, 0.18, 0.22))
	_air(90, Color(0.95, 0.97, 1.0, 0.9), 0.13, Vector3(0.5, -0.9, 0.2), 0.8, 7.0)
	petals.queue_free()

## Banks of mist at the feet of the mountain, of the cliffs and of the old one.
func _mist(noise: Texture2D) -> void:
	var mm := ShaderMaterial.new()
	mm.shader = load("res://shaders/world/mist.gdshader")
	mm.set_shader_parameter("noise", noise)
	for q in [[TITAN.x - 4.0, TITAN.y - 4.0, 46, 11], [-6, 22, 60, 9], [38, -14, 64, 13], [-40, -20, 60, 13], [0, 0, 70, 10], [92, 56, 50, 12], [-92, 40, 54, 13], [LAKE.x, LAKE.y - 18.0, 50, 7], [-86, -40, 56, 14], [84, -50, 60, 15], [18, 66, 40, 6], [-30, 78, 36, 6]]:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.material_override = mm
		m.transform = Transform3D(Basis.from_scale(Vector3(q[2], q[3], 1)), on(q[0], q[1]) + Vector3(0, q[3] * 0.36, 0))
		m.custom_aabb = AABB(Vector3(-0.5, -0.5, -30), Vector3(1, 1, 60))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		rich_air.append(m)

func turf(x: float, z: float) -> float:
	var y := height(x, z)
	if y < 1.7 or Vector2(x - PEAK.x, z - PEAK.y).length() < 58.0 or Vector2(x - LAKE.x, z - LAKE.y).length() < LAKE.z + 1.0 or Vector2(x - POND.x, z - POND.y).length() < POND.z + 1.0:
		return 0.0
	return clampf(0.9 - _path(x, z) * 2.4, 0.0, 1.0) * smoothstep(0.0, 0.3, hills.get_noise_2d(x * 3.0 + 70.0, z * 3.0))

func focus(p: Vector3, _v: Vector3) -> void:
	hero = p
	motes.global_position = p + Vector3(0, 5, 0)

func set_quality(level: int) -> void:
	if grass:
		grass.set_level(level)
	for q in rich:
		q[0].visible = level > 0
		q[1].visibility_range_begin = 66.0 if level > 0 else 0.0
	motes.emitting = level > 0
	for q in rich_air:
		q.visible = level > 0
	motes.visible = level > 0

func _lake(noise: Texture2D) -> void:
	for q in [LAKE, POND]:
		_mirror(noise, q)

func _mirror(noise: Texture2D, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := PlaneMesh.new()
	c.size = Vector2.ONE * at.z * 2.3
	m.mesh = c
	var w := ShaderMaterial.new()
	w.shader = load("res://shaders/world/frozen.gdshader")
	w.set_shader_parameter("noise", noise)
	m.material_override = w
	m.position = Vector3(at.x, height(at.x, at.y) + 0.06, at.y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

## Northern lights: three long curtains high above the land.
func _lights(noise: Texture2D) -> void:
	var am := ShaderMaterial.new()
	am.shader = load("res://shaders/world/aurora.gdshader")
	am.set_shader_parameter("noise", noise)
	for q in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 26
		for i in n + 1:
			var u := float(i) / n
			var a := lerpf(-1.25, 1.25, u) + PI + q * 0.35 - 0.3
			var r := 330.0 + q * 70.0 + 50.0 * sin(u * 9.0 + q * 2.0)
			var p := Vector3(sin(a) * r, 95.0 + q * 28.0 + 16.0 * sin(u * 6.0 + q), cos(a) * r)
			st.set_uv(Vector2(u * 5.0 + q * 0.37, 1.0))
			st.add_vertex(p)
			st.set_uv(Vector2(u * 5.0 + q * 0.37, 0.0))
			st.add_vertex(p + Vector3(0, 125.0, 0))
		for i in n:
			for k in [0, 1, 2, 2, 1, 3]:
				st.add_index(i * 2 + k)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = am
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

func chart_ground(p: Vector3) -> Color:
	if Vector2(p.x - LAKE.x, p.z - LAKE.y).length() < LAKE.z or Vector2(p.x - POND.x, p.z - POND.y).length() < POND.z:
		return Color(0.22, 0.42, 0.62)
	return super.chart_ground(p)
