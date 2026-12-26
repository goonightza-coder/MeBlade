extends "res://scripts/world/map_stone.gd"
## Dungeon 2: the castle of the demon lord. Six floors on one mountain, joined by stairs along the cliffs.
## A floor opens when the lord of the floor below has fallen; until then its gate is veiled
## and nobody can fly over its wall. The door on the top leads to the throne room, a map of its own.
const T := [[104.0, 14.0, 0.0], [85.0, 34.0, -8.0], [67.0, 58.0, -15.0], [50.0, 84.0, -21.0], [35.0, 112.0, -26.0], [21.0, 140.0, -29.0]] # radius, height, how far back
const COL := [Color(1.0, 0.45, 0.12), Color(1.0, 0.24, 0.06), Color(0.25, 1.0, 0.62), Color(0.30, 0.65, 1.0), Color(0.85, 0.30, 1.0), Color(1.0, 0.10, 0.12)]
const TINT := [Color(1.0, 0.86, 0.78), Color(1.0, 0.74, 0.70), Color(0.72, 1.0, 0.88), Color(0.76, 0.90, 1.0), Color(0.98, 0.78, 1.0), Color(0.88, 0.60, 0.66)]
const TILE := [Color(0.16, 0.10, 0.09), Color(0.20, 0.07, 0.05), Color(0.06, 0.14, 0.12), Color(0.10, 0.17, 0.32), Color(0.19, 0.07, 0.24), Color(0.18, 0.03, 0.05)]
const SIDE := [1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
const RING := [[0.42, 9.0], [0.10, 9.0], [-0.10, 8.5], [0.10, 8.0], [-0.06, 6.4]] # where the lord of each floor waits: angle, radius
const ISLES := [[Vector3(-128, 40, 32), 12.0, 1], [Vector3(98, 62, 26), 16.0, 2], [Vector3(-104, 84, 14), 15.0, 3], [Vector3(76, 116, -14), 12.0, 4], [Vector3(-84, 142, -30), 10.0, 5], [Vector3(96, 160, -46), 12.0, 5]]
const LAVA := -7.0
const START := Vector3(0, -1, 184)
const GATE := Vector3(0, -1, 193.5)
const GATE_SCALE := 0.34
const GATE_CALM := true
const REACH := 215.0

var cur := 0 # the floor that is being planned
var opened := 0
var gates := [] # floor -> [solid, veil material, veil node, k]
var lords: Array = []
var posts: Array = [[], [], [], [], [], []] # where foes wait on each floor
var flames: Array = [[], [], [], [], [], []]
var crystals: Array = [[], []]
var graves: Array = []
var links: Array = []
var stumps: Array = []
var falls: Array = []
var door := Vector3.ZERO
var finds: Array = []
var stones: Array = []
var ash := GPUParticles3D.new()
var follow := Vector3.ZERO

func plan(s: Solids) -> void:
	solids = s
	soft = true
	rng.seed = 7
	for i in 6:
		_use(i)
		var c := Vector3(0, 0, T[i][2])
		var below: float = T[i - 1][1] if i > 0 else -12.0
		solids.post(c + Vector3(0, below - 1.0, 0), T[i][0], T[i][1] - below + 1.0)
		solids.post(c + Vector3(0, below - 1.0, 0), T[i][0] + 2.6, (T[i][1] - below) * 0.6)
	for i in 6:
		_use(i)
		_rampart(i)
		if i > 0:
			_stairs(i)
		else:
			_bridge()
		if i < 5:
			_ring_of(i)
	_use(2)
	var hid := Vector3(sin(1.9), 0, cos(1.9)) # a porch in the cliff, on the side of the third floor that no stair leads past
	var porch := Vector3(0, T[2][1], T[3][2]) + hid * (T[3][0] + 5.0)
	_plain(_part(porch), _spin(porch, 1.9), Vector3(5.4, 6.0, 6.0), pale * 0.8)
	solids.add(porch + Vector3(0, 3.0, 0), Vector3(5.4, 6.0, 6.0), 1.9)
	_door(porch + hid * 3.02, 1.9, "vault", Color(0.35, 1.0, 0.65))
	for i in 5:
		_use(i)
		_houses(i)
	_use(5)
	_keep()
	_isles()
	for i in 6:
		_camp(i)
	_woods()
	stones = [[_spot(6.0, 185, 1.4, 4.0), -PI / 2, "ปลายสะพาน"]]
	for i in range(1, 6):
		var o := spawn_at(i).origin
		var q := at(i, gate_a(i) + 0.13 * SIDE[i], T[i][0] - 7.0)
		stones.append([_spot(q.x, q.z, 1.5, T[i][1] + 1.0), atan2(o.x - q.x, o.z - q.z), "ชั้น %d" % (i + 1)])
	for i in ISLES.size():
		var q: Vector3 = isles()[i]
		finds.append([_spot(q.x + 2.6, q.z + 1.0, 1.1, q.y + 0.4), 0.5, [0, 0, 1, 1, 2, 2][i]])
	for q in [[0, 2.5], [1, -2.4], [2, 2.4], [3, -2.6], [4, 2.7]]:
		var p := at(q[0], q[1], (T[q[0]][0] + T[q[0] + 1][0] + 2.0) * 0.5)
		finds.append([_spot(p.x, p.z, 1.1, T[q[0]][1] + 1.0), q[1], 0 if q[0] < 3 else 1])

func _use(i: int) -> void:
	cur = i
	pale = TINT[i] * Color(0.150, 0.120, 0.195)
	slate = TILE[i].lerp(COL[i] * 0.30, 0.45)
	lit = COL[i].lerp(Color(1.0, 0.75, 0.45), 0.25)

func _part(p: Vector3) -> Array:
	var k := cur * 4 + int(fposmod(atan2(p.x, p.z - T[cur][2]) + PI / 4, TAU) / TAU * 4.0) % 4
	if not hard.has(k):
		hard[k] = _lists()
	return hard[k]

func at(i: int, a: float, r: float, y := 0.0) -> Vector3:
	return Vector3(sin(a) * r, T[i][1] + y, cos(a) * r + T[i][2])

func gate_a(i: int) -> float:
	return 0.0 if i == 0 else SIDE[i] * 0.62

func _flame(i: int, p: Vector3, s := 1.0) -> void:
	flames[i].append([p, s])

# ---------------------------------------------------------------- walls and ways up
func _rampart(i: int) -> void:
	var R: float = T[i][0] - 1.6
	var n := maxi(14, int(R * 0.60))
	for j in n:
		var a := TAU * (j + 0.5) / n - PI
		var gap := 7.0 if i == 0 else 5.6
		var half := PI * R / n
		if absf(wrapf(a - gate_a(i), -PI, PI)) * R < gap + half * 0.55:
			continue
		var p := at(i, a, R)
		var m := _part(p)
		var w := half * 2.0 + 0.35
		_plain(m, _spin(p, a), Vector3(w, 3.4, 1.7), pale * 0.85)
		for q in 3:
			_box(m, _spin(p, a).translated_local(Vector3((q - 1.0) * w * 0.33, 3.4, 0.5)), Vector3(w * 0.17, 1.2, 0.7), pale * 0.85, [STONE, STONE, STONE, STONE], STONE)
		solids.add(p + Vector3(0, 2.5, 0), Vector3(w, 5.0, 1.7), a)
		if j % 5 == 2 and not (i > 0 and absf(a) < 0.45):
			_tower(at(i, a + PI / n, R, -3.0), 2.5, 13.0, 8.0, 8)
		elif j % 5 == 0:
			_flame(i, p + Vector3(0, 4.9, 0), 0.8)
	_gatehouse(i)

func _gatehouse(i: int) -> void:
	var a := gate_a(i)
	var s := 1.35 if i == 0 else 1.0
	var p := at(i, a, T[i][0] - 1.6)
	var xf := _spin(p, a)
	for q in [-1.0, 1.0]:
		_tower(xf * Vector3(6.0 * s * q, -1.0, 0), 2.5 * s, 14.0 * s, 11.0 * s, 9)
		_flame(i, xf * Vector3(3.6 * s * q, 3.0, 2.2 * s), 0.9)
		var horn := []
		for h in 7:
			var u := h / 6.0
			horn.append(xf * Vector3((1.4 + sin(u * 2.6) * 3.4) * q * s, (10.6 + u * 7.0) * s, 1.0))
		stumps.append([horn, 0.7 * s])
	var m := _part(p)
	_plain(m, xf.translated_local(Vector3(0, 7.2 * s, 0)), Vector3(8.6 * s, 3.6 * s, 2.8 * s), pale * 0.85)
	solids.add(p + Vector3(0, 9.0 * s, 0), Vector3(8.6 * s, 3.6 * s, 2.8 * s), a)
	_box(m, xf.translated_local(Vector3(0, 8.0 * s, 1.42 * s)), Vector3(1.4, 2.0, 0.1), COL[i], [LIGHT, -1.0, -1.0, -1.0], -1.0)
	if i > 0:
		gates.append([solids.add(p + Vector3(0, 30, 0), Vector3(12.5, 60, 1.0), a), null, null, 1.0])
	else:
		gates.append([-1, null, null, 0.0])

## Stairs that follow the cliff from floor i-1 to the gate of floor i.
func _stairs(i: int) -> void:
	var slim := i >= 4
	var R: float = T[i][0]
	var mid := R + (6.9 if slim else 7.8)
	var w := 4.4 if slim else 5.4
	var lo: float = T[i - 1][1]
	var hi: float = T[i][1]
	var n := ceili((hi - lo) / 0.5)
	var run := 0.74
	var a1 := gate_a(i)
	var c := Vector3(0, 0, T[i][2])
	for j in n:
		var a: float = a1 + SIDE[i] * ((n - j - 0.5) * run + 4.5) / mid
		var y := lo + (hi - lo) * (j + 1) / n
		var p := c + Vector3(sin(a) * mid, lo, cos(a) * mid)
		var m := _part(p)
		var xf := _spin(p, a)
		var h := y - lo
		var x := run * 0.5 * (mid + w * 0.5) / mid + 0.03
		var z := w * 0.5
		_quad(m, xf * Vector3(-x, h, z), xf * Vector3(-x, h, -z), xf * Vector3(x, h, -z), xf * Vector3(x, h, z), pale, STONE)
		_quad(m, xf * Vector3(-x, 0, z), xf * Vector3(-x, h, z), xf * Vector3(x, h, z), xf * Vector3(x, 0, z), pale * 0.75, STONE, -j * run * SIDE[i])
		var f: float = x * SIDE[i] # the riser looks down the stairs
		_quad(m, xf * Vector3(f, h - 0.55, z * SIDE[i]), xf * Vector3(f, h, z * SIDE[i]), xf * Vector3(f, h, -z * SIDE[i]), xf * Vector3(f, h - 0.55, -z * SIDE[i]), pale * 0.6, STONE)
		solids.add(p + Vector3(0, h * 0.5, 0), Vector3(x * 2.0, h, w), a)
		if j % 8 == 3:
			var q := xf * Vector3(0, h, z - 0.4)
			_plain(m, _spin(q, a), Vector3(0.5, 1.3, 0.5), pale * 0.8)
			solids.add(q + Vector3(0, 0.65, 0), Vector3(0.5, 1.3, 0.5), a)
			_flame(i, q + Vector3(0, 1.75, 0), 0.5)
	var out := mid + w * 0.5 # the landing before the gate
	var l := c + Vector3(sin(a1), 0, cos(a1)) * (R - 2.0 + out) * 0.5
	l.y = lo
	var size := Vector3(9.2, hi - lo, out - R + 2.0)
	_plain(_part(l), _spin(l, a1), size, pale * 0.8)
	solids.add(l + Vector3(0, size.y * 0.5, 0), size, a1)

func _bridge() -> void:
	var n := 30
	var z0: float = T[0][0] - 1.0
	for j in n:
		var y := 14.0 - (j + 1) * 0.5
		var p := Vector3(0, y - 1.6, z0 + 1.9 + j * 2.4)
		var m := _part(p)
		_plain(m, Transform3D(Basis.IDENTITY, p), Vector3(10.5, 1.6, 2.42), pale)
		solids.add(p + Vector3(0, 0.8, 0), Vector3(10.5, 1.6, 2.42))
		for q in [-4.9, 4.9]:
			_plain(m, Transform3D(Basis.IDENTITY, p + Vector3(q, 1.6, 0)), Vector3(0.7, 1.2, 2.42), pale * 0.85)
			solids.add(p + Vector3(q, 2.2, 0), Vector3(0.7, 1.2, 2.42))
			if j % 5 == 2:
				_flame(0, p + Vector3(q, 3.4, 0), 0.8)
		if j % 5 == 0:
			_plain(m, Transform3D(Basis.IDENTITY, Vector3(0, -12, p.z)), Vector3(6, y + 11.0, 2.2), pale * 0.6)
	var s := Vector3(0, -13, 186)
	_plain(_part(s), Transform3D(Basis.IDENTITY, s), Vector3(20, 12, 22), pale * 0.9)
	solids.add(s + Vector3(0, 6, 0), Vector3(20, 12, 22))
	for q in [Vector3(-9, -1, 178), Vector3(9, -1, 178), Vector3(-9, -1, 195), Vector3(9, -1, 195)]:
		_turn(_part(q), q, [Vector2(0.9, 0), Vector2(0.6, 0.6), Vector2(0.5, 4.0), Vector2(0.8, 4.4), Vector2(0.02, 4.5)], 8, pale)
		solids.post(q, 0.7, 4.5)
		_flame(0, q + Vector3(0, 5.1, 0), 1.2)

# ---------------------------------------------------------------- what stands on the floors
func _ring_of(i: int) -> void:
	var a: float = RING[i][0]
	var r: float = RING[i][1]
	var inner: float = T[i + 1][0] + 5.0
	# half way between the next cliff and the wall, measured along this direction
	var o := (at(i, a, T[i][0] - 2.6) + Vector3(sin(a) * inner, T[i][1], cos(a) * inner + T[i + 1][2])) * 0.5
	o.y = T[i][1]
	lords.append([o, r])
	for j in 8:
		var b := TAU * (j + 0.5) / 8
		var d := Vector3(sin(b), 0, cos(b)) * (r + 0.4)
		var p := o + d
		if cos(b - a) > 0.75 or solids.blocked(p.x, p.y, p.z, 1.0):
			continue
		var h: float = [6.5, 3.4, 6.5, 2.0][j % 4]
		_turn(_part(p), p, [Vector2(0.85, 0), Vector2(0.58, 0.7), Vector2(0.48, h), Vector2(0.75, h + 0.35), Vector2(0.02, h + 0.45)], 8, pale)
		solids.post(p, 0.6, h + 0.4)
		if h > 5.0:
			_flame(i, p + Vector3(0, h + 1.0, 0), 0.9)
	# what makes the floor known at a glance stands beside the ring
	var t := Vector3(cos(a), 0, -sin(a))
	var u := Vector3(sin(a), 0, cos(a))
	for q in [[r + 5.0, -3.0], [r + 6.5, 2.6], [-r - 5.0, -3.0], [-r - 6.5, 2.6]]:
		_prop(i, o + t * q[0] + u * q[1])

func _free(p: Vector3, r: float) -> bool:
	for l in lords:
		if l[0].distance_to(p) < l[1] + r + 1.5:
			return false
	for q in 8:
		var b := TAU * q / 8
		if solids.blocked(p.x + sin(b) * r, p.y, p.z + cos(b) * r, 0.6):
			return false
	return not solids.blocked(p.x, p.y, p.z, 1.0)

func _houses(i: int) -> void:
	var n := int(T[i][0] * 0.42)
	for j in n:
		var a := TAU * (j + rng.randf() * 0.5) / n - PI
		var g0: float = T[i + 1][0] + 8.0
		var g1: float = T[i][0] - 6.5
		var q := rng.randf_range(0.35, 0.8)
		var p := Vector3(sin(a) * lerpf(g0, g1, q), T[i][1], cos(a) * lerpf(g0, g1, q) + lerpf(T[i + 1][2], T[i][2], q))
		var ga := gate_a(i)
		if absf(wrapf(a - ga, -PI, PI)) * T[i][0] < 9.0: # leave the way in free
			continue
		var k := rng.randf()
		if k < 0.32:
			if _free(p, 3.4):
				_prop(i, p)
		elif k < 0.60:
			if _free(p, 3.0):
				_tower(p, rng.randf_range(1.7, 2.5), rng.randf_range(9, 15), rng.randf_range(7, 12), 8)
		elif _free(p, 5.4):
			_chapel(p, a + rng.randf_range(-0.4, 0.4), rng.randf_range(5, 6.6), rng.randf_range(5, 7.4), rng.randf_range(6.5, 9))

## A black tower: it leans in, swells into a crown of claws, and ends in a bent needle.
func _tower(p: Vector3, r: float, h: float, spire: float, seg := 10) -> void:
	var m := _part(p)
	var xf := _spin(p, p.x * 0.7)
	seg = clampi(seg + 4, 12, 18)
	Shapes.loft(m, xf, [[0.0, r * 1.32, r * 1.32], [h * 0.14, r * 1.02, r * 1.02], [h * 0.55, r * 0.86, r * 0.86], [h * 0.80, r * 0.92, r * 0.92], [h * 0.92, r * 1.32, r * 1.32], [h, r * 1.38, r * 1.38]], seg, pale, Shapes.MASON)
	Shapes.loft(m, xf, [[h * 0.77, r * 0.96, r * 0.96], [h * 0.77 + 0.14 + r * 0.05, r * 0.97, r * 0.97]], seg, lit, Shapes.LIGHT, false)
	for i in 6:
		var a := TAU * i / 6
		var u := Vector3(sin(a), 0, cos(a))
		Shapes.sweep(m, [xf * (u * r * 1.22 + Vector3(0, h * 0.88, 0)), xf * (u * r * 1.72 + Vector3(0, h + r * 0.35, 0)), xf * (u * r * 1.45 + Vector3(0, h + r * 1.25, 0))], [Vector2.ONE * r * 0.42, Vector2.ONE * r * 0.28, Vector2.ONE * 0.03], xf.basis * u, pale * 0.8, Shapes.PLAIN, 4, 2.0)
	var bend := r * 0.55
	Shapes.loft(m, xf.translated_local(Vector3(0, h, 0)), [[0.1, r * 1.30, r * 1.30], [spire * 0.14, r * 0.92, r * 0.92], [spire * 0.34, r * 0.60, r * 0.60, 2.0, 0.0, bend * 0.1], [spire * 0.58, r * 0.34, r * 0.34, 2.0, 0.0, bend * 0.35], [spire * 0.80, r * 0.15, r * 0.15, 2.0, 0.0, bend * 0.7], [spire, 0.02, 0.02, 2.0, 0.0, bend * 1.3]], seg, slate, Shapes.TILE, false)
	for i in 5:
		var a := TAU * i / 5 + 0.3
		for y in [0.36, 0.62]:
			var o := _spin(p + Vector3(sin(a) * r * 0.90, h * y, cos(a) * r * 0.90), a)
			var w: float = clampf(r * 0.13, 0.16, 0.7)
			Shapes.quad(m, o * Vector3(-w, 0, 0.12), o * Vector3(-w, w * 3.4, 0.02), o * Vector3(w, w * 3.4, 0.02), o * Vector3(w, 0, 0.12), lit, Shapes.LIGHT)
			Shapes.quad(m, o * Vector3(-w, w * 3.4, 0.02), o * Vector3(0, w * 5.4, 0.0), o * Vector3(0, w * 5.4, 0.0), o * Vector3(w, w * 3.4, 0.02), lit, Shapes.LIGHT)
	solids.post(p, r * 1.08, h)

## A dark house with a steep sweeping roof and tall burning windows.
func _chapel(p: Vector3, a: float, w: float, h: float, d: float) -> void:
	var m := _part(p)
	var xf := _spin(p, a)
	var x := w * 0.5
	var z := d * 0.5
	var g := w * 1.15
	Shapes.loft(m, xf, [[0.0, x + 0.25, z + 0.25, 7.0], [0.8, x, z, 7.0], [h, x - 0.05, z - 0.05, 7.0]], 16, pale, Shapes.MASON, false)
	Shapes.loft(m, xf.translated_local(Vector3(0, h, 0)), [[-0.6, x + 0.95, z + 0.95, 6.0], [-0.3, x + 0.9, z + 0.9, 6.0], [g * 0.22, x * 0.80, z * 0.90, 4.0], [g * 0.55, x * 0.36, z * 0.72, 3.0], [g * 0.88, x * 0.10, z * 0.56, 2.4], [g, 0.02, z * 0.50, 2.0]], 16, slate, Shapes.TILE, false)
	Shapes.loft(m, xf.translated_local(Vector3(0, h, 0)), [[-0.65, x + 0.1, z + 0.1, 6.0], [-0.61, x + 0.95, z + 0.95, 6.0]], 16, slate * 0.5, Shapes.PLAIN, false)
	for q in [-1.0, 1.0]:
		var e := xf * Vector3(0, h + g * 0.98, z * 0.50 * q)
		Shapes.sweep(m, [e - Vector3(0, 0.6, 0), e + xf.basis * Vector3(0, 0.9, 0.5 * q), e + xf.basis * Vector3(0, 2.4, 0.2 * q)], [Vector2(0.4, 0.4), Vector2(0.24, 0.24), Vector2(0.03, 0.03)], Vector3(1, 0, 0.1), slate * 0.8, Shapes.PLAIN, 4, 2.0)
	for f in [[0.0, h * 0.24, 0.10, 0.44, 0], [-0.30, h * 0.30, 0.055, 0.32, 0], [0.30, h * 0.30, 0.055, 0.32, 0], [0.0, h * 0.28, 0.055, 0.36, 1], [0.0, h * 0.28, 0.055, 0.36, 2]]:
		var o := xf * (Transform3D(Basis.IDENTITY, Vector3(w * f[0], f[1], z + 0.04)) if f[4] == 0 else Transform3D(Basis(Vector3.UP, PI / 2 * (1.0 if f[4] == 1 else -1.0)), Vector3((x + 0.04) * (1.0 if f[4] == 1 else -1.0), f[1], 0)))
		var ww: float = w * f[2]
		var hh: float = h * f[3]
		Shapes.quad(m, o * Vector3(-ww, 0, 0), o * Vector3(-ww, hh, 0), o * Vector3(ww, hh, 0), o * Vector3(ww, 0, 0), lit, Shapes.STAINED)
		Shapes.quad(m, o * Vector3(-ww, hh, 0), o * Vector3(0, hh + ww * 2.2, 0), o * Vector3(0, hh + ww * 2.2, 0), o * Vector3(ww, hh, 0), lit, Shapes.STAINED)
	solids.add(p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), a, g * 0.9)

