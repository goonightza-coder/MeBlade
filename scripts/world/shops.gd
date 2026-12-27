extends "res://scripts/world/map_inside.gd"
## A real room inside a house of the city: one walks in through an open door, nothing is loaded.
## In here the door is at +Z and one looks along -Z when one comes in. The city says where the room stands.
## Rooms are seen by their own layer (4): the sun of the city does not shine through their roofs.
const Form = preload("res://scripts/world/form.gd")
const AIR := 4 # the layer of the rooms
const THICK := 1.0 # from the inner wall to the skin of the house
const FAR := 64.0 # furniture is drawn up to here
const DEEP := 170.0 # walls are drawn up to here, a dim light in the door from here on
const ROOM := {"guild": Vector3(32, 11, 25), "forge": Vector3(12, 7, 24), "dojo": Vector3(12, 7, 24)}
const TONE := {"guild": Color(0.35, 0.78, 1.0), "forge": Color(1.0, 0.55, 0.22), "dojo": Color(1.0, 0.60, 0.45)}
const FILL := {"guild": Vector3(0.44, 0.48, 0.58), "forge": Vector3(0.38, 0.35, 0.36), "dojo": Vector3(0.52, 0.46, 0.38)}
## The gate to the dungeons in the hall: its foot, and it looks into the room.
const PORTAL := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(15.0, 0.32, 0.4))
const NAME := {"guild": "ศูนย์ฮันเตอร์", "forge": "ร้านตีบวก", "dojo": "โรงฝึกดาบ"}
var gap := Vector3(0, 3.2, 4.2) # the door: where along the wall, how wide, how high
var house := Vector3.ONE # width, height and depth of the house round the room
var inner := AABB()
var leaves: Array = [] # [middle, size, cards, size of a card, blossom]
var skin: ShaderMaterial # the paint of the city, for what stands outside
var pools: Array = [] # soft light on a floor or a wall: [transform, size, colour]
var blobs: Array = [] # soft shade under things: [place, size]
var beams: Array = [] # light that falls from a window: [top, way, length, width]
var turns: Array = [] # what turns: [node, how it is held, speed]
var dust: Array = [] # what floats in the air: [number, colour, size, drift, seconds]
var bright := Color(1.0, 0.95, 0.85)

## The walls of the city, reached from inside a room that is turned and moved.
class Moved extends "res://scripts/world/solids.gd":
	var real
	var xf := Transform3D.IDENTITY
	func add(c: Vector3, s: Vector3, yaw := 0.0, ridge := 0.0) -> int:
		return real.add(xf * c, s, yaw + atan2(xf.basis.z.x, xf.basis.z.z), ridge)
	func post(p: Vector3, r: float, h: float) -> int:
		return real.post(xf * p, r, h)

## at = the foot of the door on the skin of the house, turned the way one steps out. door = how far it is off the middle of the room, width, height.
func settle(kind: String, at: Transform3D, door: Vector3, big: Vector3, s: Solids) -> void:
	called = kind
	gap = door
	house = big
	room = ROOM[kind]
	transform = at * Transform3D(Basis.IDENTITY, Vector3(-door.x, 0, -room.z * 0.5 - THICK))
	inner = AABB(Vector3(-room.x * 0.5, -1.0, -room.z * 0.5), Vector3(room.x, room.y + 1.0, room.z))
	var m := Moved.new()
	m.real = s
	m.xf = transform
	solids = m
	rng.seed = hash(kind)
	_walls_solid()
	_walls()
	match kind:
		"guild": _hall()
		"forge": _smithy()
		"dojo": _school()
	_porch()

func holds(p: Vector3) -> bool:
	return inner.has_point(transform.affine_inverse() * p)

## How high one may fly in here.
func lid() -> float:
	return position.y + room.y - 2.2

func door_at() -> Vector3:
	return transform * Vector3(gap.x, 0, room.z * 0.5 + THICK)

func _walls_solid() -> void:
	var x := room.x * 0.5
	var z := room.z * 0.5
	var f := z + THICK
	var b := f - house.z
	var hx := house.x * 0.5
	var y := room.y
	var down := position.y # the floor may lie above the street
	var wall := func(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
		if x1 - x0 > 0.01 and z1 - z0 > 0.01 and y1 - y0 > 0.01:
			solids.add(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))
	wall.call(-hx, -x, b, f, -down, y)
	wall.call(x, hx, b, f, -down, y)
	wall.call(-x, x, b, -z, -down, y)
	wall.call(-x, gap.x - gap.y * 0.5, z, f, -down, y)
	wall.call(gap.x + gap.y * 0.5, x, z, f, -down, y)
	wall.call(gap.x - gap.y * 0.5, gap.x + gap.y * 0.5, z, f, gap.z, y)
	wall.call(-hx, hx, b, f, y, house.y - down)
	wall.call(-x, x, -z, f, -down, 0.0) # the floor

const LOOK := {"guild": [Color(0.095, 0.135, 0.21), TILES, Color(0.36, 0.42, 0.52), PANEL, Color(0.16, 0.19, 0.26)],
	"forge": [Color(0.115, 0.12, 0.145), TILES, Color(0.175, 0.165, 0.185), BRICK, Color(0.08, 0.06, 0.055)],
	"dojo": [Color(0.46, 0.27, 0.14), PLANKS, Color(0.66, 0.57, 0.44), PANEL, Color(0.16, 0.09, 0.06)]}

func _list(k: String) -> Array:
	if not hard.has(k):
		hard[k] = _lists()
	return hard[k]

func _part(_p: Vector3) -> Array:
	return _list("things")

