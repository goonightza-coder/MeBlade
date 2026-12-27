extends "res://scripts/world/map_base.gd"
## The home city: white towers with gardens on every floor, a canal under blossom trees, falls that drop from the hunters'
## crown and the sea all round.
## Everything is planned first (so walls work at once) and then built a few pieces per frame.
const Form = preload("res://scripts/world/form.gd")
const P := 46.0 # one block and one road
const N := 6 # blocks to each side of the square
const EDGE := 262.0 # how far a person can go
const TOP := 175.0
## Where the city can break: [place, way the monsters come out]. All stand in quiet streets before a crossing, so that
## there is room to fight: 14 m wide and 20 m deep at the least. The first one is the nearest to the square.
const BREAKS := [[Vector3(23, 0, 46), PI], [Vector3(-92, 0, -23), PI / 2], [Vector3(92, 0, 23), -PI / 2], [Vector3(-23, 0, 92), 0.0], [Vector3(-23, 0, -138), 0.0],
	[Vector3(161, 0, -92), 0.0], [Vector3(-161, 0, 92), PI], [Vector3(46, 0, 161), PI / 2], [Vector3(161, 0, 138), PI], [Vector3(-161, 0, -138), 0.0]]
const WHITE := Color(0.60, 0.59, 0.57)
const ROOF := [Color(0.17, 0.27, 0.075), Color(0.47, 0.33, 0.24), Color(0.20, 0.30, 0.085), Color(0.30, 0.38, 0.40), Color(0.44, 0.38, 0.30)]
const SAND := Color(0.66, 0.58, 0.48)
const NAVY := Color(0.075, 0.12, 0.20)
const GOLDEN := Color(0.86, 0.62, 0.26)
const AQUA := Color(0.30, 0.78, 1.0)
const SHOP_AT := [[Vector3(-31.4, 9.5, -8), PI / 2], [Vector3(31.4, 10.5, -6), -PI / 2], [Vector3(-31.4, 9.5, 7), PI / 2], [Vector3(31.4, 10.5, 8), -PI / 2], [Vector3(-46, 12, -31.4), 0.0], [Vector3(46, 13, -31.4), 0.0]]
const PAINT := [Color(0.58, 0.49, 0.38), Color(0.58, 0.34, 0.25), Color(0.60, 0.56, 0.50), Color(0.32, 0.43, 0.48), Color(0.60, 0.44, 0.26), Color(0.45, 0.50, 0.40), Color(0.57, 0.38, 0.36)]
const TINT := [Color(0.16, 0.42, 0.58), Color(0.14, 0.46, 0.50), Color(0.22, 0.36, 0.60), Color(0.30, 0.44, 0.56)]

const Crowd = preload("res://scripts/world/crowd.gd")
const Wreck = preload("res://scripts/world/wreck.gd")
const Shop = preload("res://scripts/world/shops.gd")
const Breach = preload("res://scripts/world/breach.gd")
## Houses one can walk into: [kind, foot of the door, which way it looks, width and height of the door]
const OPEN := [["guild", Vector3(0, 1.42, -36.0), 0.0, Vector2(6.0, 6.4)], ["forge", Vector3(-32.0, 0.06, -8.0), PI / 2, Vector2(3.4, 4.3)], ["dojo", Vector3(-32.0, 0.06, 7.0), PI / 2, Vector2(3.4, 4.3)]]
var rooms: Array = []
var here := Vector3.ZERO
var crowd := Crowd.new()
var wreck := Wreck.new()
var roofs: Array = [] # [middle, size] of flat roofs
var finds: Array = []
var stones: Array = []
var wounds: Array = [] # the breaks, open or not
var bars: Array = [] # their walls
var beacons: Array = [] # the red signs round each
var aims: Array = [] # [place, away from the wall] for each
var gm := ShaderMaterial.new()
var fm := ShaderMaterial.new()
var sea := ShaderMaterial.new()
var spin: Array = [] # [node, axis, speed]
var pools: Array = []
var falls: Array = []
var blossom := {} # square -> transforms
var shrubs: Array = []
var night := 0.85
var hard := {} # part of the city -> lists
var green := {} # part of the city -> lists of leaf cards
var cars := {} # cell -> [transform, paint]
var signs: Array = [] # [Sprite3D, symbol, colour, symbol in danger]
var train: Node3D

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 23
	for i in range(-N, N + 1):
		for j in range(-N, N + 1):
			var c := Vector3(i * P, 0, j * P)
			_lamps_of(c, i, j)
			if (i == 0 and j == 0) or (i == 0 and j == -1):
				continue
			if i == 0 and j > 0:
				_avenue(c)
			elif _is_park(i, j):
				_park(c)
			else:
				_block(c, i, j)
	_tower()
	_square()
	_railway()
	_cars()
	for i in BREAKS.size():
		wounds.append(Breach.new())
		bars.append(-1)
		beacons.append([])
		aims.append(_aims_of(i))
	wreck.solids = s
	stones = [[_spot(15, 21, 1.6), -2.4, "จัตุรัสกลางเมือง"], [Vector3(-7, 124, -57), 0.0, "ยอดศูนย์ฮันเตอร์"], [_spot(-92, 46, 1.6), 0.0, "สวนตะวันตก"], [_spot(184, 92, 1.6), 0.0, "สวนตะวันออก"], [_spot(-46, 138, 1.6), 0.0, "สวนทางใต้"]]
	finds = [[Vector3(8, 124, -58), 0.6, 2], [_spot(-98, 38), 0.4, 0], [_spot(92, -52), 2.0, 0], [_spot(190, 84), 1.0, 0], [_spot(-40, 146), 2.6, 1]]
	for q in [Vector3(-60, 0, -60), Vector3(70, 0, 40), Vector3(-150, 0, -20), Vector3(140, 0, -140), Vector3(40, 0, 180), Vector3(-130, 0, 170)]: # on roofs, for those who fly
		roofs.sort_custom(func(a, b): return a[0].distance_squared_to(q) < b[0].distance_squared_to(q))
		for i in 5:
			var c: Vector3 = roofs[i][0]
			if not solids.blocked(c.x, c.y, c.z, 1.1) and absf(solids.floor_at(c.x, c.y + 0.3, c.z, 0.0) - c.y) < 0.1:
				finds.append([c, rng.randf() * TAU, 1])
				roofs.remove_at(i)
				break

static func _is_park(i: int, j: int) -> bool:
	return Vector2i(i, j) in [Vector2i(-2, 1), Vector2i(2, -1), Vector2i(-1, 3), Vector2i(4, 2)]

# ---------------------------------------------------------------- what stands where
func _part(d: Dictionary, p: Vector3) -> Array:
	var k := Vector2i(floori((p.x + P * 1.5) / (P * 3.0)), floori((p.z + P * 1.5) / (P * 3.0)))
	if not d.has(k):
		d[k] = Form.lists()
	return d[k]

func _at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)