## Woods of burning leaves, a colour for every floor.
var woods := [{}, {}, {}, {}, {}, {}]
func _woods() -> void:
	for i in 5:
		for j in [64, 46, 36, 24, 14][i]:
			var a := rng.randf() * TAU - PI
			var g0: float = T[i + 1][0] + 6.5
			var g1: float = T[i][0] - 4.2
			var q := rng.randf_range(0.04, 0.96)
			var p := Vector3(sin(a) * lerpf(g0, g1, q), T[i][1], cos(a) * lerpf(g0, g1, q) + lerpf(T[i + 1][2], T[i][2], q))
			if absf(wrapf(a - gate_a(i), -PI, PI)) * T[i][0] < 13.0 or absf(wrapf(a - gate_a(i + 1), -PI, PI)) * T[i][0] < 30.0 and i < 5 or not _free(p, 1.6) or posts[i].any(func(o): return o.distance_to(p) < 4.0) or stones.any(func(o): return o[0].distance_to(p) < 4.0) or finds.any(func(o): return o[0].distance_to(p) < 3.4):
				continue
			var s := rng.randf_range(0.85, 1.35)
			_put(woods[i], p, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), p))
			solids.post(p, 0.34, 4.0)

func _prop(i: int, p: Vector3) -> void:
	if solids.blocked(p.x, p.y, p.z, 1.6):
		return
	match i:
		0: # burnt trees and a fire
			for q in 2:
				var o := p + Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.0, 2.0))
				_put(woods[0], o, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.4)), o))
				solids.post(o, 0.34, 4.0)
			_flame(0, p + Vector3(0, 0.7, 0), 0.9)
		1: # furnaces
			var m := _part(p)
			_turn(m, p, [Vector2(2.9, 0), Vector2(3.0, 2.6), Vector2(1.9, 5.6), Vector2(1.1, 8), Vector2(1.0, 15), Vector2(1.4, 15.4), Vector2(0.9, 15.5)], 10, pale * 0.42)
			var a := atan2(p.x, p.z - T[1][2])
			_box(m, _spin(p + Vector3(sin(a) * 2.75, 0.5, cos(a) * 2.75), a), Vector3(1.9, 1.9, 0.5), Color(1.0, 0.42, 0.08), [LIGHT, -1.0, -1.0, -1.0], -1.0)
			solids.post(p, 2.8, 5.0)
			solids.post(p + Vector3(0, 5, 0), 1.3, 10.4)
			_flame(1, p + Vector3(0, 16.2, 0), 1.7)
		2: # graves
			for q in 9:
				var o := p + Vector3((q % 3 - 1) * 2.0 + rng.randf_range(-0.3, 0.3), 0, (q / 3 - 1) * 2.0)
				graves.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.12, 0.12))), o))
				solids.post(o, 0.45, 1.5)
			_flame(2, p + Vector3(1.0, 1.4, 1.0), 1.5)
		_: # crystals, blue below and violet above
			for q in 6:
				var a := q * 1.05
				var h := rng.randf_range(2.6, 4.4) if q > 0 else 6.8
				var d := Vector3(sin(a), 0, cos(a)) * (1.3 if q > 0 else 0.0)
				crystals[i - 3].append(Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), 0.38 if q > 0 else 0.0).scaled(Vector3.ONE * h), p + d - Vector3(0, 0.3, 0)))
			solids.post(p, 1.5, 4.0)