func _walls() -> void:
	var l: Array = LOOK[called]
	var m := _list("walls")
	var x := room.x * 0.5
	var z := room.z * 0.5
	var y := room.y
	var f := z + THICK
	var a := gap.x - gap.y * 0.5
	var b := gap.x + gap.y * 0.5
	var h := gap.z
	_quad(m, Vector3(-x, 0, z), Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), l[0], l[1])
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(x, 0, z), Vector3(b, 0, z)], [Vector3(a, 0, z), Vector3(-x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		_quad(m, w[0], w[0] + Vector3(0, y, 0), w[1] + Vector3(0, y, 0), w[1], l[2], l[3])
	_quad(m, Vector3(b, h, z), Vector3(b, y, z), Vector3(a, y, z), Vector3(a, h, z), l[2], l[3])
	# through the wall of the house
	var c: Color = l[2] * 0.8
	_quad(m, Vector3(a, 0, f), Vector3(a, 0, z), Vector3(b, 0, z), Vector3(b, 0, f), l[0] * 0.9, l[1])
	_quad(m, Vector3(a, h, z), Vector3(a, h, f), Vector3(b, h, f), Vector3(b, h, z), c, STONE)
	_quad(m, Vector3(a, 0, f), Vector3(a, h, f), Vector3(a, h, z), Vector3(a, 0, z), c, STONE)
	_quad(m, Vector3(b, 0, z), Vector3(b, h, z), Vector3(b, h, f), Vector3(b, 0, f), c, STONE)

# ---------------------------------------------------------------- tools for the furniture
const PEARL := Color(0.64, 0.66, 0.70)
const GOLD := Color(0.86, 0.60, 0.24)
const COPPER := Color(0.78, 0.38, 0.18)

func _soft() -> Array:
	return _list("soft")

func _put_at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return _spin(Vector3(x, y, z), yaw)

## A face that is seen from "toward", whichever way its corners run.
func _face(m: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, kind: float, toward: Vector3) -> void:
	if (c - a).cross(b - d).dot(toward - (a + c) * 0.5) > 0.0:
		Form.quad(m, a, b, c, d, col, kind)
	else:
		Form.quad(m, d, c, b, a, col, kind)

## A flat ring that lies on the floor, or a disc when r0 is 0.
func _disc(p: Vector3, r0: float, r1: float, seg: int, col: Color, kind := Form.LIGHT) -> void:
	for i in seg:
		var a := TAU * i / seg
		var b := TAU * (i + 1) / seg
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(sin(b), 0, cos(b))
		_face(_soft(), p + u * r0, p + u * r1, p + v * r1, p + v * r0, col, kind, p + Vector3(0, 9, 0))

func _hoop(xf: Transform3D, r: float, w: float, col: Color, kind := Form.GOLD, seg := 28, m: Array = []) -> void:
	var pts := []
	for i in seg + 1:
		var a := TAU * i / seg
		pts.append(xf * Vector3(sin(a) * r, cos(a) * r, 0))
	Form.sweep(m if not m.is_empty() else _soft(), pts, [Vector2(w, w)], xf.basis.z, col, kind, 6, 2.4)

## The ceiling as a round vault along the room, with ribs.
func _barrel(w: float, y0: float, y1: float, z0: float, z1: float, col: Color, kind: float) -> void:
	var m := _list("vault")
	var n := 14
	var run := 0.0
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		var p := Vector3(-cos(a) * w, y0 + sin(a) * (y1 - y0), 0)
		var q := Vector3(-cos(b) * w, y0 + sin(b) * (y1 - y0), 0)
		var at: int = m[0].size()
		_face(m, p + Vector3(0, 0, z0), p + Vector3(0, 0, z1), q + Vector3(0, 0, z1), q + Vector3(0, 0, z0), col, kind, Vector3(0, y0 - 2.0, (z0 + z1) * 0.5))
		for k in 4:
			var v: Vector3 = m[0][at + k]
			var first := absf(v.x - p.x) < 0.001 and absf(v.y - p.y) < 0.001
			m[4][at + k] = Vector2(v.z, run + (0.0 if first else p.distance_to(q)))
			m[1][at + k] = Vector3(-v.x / (w * w), -(v.y - y0) / ((y1 - y0) * (y1 - y0)), 0).normalized() if v.y > y0 + 0.01 else Vector3(-signf(v.x), 0, 0)
		run += p.distance_to(q)

func _arch(w: float, y0: float, y1: float, z: float, size: Vector2, col: Color, kind := Form.PLAIN, foot := 0.0) -> void:
	var pts := []
	if foot < y0:
		pts.append(Vector3(-w, foot, z))
	for i in 17:
		var a := PI * i / 16.0
		pts.append(Vector3(-cos(a) * w, y0 + sin(a) * (y1 - y0), z))
	if foot < y0:
		pts.append(Vector3(w, foot, z))
	Form.sweep(_soft(), pts, [size], Vector3(0, 0, 1), col, kind, 8, 5.0)

## A tall opening with a round top, as a sheet of light. low and high = its colours below and above.
func _window(xf: Transform3D, w: float, h: float, low: Color, high: Color) -> void:
	var m := _soft()
	var x := w * 0.5
	var spring := h - x
	var rows := [Vector2(x, 0.0), Vector2(x, spring * 0.5), Vector2(x, spring)]
	for i in range(1, 7):
		rows.append(Vector2(cos(PI * 0.5 * i / 6.0) * x, spring + sin(PI * 0.5 * i / 6.0) * x))
	for i in rows.size() - 1:
		var a: Vector2 = rows[i]
		var b: Vector2 = rows[i + 1]
		var at: int = m[0].size()
		_face(m, xf * Vector3(-a.x, a.y, 0), xf * Vector3(-b.x, b.y, 0), xf * Vector3(b.x, b.y, 0), xf * Vector3(a.x, a.y, 0), low, Form.LIGHT, xf * Vector3(0, a.y, 5))
		for k in 4:
			var u: float = clampf(((xf.affine_inverse() * (m[0][at + k] as Vector3)).y) / h, 0.0, 1.0)
			m[2][at + k] = Form.ink(low.lerp(high, u), Form.LIGHT)

## The frame round such an opening.
func _window_rim(xf: Transform3D, w: float, h: float, t: float, col: Color, kind := Form.PLAIN, bars := 0) -> void:
	var x := w * 0.5
	var pts := [xf * Vector3(-x, 0, 0.04), xf * Vector3(-x, h - x, 0.04)]
	for i in range(1, 12):
		var a := PI * i / 12.0
		pts.append(xf * Vector3(-cos(a) * x, h - x + sin(a) * x, 0.04))
	pts.append(xf * Vector3(x, h - x, 0.04))
	pts.append(xf * Vector3(x, 0, 0.04))
	Form.sweep(_soft(), pts, [Vector2(t, t)], xf.basis.z, col, kind, 6, 3.0)
	for i in bars:
		var u := -x + w * (i + 1) / (bars + 1)
		Form.block(_soft(), xf * Transform3D(Basis.IDENTITY, Vector3(u, 0, 0.05)), Vector3(0.07, h - x + sqrt(maxf(0.0, x * x - u * u)), 0.07), col, kind)
	if bars > 0:
		for y in [0.34, 0.68]:
			Form.block(_soft(), xf * Transform3D(Basis.IDENTITY, Vector3(0, h * y, 0.05)), Vector3(w, 0.07, 0.07), col, kind)

func _pool(p: Vector3, size: Vector2, c: Color, way := Vector3.UP, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2) if way.y > 0.5 else Basis.looking_at(-way, Vector3.UP)
	pools.append([Transform3D(b, p), size, c])

func _blob(p: Vector3, size: Vector2, k := 0.55) -> void:
	blobs.append([p + Vector3(0, 0.025, 0), size, k])

## Somebody who works or waits here: a long coat, a scarf of the colour of the house, soft hair. yaw as for all people of the city.
func _man(p: Vector3, yaw: float, c: Color) -> void:
	var s := _soft()
	var k := _folk
	_folk += 1
	var xf := _spin(p, yaw + PI) * Transform3D(Basis.from_scale(Vector3.ONE * (0.97 + 0.03 * (k % 3))), Vector3.ZERO)
	var skin_ := Color(0.80, 0.58, 0.47)
	var hair: Color = [Color(0.10, 0.08, 0.10), Color(0.42, 0.24, 0.12), Color(0.70, 0.52, 0.28), Color(0.30, 0.32, 0.42), Color(0.46, 0.14, 0.12)][k % 5]
	var trim: Color = TONE[called]
	var woman := k % 2 == 0
	for q in [-1.0, 1.0]:
		Form.loft(s, xf * _put_at(0.095 * q, 0, 0.02), [[0.0, 0.075, 0.12, 3.0], [0.09, 0.075, 0.12, 3.0], [0.13, 0.07, 0.075], [0.80, 0.085, 0.09]], 8, Color(0.09, 0.08, 0.10), Form.PLAIN)
		var hand := xf * Vector3(0.27 * q, 0.80, 0.12)
		Form.sweep(s, [xf * Vector3(0.185 * q, 1.36, 0), xf * Vector3(0.27 * q, 1.10, -0.02), hand], [Vector2(0.125, 0.135), Vector2(0.115, 0.12), Vector2(0.135, 0.14)], xf.basis.z, c, Form.PLAIN, 7, 2.2)
		Form.loft(s, _spin(hand, yaw), [[-0.10, 0.02, 0.02], [-0.05, 0.045, 0.045], [0.02, 0.04, 0.04]], 7, skin_, Form.PLAIN)
	Form.loft(s, xf, [[0.42 if woman else 0.36, 0.29, 0.25, 2.4], [0.70, 0.22, 0.175, 2.3], [0.98, 0.165, 0.125, 2.2], [1.20, 0.195, 0.135, 2.4], [1.36, 0.205, 0.125, 2.6], [1.43, 0.10, 0.08]], 14, c, Form.PLAIN)
	Form.loft(s, xf, [[0.955, 0.172, 0.132, 2.2], [1.015, 0.172, 0.132, 2.2]], 14, Color(0.12, 0.09, 0.08), Form.PLAIN, false)
	Form.block(s, xf * _put_at(0, 0.955, 0.132), Vector3(0.06, 0.06, 0.02), GOLD, Form.GOLD)
	Form.loft(s, xf, [[1.355, 0.14, 0.12], [1.41, 0.15, 0.13], [1.47, 0.09, 0.085]], 12, trim * 0.72, Form.PLAIN, false)
	Form.loft(s, xf, [[1.40, 0.05, 0.05], [1.50, 0.05, 0.05]], 8, skin_, Form.PLAIN, false)
	Form.loft(s, xf * _put_at(0, 0, 0.01), [[1.475, 0.035, 0.045], [1.51, 0.085, 0.095], [1.585, 0.112, 0.118], [1.67, 0.118, 0.122], [1.76, 0.09, 0.10], [1.80, 0.02, 0.02]], 14, skin_, Form.PLAIN)
	for q in [-1.0, 1.0]: # eyes and brows
		Form.block(s, xf * _put_at(0.045 * q, 1.590, 0.116), Vector3(0.026, 0.046, 0.012), Color(0.05, 0.06, 0.12))
		Form.block(s, xf * _put_at(0.047 * q, 1.655, 0.116), Vector3(0.040, 0.010, 0.012), hair * 0.8)
	Form.loft(s, xf * _put_at(0, 0, -0.022), [[1.56, 0.118, 0.095, 2.2], [1.64, 0.138, 0.122, 2.2], [1.73, 0.136, 0.130], [1.81, 0.095, 0.095], [1.85, 0.01, 0.01]], 14, hair, Form.PLAIN)
	for i in 5: # the fringe
		var u := (i - 2) * 0.05
		Form.sweep(s, [xf * Vector3(u * 0.7, 1.80, 0.055), xf * Vector3(u * 1.15, 1.745, 0.118 - absf(u) * 0.22), xf * Vector3(u * 1.5 + 0.012, 1.665 - 0.012 * (i % 2), 0.124 - absf(u) * 0.35)], [Vector2(0.060, 0.035), Vector2(0.050, 0.030), Vector2(0.010, 0.010)], xf.basis.z, hair * 1.12, Form.PLAIN, 5, 2.0)
	if woman: # long hair down the back
		Form.sweep(s, [xf * Vector3(0, 1.74, -0.10), xf * Vector3(0, 1.48, -0.15), xf * Vector3(0, 1.20, -0.16), xf * Vector3(0.02, 1.02, -0.15)], [Vector2(0.22, 0.10), Vector2(0.23, 0.09), Vector2(0.18, 0.07), Vector2(0.04, 0.03)], xf.basis.z, hair, Form.PLAIN, 8, 2.2)
	solids.post(p, 0.35, 1.8)
	_blob(p, Vector2(1.3, 1.3), 0.6)

func _thing(m: Array, p: Vector3, s: Vector3, c: Color, k := 0.0, wall := true, yaw := 0.0) -> void:
	super._thing(m, p, s, c, k, wall, yaw)
	if wall and p.y < 0.01 and s.y < 6.0:
		_blob(p, Vector2(s.x + 1.3, s.z + 1.3) if absf(sin(yaw)) < 0.5 else Vector2(s.z + 1.3, s.x + 1.3))

func _tree_in(p: Vector3, h: float, lean: Vector3, pink := true) -> void:
	var bark := Color(0.22, 0.13, 0.10)
	var top := p + Vector3(0, h, 0) + lean
	Form.sweep(_soft(), [p, p + Vector3(0, h * 0.42, 0) + lean * 0.10, p + Vector3(0, h * 0.72, 0) + lean * 0.5, top], [Vector2(0.34, 0.34), Vector2(0.26, 0.26), Vector2(0.18, 0.18), Vector2(0.08, 0.08)], Vector3(0, 0.1, 1), bark, Form.PLAIN, 7, 2.0)
	for i in 4:
		var a := i * 1.7 + p.x
		var from := p + Vector3(0, h * (0.52 + 0.1 * i), 0) + lean * (0.2 + 0.2 * i)
		var to := from + Vector3(sin(a) * h * 0.34, h * 0.20, cos(a) * h * 0.22)
		Form.sweep(_soft(), [from, (from + to) * 0.5 + Vector3(0, 0.08, 0), to], [Vector2(0.12, 0.12), Vector2(0.05, 0.05)], Vector3(0, 0.1, 1), bark, Form.PLAIN, 5, 2.0)
		leaves.append([to + Vector3(0, 0.15, 0), Vector3(0.62, 0.40, 0.55) * h * 0.30, 8, h * 0.20, pink])
	leaves.append([top, Vector3(0.75, 0.42, 0.65) * h * 0.32, 10, h * 0.21, pink])

func _planter(p: Vector3, r: float, h: float, col: Color, rim: Color) -> void:
	Form.loft(_soft(), _spin(p, 0.0), [[0.0, r * 0.74, r * 0.74], [h * 0.12, r * 0.78, r * 0.78], [h * 0.85, r, r], [h, r, r], [h, r * 0.88, r * 0.88], [h * 0.86, r * 0.86, r * 0.86]], 18, col, Form.PLAIN)
	_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, h * 0.94, 0)), r + 0.01, 0.07, rim)
	solids.post(p, r, h)
	_blob(p, Vector2(r, r) * 3.0)

func _spinner(m: Array, xf: Transform3D, speed: float) -> void:
	turns.append([m, xf, speed])