func _leaf(p: Vector3, r: Vector3, n: int, size: float, tile := 0, pink := false) -> void:
	Form.puff(_part(green, p), p, r, n, size, tile, Color(0.52, 0.17, 0.27) if pink else Color(0.055, 0.16, 0.045), Color(0.98, 0.62, 0.70) if pink else Color(0.34, 0.52, 0.12), 0.25)

## Low town at the square, towers in a wide ring round it, low again at the sea: the crown of the hunters stands free.
func _block(c: Vector3, i: int, j: int) -> void:
	var ring := maxi(absi(i), absi(j))
	var low := ring == 1 or (j > 0 and absi(i) <= 1)
	if low or ring >= 6 or rng.randf() < 0.16:
		_houses(c, ring, low)
		return
	var h: float = [0, 0, 44, 84, 104, 66, 40][ring] * rng.randf_range(0.70, 1.28)
	match rng.randi() % 5:
		0: _ribbon(c, h)
		1: _twist(c, h * 1.1)
		2: _steps(c, h * 0.8)
		3: _pair(c, h)
		_: _sail(c, h * 1.05)

func _roof_line(m: Array, xf: Transform3D, x: float, z: float, y: float, n: float, seg: int, c := WHITE) -> void:
	Form.loft(m, xf, [[y - 0.55, x + 0.02, z + 0.02, n], [y + 0.25, x + 0.55, z + 0.55, n]], seg, c, Form.PLAIN, false)
	var rim := PackedVector3Array()
	for j in seg + 1:
		var e := Form._edge(TAU * j / seg - (0.13 * sin(TAU * j / seg * 4.0) if n > 3.0 else 0.0), x + 0.52, z + 0.52, n)
		rim.append(Vector3(e.x, y + 0.24, e.y))
	Form.disc(m, xf, rim, ROOF[rng.randi() % ROOF.size()])

func _houses(c: Vector3, ring: int, low: bool) -> void:
	var lots := [[Vector3(-7.3, 0, -7.3), Vector2(13.4, 13.4)], [Vector3(7.3, 0, -7.3), Vector2(13.4, 13.4)], [Vector3(-7.3, 0, 7.3), Vector2(13.4, 13.4)], [Vector3(7.3, 0, 7.3), Vector2(13.4, 13.4)]]
	if absf(c.x) == P and absf(c.z) <= P or absf(c.z) == P and absf(c.x) <= P: # long fronts at the square
		lots = [[Vector3(0, 0, -7.3), Vector2(28, 13.4)], [Vector3(0, 0, 7.3), Vector2(28, 13.4)]]
	for l in lots:
		var p: Vector3 = c + l[0]
		var x: float = l[1].x * 0.5
		var z: float = l[1].y * 0.5
		var h := 3.4 * (rng.randi_range(4, 6) if ring == 1 else rng.randi_range(3, 7)) + 1.4
		var m := _part(hard, p)
		var col: Color = PAINT[rng.randi() % PAINT.size()] * rng.randf_range(0.94, 1.06)
		var from: int = m[5].size()
		Form.loft(m, _at(p), [[0.0, x, z, 9.0], [h, x, z, 9.0]], 16, col, Form.HOUSE, false)
		var open := _open(m, from, p, x, z, h + 0.25)
		_roof_line(m, _at(p), x, z, h, 9.0, 16)
		if not open:
			solids.add(p + Vector3(0, h * 0.5 + 0.12, 0), Vector3(x * 2.0, h + 0.25, z * 2.0))
		h += 0.25
		roofs.append([p + Vector3(0, h, 0), Vector2(x, z) * 2.0])
		if rng.randf() < 0.55: # a set-back floor under a curved roof
			var o := p + Vector3(x * 0.42 * (1 if rng.randf() < 0.5 else -1), h, -z * 0.35)
			Form.loft(m, _at(o), [[0.0, x * 0.42, z * 0.48, 6.0], [3.4, x * 0.42, z * 0.48, 6.0]], 16, WHITE * 0.96, Form.GARDEN)
			Form.loft(m, _at(o), [[3.3, x * 0.42 + 0.7, z * 0.48 + 0.7, 5.0], [3.7, x * 0.42 + 0.7, z * 0.48 + 0.7, 5.0], [4.7, x * 0.26, z * 0.30, 4.0], [5.0, 0.05, 0.05, 2.0]], 16, [Color(0.20, 0.42, 0.48), Color(0.62, 0.27, 0.19), WHITE][rng.randi() % 3], Form.TILE, false)
			solids.add(o + Vector3(0, 1.8, 0), Vector3(x * 0.84, 3.6, z * 0.96))
		for q in 3: # gardens on the edge of the roof
			var a := rng.randf() * TAU
			_leaf(p + Vector3(clampf(sin(a) * 1.5, -1, 1) * (x - 1.0), h + 0.5, clampf(cos(a) * 1.5, -1, 1) * (z - 1.0)), Vector3(1.5, 0.8, 1.5), 5, 2.3, [0, 2, 0, 1][q % 4], q == 3)

## If one of the open doors is in the wall of this house: cuts it out and puts a room behind it.
func _open(m: Array, from: int, p: Vector3, x: float, z: float, h: float) -> bool:
	for q in OPEN:
		var at := _at(q[1], q[2])
		var in_ := at * Vector3(0, 0, -1.0)
		if absf(in_.x - p.x) > x or absf(in_.z - p.z) > z:
			continue
		Shop.cut(m, from, at, q[3].x, q[3].y)
		var r := Shop.new()
		var side := absf(sin(q[2])) > 0.5
		var off: float = (at.affine_inverse() * p).x # how far the middle of the house is from the door
		r.settle(q[0], at, Vector3(-off, q[3].x, q[3].y), Vector3((z if side else x) * 2.0, h, (x if side else z) * 2.0), solids)
		rooms.append(r)
		return true
	return false

func _podium(p: Vector3, col: Color) -> float:
	var m := _part(hard, p)
	Form.loft(m, _at(p), [[0.0, 14, 14, 6.0], [8.2, 14, 14, 6.0]], 20, col, Form.HOUSE, false)
	_roof_line(m, _at(p), 14, 14, 8.2, 6.0, 20)
	solids.add(p + Vector3(0, 4.22, 0), Vector3(27.6, 8.45, 27.6))
	for k in 8:
		var a := TAU * k / 8 + 0.2
		var e := Form._edge(a, 12.4, 12.4, 6.0)
		_leaf(p + Vector3(e.x, 9.0, e.y), Vector3(1.5, 0.9, 1.5), 6, 2.2, [0, 2, 1][k % 3], k % 3 == 2)
	return 8.45