func _keep() -> void:
	var o := Vector3(0, T[5][1], T[5][2] - 3.0)
	_tower(o + Vector3(0, 0, -4), 6.0, 46, 34, 12)
	for q in [[-8.6, -1.0, 3.2, 34.0, 24.0], [8.6, -1.0, 3.2, 38.0, 26.0], [-10.5, -9.0, 2.6, 26.0, 20.0], [10.5, -9.0, 2.6, 24.0, 20.0], [0.0, -12.0, 3.4, 40.0, 22.0]]:
		_tower(o + Vector3(q[0], 0, q[1]), q[2], q[3], q[4], 9)
	_chapel(o + Vector3(0, 0, 5), 0.0, 8.6, 14, 9)
	var m := _part(o)
	_box(m, Transform3D(Basis.IDENTITY, o + Vector3(0, 0, 9.6)), Vector3(3.6, 6.4, 0.2), Color(0.95, 0.10, 0.08), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	door = o + Vector3(0, 0, 10.4)
	for q in [-1.0, 1.0]: # the crown of horns, seen from everywhere
		var pts := []
		for i in 12:
			var u := i / 11.0
			pts.append(o + Vector3((5.0 + sin(u * 2.5) * 15.0) * q, 38.0 + u * 46.0, -4.0 + u * 3.0))
		stumps.append([pts, 2.4])
		_flame(5, o + Vector3(3.4 * q, 3.2, 10.6), 1.4)

## Rocks in the sky, tied to the castle by chains. Only a flier gets there.
func _isles() -> void:
	for q in ISLES:
		var p: Vector3 = q[0]
		var r: float = q[1]
		_use(q[2])
		var m := _part(p)
		var rock := Color(0.17, 0.14, 0.22).lerp(COL[q[2]], 0.05)
		for g in 6: # hanging spikes
			var a := g * 2.4
			var d := Vector3(sin(a), 0, cos(a)) * r * (0.0 if g == 0 else 0.50)
			var gr := r * (0.70 if g == 0 else rng.randf_range(0.40, 0.52))
			var gh := r * (1.9 if g == 0 else rng.randf_range(0.8, 1.3))
			_turn(m, p + d, [Vector2(0.02, -gh), Vector2(gr * 0.24, -gh * 0.8), Vector2(gr * 0.70, -gh * 0.34), Vector2(gr * 1.04, -gr * 0.25), Vector2(gr, 0), Vector2(0.02, 0.02)], 8, rock, Shapes.ROCK)
		solids.post(p - Vector3(0, r * 1.0, 0), r * 0.92, r * 1.0)
		_tower(p + Vector3(-r * 0.38, 0, -r * 0.3), r * 0.15, r * 0.9, r * 0.75, 8)
		_chapel(p + Vector3(r * 0.25, 0, -r * 0.2), 0.3, r * 0.32, r * 0.30, r * 0.42)
		_flame(q[2], p + Vector3(-r * 0.1, 1.2, r * 0.45), 1.2)
		var i: int = q[2]
		var a := atan2(p.x, p.z - T[i][2])
		var e := at(i, a, T[i][0] - 0.5, 4.0)
		var s := p + (e - p).normalized() * r * 0.8 - Vector3(0, 1.5, 0)
		var n := int(s.distance_to(e) / 2.7)
		for j in n:
			var u := (j + 0.5) / n
			var v := s.lerp(e, u) - Vector3(0, sin(u * PI) * s.distance_to(e) * 0.12, 0)
			links.append(Transform3D(Basis.looking_at((e - s).normalized()) * Basis(Vector3(0, 0, 1), PI / 2 * (j % 2)) * Basis.from_scale(Vector3(0.9, 1.0, 1.7)), v))

func _camp(i: int) -> void:
	for j in 40:
		if posts[i].size() >= [7, 6, 6, 5, 4, 2][i]:
			break
		var a := fposmod(j * 2.4 + 0.9, TAU) - PI
		var inner: float = T[i + 1][0] + 7.0 if i < 5 else 12.0
		var r := lerpf(inner, T[i][0] - 5.0, 0.5)
		var p := at(i, a, r)
		if i < 5:
			p.z = cos(a) * r + (T[i][2] + T[i + 1][2]) * 0.5
		if solids.blocked(p.x, p.y, p.z, 1.6) or (i < 5 and lords[i][0].distance_to(p) < lords[i][1] + 2.0):
			continue
		if posts[i].any(func(q): return q.distance_to(p) < 9.0):
			continue
		posts[i].append(p)

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	thorn.albedo_color = Color(0.10, 0.075, 0.085)
	thorn.roughness = 0.5
	mat.set_shader_parameter("mossy", Vector3(0.10, 0.07, 0.14))
	_mountain(noise)
	await get_tree().process_frame
	for k in hard:
		_commit(hard[k], mat, true)
		await get_tree().process_frame
	hard.clear()
	for q in stumps:
		_stem(q[0], q[1])
	_rings()
	_lava(noise)
	await get_tree().process_frame
	_small_things()
	_veils(noise)
	_hang_doors(Color(0.12, 0.09, 0.12, 0.0))
	_ash()
	_crown()

## Two great rings of iron and fire that turn over the keep.
var hoops: Array = []
func _crown() -> void:
	for i in 2:
		var m := Shapes.lists()
		var pts := []
		for k in 49:
			var a := TAU * k / 48
			pts.append(Vector3(sin(a), 0, cos(a)) * (30.0 + i * 11.0))
		Shapes.sweep(m, pts, [Vector2(2.2, 0.8)], Vector3.UP, Color(0.10, 0.07, 0.11), Shapes.PLAIN, 6, 3.0)
		Shapes.sweep(m, pts, [Vector2(0.5, 1.0)], Vector3.UP, Color(1.0, 0.24, 0.12), Shapes.LIGHT, 4, 3.0)
		for k in 12:
			var a := TAU * k / 12
			var u := Vector3(sin(a), 0, cos(a))
			Shapes.sweep(m, [u * (30.5 + i * 11.0), u * (33.5 + i * 11.0) + Vector3(0, 1.2, 0), u * (34.5 + i * 11.0) + Vector3(0, 4.6, 0)], [Vector2(1.5, 1.1), Vector2(1.0, 0.8), Vector2(0.05, 0.05)], Vector3.UP + u * 0.1, Color(0.12, 0.08, 0.13), Shapes.PLAIN, 4, 2.0)
		var n := _show(Shapes.mesh(m, mat), false)
		n.position = Vector3(0, T[5][1] + 62.0, T[5][2] - 6.0)
		hoops.append(n)

func _mountain(noise: Texture2D) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/rock.gdshader")
	m.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	m.set_shader_parameter("noise", noise)
	var fn := FastNoiseLite.new()
	fn.seed = 3
	fn.frequency = 0.045
	for i in 6:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)
		var R: float = T[i][0]
		var foot := 4.6 if i > 0 else 20.0
		var below: float = T[i - 1][1] if i > 0 else -10.0
		var hh: float = T[i][1] - below
		var seg := 90 if i < 3 else 64
		var c := Color(COL[i]).lerp(Color(0.6, 0.55, 0.62), 0.35)
		var rows := 10
		for k in rows:
			for j in seg + 1:
				var a := TAU * j / seg
				var b := TAU * (j % seg) / seg
				var u := Vector3(sin(b), 0, cos(b))
				var q := k / (rows - 1.0)
				var p := u * (R + foot * q) + Vector3(0, T[i][1] - hh * q, 0)
				if k > 0:
					var w := sin(q * PI) + 0.3 * q
					var n1 := absf(fn.get_noise_3d(p.x * 1.3, p.y * 0.35, p.z * 1.3 + i * 40.0))
					p += u * w * (2.6 - n1 * 11.0 + fn.get_noise_3d(p.x * 3.6, p.y * 1.5, p.z * 3.6) * 2.0) * (1.0 if i > 0 else 2.0)
				p.z += T[i][2]
				st.set_smooth_group(0)
				st.set_color(c)
				st.set_uv(Vector2(float(j) / seg * maxf(250.0, roundf(TAU * R / 250.0) * 250.0), p.y)) # the pattern closes on itself
				st.add_vertex(p)
		for k in rows - 1:
			for j in seg:
				var a := k * (seg + 1) + j
				for v in [a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1]:
					st.add_index(v)
		st.generate_normals()
		_add(st.commit())
		# the flat top
		var tp := SurfaceTool.new()
		tp.begin(Mesh.PRIMITIVE_TRIANGLES)
		tp.set_material(m)
		var hole: float = maxf(0.0, T[i + 1][0] - 4.0) if i < 5 else 0.0
		var hz: float = T[i + 1][2] if i < 5 else T[i][2]
		for j in seg + 1:
			var a := TAU * j / seg
			for q in [Vector3(sin(a) * hole, T[i][1], cos(a) * hole + hz), at(i, a, R + 0.2)]:
				tp.set_normal(Vector3.UP)
				tp.set_color(c)
				tp.set_uv(Vector2(q.x, q.z))
				tp.add_vertex(q)
		for j in seg:
			for v in [0, 2, 1, 1, 2, 3]:
				tp.add_index(j * 2 + v)
		_add(tp.commit())