# ---------------------------------------------------------------- the hunters' hall
func _hall() -> void:
	var blue := Color(0.30, 0.78, 1.0)
	var navy := Color(0.065, 0.10, 0.19)
	var m := _part(Vector3.ZERO)
	var s := _soft()
	var o := Vector3(0, 0, 1.6)
	bright = Color(0.80, 0.90, 1.0)
	# the great nave: columns, ribs and a vault of night blue
	_barrel(10.7, 6.9, 10.85, -12.5, 12.5, Color(0.17, 0.25, 0.42), Form.PLAIN)
	for i in 4:
		var z := 9.4 - i * 6.0
		_arch(10.55, 6.9, 10.7, z, Vector2(0.9, 0.42), PEARL, Form.PLAIN, 6.9)
		_arch(10.32, 6.9, 10.47, z, Vector2(0.14, 0.07), blue, Form.LIGHT, 6.9)
		for q in [-1.0, 1.0]:
			var p := Vector3(10.6 * q, 0, z)
			Form.loft(s, _spin(p, 0.0), [[0.0, 1.05, 1.05, 4.0], [0.42, 1.05, 1.05, 4.0], [0.52, 0.80, 0.80, 2.2], [0.80, 0.66, 0.66], [3.4, 0.60, 0.60], [6.0, 0.62, 0.62], [6.45, 0.86, 0.86], [6.75, 1.12, 1.12, 4.0], [7.0, 1.12, 1.12, 4.0]], 18, PEARL, Form.PLAIN)
			for y in [[0.62, 0.74], [6.12, 0.72], [6.6, 1.03]]:
				_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, y[0], 0)), y[1], 0.10, GOLD, Form.GOLD, 18)
			_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, 0.46, 0)), 0.98, 0.06, blue, Form.LIGHT, 18)
			solids.post(p, 0.95, room.y)
			_blob(p, Vector2(3.6, 3.6))
			_pool(p + Vector3(0, 0.03, 0), Vector2(4.4, 4.4), Color(0.12, 0.34, 0.50))
	for x in [-3.6, 0.0, 3.6]: # three golden lines under the vault
		var y := 6.9 + 3.95 * sqrt(1.0 - x * x / 114.5)
		Form.block(s, _put_at(x, y - 0.14, 0), Vector3(0.12, 0.10, 25.0), GOLD, Form.GOLD, true)
	for q in [-1.0, 1.0]: # galleries, and tall windows full of sky above them
		for z in [[-12.5, 12.5]] if q < 0.0 else [[-12.5, -2.6], [3.4, 12.5]]: # on the right it makes room for the gate
			var mid := (z[0] + z[1]) * 0.5 as float
			var run := z[1] - z[0] as float
			Form.block(s, _put_at(13.3 * q, 5.55, mid), Vector3(5.4, 0.42, run), PEARL * 0.9, Form.PLAIN, true)
			solids.add(Vector3(13.4 * q, 5.8, mid), Vector3(5.2, 0.4, run))
			Form.block(s, _put_at(10.62 * q, 5.66, mid), Vector3(0.10, 0.12, run), blue, Form.LIGHT)
			Form.block(s, _put_at(10.72 * q, 6.86, mid), Vector3(0.12, 0.10, run), GOLD, Form.GOLD, true)
			for i in int(run / 0.96):
				Form.block(s, _put_at(10.72 * q, 5.95, z[0] + 0.5 + i * 0.96), Vector3(0.05, 0.92, 0.05), PEARL)
		for i in 4:
			var z := 9.3 - i * 6.0
			if q > 0.0 and (i == 1 or i == 2):
				continue
			var xf := _spin(Vector3(15.88 * q, 6.4, z), -PI / 2 * q)
			_window(xf, 2.9, 4.2, Color(0.50, 0.66, 0.80), Color(0.16, 0.36, 0.66))
			_window_rim(xf, 2.9, 4.2, 0.22, PEARL, Form.PLAIN, 2)
			beams.append([Vector3(14.6 * q, 9.6, z), Vector3(-0.86 * q, -1.0, 0.0), 11.5, 2.6])
			_pool(Vector3(5.6 * q, 0.03, z), Vector2(6.4, 3.4), Color(0.13, 0.19, 0.27))
		for i in 3: # sofas that curve, with a light under them
			var z := 6.4 - i * 6.0
			if q > 0.0 and i == 1:
				continue
			var c := Color(0.10, 0.16, 0.33)
			Form.loft(s, _put_at(14.4 * q, 0.10, z), [[0.0, 0.70, 1.7, 5.0], [0.30, 0.76, 1.78, 5.0], [0.42, 0.68, 1.7, 5.0]], 18, c, Form.PLAIN)
			Form.loft(s, _put_at(15.15 * q, 0.10, z), [[0.0, 0.30, 1.78, 5.0], [0.95, 0.24, 1.72, 5.0], [1.05, 0.14, 1.6, 5.0]], 16, c * 1.25, Form.PLAIN)
			Form.block(s, _put_at(13.72 * q, 0.06, z), Vector3(0.05, 0.05, 3.2), blue, Form.LIGHT)
			solids.add(Vector3(14.6 * q, 0.28, z), Vector3(1.6, 0.56, 3.5))
			solids.add(Vector3(15.2 * q, 0.6, z), Vector3(0.6, 1.2, 3.5))
			_blob(Vector3(14.6 * q, 0, z), Vector2(3.4, 5.0))
	for i in 3: # the boards with the tasks of the day; the blades of the hall on the other side
		var z := 6.4 - i * 6.0
		_box(m, _spin(Vector3(-15.88, 1.55, z), PI / 2), Vector3(4.4, 2.6, 0.1), blue, [SCREEN, -1.0, -1.0, -1.0], -1.0)
		words.append([Vector3(-15.7, 4.78, z), PI / 2, [Sym.GATE_OPEN, Sym.CITY, Sym.WANTED][i], 0.8, blue])
		if i == 1:
			_crossing()
			continue
		var niche := _spin(Vector3(15.9, 1.25, z), -PI / 2)
		_window(niche, 3.8, 3.7, Color(0.10, 0.24, 0.38), Color(0.05, 0.12, 0.24))
		_window_rim(niche, 3.8, 3.7, 0.16, GOLD, Form.GOLD)
		_rack(m, Vector3(15.95, 0.75, z), -PI / 2, 5, Color(0.12, 0.16, 0.26))
		_pool(Vector3(-13.4, 0.03, z), Vector2(4.4, 5.0), Color(0.08, 0.26, 0.36))
	places.append([Vector3(-12.6, 0, 0.4), "กระดานภารกิจ"])
	# the floor: a star of pale stone in rings of gold and light, and a path that leads through it
	for r in [[3.5, 3.72, GOLD, Form.GOLD], [5.35, 5.45, blue, Form.LIGHT], [7.35, 7.62, GOLD, Form.GOLD], [7.85, 7.91, blue, Form.LIGHT]]:
		_disc(o + Vector3(0, 0.022, 0), r[0], r[1], 40, r[2], r[3])
	for i in 8:
		var a := TAU * i / 8
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(u.z, 0, -u.x)
		var tip := 7.25 if i % 2 == 0 else 5.9
		for q in [-1.0, 1.0]:
			_face(s, o + u * 3.8 + Vector3(0, 0.014, 0), o + u * 4.7 + v * 0.62 * q + Vector3(0, 0.014, 0), o + u * tip + Vector3(0, 0.014, 0), o + u * 4.7 + Vector3(0, 0.014, 0), PEARL * (0.86 if q > 0 else 0.60), Form.PLAIN, o + Vector3(0, 9, 0))
	for z in [[12.5, 9.5], [-6.0, -4.4]]:
		for x in [[-1.55, 1.55, navy * 1.5, Form.PLAIN], [-1.75, -1.55, GOLD, Form.GOLD], [1.55, 1.75, GOLD, Form.GOLD]]:
			_face(s, Vector3(x[0], 0.016, z[0]), Vector3(x[0], 0.016, z[1]), Vector3(x[1], 0.016, z[1]), Vector3(x[1], 0.016, z[0]), x[2], x[3], Vector3(0, 9, 0))
	# the round table with the city of light and the gate over it
	Form.loft(s, _spin(o, 0.0), [[0.0, 2.95, 2.95], [0.16, 2.95, 2.95], [0.20, 2.75, 2.75], [0.24, 1.9, 1.9], [0.80, 1.55, 1.55], [1.00, 2.15, 2.15], [1.14, 2.30, 2.30], [1.20, 2.22, 2.22]], 30, navy * 1.3, Form.PLAIN)
	_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), o + Vector3(0, 1.10, 0)), 2.30, 0.11, GOLD, Form.GOLD, 36)
	_disc(o + Vector3(0, 1.215, 0), 1.98, 2.12, 36, blue)
	_disc(o + Vector3(0, 0.215, 0), 2.55, 2.66, 36, blue)
	solids.post(o, 2.35, 1.2)
	_blob(o, Vector2(7.4, 7.4), 0.5)
	_pool(o + Vector3(0, 0.035, 0), Vector2(13, 13), Color(0.08, 0.30, 0.44))
	for i in 2:
		var g := Form.lists()
		g[0].append_array(PackedVector3Array())
		_hoop_into(g, 1.75 + 0.42 * i, 0.07 - 0.02 * i, GOLD if i == 0 else blue, Form.GOLD if i == 0 else Form.LIGHT)
		_spinner(g, Transform3D(Basis(Vector3(1, 0, 0), 0.42 - 0.9 * i), o + Vector3(0, 2.75, 0)), 0.5 - 1.1 * i)
	glints.append([o + Vector3(0, 2.6, 0), 5.4, Color(0.25, 0.62, 1.0, 0.45)])
	# the desk bends round those who come
	var mid := Vector3(0, 0, -12.2)
	for i in 11:
		var a := lerpf(-1.12, 1.12, i / 10.0)
		var xf := _spin(mid + Vector3(sin(a), 0, cos(a)) * 5.6, a)
		Form.block(s, xf, Vector3(1.32, 1.06, 0.62), PEARL * 0.94)
		Form.block(s, xf * _put_at(0, 1.06, 0.02), Vector3(1.36, 0.09, 0.98), navy * 1.6)
		Form.block(s, xf * _put_at(0, 1.02, 0.50), Vector3(1.36, 0.05, 0.03), GOLD, Form.GOLD, true)
		Form.block(s, xf * _put_at(0, 0.10, 0.315), Vector3(1.32, 0.07, 0.02), blue, Form.LIGHT)
		Form.block(s, xf * _put_at(0, 0.34, 0.315), Vector3(0.95, 0.52, 0.03), navy * 1.8)
		solids.add(xf * Vector3(0, 0.55, 0), Vector3(1.36, 1.1, 0.9), a)
		_blob(xf.origin, Vector2(2.4, 2.4), 0.4)
		_pool(xf * Vector3(0, 0.03, 0.9), Vector2(2.2, 2.2), Color(0.06, 0.20, 0.28))
	for i in 3:
		var a := (i - 1) * 0.66
		var u := Vector3(sin(a), 0, cos(a))
		_man(mid + u * 4.35, PI + a, [Color(0.12, 0.24, 0.46), Color(0.55, 0.60, 0.70), Color(0.12, 0.24, 0.46)][i])
		words.append([mid + u * 5.75 + Vector3(0, 2.75, 0), a, [Sym.SCROLL, Sym.PARTY, Sym.PRESENT][i], 0.85, Color(0.70, 0.94, 1.0)])
		glints.append([mid + u * 5.75 + Vector3(0, 2.75, 0), 2.4, Color(0.25, 0.65, 1.0, 0.45)])
		_disc(mid + u * 7.15 + Vector3(0, 0.022, 0), 0.62, 0.72, 20, blue)
		places.append([mid + u * 7.15, ["รับภารกิจ", "เปลี่ยนตัวละคร", "ส่งของรางวัล"][i]])
	# the crest on the end wall, between two falls of water
	var crest := Vector3(0, 7.2, -12.3)
	var up := Transform3D(Basis(Vector3.RIGHT, PI / 2), crest)
	Form.loft(s, up, [[-0.2, 2.75, 2.75], [0.12, 2.75, 2.75]], 36, navy, Form.PLAIN)
	_hoop(Transform3D(Basis.IDENTITY, crest + Vector3(0, 0, 0.14)), 2.85, 0.30, GOLD, Form.GOLD, 40)
	_hoop(Transform3D(Basis.IDENTITY, crest + Vector3(0, 0, 0.20)), 2.50, 0.07, blue, Form.LIGHT, 40)
	words.append([crest + Vector3(0, 0, 0.30), 0.0, Sym.HUNTERS, 3.9, Color(1.0, 0.86, 0.52)])
	glints.append([crest + Vector3(0, 0, 0.6), 9.0, Color(0.30, 0.55, 0.90, 0.40)])
	for i in 3:
		var a := (i - 1) * 0.30
		_box(m, _spin(Vector3((i - 1) * 2.75, 1.9, -12.15 + 0.42 * absf(i - 1)), -a), Vector3(2.65, 1.9, 0.08), blue, [SCREEN, -1.0, -1.0, -1.0], -1.0)
	for q in [-1.0, 1.0]:
		falls.append([Vector3(6.7 * q, 9.3, -12.2), Vector2(2.3, 9.0)])
		Form.block(s, _put_at(6.7 * q, 9.2, -12.2), Vector3(2.9, 0.35, 0.8), PEARL, Form.PLAIN, true)
		for x in [-1.4, 1.4]:
			Form.block(s, _put_at(6.7 * q + x, 0, -12.3), Vector3(0.34, 9.4, 0.5), PEARL)
			Form.block(s, _put_at(6.7 * q + x, 0.4, -12.03), Vector3(0.07, 8.6, 0.04), blue, Form.LIGHT)
		Form.loft(s, _put_at(6.7 * q, 0, -11.7), [[0.0, 1.7, 0.85, 4.0], [0.48, 1.75, 0.9, 4.0], [0.48, 1.58, 0.74, 4.0], [0.34, 1.58, 0.74, 4.0]], 22, PEARL, Form.PLAIN, false)
		Form.loft(s, _put_at(6.7 * q, 0.38, -11.7), [[0.0, 1.6, 0.76, 4.0], [0.01, 1.6, 0.76, 4.0]], 22, Color(0.10, 0.34, 0.46), Form.LIGHT)
		solids.add(Vector3(6.7 * q, 0.25, -11.7), Vector3(3.4, 0.5, 1.7))
		glints.append([Vector3(6.7 * q, 0.8, -11.4), 3.4, Color(0.55, 0.80, 1.0, 0.40)])
		_pool(Vector3(6.7 * q, 0.03, -10.4), Vector2(5.0, 3.4), Color(0.12, 0.30, 0.40))
		for z in [9.9, -4.2]: # blossom in white bowls
			var p := Vector3((8.0 if z > 0 else 9.0) * q, 0, z if z > 0 else -9.6)
			_planter(p, 1.0, 0.72, PEARL, GOLD)
			_tree_in(p + Vector3(0, 0.5, 0), 3.5, Vector3(-0.5 * q, 0, 0.2))
		for z in [3.4, -2.6]: # banners from the gallery
			var x: float = 10.45 * q
			for w in [[navy * 1.7, 0.0, 0.62, 5.5, 2.9], [GOLD, 0.02, 0.68, 5.5, 5.36], [GOLD, 0.02, 0.62, 3.05, 2.9]]:
				_face(s, Vector3(x - w[1] * q, w[4], z - w[2]), Vector3(x - w[1] * q, w[3], z - w[2]), Vector3(x - w[1] * q, w[3], z + w[2]), Vector3(x - w[1] * q, w[4], z + w[2]), w[0], Form.PLAIN, Vector3(0, 4, z))
			words.append([Vector3(x - 0.05 * q, 4.2, z), -PI / 2 * q, Sym.HUNTERS, 0.95, GOLD * 1.15])
	for z in [7.2, -3.4]: # crowns of light
		for i in 2:
			var c := Vector3(0, 8.5 + 0.55 * i, z)
			_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), c), 1.9 - 0.75 * i, 0.12, GOLD, Form.GOLD, 32)
			for k in 12 - 4 * i:
				var a := TAU * k / (12 - 4 * i)
				Form.loft(s, _spin(c + Vector3(sin(a), 0.05, cos(a)) * Vector3(1.9 - 0.75 * i, 1, 1.9 - 0.75 * i), 0.0), [[0.0, 0.05, 0.05], [0.10, 0.10, 0.10], [0.34, 0.02, 0.02]], 6, Color(0.95, 0.90, 0.78), Form.LIGHT, false)
		Form.block(s, _put_at(0, 9.0, z), Vector3(0.06, 1.8, 0.06), GOLD, Form.GOLD)
		glints.append([Vector3(0, 8.8, z), 5.6, Color(1.0, 0.85, 0.60, 0.35)])
	for q in [[Vector3(-5.0, 0, 6.0), 2.4, Color(0.60, 0.14, 0.12)], [Vector3(5.2, 0, 3.4), 1.3, Color(0.18, 0.34, 0.28)], [Vector3(-12.6, 0, 8.6), 1.6, Color(0.70, 0.66, 0.58)], [Vector3(12.6, 0, 3.4), -1.7, Color(0.10, 0.10, 0.12)]]:
		_man(q[0], q[1], q[2])
	bulbs = [[Vector3(0, 7.8, -6.5), Color(0.78, 0.90, 1.0), 19.0, 2.2, false], [Vector3(0, 7.8, 7.0), Color(1.0, 0.93, 0.82), 19.0, 2.2, false], [o + Vector3(0, 2.9, 0), blue, 8.5, 2.2, false]]
	dust = [26, Color(0.55, 0.80, 1.0, 0.8), 0.07, Vector3(0, 0.04, 0), 9.0]