## A tower of white ribbons whose waist swells and narrows.
func _ribbon(p: Vector3, h: float) -> void:
	var y := _podium(p, PAINT[rng.randi() % PAINT.size()])
	var m := _part(hard, p)
	var r := []
	var n := clampi(int(h / 11.0), 5, 9)
	var w := rng.randf_range(8.6, 10.2)
	var f := rng.randf() * TAU
	for k in n + 1:
		var u := float(k) / n
		var s := w * (1.0 + 0.10 * sin(u * 7.0 + f)) * lerpf(1.0, 0.74, u * u)
		r.append([y + (h - y) * u, s, s * 0.86, 3.0, u * 0.5 + f])
	Form.loft(m, _at(p), r, 16, WHITE, Form.GARDEN, false)
	_crown(p, r[n], h)
	solids.post(p + Vector3(0, y, 0), w * 0.93, h - y)

func _crown(p: Vector3, last: Array, h: float) -> void:
	var m := _part(hard, p)
	var x: float = last[1]
	var z: float = last[2]
	var t: float = last[4] if last.size() > 4 else 0.0
	Form.loft(m, _at(p), [[h - 0.4, x + 0.1, z + 0.1, last[3], t], [h + 0.8, x + 0.9, z + 0.9, last[3], t]], 16, WHITE, Form.PLAIN)
	Form.loft(m, _at(p), [[h - 1.0, x + 0.12, z + 0.12, last[3], t], [h - 0.5, x + 0.12, z + 0.12, last[3], t]], 16, Color(1.0, 0.84, 0.58), Form.LIGHT, false)
	_leaf(p + Vector3(x * 0.3, h + 1.8, 0), Vector3(x * 0.6, 1.6, z * 0.6), 10, 3.6)

## Glass that turns as it rises.
func _twist(p: Vector3, h: float) -> void:
	var y := _podium(p, WHITE * 0.94)
	var m := _part(hard, p)
	var r := []
	var turn := rng.randf_range(0.8, 1.5) * (1.0 if rng.randf() < 0.5 else -1.0)
	for k in 9:
		var u := k / 8.0
		var s := lerpf(10.0, 6.4, pow(u, 1.4))
		r.append([y + (h - y) * u, s, s, 4.2, turn * u])
	Form.loft(m, _at(p), r, 16, TINT[rng.randi() % TINT.size()], Form.GLASS)
	_crown(p, r[8], h)
	solids.post(p + Vector3(0, y, 0), 9.4, h - y)
	_needle(m, p + Vector3(0, h + 0.8, 0), 14.0)

func _needle(m: Array, p: Vector3, h: float) -> void:
	Form.loft(m, _at(p), [[0.0, 0.9, 0.9], [h * 0.2, 0.35, 0.35], [h, 0.06, 0.06]], 6, WHITE, Form.PLAIN, false)
	Form.loft(m, _at(p + Vector3(0, h, 0)), [[-0.5, 0.05, 0.05], [0.0, 0.45, 0.45], [0.5, 0.05, 0.05]], 6, Color(1.0, 0.45, 0.35), Form.LIGHT, false)

## Terraces that climb like a hill, each with its own wood.
func _steps(p: Vector3, h: float) -> void:
	var m := _part(hard, p)
	var y := 0.0
	var x := 14.0
	var z := 14.0
	var o := p
	var n := 5
	for k in n:
		var t := maxf(6.8, h / n * lerpf(0.7, 1.3, float(k) / n))
		Form.loft(m, _at(o), [[y, x, z, 4.0], [y + t, x, z, 4.0]], 16, PAINT[2] if k == 0 else WHITE, Form.HOUSE if k == 0 else Form.GARDEN, false)
		_roof_line(m, _at(o), x, z, y + t, 4.0, 16)
		solids.add(o + Vector3(0, y + t * 0.5 + 0.12, 0), Vector3(x * 1.86, t + 0.25, z * 1.86))
		y += t
		var a := rng.randf() * TAU
		var nx := x * 0.78
		var nz := z * 0.78
		var d := Vector3(sin(a) * (x - nx) * 0.8, 0, cos(a) * (z - nz) * 0.8)
		for q in 6:
			var b := a + PI + (q - 2.5) * 0.36
			var e := Form._edge(b, x - 1.3, z - 1.3, 4.0)
			_leaf(o + Vector3(e.x, y + 1.2, e.y), Vector3(1.7, 1.3, 1.7), 7, 2.7, [0, 1, 0][q % 3], q % 3 == 1)
		if k == n - 1:
			roofs.append([o + Vector3(0, y + 0.25, 0), Vector2(x, z) * 1.8])
		o += d
		x = nx
		z = nz

## Two slim towers that hold a garden between them.
func _pair(p: Vector3, h: float) -> void:
	_podium(p, PAINT[rng.randi() % PAINT.size()])
	var m := _part(hard, p)
	var yaw := (rng.randi() % 2) * PI / 2
	var ax := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
	for q in [-1.0, 1.0]:
		var t := h * (1.0 if q > 0 else 0.80)
		var o: Vector3 = p + ax * 7.4 * q
		var r := []
		for k in 7:
			var u := k / 6.0
			r.append([8.4 + (t - 8.4) * u, lerpf(5.0, 3.6, u * u), lerpf(8.6, 6.2, u * u), 2.8, 0.0, -q * 1.6 * sin(u * PI)])
		Form.loft(m, _at(o, yaw), r, 14, WHITE if q > 0 else TINT[rng.randi() % 4], Form.GARDEN if q > 0 else Form.GLASS)
		_crown_at(o, yaw, r[6], t)
		solids.add(o + Vector3(0, t * 0.5 + 0.4, 0), Vector3(8.6, t + 0.8, 14.6), yaw)
	var b := p + Vector3(0, h * 0.58, 0)
	Form.loft(m, _at(b, yaw), [[-1.4, 2.0, 2.4, 3.0], [-0.4, 6.6, 4.6, 3.0], [0.8, 6.8, 4.9, 3.0]], 16, WHITE, Form.PLAIN)
	solids.add(b + Vector3(0, 0.1, 0), Vector3(12.0, 1.4, 8.4), yaw)
	_leaf(b + Vector3(0, 2.4, 0), Vector3(3.4, 1.9, 2.6), 14, 3.0, 1, true)
	_leaf(b + Vector3(0, -0.6, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 4.4), Vector3(4.0, 0.6, 0.6), 7, 3.0, 3)

func _crown_at(o: Vector3, yaw: float, last: Array, h: float) -> void:
	Form.loft(_part(hard, o), _at(o, yaw), [[h - 0.4, last[1] + 0.1, last[2] + 0.1, last[3]], [h, last[1] + 0.7, last[2] + 0.7, last[3]], [h + 0.8, last[1] + 0.7, last[2] + 0.7, last[3]]], 18, WHITE, Form.PLAIN)
	_leaf(o + Vector3(0, h + 1.5, 0), Vector3(last[1] * 0.7, 1.3, last[2] * 0.7), 8, 3.0)