func _add(me: Mesh, shade := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me
	if not shade:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _rings() -> void:
	for i in lords.size():
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * lords[i][1] * 2.0
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/world/arena.gdshader")
		m.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
		m.set_shader_parameter("hue", Vector3(COL[i].r, COL[i].g, COL[i].b))
		m.set_shader_parameter("size", lords[i][1])
		q.material = m
		_add(q, false).position = lords[i][0] + Vector3(0, 0.05, 0)

func _lava(noise: Texture2D) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2000, 2000)
	var lm := ShaderMaterial.new()
	lm.shader = load("res://shaders/world/lava.gdshader")
	lm.set_shader_parameter("noise", noise)
	lm.render_priority = -10
	pm.material = lm
	_add(pm, false).position.y = LAVA
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/world/fall.gdshader")
	fm.set_shader_parameter("noise", noise)
	for q in [[1, -0.36, 4.6], [1, 1.5, 6.0], [1, -1.7, 6.0], [0, 0.8, 7.0], [0, -0.75, 6.0], [0, 2.4, 7.0]]:
		var i: int = q[0]
		var a: float = q[1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(fm)
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var e := at(i, a, T[i][0])
		var bot: float = T[i - 1][1] if i > 0 else LAVA
		var foot := 4.6 if i > 0 else 20.0
		for r in 11:
			var u := r / 10.0
			var p := Vector3(e.x, lerpf(e.y - 1.0, bot + 0.2, pow(u, 1.5)), e.z) + out * (1.0 + (foot + (2.4 if i > 0 else 8.0)) * pow(u, 0.7))
			for sd in [-1.0, 1.0]:
				st.set_uv(Vector2(sd * 0.5 + 0.5, u * (e.y - bot) * 0.05))
				st.add_vertex(p + side * sd * q[2] * (0.4 + 0.25 * u))
		for r in 10:
			for v in [0, 1, 2, 1, 3, 2]:
				st.add_index(r * 2 + v)
		_add(st.commit(), false)

func _small_things() -> void:
	var fire := _start()
	for q in [[0.30, 0.0, 0.55], [0.18, 0.45, 0.55]]:
		var s := SphereMesh.new()
		s.radial_segments = 6
		s.rings = 2
		_prim(fire, s, Transform3D(Basis.from_scale(Vector3(q[0], q[2], q[0]) * 1.6), Vector3(0, q[1], 0)), Color(1, 1, 1, 1), 1.0)
	var fm := _end(fire)
	var quad := QuadMesh.new()
	for i in 6:
		var l := []
		var h := []
		for f in flames[i]:
			l.append([Transform3D(Basis.from_scale(Vector3.ONE * f[1]), f[0]), COL[i].lerp(Color(1.0, 0.85, 0.6), 0.35)])
			h.append(Transform3D(Basis.from_scale(Vector3.ONE * 6.5 * f[1]), f[0]))
		_ranged(_many(fm, l), 0.0, 420.0, false)
		_ranged(_many(quad, h, halo, Color(COL[i], 0.42)), 0.0, 420.0, false)
	for i in 5:
		var c: Array = [[Color(0.26, 0.04, 0.02), Color(0.94, 0.34, 0.07)], [Color(0.24, 0.015, 0.03), Color(0.86, 0.09, 0.08)], [Color(0.02, 0.18, 0.15), Color(0.36, 0.92, 0.62)], [Color(0.03, 0.08, 0.32), Color(0.34, 0.62, 1.0)], [Color(0.16, 0.03, 0.30), Color(0.78, 0.36, 1.0)]][i]
		_groves(woods[i], _leaf_material(Vector3(1, 1, 1), 0.32), 0, c[0], c[1], Color(0.12, 0.09, 0.12))
	var st := _start()
	_cube(st, Vector3(0, 0.75, 0), Vector3(0.95, 1.7, 0.28), Color(0.20, 0.27, 0.25, 0))
	_cube(st, Vector3(0, 0.1, 0.3), Vector3(1.2, 0.24, 1.0), Color(0.15, 0.20, 0.19, 0))
	if not graves.is_empty():
		_ranged(_many(_end(st), graves), 0.0, 230.0, false)
	for i in 2:
		if crystals[i].is_empty():
			continue
		var cm := StandardMaterial3D.new()
		cm.albedo_color = COL[i + 3].lerp(Color.WHITE, 0.25) * 0.7
		cm.roughness = 0.2
		cm.emission_enabled = true
		cm.emission = COL[i + 3]
		cm.emission_energy_multiplier = 0.45
		var kit := Kit.new()
		kit.lathe(cm, Transform3D.IDENTITY, [Vector2(0.11, 0), Vector2(0.14, 0.62), Vector2(0.01, 1.0)], 6)
		var holder := kit.commit(self, false)
		var mm := _many(holder.mesh, crystals[i])
		mm.material_override = cm
		_ranged(mm, 0.0, 420.0, false)
		holder.queue_free()
	var t := TorusMesh.new()
	t.inner_radius = 0.6
	t.outer_radius = 1.0
	t.rings = 7
	t.ring_segments = 3
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.07, 0.08)
	iron.roughness = 0.5
	var ch := _many(t, links)
	ch.material_override = iron
	_ranged(ch, 0.0, 420.0, false)