func _hoop_into(m: Array, r: float, w: float, col: Color, kind: float) -> void:
	var pts := []
	for i in 41:
		var a := TAU * i / 40
		pts.append(Vector3(sin(a) * r, 0, cos(a) * r))
	Form.sweep(m, pts, [Vector2(w, w)], Vector3.UP, col, kind, 6, 2.4)

## The frame of the gate to the dungeons: a tall bow of pearl between two columns, night behind it while it sleeps.
## Its light and its picture come from the gate itself (gate.gd), which the world puts here.
func _crossing() -> void:
	var s := _soft()
	var navy := Color(0.065, 0.10, 0.19)
	var blue := Color(0.42, 0.62, 1.0)
	var foot := PORTAL * Transform3D(Basis.IDENTITY, Vector3(0, -PORTAL.origin.y, 0))
	for i in 2: # two low steps, round towards the room
		var r := 3.9 - 0.75 * i
		Form.loft(s, foot * _put_at(0, 0.16 * i, 0), [[0.0, 2.95 - 0.2 * i, r, 3.0], [0.12, 2.95 - 0.2 * i, r, 3.0], [0.16, 2.90 - 0.2 * i, r - 0.05, 3.0]], 32, PEARL * (0.80 + 0.12 * i), Form.PLAIN)
		Form.loft(s, foot * _put_at(0, 0.16 * i, 0), [[0.05, 2.97 - 0.2 * i, r + 0.02, 3.0], [0.09, 2.97 - 0.2 * i, r + 0.02, 3.0]], 32, blue if i == 1 else GOLD, Form.LIGHT if i == 1 else Form.GOLD, false)
		solids.add(foot * Vector3(0, 0.08 + 0.16 * i, r * 0.5 - 0.5), Vector3(5.6 - 0.4 * i, 0.16, r + 0.9), -PI / 2)
	var back := PORTAL * _put_at(0, 0, -0.62)
	_window(back, 4.9, 8.9, Color(0.055, 0.085, 0.20), Color(0.020, 0.030, 0.085))
	var bow := func(w: float, h: float, z: float, size: Array, col: Color, kind: float) -> void:
		var pts := []
		for y in [-0.1, 1.2, 2.8, 4.4]:
			pts.append(PORTAL * Vector3(-w - 0.10 * sin(y * 0.7), y, z))
		for k in range(0, 13):
			var a := PI * k / 12.0
			pts.append(PORTAL * Vector3(-cos(a) * w, 5.4 + sin(a) * (h - 5.4), z))
		for y in [4.4, 2.8, 1.2, -0.1]:
			pts.append(PORTAL * Vector3(w + 0.10 * sin(y * 0.7), y, z))
		Form.sweep(s, pts, size, PORTAL.basis.z, col, kind, 10, 3.2)
	bow.call(2.62, 9.15, -0.10, [Vector2(0.62, 0.95)], PEARL, Form.PLAIN)
	bow.call(2.62, 9.15, 0.36, [Vector2(0.26, 0.10)], GOLD, Form.GOLD)
	bow.call(2.30, 8.82, 0.20, [Vector2(0.09, 0.12)], blue, Form.LIGHT)
	for q in [-1.0, 1.0]: # a socle on each side, with a stone that glows
		var p := foot * Vector3(2.62 * q, 0, 0.0)
		Form.loft(s, _spin(p, 0.0), [[0.0, 0.62, 0.52, 5.0], [1.05, 0.56, 0.46, 5.0], [1.20, 0.66, 0.56, 5.0], [1.30, 0.62, 0.52, 5.0]], 16, navy * 1.8, Form.PLAIN)
		Form.loft(s, _spin(p, 0.0), [[1.06, 0.60, 0.50, 5.0], [1.12, 0.69, 0.59, 5.0], [1.18, 0.60, 0.50, 5.0]], 16, GOLD, Form.GOLD, false)
		solids.add(p + Vector3(0, 4.0, 0), Vector3(1.0, 8.0, 0.75))
		_blob(p, Vector2(2.2, 2.0), 0.5)
	# the shield over it, held by a ring that turns
	var top := PORTAL * Vector3(0, 9.05, 0.42)
	Form.loft(s, Transform3D(PORTAL.basis * Basis(Vector3.RIGHT, PI / 2), top), [[-0.12, 0.72, 0.72], [0.10, 0.72, 0.72]], 24, navy, Form.PLAIN)
	_hoop(Transform3D(PORTAL.basis, top + PORTAL.basis.z * 0.08), 0.76, 0.15, GOLD, Form.GOLD, 28)
	words.append([top + PORTAL.basis.z * 0.16, PORTAL.basis.get_euler().y, Sym.GATE_OPEN, 1.15, Color(0.80, 0.86, 1.0)])
	glints.append([top + PORTAL.basis.z * 0.3, 2.6, Color(0.35, 0.50, 1.0, 0.5)])
	# a way of light on the floor, from the round table to the steps
	for i in 4:
		var x := 9.4 + i * 0.62
		for q in [-1.0, 1.0]:
			_face(s, Vector3(x, 0.022, 0.4), Vector3(x - 0.34, 0.022, 0.4 + 0.85 * q), Vector3(x - 0.18, 0.022, 0.4 + 0.85 * q), Vector3(x + 0.16, 0.022, 0.4), blue, Form.LIGHT, Vector3(x, 9, 0.4))
	_pool(Vector3(11.4, 0.034, 0.4), Vector2(6.4, 6.0), Color(0.10, 0.16, 0.40))