## A slender hull of glass between two white wings.
func _sail(p: Vector3, h: float) -> void:
	var y := _podium(p, WHITE)
	var m := _part(hard, p)
	var yaw := rng.randf() * PI
	var r := []
	for k in 9:
		var u := k / 8.0
		var s := sqrt(maxf(0.02, 1.0 - pow(u, 3.0)))
		r.append([y + (h - y) * u, 5.6 * s + 0.6, 10.2 * s + 0.5, 2.2])
	Form.loft(m, _at(p, yaw), r, 16, TINT[rng.randi() % TINT.size()], Form.GLASS)
	for q in [-1.0, 1.0]:
		var pts := []
		for k in 11:
			var u := k / 10.0
			pts.append(_at(p, yaw) * Vector3(0, y - 0.3 + (h * 1.06 - y) * u, q * (10.2 * sqrt(maxf(0.0, 1.0 - pow(u, 3.0))) + 0.7)))
		Form.sweep(m, pts, [Vector2(2.4, 1.0)], _at(p, yaw).basis * Vector3(0, 0.02, q), WHITE, Form.PLAIN, 8, 4.0)
	solids.add(p + Vector3(0, h * 0.5, 0), Vector3(9.6, h, 18.6), yaw)

func _park(c: Vector3) -> void:
	for q in 15:
		var p := c + Vector3(rng.randf_range(-12.4, 12.4), 0, rng.randf_range(-12.4, 12.4))
		if Vector2(p.x - c.x, p.z - c.z).length() < 5.0:
			continue
		if q % 3 == 0:
			_tree(p, rng.randf_range(1.0, 1.5))
		else:
			_blossom(p, rng.randf_range(0.95, 1.35))
	var m := _part(hard, c) # a round pavilion in the middle
	Form.loft(m, _at(c), [[0.0, 3.7, 3.7], [0.35, 3.7, 3.7]], 20, WHITE, Form.PLAIN)
	solids.post(c, 3.6, 0.35)
	for k in 6:
		var a := TAU * k / 6
		var o := c + Vector3(sin(a) * 3.1, 0.3, cos(a) * 3.1)
		Form.loft(m, _at(o), [[0.0, 0.24, 0.24], [3.2, 0.17, 0.17]], 6, WHITE, Form.PLAIN, false)
		solids.post(o, 0.2, 3.3)
	Form.loft(m, _at(c + Vector3(0, 3.4, 0)), [[0.0, 3.4, 3.4], [0.1, 4.0, 4.0], [0.35, 4.0, 4.0], [1.6, 3.0, 3.0], [2.5, 1.5, 1.5], [3.4, 0.35, 0.35], [4.4, 0.05, 0.05]], 20, Color(0.20, 0.44, 0.52), Form.TILE, false)

func _blossom(p: Vector3, s: float, wall := true) -> void:
	_put(blossom, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	if wall:
		solids.add(p + Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.5))

## The canal under the blossom trees.
func _avenue(c: Vector3) -> void:
	var m := _part(hard, c)
	for q in 8:
		var p := c + Vector3((1.0 if q % 2 == 0 else -1.0) * rng.randf_range(10.4, 11.6), 0, -13.0 + q * 3.7)
		_blossom(p, rng.randf_range(1.0, 1.35))
	for q in [-1.0, 1.0]:
		Form.block(m, _at(c + Vector3(4.5 * q, 0, 0)), Vector3(0.6, 0.5, 27.4), WHITE)
		Form.block(m, _at(c + Vector3(0, 0, 13.4 * q)), Vector3(9.6, 0.5, 0.6), WHITE)
		for i in 4:
			_leaf(c + Vector3(7.3 * q, 0.35, -11.0 + i * 7.4), Vector3(0.8, 0.5, 2.4), 8, 1.3, 2)
	solids.add(c + Vector3(0, 0.22, 0), Vector3(9.4, 0.48, 27.2))
	pools.append(c + Vector3(0, 0.40, 0))

## The hunters' crown: four white wings round a core of glass, a garden on top, a star over it.
func _tower() -> void:
	var c := Vector3(0, 0, -P - 4)
	var m := _part(hard, c)
	var from: int = m[5].size()
	Form.loft(m, _at(c), [[0.0, 19, 14, 12.0], [17.0, 19, 14, 12.0]], 36, Color(0.12, 0.36, 0.56), Form.GLASS)
	_open(m, from, c, 19, 14, 18.2)
	Form.loft(m, _at(c), [[16.8, 19.2, 14.2, 10.0], [17.4, 21.0, 16.0, 8.0], [18.2, 21.0, 16.0, 8.0]], 36, WHITE, Form.PLAIN)
	Form.loft(m, _at(c), [[17.55, 21.06, 16.06, 8.0], [17.85, 21.06, 16.06, 8.0]], 36, AQUA, Form.LIGHT, false)
	var o := c + Vector3(0, 0, -2)
	var core := []
	for k in 15:
		var u := k / 14.0
		core.append([18.0 + 103.0 * u, 7.2 + 4.8 * pow(absf(u * 2.0 - 1.0), 2.2), 6.8 + 4.4 * pow(absf(u * 2.0 - 1.0), 2.2), 2.4])
	Form.loft(m, _at(o), core, 26, Color(0.10, 0.40, 0.62), Form.GLASS)
	solids.add(o + Vector3(0, 71, 0), Vector3(18, 106, 17))
	Form.loft(m, _at(o), [[118.0, 11.0, 10.4, 2.6], [122.4, 16.0, 14.4, 2.8], [124.0, 16.6, 15.0, 2.8]], 32, WHITE, Form.PLAIN) # the garden on top
	solids.add(o + Vector3(0, 122.5, 0), Vector3(27, 3.0, 24))
	Form.loft(m, _at(o), [[122.7, 16.35, 14.75, 2.8], [123.3, 16.62, 15.02, 2.8]], 32, AQUA, Form.LIGHT, false)
	for k in 4: # wings
		var a := PI / 4 + k * PI / 2
		var u := Vector3(sin(a), 0, cos(a))
		var pts := []
		var size := []
		for i in 25:
			var t := i / 24.0
			var r := 11.0 + 13.0 * pow(1.0 - t, 2.6) + 9.5 * pow(t, 3.4)
			var b := a + 0.75 * t
			pts.append(o + Vector3(sin(b) * r, 17.0 + 139.0 * t, cos(b) * r))
			size.append(Vector2(2.2 + 7.6 * pow(sin(minf(t * 1.25 + 0.22, 1.0) * PI), 1.2) * (1.0 - t * 0.3), lerpf(2.4, 0.5, t)))
		Form.sweep(m, pts, size, u + Vector3(0, 0.05, 0), Color(0.86, 0.85, 0.83), Form.PLAIN, 10, 3.4)
		var line := []
		for i in 25:
			line.append(pts[i] + Vector3(pts[i].x - o.x, 0, pts[i].z - o.z).normalized() * (size[i].y * 0.5 + 0.04))
		Form.sweep(m, line, [Vector2(0.45, 0.16)], u + Vector3(0, 0.05, 0), AQUA, Form.LIGHT, 4, 2.0)
	for q in [-1.0, 1.0]:
		falls.append([o + Vector3(12.0 * q, 123.0, 9.4), 3.6, 104.0, 0.35 * q])
		_leaf(o + Vector3(12.0 * q, 125.0, 8.0), Vector3(2.2, 1.4, 2.0), 10, 2.6, 2)
		_leaf(o + Vector3(12.6 * q, 126.5, -7.0), Vector3(2.6, 2.2, 2.6), 16, 3.0, 1, true)
		_leaf(c + Vector3(16.0 * q, 19.2, 11.0), Vector3(3.4, 1.4, 2.4), 12, 2.8, 2)
	_sign(c + Vector3(0, 14.6, 14.35), 0.0, Sym.HUNTERS, 5.2, AQUA, Sym.HUNTERS)
	for i in 4:
		Form.block(m, _at(c + Vector3(0, i * 0.32, 18.2 - i * 0.9)), Vector3(24, 0.4, 6 - i * 0.6), WHITE)
		solids.add(c + Vector3(0, 0.2 + i * 0.32, 18.2 - i * 0.9), Vector3(24, 0.4, 6 - i * 0.6))
	for q in [-1.0, 1.0]: # columns beside the door
		for x in [5.0, 9.6]:
			Form.loft(m, _at(c + Vector3(x * q, 1.2, 15.6)), [[0.0, 0.75, 0.75], [0.7, 0.5, 0.5], [9.0, 0.42, 0.42], [9.8, 0.8, 0.8]], 10, WHITE, Form.PLAIN)
			solids.post(c + Vector3(x * q, 1.2, 15.6), 0.6, 9.8)