func _veils(noise: Texture2D) -> void:
	for i in range(1, 6):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/world/veil.gdshader")
		m.set_shader_parameter("noise", noise)
		m.set_shader_parameter("hue", Vector3(COL[i].r, COL[i].g, COL[i].b))
		m.set_shader_parameter("base", T[i][1])
		m.set_shader_parameter("tall", 15.0)
		var l := _lists()
		var p := at(i, gate_a(i), T[i][0] - 1.4)
		_quad(l, _spin(p, gate_a(i)) * Vector3(-5, 0, 0), _spin(p, gate_a(i)) * Vector3(-5, 7.4, 0), _spin(p, gate_a(i)) * Vector3(5, 7.4, 0), _spin(p, gate_a(i)) * Vector3(5, 0, 0), Color.WHITE, STONE)
		for j in 40: # and a curtain on the whole wall
			var a := TAU * j / 40
			var b := TAU * (j + 1) / 40
			_quad(l, at(i, a, T[i][0] - 0.6, 4.4), at(i, a, T[i][0] - 0.6, 15), at(i, b, T[i][0] - 0.6, 15), at(i, b, T[i][0] - 0.6, 4.4), Color.WHITE, STONE)
		var n := _commit(l, m, false)
		gates[i][1] = m
		gates[i][2] = n
		if i <= opened:
			gates[i][3] = 0.0
			n.visible = false