# ---------------------------------------------------------------- the forge, and the shop beside the door
func _smithy() -> void:
	var m := _part(Vector3.ZERO)
	var s := _soft()
	var rock := Color(0.235, 0.235, 0.275)
	var wood := Color(0.30, 0.16, 0.085)
	var iron := Color(0.12, 0.12, 0.145)
	var fire := Color(1.0, 0.34, 0.06)
	bright = Color(1.0, 0.72, 0.42)
	_barrel(6.0, 3.9, 6.75, -12.0, 12.0, Color(0.165, 0.16, 0.195), Form.MASON)
	for i in 5:
		var z := 11.0 - i * 5.2
		_arch(5.78, 3.9, 6.55, z, Vector2(0.62, 0.42), rock, Form.PLAIN, 0.0)
		_arch(5.52, 3.9, 6.29, z, Vector2(0.30, 0.07), COPPER, Form.GOLD, 0.0)
		for q in [-1.0, 1.0]:
			Form.loft(s, _put_at(5.72 * q, 0, z), [[0.0, 0.46, 0.52, 5.0], [0.55, 0.46, 0.52, 5.0], [0.68, 0.36, 0.42, 5.0]], 12, rock * 0.8, Form.PLAIN)
			solids.add(Vector3(5.75 * q, 2.0, z), Vector3(0.62, 4.0, 0.72))
			_blob(Vector3(5.6 * q, 0, z), Vector2(2.0, 2.0), 0.5)
	# the great furnace: a belly of stone in bands of copper, with a mouth of fire
	var f := Vector3(0, 0, -10.3)
	Form.loft(s, _spin(f, 0.0), [[0.0, 3.0, 1.9, 3.4], [0.5, 3.0, 1.9, 3.4], [0.6, 2.75, 1.75, 3.0], [2.9, 2.62, 1.68, 2.8], [4.1, 2.1, 1.4, 2.4], [5.0, 1.25, 1.0], [5.5, 0.95, 0.85], [6.9, 0.85, 0.8]], 26, Color(0.225, 0.215, 0.245), Form.MASON, false)
	for y in [[0.55, 2.94, 1.88, 3.4], [2.95, 2.68, 1.74, 2.8], [5.05, 1.28, 1.04, 2.0], [5.6, 1.0, 0.9, 2.0]]:
		Form.loft(s, _spin(f, 0.0), [[y[0] - 0.10, y[1], y[2], y[3]], [y[0], y[1] + 0.07, y[2] + 0.07, y[3]], [y[0] + 0.10, y[1], y[2], y[3]]], 26, COPPER, Form.GOLD, false)
	solids.add(f + Vector3(0, 3.4, 0), Vector3(5.7, 6.8, 3.5))
	var mouth := _put_at(0, 0.62, -8.46)
	_window(mouth, 2.5, 2.35, Color(1.0, 0.62, 0.18), Color(0.90, 0.16, 0.02))
	_window_rim(mouth, 2.62, 2.42, 0.34, COPPER, Form.GOLD)
	Form.block(s, _put_at(0, 0.42, -8.35), Vector3(3.2, 0.22, 0.7), iron)
	for i in 5:
		flames.append([Vector3(-0.84 + i * 0.42, 1.45 + 0.16 * (i % 2), -8.34), Vector2(1.0, 1.75)])
	for q in [-1.0, 1.0]: # two smaller eyes, and pipes that climb to the vault
		var e := _spin(Vector3(2.12 * q, 1.75, -8.86), 0.42 * q)
		_window(e, 0.52, 0.62, Color(1.0, 0.55, 0.14), Color(1.0, 0.30, 0.05))
		_window_rim(e, 0.56, 0.66, 0.12, COPPER, Form.GOLD)
		Form.sweep(s, [Vector3(2.5 * q, 2.6, -10.6), Vector3(3.5 * q, 3.2, -10.9), Vector3(4.0 * q, 4.3, -11.2), Vector3(3.9 * q, 5.6, -11.3)], [Vector2(0.42, 0.42)], Vector3(0, 0.1, 1), COPPER, Form.GOLD, 10, 2.0)
	glints.append([Vector3(0, 1.8, -7.8), 8.6, Color(1.0, 0.36, 0.10, 0.62)])
	# gears that never rest
	for g in [[Vector3(-4.35, 3.35, -11.6), 1.15, 14, 0.5], [Vector3(-2.75, 4.75, -11.75), 0.72, 9, -0.78], [Vector3(4.35, 3.5, -11.6), 1.25, 15, -0.45]]:
		var l := Form.lists()
		_gear(l, g[1], g[2])
		_spinner(l, Transform3D(Basis(Vector3.RIGHT, PI / 2), g[0]), g[3])
	# melted metal runs from the fire round the place where the anvil stands
	var a := Vector3(0, 0, -4.6)
	_disc(a + Vector3(0, 0.02, 0), 0.0, 2.25, 36, rock * 0.72, Form.PLAIN)
	for r in [[2.25, 2.40, COPPER, Form.GOLD], [2.40, 2.72, fire, Form.LIGHT], [2.72, 2.87, COPPER, Form.GOLD]]:
		_disc(a + Vector3(0, 0.024, 0), r[0], r[1], 36, r[2], r[3])
	for x in [[-0.36, -0.20, COPPER, Form.GOLD], [-0.20, 0.20, fire, Form.LIGHT], [0.20, 0.36, COPPER, Form.GOLD]]:
		_face(s, Vector3(x[0], 0.028, -7.28), Vector3(x[0], 0.028, -8.3), Vector3(x[1], 0.028, -8.3), Vector3(x[1], 0.028, -7.28), x[2], x[3], Vector3(0, 9, -7))
	_pool(a + Vector3(0, 0.036, 0), Vector2(10.5, 10.5), Color(0.52, 0.17, 0.04))
	_pool(Vector3(0, 0.04, -7.4), Vector2(7.0, 4.0), Color(0.60, 0.22, 0.05))
	Form.loft(s, _spin(a, 0.0), [[0.0, 0.62, 0.62], [0.10, 0.62, 0.62], [0.16, 0.52, 0.52], [0.52, 0.50, 0.50]], 14, wood, Form.PLAIN)
	_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), a + Vector3(0, 0.42, 0)), 0.53, 0.07, COPPER, Form.GOLD, 16)
	Form.loft(s, _spin(a, 0.0), [[0.52, 0.42, 0.30, 4.0], [0.62, 0.40, 0.28, 4.0], [0.74, 0.24, 0.20, 3.0], [0.84, 0.36, 0.25, 4.0], [0.90, 0.70, 0.27, 5.0], [1.08, 0.74, 0.27, 5.0]], 16, iron * 1.5, Form.PLAIN)
	Form.loft(s, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), a + Vector3(0.70, 0.99, 0)), [[0.0, 0.085, 0.24], [0.30, 0.07, 0.15], [0.62, 0.02, 0.03]], 10, iron * 1.5, Form.PLAIN)
	solids.add(a + Vector3(0, 0.5, 0), Vector3(1.5, 1.0, 1.0))
	_blob(a, Vector2(2.8, 2.4), 0.6)
	_blade(m, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), a + Vector3(-0.8, 1.12, 0)), 1.6, Color(1.0, 0.46, 0.12), true)
	glints.append([a + Vector3(0.1, 1.2, 0), 2.6, Color(1.0, 0.50, 0.16, 0.75)])
	places.append([Vector3(0, 0, -2.9), "ตีบวกอาวุธ"])
	_man(Vector3(0, 0, -6.1), PI, Color(0.42, 0.16, 0.08))
	words.append([Vector3(0, 3.62, -8.42), 0.0, Sym.ANVIL, 1.15, Color(1.0, 0.74, 0.36)])
	# a tub that steams and a heap of coal
	Form.loft(s, _put_at(4.35, 0, -7.4), [[0.0, 0.78, 0.78], [0.85, 0.92, 0.92], [0.85, 0.80, 0.80], [0.70, 0.80, 0.80]], 18, wood, Form.WOOD, false)
	_disc(Vector3(4.35, 0.72, -7.4), 0.0, 0.82, 18, Color(0.05, 0.16, 0.20), Form.PLAIN)
	for y in [0.18, 0.66]:
		_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(4.35, y, -7.4)), 0.80 + 0.16 * y, 0.06, COPPER, Form.GOLD, 18)
	solids.post(Vector3(4.35, 0, -7.4), 0.9, 0.85)
	_blob(Vector3(4.35, 0, -7.4), Vector2(3, 3))
	_thing(m, Vector3(-4.35, 0, -7.6), Vector3(1.9, 0.62, 1.7), iron)
	for i in 14:
		_plain(m, Transform3D(Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 3, 0)), Vector3(-4.35 + rng.randf_range(-0.7, 0.7), 0.66, -7.6 + rng.randf_range(-0.6, 0.6))), Vector3.ONE * rng.randf_range(0.25, 0.42), Color(0.03, 0.03, 0.035) if i % 5 else Color(1.0, 0.30, 0.06), STONE if i % 5 else LIGHT)
	# along the left wall: blades in lit alcoves, armour between them
	for z in [8.4, 3.2, -2.0]:
		var n := _spin(Vector3(-5.94, 0.75, z), PI / 2)
		_window(n, 3.4, 3.2, Color(0.34, 0.155, 0.045), Color(0.075, 0.04, 0.045))
		_window_rim(n, 3.4, 3.2, 0.16, COPPER, Form.GOLD)
		_rack(m, Vector3(-5.95, 0.42, z), PI / 2, 4, wood)
		_pool(Vector3(-4.6, 0.03, z), Vector2(3.4, 4.2), Color(0.30, 0.13, 0.04))
	for z in [5.8, 0.6]:
		_armour(Vector3(-4.75, 0, z), PI / 2, Color(0.50, 0.55, 0.66) if z > 3.0 else Color(0.62, 0.30, 0.20))
	# the shop: a counter with a front of carved wood, stones on velvet, and shelves full of glowing bottles
	Form.loft(s, _put_at(3.65, 0, 3.4), [[0.0, 0.66, 3.35, 6.0], [0.16, 0.66, 3.35, 6.0], [0.22, 0.54, 3.22, 6.0], [0.96, 0.56, 3.25, 6.0], [1.04, 0.72, 3.42, 6.0], [1.14, 0.72, 3.42, 6.0]], 26, wood, Form.PLAIN)
	for y in [[0.19, 0.60, 3.29], [1.00, 0.66, 3.36]]:
		Form.loft(s, _put_at(3.65, 0, 3.4), [[y[0] - 0.035, y[1], y[2], 6.0], [y[0], y[1] + 0.04, y[2] + 0.04, 6.0], [y[0] + 0.035, y[1], y[2], 6.0]], 26, GOLD, Form.GOLD, false)
	for i in 5:
		Form.block(s, _put_at(3.09, 0.34, 0.9 + i * 1.25), Vector3(0.05, 0.50, 0.95), wood * 1.35)
	solids.add(Vector3(3.65, 0.56, 3.4), Vector3(1.4, 1.12, 6.8))
	_blob(Vector3(3.65, 0, 3.4), Vector2(3.0, 8.6))
	for i in 5:
		var c: Color = [Color(0.25, 0.62, 1.0), Color(1.0, 0.35, 0.72), Color(0.40, 1.0, 0.55), Color(1.0, 0.74, 0.24), Color(0.72, 0.42, 1.0)][i]
		var p := Vector3(3.55, 1.14, 0.9 + i * 1.25)
		Form.loft(s, _spin(p, 0.0), [[0.0, 0.26, 0.26, 4.0], [0.07, 0.29, 0.29, 4.0], [0.13, 0.20, 0.20, 4.0]], 12, Color(0.28, 0.05, 0.09), Form.PLAIN)
		Form.loft(s, _spin(p + Vector3(0, 0.30, 0), i * 0.7), [[-0.20, 0.01, 0.01], [0.02, 0.15, 0.15], [0.10, 0.12, 0.12], [0.18, 0.01, 0.01]], 6, c, Form.LIGHT, false)
		glints.append([p + Vector3(0, 0.32, 0), 1.25, Color(c.r, c.g, c.b, 0.6)])
	var back := _spin(Vector3(5.94, 0.6, 3.4), -PI / 2)
	_window(back, 5.0, 3.4, Color(0.30, 0.13, 0.045), Color(0.09, 0.045, 0.05))
	_window_rim(back, 5.0, 3.4, 0.18, GOLD, Form.GOLD)
	for j in 3:
		Form.block(s, _put_at(5.72, 0.95 + j * 0.68, 3.4), Vector3(0.40, 0.06, 4.3 - 0.35 * j), wood)
		for i in 9 - j:
			var c := Color.from_hsv(fposmod(0.05 + 0.137 * (i * 2 + j * 3), 1.0), 0.72, 0.9)
			Form.loft(s, _put_at(5.70, 1.01 + j * 0.68, 1.6 + 0.12 * j + i * 0.45), [[0.0, 0.09, 0.09], [0.16, 0.12, 0.12], [0.25, 0.05, 0.05], [0.36, 0.05, 0.05]], 7, c, Form.LIGHT if (i + j) % 3 else Form.GOLD)
	words.append([Vector3(5.60, 3.30, 3.4), -PI / 2, Sym.PURSE, 0.95, Color(1.0, 0.86, 0.40)])
	glints.append([Vector3(5.4, 1.9, 3.4), 5.0, Color(1.0, 0.58, 0.26, 0.30)])
	_man(Vector3(4.85, 0, 3.4), PI / 2, Color(0.72, 0.50, 0.20))
	places.append([Vector3(2.2, 0, 3.4), "ซื้อขายอาวุธ"])
	_disc(Vector3(2.2, 0.022, 3.4), 0.55, 0.64, 20, Color(1.0, 0.70, 0.30))
	for q in [Vector3(-2.2, 4.35, 8.4), Vector3(2.2, 4.35, 5.8), Vector3(-2.2, 4.35, 0.6), Vector3(2.3, 4.35, -1.4)]: # lanterns on chains
		Form.loft(s, _spin(q, 0.0), [[0.0, 0.14, 0.14], [0.06, 0.24, 0.24], [0.48, 0.24, 0.24]], 6, Color(1.0, 0.66, 0.30), Form.LIGHT, false)
		Form.loft(s, _spin(q, 0.0), [[0.46, 0.32, 0.32], [0.56, 0.24, 0.24], [0.78, 0.04, 0.04]], 6, COPPER, Form.GOLD)
		Form.loft(s, _spin(q, 0.0), [[-0.10, 0.04, 0.04], [0.02, 0.26, 0.26], [0.08, 0.26, 0.26]], 6, COPPER, Form.GOLD, false)
		Form.block(s, _spin(q + Vector3(0, 0.76, 0), 0.0), Vector3(0.05, 1.5, 0.05), iron)
		glints.append([q + Vector3(0, 0.25, 0), 3.4, Color(1.0, 0.60, 0.26, 0.45)])
		_pool(Vector3(q.x, 0.03, q.z), Vector2(4.6, 4.6), Color(0.26, 0.13, 0.05))
	bulbs = [[Vector3(0, 2.2, -6.6), Color(1.0, 0.45, 0.17), 11.0, 4.4, true], [Vector3(-0.6, 4.3, 7.0), Color(1.0, 0.82, 0.62), 12.0, 2.1, false], [Vector3(1.0, 4.3, 0.6), Color(1.0, 0.78, 0.56), 10.0, 1.6, false]]
	dust = [36, Color(1.0, 0.45, 0.12, 1.0), 0.07, Vector3(0, 0.55, 0), 4.0]