func _square() -> void:
	# doors that open keep their sign in danger as well: the forge with the shop beside it, and the sword school
	_sign(SHOP_AT[0][0] + Vector3(0, 0, 3.3), PI / 2, Sym.ANVIL, 2.8, Color(1.0, 0.62, 0.25), Sym.ANVIL)
	_sign(SHOP_AT[0][0] + Vector3(0, 0, -3.3), PI / 2, Sym.PURSE, 2.8, Color(1.0, 0.84, 0.30), Sym.PURSE)
	_sign(SHOP_AT[2][0], PI / 2, Sym.SWORDS, 2.8, Color(1.0, 0.42, 0.52), Sym.SWORDS)
	# fronts for the look of the street promise nothing that one could buy
	for q in [[1, Sym.CUP, Color(1.0, 0.80, 0.45), Sym.DANGER], [3, Sym.FLOWER, Color(1.0, 0.60, 0.78), Sym.GATE_OPEN], [4, Sym.BOWL, Color(0.45, 1.0, 0.72), Sym.DANGER], [5, Sym.BOOK, Color(0.45, 0.82, 1.0), Sym.GATE_OPEN]]:
		_sign(SHOP_AT[q[0]][0], SHOP_AT[q[0]][1], q[1], 2.8, q[2], q[3])
	for i in 12:
		var a := TAU * (i + 0.5) / 12
		var p := Vector3(sin(a) * 27.6, 0, cos(a) * 27.6)
		if absf(p.x) < 9.0:
			continue
		if absf(p.z) < 9.0: # one tree between the doors, none before them
			if p.z > 0.0:
				continue
			p.z = -0.4
		var m := _part(hard, p)
		Form.loft(m, _at(p), [[0.0, 1.5, 1.5], [0.25, 1.9, 1.9], [0.75, 2.0, 2.0], [0.85, 1.8, 1.8]], 18, WHITE, Form.PLAIN)
		solids.post(p, 1.85, 0.85)
		_blossom(p + Vector3(0, 0.6, 0), 1.0, false)
		solids.post(p, 0.3, 4.0)
		_leaf(p + Vector3(0, 0.95, 0), Vector3(1.3, 0.45, 1.3), 10, 1.1, 2)

func _railway() -> void:
	var z := P * 1.5
	for i in range(-6, 6):
		var x := (i + 0.5) * P
		var m := _part(hard, Vector3(x, 0, z))
		Form.loft(m, Transform3D(Basis(Vector3(0, 0, 1), PI / 2) * Basis(Vector3.UP, PI / 2), Vector3(x + P * 0.5, 10.1, z)), [[0.0, 3.4, 0.75, 3.0], [P, 3.4, 0.75, 3.0]], 12, WHITE, Form.PLAIN, false)
		for q in [-3.2, 3.2]:
			Form.block(m, _at(Vector3(x, 10.7, z + q)), Vector3(P, 0.8, 0.14), Color(0.40, 0.62, 0.72))
		solids.add(Vector3(x, 10.3, z), Vector3(P, 1.4, 6.8))
	for i in range(-12, 12):
		var p := Vector3(i * 23.0 + 11.5, 0, z)
		Form.loft(_part(hard, p), _at(p), [[0.0, 1.0, 1.0], [6.0, 0.75, 0.75], [8.4, 1.1, 1.3], [9.6, 1.4, 3.0]], 12, WHITE, Form.PLAIN, false)
		solids.post(p, 0.95, 9.5)

func _lamps_of(c: Vector3, i: int, j: int) -> void:
	for q in [Vector3(15.2, 0, 15.2), Vector3(-15.2, 0, -15.2), Vector3(15.2, 0, -15.2), Vector3(-15.2, 0, 15.2)]:
		if i == 0 and j == 0: # the square stays free for fights
			continue
		var p: Vector3 = c + q
		_put(lamps, p, Transform3D(Basis(Vector3.UP, 0.0 if q.x > 0 else PI), p))
		solids.add(p + Vector3(0, 3.5, 0), Vector3(0.26, 7, 0.26))

func _cars() -> void:
	var paint := [Color(0.75, 0.76, 0.80), Color(0.06, 0.07, 0.09), Color(0.50, 0.06, 0.05), Color(0.08, 0.18, 0.42), Color(0.85, 0.52, 0.08), Color(0.32, 0.34, 0.38)]
	var taken := {}
	for n in 210:
		var road := (rng.randi_range(-5, 4) + 0.5) * P
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var slot := rng.randi_range(-40, 40)
		var u := slot * 6.0
		if absf(wrapf(u, -P * 0.5, P * 0.5)) > 12.5: # not on a crossing
			continue
		if absf(road) < 30.0 and absf(u) < 34.0: # not round the square
			continue
		var along := rng.randf() < 0.5
		var key := Vector3i(int(road + side), slot, int(along))
		if taken.has(key):
			continue
		taken[key] = true
		var at := road + side * 5.7
		var p := Vector3(u, 0, at) if along else Vector3(at, 0, u)
		var hue: Color = paint[rng.randi() % paint.size()]
		if BREAKS.any(func(q): return absf((p - q[0]).dot(Basis(Vector3.UP, q[1]) * Vector3(1, 0, 0))) < 10.0 and absf((p - q[0]).dot(Basis(Vector3.UP, q[1]) * Vector3(0, 0, 1)) - 14.0) < 24.0): # room to fight
			continue
		var yaw := (PI / 2 if side > 0 else -PI / 2) if along else (PI if side > 0 else 0.0)
		_put(cars, p, [Transform3D(Basis(Vector3.UP, yaw), p), hue])
		solids.add(p + Vector3(0, 0.8, 0), Vector3(4.4, 1.6, 1.9) if along else Vector3(1.9, 1.6, 4.4))