func _ash() -> void:
	ash.amount = 70
	ash.lifetime = 6.0
	ash.preprocess = 5.0
	ash.visibility_aabb = AABB(Vector3(-26, -12, -26), Vector3(52, 34, 52))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 5, 20)
	pm.gravity = Vector3(0.2, 0.30, 0.0)
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.9
	pm.spread = 180.0
	pm.scale_min = 0.4
	ash.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.13
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_texture = load("res://assets/world/glow.png")
	sm.albedo_color = Color(1.0, 0.45, 0.20)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = sm
	ash.draw_pass_1 = q
	add_child(ash)

# ---------------------------------------------------------------- living in it
func tick(dt: float) -> void:
	_t += dt
	for i in hoops.size():
		hoops[i].basis = Basis(Vector3(1, 0, 0.3).normalized(), [0.30, -0.24][i]) * Basis(Vector3.UP, _t * [0.10, -0.07][i])
	for i in range(1, gates.size()):
		var g: Array = gates[i]
		if i <= opened and g[3] > 0.0 and g[1]:
			g[3] = maxf(0.0, g[3] - dt / 2.4)
			g[1].set_shader_parameter("k", g[3])
			if g[3] <= 0.0:
				g[2].visible = false

func focus(p: Vector3, _v: Vector3) -> void:
	ash.global_position = p + Vector3(0, 2, 0)