func _gear(m: Array, r: float, teeth: int) -> void:
	Form.loft(m, Transform3D.IDENTITY, [[-0.10, r * 0.86, r * 0.86], [0.10, r * 0.86, r * 0.86], [0.10, r * 0.60, r * 0.60], [0.02, r * 0.58, r * 0.58]], 24, COPPER, Form.GOLD, false)
	Form.loft(m, Transform3D.IDENTITY, [[-0.12, r * 0.24, r * 0.24], [0.16, r * 0.24, r * 0.24]], 12, GOLD, Form.GOLD)
	for i in teeth:
		var a := TAU * i / teeth
		Form.block(m, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * r * 0.92, -0.09, cos(a) * r * 0.92)), Vector3(r * 0.20, 0.18, r * 0.24), COPPER, Form.GOLD)
	for i in 5:
		var a := TAU * i / 5
		Form.block(m, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * r * 0.42, -0.05, cos(a) * r * 0.42)), Vector3(r * 0.13, 0.10, r * 0.46), COPPER * 0.8, Form.GOLD)

func _armour(p: Vector3, yaw: float, c: Color) -> void:
	var s := _soft()
	var xf := _spin(p, yaw)
	Form.loft(s, xf, [[0.0, 0.46, 0.46, 4.0], [0.14, 0.46, 0.46, 4.0], [0.20, 0.36, 0.36, 4.0]], 12, Color(0.16, 0.10, 0.08), Form.PLAIN)
	Form.loft(s, xf, [[0.18, 0.05, 0.05], [0.95, 0.05, 0.05]], 6, COPPER, Form.GOLD, false)
	Form.loft(s, xf, [[0.62, 0.40, 0.30], [0.90, 0.26, 0.19], [1.18, 0.29, 0.21], [1.46, 0.35, 0.23], [1.62, 0.20, 0.15], [1.68, 0.09, 0.09]], 14, c, Form.PLAIN)
	for q in [-1.0, 1.0]:
		Form.loft(s, xf * _put_at(0.38 * q, 1.36, 0), [[0.0, 0.17, 0.19], [0.12, 0.18, 0.20], [0.25, 0.10, 0.12], [0.29, 0.02, 0.02]], 10, c * 1.12, Form.PLAIN, false)
	Form.loft(s, xf * _put_at(0, 1.70, 0), [[0.0, 0.12, 0.14], [0.12, 0.17, 0.19], [0.28, 0.15, 0.17], [0.38, 0.04, 0.05]], 12, c, Form.PLAIN)
	Form.block(s, xf * _put_at(0, 1.84, 0.155), Vector3(0.22, 0.05, 0.05), Color(1.0, 0.60, 0.24), Form.LIGHT)
	Form.loft(s, xf, [[1.02, 0.285, 0.21], [1.07, 0.30, 0.225], [1.12, 0.285, 0.21]], 14, GOLD, Form.GOLD, false)
	solids.post(p, 0.5, 2.1)
	_blob(p, Vector2(1.9, 1.9))

# ---------------------------------------------------------------- the sword school
func _school() -> void:
	var m := _part(Vector3.ZERO)
	var s := _soft()
	var wood := Color(0.30, 0.155, 0.08)
	var dark := Color(0.165, 0.085, 0.05)
	var sand := Color(0.74, 0.69, 0.60)
	bright = Color(1.0, 0.86, 0.66)
	# a roof of timber, open to the ridge
	var v := _list("vault")
	for q in [-1.0, 1.0]:
		_face(v, Vector3(6.0 * q, 4.7, -12), Vector3(6.0 * q, 4.7, 12), Vector3(0, 6.95, 12), Vector3(0, 6.95, -12), Color(0.34, 0.20, 0.12), Form.WOOD, Vector3(0, 2, 0))
	Form.block(s, _put_at(0, 6.62, 0), Vector3(0.30, 0.30, 24), dark, Form.PLAIN, true)
	for i in 6:
		var z := 11.4 - i * 4.6
		for q in [-1.0, 1.0]:
			Form.sweep(s, [Vector3(5.9 * q, 4.62, z), Vector3(3.0 * q, 5.70, z), Vector3(0, 6.80, z)], [Vector2(0.24, 0.26)], Vector3(0, 0, 1), dark, Form.PLAIN, 6, 4.0)
			Form.loft(s, _put_at(5.55 * q, 0, z), [[0.0, 0.36, 0.36], [0.22, 0.34, 0.34], [0.24, 0.23, 0.23], [4.6, 0.20, 0.20]], 14, wood, Form.PLAIN)
			Form.loft(s, _put_at(5.55 * q, 0, z), [[0.0, 0.40, 0.40], [0.24, 0.36, 0.36]], 14, Color(0.40, 0.39, 0.37), Form.PLAIN)
			Form.sweep(s, [Vector3(5.45 * q, 3.7, z), Vector3(4.9 * q, 4.25, z), Vector3(4.2 * q, 4.62, z)], [Vector2(0.18, 0.18)], Vector3(0, 0, 1), dark, Form.PLAIN, 6, 3.0)
			solids.post(Vector3(5.6 * q, 0, z), 0.34, 4.6)
		_arch(5.6, 4.55, 4.95, z, Vector2(0.24, 0.34), wood, Form.PLAIN, 9.0)
		Form.block(s, _put_at(0, 4.95, z), Vector3(0.22, 1.7, 0.22), dark)
	# windows of paper on both sides, and before them a narrow garden of sand, stones and bamboo
	for q in [-1.0, 1.0]:
		for i in 4:
			var z := 9.1 - i * 4.6
			_box(m, _spin(Vector3(5.96 * q, 0.35, z), -PI / 2 * q), Vector3(4.0, 3.9, 0.06), Color(1.0, 0.84, 0.60), [PAPER, -1.0, -1.0, -1.0], -1.0)
			_pool(Vector3(3.2 * q, 0.07, z), Vector2(6.0, 4.4), Color(0.26, 0.17, 0.09))
			if i % 2 == 0:
				beams.append([Vector3(5.6 * q, 4.2, z), Vector3(-0.95 * q, -1.0, 0.0), 6.0, 2.6])
		Form.block(s, _put_at(5.15 * q, 0, 0.6), Vector3(1.5, 0.10, 15.6), sand)
		for x in [4.36, 5.92]:
			Form.block(s, _put_at(x * q, 0, 0.6), Vector3(0.12, 0.20, 15.8), dark)
		solids.add(Vector3(5.15 * q, 0.1, 0.6), Vector3(1.6, 0.2, 15.8))
		for i in 7: # lines raked in the sand
			Form.block(s, _put_at((4.58 + i * 0.19) * q, 0.10, 0.6), Vector3(0.05, 0.015, 15.2), sand * 0.84)
		for i in 4:
			var p := Vector3((5.0 + 0.3 * (i % 2)) * q, 0.08, 7.0 - i * 4.1 - 0.9 * q)
			Form.loft(s, _spin(p, i * 1.3), [[0.0, 0.42, 0.34, 2.6], [0.22, 0.40, 0.31, 2.4], [0.42, 0.20, 0.16]], 10, Color(0.36, 0.37, 0.38), Form.PLAIN)
			_disc(p + Vector3(0, 0.035, 0), 0.50, 0.55, 18, sand * 0.82, Form.PLAIN)
			_disc(p + Vector3(0, 0.035, 0), 0.62, 0.66, 18, sand * 0.84, Form.PLAIN)
			leaves.append([p + Vector3(0.34, 0.06, 0.30), Vector3(0.26, 0.10, 0.24), 4, 0.36, false])
			for k in 3: # bamboo
				var b := p + Vector3(0.28 * q + 0.10 * k, 0, 0.95 + 0.27 * k - 0.1 * i)
				var h := 3.3 + 0.35 * ((i + k) % 3)
				Form.sweep(s, [b, b + Vector3(0, h * 0.5, 0.03), b + Vector3(-0.10 * q, h, 0.10)], [Vector2(0.085, 0.085)], Vector3(0, 0.1, 1), Color(0.34, 0.46, 0.16), Form.PLAIN, 6, 2.0)
				for y in 6:
					Form.loft(s, _spin(b + Vector3(0, 0.4 + y * 0.52, 0), 0.0), [[0.0, 0.055, 0.055], [0.03, 0.055, 0.055]], 6, Color(0.20, 0.28, 0.10), Form.PLAIN, false)
				leaves.append([b + Vector3(-0.05 * q, h * 0.80, 0.05), Vector3(0.36, 0.50, 0.42), 6, 0.55, false])
	# mats of straw, each in its own green, bound in black
	for j in 6:
		for i in 2:
			var c := Color(0.44, 0.47, 0.26) * (1.0 if (i + j) % 2 else 0.88)
			Form.block(s, _put_at(-2.05 + i * 4.1, 0, 5.95 - j * 1.98), Vector3(4.04, 0.055, 1.94), c)
			for e in [-1.0, 1.0]:
				Form.block(s, _put_at(-2.05 + i * 4.1, 0.052, 5.95 - j * 1.98 + 0.90 * e), Vector3(4.04, 0.008, 0.11), Color(0.05, 0.075, 0.07))
	for q in [-1.0, 1.0]:
		Form.block(s, _put_at(4.18 * q, 0, 1.0), Vector3(0.14, 0.08, 12.1), dark)
		Form.block(s, _put_at(0, 0, 1.0 + 6.05 * q), Vector3(8.5, 0.08, 0.14), dark)
	_disc(Vector3(0, 0.066, 1.0), 2.0, 2.07, 40, Color(0.70, 0.14, 0.10), Form.PLAIN)
	# the master's floor before the moon window
	Form.block(s, _put_at(0, 0, -10.2), Vector3(11.4, 0.42, 3.7), wood, Form.WOOD)
	Form.block(s, _put_at(0, 0.40, -10.2), Vector3(11.5, 0.07, 3.8), Color(0.42, 0.23, 0.12))
	Form.block(s, _put_at(0, 0, -8.05), Vector3(3.2, 0.22, 0.7), wood)
	solids.add(Vector3(0, 0.23, -10.2), Vector3(11.4, 0.47, 3.7))
	solids.add(Vector3(0, 0.11, -8.05), Vector3(3.2, 0.22, 0.7))
	_blob(Vector3(0, 0, -8.3), Vector2(13.5, 2.6), 0.5)
	var moon := Vector3(0, 3.0, -11.92)
	for k in 5: # a pale disc, brighter in the middle
		var c := Color(0.92, 0.72, 0.46).lerp(Color(1.0, 0.95, 0.80), k / 4.0) * (0.40 + 0.085 * k)
		Form.loft(s, Transform3D(Basis(Vector3.RIGHT, PI / 2), moon), [[0.0, 2.05 - 0.36 * k, 2.05 - 0.36 * k], [0.01 + 0.006 * k, 2.05 - 0.36 * k, 2.05 - 0.36 * k]], 36, c, Form.LIGHT)
	_hoop(Transform3D(Basis.IDENTITY, moon + Vector3(0, 0, 0.10)), 2.14, 0.30, dark, Form.PLAIN, 40)
	_hoop(Transform3D(Basis.IDENTITY, moon + Vector3(0, 0, 0.24)), 1.98, 0.05, GOLD, Form.GOLD, 40)
	glints.append([moon + Vector3(0, 0, 0.6), 7.4, Color(1.0, 0.72, 0.40, 0.34)])
	_pool(Vector3(0, 0.49, -10.4), Vector2(8.0, 3.6), Color(0.44, 0.30, 0.15))
	_pool(Vector3(0, 0.08, -5.6), Vector2(8.0, 6.0), Color(0.32, 0.21, 0.10))
	_planter(Vector3(4.35, 0.47, -11.0), 0.62, 0.50, Color(0.20, 0.28, 0.40), GOLD)
	_tree_in(Vector3(4.35, 0.85, -11.0), 3.0, Vector3(-2.7, 0.0, 0.25))
	# the sword of the house on its stand, the master beside it, a drum, and a scroll
	Form.block(s, _put_at(0, 0.47, -10.7), Vector3(2.5, 0.16, 0.62), dark)
	for q in [-1.0, 1.0]:
		Form.sweep(s, [Vector3(0.78 * q, 0.6, -10.7), Vector3(0.80 * q, 1.0, -10.7), Vector3(0.80 * q, 1.32, -10.62)], [Vector2(0.12, 0.10)], Vector3(0, 0, 1), dark, Form.PLAIN, 5, 3.0)
	for y in [[1.06, Color(0.80, 0.86, 0.95), 0.0], [1.36, Color(0.10, 0.10, 0.13), 0.06]]:
		var c := []
		for i in 9:
			var u := i / 8.0
			c.append(Vector3(-1.28 + 2.3 * u, y[0] + 0.13 * sin(u * PI), -10.58 + y[2]))
		Form.sweep(s, c, [Vector2(0.095, 0.035)], Vector3(0, 0, 1), y[1], Form.GOLD if y[2] == 0.0 else Form.PLAIN, 6, 2.0)
		Form.block(s, _put_at(1.06, y[0] - 0.06, -10.58 + y[2]), Vector3(0.05, 0.22, 0.17), GOLD, Form.GOLD, true)
		Form.block(s, _put_at(1.32, y[0] - 0.05, -10.58 + y[2]), Vector3(0.50, 0.08, 0.075), Color(0.42, 0.07, 0.06), Form.PLAIN, true)
	glints.append([Vector3(0, 1.2, -10.4), 2.6, Color(0.85, 0.92, 1.0, 0.45)])
	_man(Vector3(-1.9, 0.45, -9.5), PI, Color(0.10, 0.10, 0.12))
	var drum := Transform3D(Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, PI / 2), Vector3(-4.2, 1.55, -10.7))
	Form.loft(s, drum, [[-0.62, 0.78, 0.78], [-0.4, 0.92, 0.92], [0.0, 0.98, 0.98], [0.4, 0.92, 0.92], [0.62, 0.78, 0.78]], 22, Color(0.46, 0.09, 0.06), Form.PLAIN, false)
	Form.loft(s, drum, [[0.60, 0.80, 0.80], [0.66, 0.78, 0.78]], 22, Color(0.80, 0.72, 0.58), Form.PLAIN)
	_hoop(drum * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.60, 0)), 0.80, 0.09, GOLD, Form.GOLD, 22)
	for q in [-1.0, 1.0]:
		Form.block(s, _spin(Vector3(-4.2 + 0.55 * q, 0.47, -10.7 - 0.25 * q), 0.45), Vector3(0.16, 0.62, 1.1), dark)
	solids.post(Vector3(-4.2, 0.4, -10.7), 0.95, 2.2)
	for q in [[-3.05, Sym.SWORDS], [3.05, Sym.BLADE]]:
		Form.block(s, _put_at(q[0], 1.75, -11.93), Vector3(1.05, 2.7, 0.04), Color(0.82, 0.76, 0.64))
		Form.block(s, _put_at(q[0], 1.95, -11.90), Vector3(0.86, 2.3, 0.04), Color(0.90, 0.86, 0.76))
		for y in [1.70, 4.42]:
			Form.block(s, _put_at(q[0], y, -11.88), Vector3(1.25, 0.09, 0.09), dark, Form.PLAIN, true)
		words.append([Vector3(q[0], 3.1, -11.84), 0.0, q[1], 1.15, Color(0.10, 0.05, 0.04)])
	places.append([Vector3(0, 0, -6.9), "เรียนท่าดาบ"])
	places.append([Vector3(0, 0, 1.0), "ลานซ้อม"])
	var straw := Color(0.66, 0.48, 0.22)
	for p in [Vector3(-3.1, 0.05, 5.6), Vector3(3.1, 0.05, 5.6), Vector3(-3.1, 0.05, -3.6), Vector3(3.1, 0.05, -3.6)]: # men of straw
		Form.loft(s, _spin(p, 0.0), [[0.0, 0.42, 0.42, 4.0], [0.10, 0.42, 0.42, 4.0]], 12, dark, Form.PLAIN)
		Form.loft(s, _spin(p, 0.0), [[0.1, 0.06, 0.06], [0.7, 0.06, 0.06]], 6, wood, Form.PLAIN, false)
		Form.loft(s, _spin(p, 0.0), [[0.62, 0.13, 0.13], [0.74, 0.25, 0.23], [1.05, 0.22, 0.20], [1.38, 0.29, 0.24], [1.52, 0.11, 0.11], [1.60, 0.15, 0.15], [1.80, 0.17, 0.17], [1.96, 0.05, 0.05]], 12, straw, Form.PLAIN)
		Form.sweep(s, [p + Vector3(-0.72, 1.30, 0), p + Vector3(0, 1.34, 0), p + Vector3(0.72, 1.30, 0)], [Vector2(0.12, 0.12), Vector2(0.18, 0.18), Vector2(0.12, 0.12)], Vector3(0, 0, 1), straw * 0.92, Form.PLAIN, 6, 2.0)
		for y in [0.90, 1.22]:
			_hoop(Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, y, 0)), 0.25 + 0.03 * absf(y - 0.9), 0.05, Color(0.55, 0.10, 0.07), Form.PLAIN, 12)
		solids.post(p, 0.45, 2.1)
		_blob(p + Vector3(0, 0.05, 0), Vector2(1.9, 1.9))
	for q in [[Vector3(-3.6, 0.05, 1.4), -1.6, Color(0.62, 0.62, 0.66)], [Vector3(3.6, 0.05, 0.6), 1.6, Color(0.62, 0.62, 0.66)]]:
		_man(q[0], q[1], q[2])
	for q in [Vector3(-2.6, 3.9, 6.8), Vector3(2.6, 3.9, 6.8), Vector3(-2.6, 3.9, 0.0), Vector3(2.6, 3.9, 0.0), Vector3(-2.6, 3.9, -6.4), Vector3(2.6, 3.9, -6.4)]: # lanterns of paper
		Form.loft(s, _spin(q, 0.0), [[0.0, 0.18, 0.18], [0.10, 0.36, 0.36], [0.34, 0.44, 0.44], [0.58, 0.36, 0.36], [0.68, 0.18, 0.18]], 14, Color(1.0, 0.62, 0.32), Form.LIGHT, false)
		for y in [-0.03, 0.66]:
			Form.loft(s, _spin(q + Vector3(0, y, 0), 0.0), [[0.0, 0.20, 0.20], [0.07, 0.20, 0.20]], 12, dark, Form.PLAIN)
		Form.block(s, _spin(q + Vector3(0, 0.7, 0), 0.0), Vector3(0.03, 1.5, 0.03), dark)
		glints.append([q + Vector3(0, 0.34, 0), 3.2, Color(1.0, 0.58, 0.28, 0.40)])
	bulbs = [[Vector3(0, 4.0, 5.5), Color(1.0, 0.80, 0.56), 13.0, 1.9, false], [Vector3(0, 3.8, -5.5), Color(1.0, 0.82, 0.58), 13.0, 2.2, false]]
	dust = [22, Color(1.0, 0.72, 0.80, 0.9), 0.11, Vector3(0.05, -0.12, 0.02), 10.0]