## A round shield of night blue with a golden rim and a symbol that glows on it. r = its radius.
func _sign(p: Vector3, yaw: float, sym: int, r: float, c: Color, danger: int) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2), p + Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.16))
	var m := _part(hard, p)
	Form.loft(m, xf, [[-0.3, r, r], [0.30, r, r], [0.34, r * 0.98, r * 0.98]], 32, NAVY, Form.PLAIN)
	Form.loft(m, xf, [[-0.3, r * 1.12, r * 1.12], [0.12, r * 1.12, r * 1.12], [0.26, r * 1.05, r * 1.05]], 32, GOLDEN, Form.GOLD)
	signs.append([_symbol(p + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.24), yaw, sym, r * 1.55, c), sym, c, danger])

# ---------------------------------------------------------------- building it
## Yields between pieces so that the loading screen keeps moving.
func build() -> void:
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	fm.shader = load("res://shaders/world/form.gdshader")
	fm.set_shader_parameter("noise", noise)
	_materials()
	for r in rooms: # they are done long before the rest of the city
		r.skin = fm
		add_child(r)
		r.build()
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(598, 598)
	g.mesh = pm
	gm.shader = load("res://shaders/world/plaza.gdshader")
	gm.set_shader_parameter("noise", noise)
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	for k in hard:
		_show(Form.mesh(hard[k], fm), true)
		await get_tree().process_frame
	hard.clear()
	var leaf := _leaf_material(Vector3(1.0, 0.60, 0.70))
	for k in green:
		_show(Form.mesh(green[k], leaf), false).visibility_range_end = 420.0
	green.clear()
	_horizon(noise)
	await get_tree().process_frame
	_groves(blossom, leaf, 1, Color(0.42, 0.14, 0.22), Color(0.95, 0.52, 0.62))
	_groves(trees, leaf, 0, Color(0.05, 0.15, 0.045), Color(0.34, 0.52, 0.12))
	await get_tree().process_frame
	_meadow({"root": Vector3(0.12, 0.24, 0.045), "tip": Vector3(0.40, 0.58, 0.13), "dry": Vector3(0.62, 0.68, 0.24), "bloom_a": Vector3(1.0, 0.95, 0.90), "bloom_b": Vector3(1.0, 0.70, 0.78), "flowers": 0.18, "tall": 0.6})
	for p in pools:
		var w := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(8.5, 26.4)
		w.mesh = q
		w.material_override = sea
		w.position = p
		add_child(w)
	_star_and_rings()
	_cascades(falls)
	_light_lamps(_lamp_mesh(), Vector3(1.9, 7.3, 0), 5.0, Color(1.0, 0.72, 0.42, 0.42))
	await get_tree().process_frame
	var car := _car_mesh()
	for c in cars:
		_ranged(_many(car, cars[c]), 0.0, 170.0, false)
	_train()
	add_child(wreck)
	add_child(crowd)
	crowd.start(car, prop)
	for i in BREAKS.size():
		wounds[i].position = BREAKS[i][0]
		wounds[i].rotation.y = BREAKS[i][1]
		add_child(wounds[i])
	_warn()
	daylight(night)

## The sea, a long white bridge, and blue mountains in three rows.
func _horizon(noise: Texture2D) -> void:
	sea.shader = load("res://shaders/world/sea.gdshader")
	sea.set_shader_parameter("noise", noise)
	sea.set_shader_parameter("rim", 299.0)
	var s := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2200, 2200)
	s.mesh = pm
	s.material_override = sea
	s.position.y = -5.0
	add_child(s)
	var m := Form.lists()
	Form.loft(m, Transform3D.IDENTITY, [[-9.0, 303, 303, 40.0], [0.02, 299, 299, 40.0], [1.1, 299, 299, 40.0], [1.1, 297.6, 297.6, 40.0], [0.02, 297.6, 297.6, 40.0]], 48, WHITE * 0.95, Form.PLAIN, false) # the sea wall
	for q in [-1.0, 1.0]: # the bridge to the west
		for x in [-390.0, -560.0]:
			Form.loft(m, _at(Vector3(x, -8, -23 + 11.0 * q)), [[0.0, 4.2, 3.0], [24.0, 2.6, 2.2], [96.0, 1.4, 1.4, 2.0, 0.0, 0.0, -7.0 * q], [118.0, 0.5, 0.5, 2.0, 0.0, 0.0, -10.4 * q]], 10, WHITE, Form.PLAIN)
			for k in 9:
				for e in [-1.0, 1.0]:
					Form.sweep(m, [Vector3(x, 92 - k * 3.0, -23 + 3.6 * q), Vector3(x + e * (12.0 + k * 9.0), 8.0, -23 + 9.0 * q)], [Vector2(0.35, 0.35)], Vector3(0, 0, 1), WHITE, Form.PLAIN, 3, 2.0)
	Form.block(m, _at(Vector3(-500, 6, -23)), Vector3(410, 1.6, 20), WHITE, Form.PLAIN, true)
	_show(Form.mesh(m, fm), false)
	_ridges(fm)

## The star over the hunters' crown, and the golden rings that turn round it.
func _star_and_rings() -> void:
	var m := Form.lists()
	Form.loft(m, Transform3D.IDENTITY, [[-12.0, 0.02, 0.02], [0.0, 4.0, 4.0], [15.0, 0.02, 0.02]], 6, Color(0.35, 0.80, 1.0), Form.LIGHT, false)
	var s := _show(Form.mesh(m, fm), false)
	s.position = Vector3(0, 150, -P - 6)
	spin.append([s, Basis.IDENTITY, 0.5])
	for i in 2:
		m = Form.lists()
		var pts := []
		for k in 49:
			var a := TAU * k / 48
			pts.append(Vector3(sin(a), 0, cos(a)) * (13.0 + i * 6.0))
		Form.sweep(m, pts, [Vector2(1.6 - 0.4 * i, 0.5)], Vector3.UP, GOLDEN, Form.GOLD, 6, 3.0)
		var n := _show(Form.mesh(m, fm), false)
		n.position = s.position
		spin.append([n, Basis(Vector3(1, 0, 0), 0.38 - i * 0.75), 0.3 - i * 0.5])