func set_quality(level: int) -> void:
	super.set_quality(level)
	ash.visible = level > 0

func height(_x: float, _z: float) -> float:
	return LAVA

func hurts(p: Vector3) -> bool:
	return p.y < LAVA + 0.7

func bound(p: Vector3) -> Vector3:
	var v := Vector2(p.x, p.z).limit_length(REACH)
	return Vector3(v.x, p.y, v.y)

## One may fly up to the wall of the first closed floor, but not over it.
func top() -> float:
	return T[opened + 1][1] + 1.5 if opened < 5 else T[5][1] + 80.0

func floor_count() -> int:
	return 6

## Which floor a height belongs to.
func floor_of(y: float) -> int:
	for i in range(5, -1, -1):
		if y > T[i][1] - 1.0:
			return i
	return 0

## The lord of floor n - 1 has fallen: gate n opens. All gates below open too.
func open_floor(n: int) -> void:
	n = clampi(n, 0, 5)
	while opened < n:
		opened += 1
		solids.remove(gates[opened][0])

func boss_pos(n := -1) -> Vector3:
	n = opened if n < 0 else n
	return lords[n][0] if n < lords.size() else door + Vector3(0, 0, 3)

func camps(n := 0) -> Array:
	return posts[clampi(n, 0, 5)].duplicate()

## Floating rocks: good places for chests.
func isles() -> Array:
	return ISLES.map(func(q): return q[0] + Vector3(-q[1] * 0.1, 0, q[1] * 0.2))

func exits() -> Array:
	return [{"pos": GATE, "size": Vector3(5.0, 9.0, 1.6), "to": "metro"}, {"pos": door, "size": Vector3(3.6, 5.0, 1.6), "to": "throne"}] + doors

func chests() -> Array:
	return finds

func warps() -> Array:
	return stones

func reach() -> float:
	return REACH + 4.0

func chart_ground(p: Vector3) -> Color:
	return Color(0.30, 0.10, 0.06) if hurts(Vector3(p.x, LAVA, p.z)) else Color(0.16, 0.17, 0.22)

func spawn() -> Transform3D:
	return spawn_at(0)

## Just inside the gate of floor n, looking at the mountain. For going on where one stopped.
func spawn_at(n: int) -> Transform3D:
	if n <= 0:
		return Transform3D(Basis.IDENTITY, START)
	var a := gate_a(n)
	return Transform3D(Basis(Vector3.UP, a), at(n, a, T[n][0] - 5.0))