# ---------------------------------------------------------------- the front of the house
func _porch() -> void:
	var s := _list("porch")
	var at := Transform3D(Basis.IDENTITY, Vector3(gap.x, 0, room.z * 0.5 + THICK))
	var w := gap.y * 0.5
	var h := gap.z
	var white := Color(0.60, 0.59, 0.57)
	match called:
		"guild":
			for q in [-1.0, 1.0]:
				Form.loft(s, at * _put_at((w + 0.42) * q, 0, 0.15), [[0.0, 0.52, 0.46, 5.0], [0.45, 0.52, 0.46, 5.0], [0.55, 0.40, 0.36, 4.0], [h, 0.36, 0.33, 4.0]], 14, white, Form.PLAIN)
				Form.block(s, at * _put_at((w + 0.42) * q, 0.6, 0.51), Vector3(0.10, h - 0.7, 0.04), Color(0.35, 0.80, 1.0), Form.LIGHT)
			_band(s, at, w + 0.42, h, 0.9, Vector2(0.80, 0.62), white, Form.PLAIN)
			_band(s, at * _put_at(0, 0, 0.40), w + 0.02, h - 0.06, 0.8, Vector2(0.12, 0.12), GOLD, Form.GOLD)
		"forge":
			for q in [-1.0, 1.0]:
				Form.loft(s, at * _put_at((w + 0.34) * q, 0, 0.12), [[0.0, 0.46, 0.42, 5.0], [0.6, 0.46, 0.42, 5.0], [0.7, 0.34, 0.32, 5.0], [h, 0.32, 0.30, 5.0]], 14, Color(0.34, 0.27, 0.25), Form.MASON)
				for y in [0.66, 2.4, h - 0.1]:
					Form.loft(s, at * _put_at((w + 0.34) * q, y, 0.12), [[-0.07, 0.36, 0.34, 5.0], [0.0, 0.41, 0.39, 5.0], [0.07, 0.36, 0.34, 5.0]], 14, COPPER, Form.GOLD, false)
				_porch_lamp(s, at * Vector3((w + 0.34) * q, 3.1, 0.62), Color(1.0, 0.62, 0.26))
			for k in 2: # a hood of copper
				Form.loft(s, at * _put_at(0, h + 0.02, 0.35), [[0.0, w + 0.95, 0.95, 5.0], [0.12, w + 1.0, 1.0, 5.0], [0.62, w + 0.45, 0.50, 4.0], [0.95, w * 0.5, 0.22, 3.0]], 24, COPPER, Form.GOLD)
		"dojo":
			for q in [-1.0, 1.0]:
				Form.loft(s, at * _put_at((w + 0.30) * q, 0, 0.18), [[0.0, 0.34, 0.34], [0.3, 0.32, 0.32], [0.32, 0.22, 0.22], [h + 0.2, 0.20, 0.20]], 12, Color(0.50, 0.13, 0.08), Form.PLAIN)
				_porch_lamp(s, at * Vector3((w + 0.30) * q, 3.0, 0.62), Color(1.0, 0.45, 0.22))
			Form.block(s, at * _put_at(0, h - 0.1, 0.20), Vector3(w * 2.0 + 1.6, 0.26, 0.30), Color(0.50, 0.13, 0.08), Form.PLAIN, true)
			for i in 3: # a small roof with lifted corners
				var y := h + 0.30 + 0.26 * i
				var x := w + 1.35 - 0.42 * i
				var d := 1.35 - 0.38 * i
				Form.sweep(s, [at * Vector3(-x - 0.15, y + 0.34 - 0.08 * i, d - 0.35), at * Vector3(-x * 0.6, y + 0.04, d - 0.45), at * Vector3(0, y, d - 0.5), at * Vector3(x * 0.6, y + 0.04, d - 0.45), at * Vector3(x + 0.15, y + 0.34 - 0.08 * i, d - 0.35)], [Vector2(0.95 - 0.16 * i, 0.17)], at.basis * Vector3(0, 1, 0.55), Color(0.15, 0.25, 0.32), Form.PLAIN, 8, 4.0)
	if called != "guild":
		for q in [-1.0, 1.0]: # a bowl with blossom on either side
			var p := at * Vector3((w + 1.55) * q, -position.y, 0.95)
			Form.loft(s, _spin(p, 0.0), [[0.0, 0.42, 0.42], [0.55, 0.56, 0.56], [0.62, 0.60, 0.60], [0.62, 0.50, 0.50]], 16, white if called == "forge" else Color(0.20, 0.28, 0.40), Form.PLAIN)
			solids.post(p, 0.58, 0.9)
			yard.append([p + Vector3(0, 0.98, 0), Vector3(0.52, 0.42, 0.52), 9, 0.80, true])