static func _car_mesh() -> Mesh:
	var st := _start()
	_cube(st, Vector3(0, 0.72, 0), Vector3(1.9, 0.72, 4.4), Color(1, 1, 1, 0), 1.0)
	_cube(st, Vector3(0, 1.36, 0.25), Vector3(1.62, 0.6, 2.3), Color(0.03, 0.04, 0.06, 0))
	_cube(st, Vector3(0, 0.3, 0), Vector3(1.96, 0.5, 3.3), Color(0.02, 0.02, 0.025, 0))
	for q in [-0.62, 0.62]:
		_cube(st, Vector3(q, 0.8, -2.2), Vector3(0.42, 0.2, 0.08), Color(1.0, 0.95, 0.8, 1))
		_cube(st, Vector3(q, 0.85, 2.2), Vector3(0.42, 0.16, 0.08), Color(1.0, 0.06, 0.04, 1))
	return _end(st)

func _train() -> void:
	var st := _start()
	for i in 4:
		var x := (i - 1.5) * 17.4
		_cube(st, Vector3(x, 0, 0), Vector3(16.8, 3.4, 3.2), Color(0.82, 0.82, 0.82, 0))
		_cube(st, Vector3(x, 0.45, 0), Vector3(15.0, 1.1, 3.3), Color(0.10, 0.22, 0.32, 0))
		_cube(st, Vector3(x, -0.9, 0), Vector3(16.8, 0.35, 3.3), Color(0.92, 0.42, 0.40, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = _end(st)
	mi.material_override = prop
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	train = mi
	add_child(mi)

# ---------------------------------------------------------------- living in it
func tick(dt: float) -> void:
	_t += dt
	crowd.tick(dt)
	for r in rooms:
		if r.door_at().distance_to(here) < 50.0:
			r.tick(dt)
			r.stand(here)
	wreck.tick(dt)
	for q in wounds:
		q.tick(dt)
	for q in spin:
		q[0].basis = q[1] * Basis(Vector3.UP, _t * q[2])
	if train:
		train.position = Vector3(fposmod(_t * 17.0, 900.0) - 450.0, 12.7, P * 1.5)

# ---------------------------------------------------------------- breaks
## Everything one may know about them: where, which way the monsters come out, whether it is open now.
func breaks() -> Array:
	var o := []
	for i in BREAKS.size():
		o.append({"pos": BREAKS[i][0], "yaw": BREAKS[i][1], "out": Basis(Vector3.UP, BREAKS[i][1]) * Vector3(0, 0, 1), "open": wounds[i].open})
	return o

## The sky, the light and the clock take no notice. People, cars and signs near the place do.
func open_break(i: int, on := true) -> bool:
	if i < 0 or i >= wounds.size() or wounds[i].open == on:
		return false
	wounds[i].set_open(on)
	if on: # nobody walks into it, from neither side
		if bars[i] < 0:
			bars[i] = solids.add(BREAKS[i][0] + Vector3(0, 4.0, 0), Vector3(3.0, 8.0, 0.7), BREAKS[i][1])
		else:
			solids.put_back(bars[i], 0.0, 8.0)
		_beacons(i)
	else:
		solids.remove(bars[i])
	for b in beacons[i]:
		b.visible = on
	_warn()
	return true

## What its monsters go for: fronts of houses round the place, each in a straight line from the break.
func break_targets(i: int) -> Array:
	return aims[i].map(func(q): return q[0]) if i >= 0 and i < aims.size() else []

func _aims_of(i: int) -> Array:
	var o := []
	var b := Basis(Vector3.UP, BREAKS[i][1])
	var door: Vector3 = BREAKS[i][0] + b * Vector3(0, 1.0, 3.0)
	var seen := [] # [where one looks from, which way]: first from the break itself, then from the crossing before it
	for a in [0.20, -0.24, 0.42, -0.46, 0.74, -0.78, 0.15, -0.17, 0.30, -0.34, 0.58, -0.62, 0.11, -0.12, 1.0, -1.05]:
		seen.append([door, b * Vector3(sin(a), 0, cos(a))])
	for k in 32:
		seen.append([door + b * Vector3(0, 0, 20.0), b * Vector3(sin(TAU * k / 32), 0, cos(TAU * k / 32))])
	for q in seen:
		var from: Vector3 = q[0]
		var way: Vector3 = q[1] * 46.0
		var k := solids.ray(from, from + way)
		if k >= 1.0 or k * 46.0 < 7.0:
			continue
		var wall := true # a lamp or a tree is not a house: beside this point the wall must go on
		for e: float in [-0.8, 0.8]:
			var side := Vector3(way.z, 0, -way.x) / 46.0 * e
			var u := solids.ray(from + side, from + side + way)
			var d := side + way * (u - k)
			wall = wall and u < 1.0 and minf(absf(d.x), absf(d.z)) < 0.4
		var p := from + way * (k - 1.4 / 46.0)
		if not wall or solids.blocked(p.x, 0.0, p.z, 0.6) or o.any(func(g): return g[0].distance_to(Vector3(p.x, 0, p.z)) < 5.0):
			continue
		var across := (p - door).cross(Vector3.UP).normalized() * 0.6 # wide enough for a big one, all the way
		if solids.ray(door + across, p + across) < 0.985 or solids.ray(door - across, p - across) < 0.985:
			continue
		var n := Vector3(-signf(way.x), 0, 0)
		if solids.ray(p, p - n * 3.0) >= 1.0:
			n = Vector3(0, 0, -signf(way.z))
		p.y = 0.0
		o.append([p, n])
		if o.size() == 6:
			break
	for e in [Vector3(-6, 0, 19), Vector3(6, 0, 21), Vector3(-5, 0, 27)]: # beside a garden there are few houses: the road itself
		var p: Vector3 = BREAKS[i][0] + b * e
		if o.size() < 5 and not solids.blocked(p.x, 0.0, p.z, 0.6) and not o.any(func(g): return g[0].distance_to(p) < 5.0):
			o.append([p, Vector3.ZERO])
	return o

## Red signs over the lamps round a break: they are there only while it is open.
func _beacons(i: int) -> void:
	if not beacons[i].is_empty():
		return
	var at: Vector3 = BREAKS[i][0]
	var l := []
	var b := Vector2i(roundi(at.x / P), roundi(at.z / P))
	for x in range(b.x - 1, b.x + 2):
		for z in range(b.y - 1, b.y + 2):
			if Vector2i(x, z) == Vector2i.ZERO: # no lamps there
				continue
			for q in [Vector3(15.2, 0, 15.2), Vector3(-15.2, 0, -15.2), Vector3(15.2, 0, -15.2), Vector3(-15.2, 0, 15.2)]:
				l.append(Vector3(x * P, 0, z * P) + q)
	l.sort_custom(func(u, v): return u.distance_squared_to(at) < v.distance_squared_to(at))
	for p in l.slice(0, 8):
		var s := _symbol(p + Vector3(0, 9.2, 0), 0.0, Sym.DANGER, 2.6, Color(1.9, 0.30, 0.20))
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		beacons[i].append(s)

func _warn() -> void:
	var at := breaks().filter(func(q): return q.open).map(func(q): return q.pos)
	crowd.set_alarms(at)
	for s in signs:
		var l: Sprite3D = s[0]
		var on := at.any(func(p): return Vector2(p.x - l.position.x, p.z - l.position.z).length() < 62.0)
		var c: Color = Color(1.0, 0.20, 0.14) if on and s[3] != s[1] else s[2]
		l.frame = s[3] if on else s[1]
		l.modulate = Color(c.r * 1.5 + 0.12, c.g * 1.5 + 0.12, c.b * 1.5 + 0.12)

# ---------------------------------------------------------------- the hour
## Lamps and windows follow the hour.
func daylight(n: float) -> void:
	night = n
	var k := n
	fm.set_shader_parameter("night", k)
	gm.set_shader_parameter("glow", lerpf(0.25, 1.5, k))
	var day := 1.0 - k
	fm.set_shader_parameter("sky_low", Vector3(0.10, 0.13, 0.26).lerp(Vector3(0.72, 0.86, 0.98), day))
	fm.set_shader_parameter("sky_high", Vector3(0.02, 0.03, 0.10).lerp(Vector3(0.10, 0.34, 0.78), day))
	sea.set_shader_parameter("light", lerpf(1.0, 0.16, smoothstep(0.86, 1.0, k)))
	sea.set_shader_parameter("sky", Vector3(0.95, 0.62, 0.55).lerp(Vector3(0.62, 0.82, 0.98), smoothstep(0.1, 0.7, day)).lerp(Vector3(0.60, 0.85, 1.60), smoothstep(0.88, 1.0, k))) # at night the water holds the blue of the sky
	prop.set_shader_parameter("shine", lerpf(0.12, 1.0, smoothstep(0.1, 0.7, k)))
	halo.set_shader_parameter("shine", smoothstep(0.15, 0.8, k))

func turf(x: float, z: float) -> float:
	var b := Vector2i(roundi(x / P), roundi(z / P))
	var g := Vector2(absf(x - b.x * P), absf(z - b.y * P))
	if maxf(g.x, g.y) > 13.2:
		return 0.0
	if b.x == 0 and b.y > 0:
		return 0.0 if g.x < 6.4 else 0.85
	if not _is_park(b.x, b.y):
		return 0.0
	return 0.0 if absf(g.length() - 7.0 - 1.5 * sin(atan2(z, x) * 3.0)) < 1.5 or g.length() < 4.0 else 0.85

## The room one stands in, or null.
func _room() -> Node3D:
	for r in rooms:
		if r.holds(here):
			return r
	return null

## What the shops offer, and where. The training ground needs a game that knows it (see WORLD.md).
func spots() -> Array:
	var o := []
	for r in rooms:
		if r.door_at().distance_to(here) > 45.0:
			continue
		for q in r.places:
			if q[1] != "ลานซ้อม" or drill:
				o.append({"pos": r.transform * q[0], "name": q[1]})
	return o

## In front of the door of a shop, for those who come out of the old separate rooms. Whoever comes from a dungeon steps
## out of the gate in the hunters' centre.
func step_out(kind: String) -> Transform3D:
	for r in rooms:
		if r.called == kind:
			var z: Vector3 = r.transform.basis.z
			var p: Vector3 = r.door_at() + z * 2.4
			return Transform3D(Basis(Vector3.UP, atan2(-z.x, -z.z)), Vector3(p.x, solids.floor_at(p.x, p.y + 0.3, p.z, 0.0), p.z))
	if kind == called:
		return spawn()
	var g := portal_at()
	var o := g.origin + g.basis.z * 3.6
	o.y = solids.floor_at(o.x, o.y + 0.3, o.z, 0.0)
	focus(o, Vector3.ZERO) # the ceiling is low in there
	return Transform3D(g.basis.rotated(Vector3.UP, PI), o)

## The foot of the gate to the dungeons, in the hall of the hunters' centre. +Z is the way out of it.
func portal_at() -> Transform3D:
	for r in rooms:
		if r.called == "guild":
			return r.transform * r.PORTAL
	return Transform3D.IDENTITY

var drill := false

## Doors for the small map.
func shops() -> Array:
	return rooms.map(func(r): return {"pos": r.door_at(), "name": r.NAME[r.called], "room": r.transform.origin})

func focus(p: Vector3, _v: Vector3) -> void:
	here = p
	crowd.here = p

func push(p: Vector3, r: float) -> Vector3:
	return crowd.push(p, r)

func set_quality(level: int) -> void:
	super.set_quality(level)
	crowd.set_quality(level)

## Leaves rubble and fire. Shop fronts get soot on the wall as well.
func strike(p: Vector3, size: float) -> int:
	var n := Vector3.ZERO
	for i in SHOP_AT.size():
		if p.distance_to(targets()[i + 1]) < 4.0:
			n = Basis(Vector3.UP, SHOP_AT[i][1]) * Vector3(0, 0, 1)
	for l in aims:
		for q in l:
			if p.distance_to(q[0]) < 4.0:
				n = q[1]
	return wreck.strike(p, size, n)

func chests() -> Array:
	return finds

func warps() -> Array:
	return stones

func reach() -> float:
	return EDGE + 6.0

func chart_ground(p: Vector3) -> Color:
	if maxf(absf(p.x), absf(p.z)) < 30.0:
		return Color(0.30, 0.34, 0.42)
	var g := Vector2(absf(fposmod(p.x + P * 0.5, P) - P * 0.5), absf(fposmod(p.z + P * 0.5, P) - P * 0.5))
	if maxf(g.x, g.y) > 16.0:
		return Color(0.10, 0.12, 0.16)
	var b := Vector2i(roundi(p.x / P), roundi(p.z / P))
	return Color(0.12, 0.24, 0.16) if (b.x == 0 and b.y > 0) or b in [Vector2i(-2, 1), Vector2i(2, -1), Vector2i(-1, 3), Vector2i(4, 2)] else Color(0.17, 0.20, 0.27)

func spawn() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 25))

## Shop doors round the square and the hunters' tower: what the monsters go for.
func targets() -> Array:
	var o := [Vector3(0, 0, -29)]
	for q in SHOP_AT:
		var n := Basis(Vector3.UP, q[1]) * Vector3(0, 0, 1)
		o.append(Vector3(q[0].x, 0, q[0].z) + n * 1.6)
	return o

func bound(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -EDGE, EDGE), p.y, clampf(p.z, -EDGE, EDGE))

func top() -> float:
	var r := _room()
	return r.lid() if r else TOP

## The gate in the hunters' centre is the only way out, and where it leads is decided when it opens. A break leads nowhere.
func exits() -> Array:
	return [{"pos": portal_at().origin, "yaw": portal_at().basis.get_euler().y, "size": Vector3(3.6, 8.0, 0.8), "to": "gate"}] + doors