var yard: Array = [] # leaves outside the door
var _folk := 0

func _band(s: Array, at: Transform3D, w: float, h: float, rise: float, size: Vector2, col: Color, kind: float) -> void:
	var pts := []
	for i in 13:
		var a := PI * i / 12.0
		pts.append(at * Vector3(-cos(a) * w, h + 0.12 + sin(a) * rise, 0.15))
	Form.sweep(s, pts, [size], at.basis.z, col, kind, 8, 5.0)

func _porch_lamp(s: Array, p: Vector3, c: Color) -> void:
	Form.loft(s, _spin(p, 0.0), [[0.0, 0.10, 0.10], [0.06, 0.18, 0.18], [0.36, 0.18, 0.18], [0.42, 0.10, 0.10]], 8, c, Form.LIGHT, false)
	Form.loft(s, _spin(p, 0.0), [[0.40, 0.24, 0.24], [0.56, 0.03, 0.03]], 8, Color(0.10, 0.09, 0.10), Form.PLAIN)

# ---------------------------------------------------------------- building it
var falls: Array = [] # water inside: [top, size]
var _shade: MeshInstance3D # the soft shade under whoever stands in here

func build() -> void:
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	var sm := ShaderMaterial.new() # the paint of the city in the light of this room
	sm.shader = _own_light(load("res://shaders/world/form.gdshader"))
	sm.set_shader_parameter("noise", noise)
	sm.set_shader_parameter("indoors", FILL[called])
	sm.set_shader_parameter("night", 0.35)
	sm.set_shader_parameter("sky_low", Vector3(bright.r, bright.g, bright.b) * 0.9)
	sm.set_shader_parameter("sky_high", Vector3(bright.r, bright.g, bright.b) * 0.35)
	var keep := {}
	for k in ["soft", "vault", "porch"]:
		if hard.has(k):
			keep[k] = hard[k]
			hard.erase(k)
	var made := {}
	for k in keep:
		made[k] = _show(Form.mesh(keep[k], skin if k == "porch" and skin else sm), k == "porch")
	for q in turns:
		var o := Node3D.new()
		o.transform = q[1]
		add_child(o)
		q[0] = _show(Form.mesh(q[0], sm), false, o)
	_leaves(leaves)
	var out := get_child_count()
	_leaves(yard)
	var garden := get_children().slice(out)
	_light_on_floors()
	await super.build()
	mat.shader = _own_light(mat.shader)
	mat.set_shader_parameter("own", FILL[called])
	for q in find_children("*", "", true, false):
		if q is GeometryInstance3D:
			if q in garden or made.get("porch") == q:
				q.visibility_range_end = 190.0
				continue
			q.layers = AIR
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.visibility_range_end = FAR
		elif q is OmniLight3D:
			q.light_cull_mask = AIR | 2
			q.distance_fade_enabled = true
			q.distance_fade_begin = 40.0
			q.distance_fade_length = 14.0
	walls_.visibility_range_end = DEEP
	if made.has("vault"):
		made.vault.visibility_range_end = DEEP
	if gem:
		gem.position.z = 1.6
	_frame()

## The same paint, but the dusk of the street does not colour it: the room has a light of its own.
static func _own_light(from: Shader) -> Shader:
	var o := Shader.new()
	var c := from.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode ambient_light_disabled;")
	if c.contains("uniform float night"):
		c = c.replace("uniform float night", "uniform vec3 indoors = vec3(0.0);\nuniform float night").replace("	EMISSION = e;", "	EMISSION = e + c * indoors * (0.80 + 0.28 * n3.y);")
	o.code = c
	return o

func _leaves(l: Array) -> void:
	for pink in [false, true]:
		var g := Form.lists()
		for q in l:
			if q[4] == pink:
				Form.puff(g, q[0], q[1], q[2], q[3], 1 if pink else 0, Color(0.42, 0.14, 0.22) if pink else Color(0.07, 0.17, 0.045), Color(0.95, 0.56, 0.66) if pink else Color(0.36, 0.52, 0.14), 0.10)
		if not g[0].is_empty():
			_show(Form.mesh(g, _leaf_material(Vector3(1.0, 0.66, 0.76), 0.20)), false)

static func _glow_paint(add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/world/glow.png")
	m.render_priority = 1 if add else 0
	return m

## Pools of light, soft shade under the furniture, beams from the windows, water and what floats in the air.
func _light_on_floors() -> void:
	for kind in 2:
		var l: Array = pools if kind == 0 else blobs
		if l.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = l.size()
		for i in l.size():
			if kind == 0:
				mm.set_instance_transform(i, l[i][0] * Transform3D(Basis.from_scale(Vector3(l[i][1].x, l[i][1].y, 1)), Vector3.ZERO))
				mm.set_instance_color(i, l[i][2])
			else:
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(l[i][1].x, l[i][1].y, 1)), l[i][0]))
				mm.set_instance_color(i, Color(0.02, 0.015, 0.03, l[i][2]))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = _glow_paint(kind == 0)
		add_child(n)
	_shade = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	q.orientation = PlaneMesh.FACE_Y
	_shade.mesh = q
	var dark := _glow_paint(false)
	dark.vertex_color_use_as_albedo = false
	dark.albedo_color = Color(0.02, 0.015, 0.03, 0.75)
	_shade.material_override = dark
	_shade.visible = false
	add_child(_shade)
	if not beams.is_empty():
		var bm := ShaderMaterial.new()
		bm.shader = load("res://shaders/world/shaft.gdshader")
		bm.set_shader_parameter("hue", Vector3(bright.r, bright.g, bright.b) * (0.17 if called == "guild" else 0.22))
		for b in beams:
			var way: Vector3 = b[1].normalized()
			var o := MeshInstance3D.new()
			o.mesh = QuadMesh.new()
			o.material_override = bm
			var y := -way
			var x := y.cross(Vector3(0, 0, 1)).normalized()
			o.transform = Transform3D(Basis(x * b[3], y * b[2], x.cross(y)), b[0] + way * b[2] * 0.5)
			o.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
			add_child(o)
	if not falls.is_empty():
		var fm := ShaderMaterial.new()
		fm.shader = load("res://shaders/world/cascade.gdshader")
		fm.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
		fm.set_shader_parameter("hue", Vector3(0.46, 0.74, 0.95))
		for f in falls:
			var o := MeshInstance3D.new()
			var fq := QuadMesh.new()
			fq.size = f[1]
			o.mesh = fq
			o.material_override = fm
			o.position = f[0] - Vector3(0, f[1].y * 0.5, 0)
			add_child(o)
	if not dust.is_empty():
		var p := GPUParticles3D.new()
		p.amount = dust[0]
		p.lifetime = dust[4]
		p.preprocess = dust[4]
		p.visibility_aabb = AABB(-room * 0.5, room * 1.2)
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(room.x * 0.42, 1.6, room.z * 0.42) if called != "forge" else Vector3(2.4, 0.4, 3.0)
		pm.gravity = dust[3]
		pm.initial_velocity_min = 0.05
		pm.initial_velocity_max = 0.30
		pm.spread = 180.0
		pm.scale_min = 0.4
		p.process_material = pm
		var pq := QuadMesh.new()
		pq.size = Vector2.ONE * float(dust[2])
		var gm := _glow_paint(called != "dojo")
		gm.vertex_color_use_as_albedo = false
		gm.albedo_color = dust[1]
		gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pq.material = gm
		p.draw_pass_1 = pq
		p.position = Vector3(0, room.y * 0.45, 0) if called != "forge" else Vector3(0, 0.8, -5.6)
		add_child(p)

## who = the hero, in the words of the city.
func stand(who: Vector3) -> void:
	if _shade:
		_shade.visible = holds(who)
		if _shade.visible:
			_shade.position = transform.affine_inverse() * who + Vector3(0, 0.05, 0)

func tick(dt: float) -> void:
	super.tick(dt)
	for q in turns:
		q[0].rotation.y = _t * q[2]

var walls_: MeshInstance3D
func _commit(m: Array, mt: Material, shade: bool) -> MeshInstance3D:
	var o := super._commit(m, mt, shade)
	if hard.has("walls") and is_same(m, hard.walls):
		walls_ = o
	return o

## The frame of the door with a thin line of light, and a dim glow in it for those who look from far away.
func _frame() -> void:
	var st := _start()
	var c: Color = TONE[called]
	var w := gap.y
	var h := gap.z
	for q in [-1.0, 1.0]:
		_cube(st, Vector3(q * (w * 0.5 + 0.03), h * 0.5, 0.26), Vector3(0.07, h, 0.05), Color(c, 1.0))
	_cube(st, Vector3(0, h + 0.03, 0.26), Vector3(w, 0.07, 0.05), Color(c, 1.0))
	var o := MeshInstance3D.new()
	o.mesh = _end(st)
	o.material_override = prop
	o.position = Vector3(gap.x, 0, room.z * 0.5 + THICK)
	o.visibility_range_end = 260.0
	add_child(o)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var b := MeshInstance3D.new()
	b.mesh = q
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(c.r, c.g, c.b) * 0.45
	b.material_override = bm
	b.position = Vector3(gap.x, h * 0.5, room.z * 0.5 + THICK * 0.6)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visibility_range_begin = DEEP - 1.0
	add_child(b)

## Takes a doorway out of a skin of triangles. m = the lists, from = the first index that belongs to the skin.
## at = the foot of the door, turned the way one steps out; w, h = its size.
static func cut(m: Array, from: int, at: Transform3D, w: float, h: float) -> void:
	var back := at.affine_inverse()
	var old: PackedInt32Array = m[5]
	var idx := old.slice(0, from)
	for t in range(from, old.size(), 3):
		var poly := []
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for k in 3:
			var i := old[t + k]
			var p: Vector3 = back * m[0][i]
			lo = lo.min(p)
			hi = hi.max(p)
			poly.append([p, m[0][i], m[1][i], m[3][i], m[4][i]])
		if lo.x > w * 0.5 or hi.x < -w * 0.5 or lo.y > h or lo.z > 1.0 or hi.z < -1.6:
			idx.append_array(PackedInt32Array([old[t], old[t + 1], old[t + 2]]))
			continue
		var col: Color = m[2][old[t]]
		for pl in [[Vector3(-1, 0, 0), w * 0.5], [Vector3(1, 0, 0), w * 0.5], [Vector3(0, 1, 0), h]]: # what lies outside of each side stays
			var out := []
			var rest := []
			for i in poly.size():
				var a: Array = poly[i]
				var b: Array = poly[(i + 1) % poly.size()]
				var da: float = pl[0].dot(a[0]) - pl[1]
				var db: float = pl[0].dot(b[0]) - pl[1]
				(out if da > 0.0 else rest).append(a)
				if da * db < 0.0:
					var u := da / (da - db)
					var c := [a[0].lerp(b[0], u), a[1].lerp(b[1], u), a[2].lerp(b[2], u).normalized(), a[3].lerp(b[3], u), a[4].lerp(b[4], u)]
					out.append(c)
					rest.append(c)
			if out.size() > 2:
				var n: int = m[0].size()
				for q in out:
					m[0].append(q[1])
					m[1].append(q[2])
					m[2].append(col)
					m[3].append(q[3])
					m[4].append(q[4])
				for i in range(1, out.size() - 1):
					idx.append_array(PackedInt32Array([n, n + i, n + i + 1]))
			poly = rest
			if poly.size() < 3:
				break
	m[5] = idx
