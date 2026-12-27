extends RefCounted
## Everything one can bump into or stand on: upright boxes (turned any way) and round posts in a coarse grid.
## No physics engine, so bots can test it at full speed.
const CELL := 16.0
const REACH := 1.5 # shapes are also listed in cells this close, so one look-up is enough
const STEP := 0.6 # anything lower than this is a step, not a wall
const TALL := 1.8 # height of a person
const W := 10 # numbers per shape: middle x z, half width depth, cos, sin, bottom, top, radius, roof ridge above the top
var b := PackedFloat32Array()
var grid := {}
var flat := true # the bare ground is y = 0; else the map answers for its own hills

func clear() -> void:
	b.clear()
	grid.clear()
	flat = true

func count() -> int:
	return b.size() / W

## A box by its middle and size, turned by yaw. ridge = height of a gable roof over it, running along its depth.
func add(c: Vector3, s: Vector3, yaw := 0.0, ridge := 0.0) -> int:
	var hx := s.x * 0.5
	var hz := s.z * 0.5
	var co := cos(yaw)
	var si := sin(yaw)
	return _put(PackedFloat32Array([c.x, c.z, hx, hz, co, si, c.y - s.y * 0.5, c.y + s.y * 0.5, 0.0, ridge]), absf(hx * co) + absf(hz * si), absf(hx * si) + absf(hz * co))

## A round post or tower standing on p.
func post(p: Vector3, r: float, h: float) -> int:
	return _put(PackedFloat32Array([p.x, p.z, 0.0, 0.0, 1.0, 0.0, p.y, p.y + h, r, 0.0]), r, r)

func _put(d: PackedFloat32Array, ex: float, ez: float) -> int:
	var id := b.size()
	b.append_array(d)
	for i in range(floori((d[0] - ex - REACH) / CELL), floori((d[0] + ex + REACH) / CELL) + 1):
		for j in range(floori((d[1] - ez - REACH) / CELL), floori((d[1] + ez + REACH) / CELL) + 1):
			var k := Vector2i(i, j)
			var l: PackedInt32Array = grid.get(k, PackedInt32Array())
			l.append(id)
			grid[k] = l
	return id

## Takes a shape away for good: a barrier that falls, a root that is cut.
func remove(id: int) -> void:
	b[id + 6] = -9999.0
	b[id + 7] = -9999.0
	b[id + 9] = 0.0

## Puts it back where it was: a break that opens a second time.
func put_back(id: int, bottom: float, top: float) -> void:
	b[id + 6] = bottom
	b[id + 7] = top

func _near(x: float, z: float) -> PackedInt32Array:
	return grid.get(Vector2i(floori(x / CELL), floori(z / CELL)), PackedInt32Array())

func _top(i: int, lx: float) -> float:
	return b[i + 7] + (b[i + 9] * maxf(0.0, 1.0 - absf(lx) / b[i + 2]) if b[i + 9] > 0.0 else 0.0)

## The highest surface that feet at height y can stand on. ground = the bare earth there.
func floor_at(x: float, y: float, z: float, ground: float) -> float:
	var best := ground
	for i in _near(x, z):
		var dx := x - b[i]
		var dz := z - b[i + 1]
		var lx := dx * b[i + 4] - dz * b[i + 5]
		var lz := dx * b[i + 5] + dz * b[i + 4]
		var r := b[i + 8]
		if r > 0.0:
			if dx * dx + dz * dz > (r + 0.15) * (r + 0.15):
				continue
		elif absf(lx) > b[i + 2] + 0.2 or absf(lz) > b[i + 3] + 0.2:
			continue
		var t := _top(i, lx)
		if t <= y + STEP and t > best:
			best = t
	return best

func blocked(x: float, y: float, z: float, r: float) -> bool:
	for i in _near(x, z):
		if b[i + 6] >= y + TALL:
			continue
		var dx := x - b[i]
		var dz := z - b[i + 1]
		var lx := dx * b[i + 4] - dz * b[i + 5]
		var lz := dx * b[i + 5] + dz * b[i + 4]
		var cx := clampf(lx, -b[i + 2], b[i + 2])
		if _top(i, cx) <= y + STEP:
			continue
		var ox := lx - cx
		var oz := lz - clampf(lz, -b[i + 3], b[i + 3])
		var m := r + b[i + 8]
		if ox * ox + oz * oz < m * m:
			return true
	return false

## Moves a round body sideways until it touches nothing.
func push(p: Vector3, r: float) -> Vector3:
	for pass_no in 5:
		var hit := false
		for i in _near(p.x, p.z):
			if b[i + 6] >= p.y + TALL:
				continue
			var co := b[i + 4]
			var si := b[i + 5]
			var dx := p.x - b[i]
			var dz := p.z - b[i + 1]
			var lx := dx * co - dz * si
			var lz := dx * si + dz * co
			var hx := b[i + 2]
			var hz := b[i + 3]
			var cx := clampf(lx, -hx, hx)
			if _top(i, cx) <= p.y + STEP:
				continue
			var cz := clampf(lz, -hz, hz)
			var ox := lx - cx
			var oz := lz - cz
			var m := r + b[i + 8]
			var d2 := ox * ox + oz * oz
			if d2 >= m * m:
				continue
			hit = true
			m += 0.001
			if d2 > 0.000001:
				var d := sqrt(d2)
				lx = cx + ox / d * m
				lz = cz + oz / d * m
			elif hx - absf(lx) < hz - absf(lz): # the middle is inside: leave by the nearest side
				lx = (hx + m) * (1.0 if lx >= 0.0 else -1.0)
			else:
				lz = (hz + m) * (1.0 if lz >= 0.0 else -1.0)
			p.x = b[i] + lx * co + lz * si
			p.z = b[i + 1] - lx * si + lz * co
		if not hit:
			break
	return p

## Is this point in the middle of something? Only for tests.
func inside(p: Vector3, skin := 0.02) -> bool:
	for i in _near(p.x, p.z):
		var dx := p.x - b[i]
		var dz := p.z - b[i + 1]
		if p.y < b[i + 6] + skin or p.y > b[i + 7] - skin:
			continue
		if b[i + 8] > 0.0:
			if Vector2(dx, dz).length() < b[i + 8] - skin:
				return true
		elif absf(dx * b[i + 4] - dz * b[i + 5]) < b[i + 2] - skin and absf(dx * b[i + 5] + dz * b[i + 4]) < b[i + 3] - skin:
			return true
	return false

## How far a straight line gets before it meets something, 0..1. For the camera and for shots.
func ray(a: Vector3, c: Vector3) -> float:
	var d := c - a
	var best := 1.0
	if flat and c.y < 0.0 and a.y > 0.0:
		best = a.y / (a.y - c.y)
	var n := maxi(1, ceili(Vector2(d.x, d.z).length() / (CELL * 0.5)))
	var seen := {}
	for k in n + 1:
		var q := a + d * (float(k) / n)
		for i in _near(q.x, q.z):
			if seen.has(i):
				continue
			seen[i] = true
			var t := _cross(i, a, d, best)
			if t < best:
				best = t
	return best

func _cross(i: int, a: Vector3, d: Vector3, best: float) -> float:
	var dx := a.x - b[i]
	var dz := a.z - b[i + 1]
	var t0 := 0.0
	var t1 := best
	var o := [dx * b[i + 4] - dz * b[i + 5], a.y, dx * b[i + 5] + dz * b[i + 4]]
	var v := [d.x * b[i + 4] - d.z * b[i + 5], d.y, d.x * b[i + 5] + d.z * b[i + 4]]
	var lo := [-b[i + 2], b[i + 6], -b[i + 3]]
	var hi := [b[i + 2], b[i + 7], b[i + 3]]
	var r := b[i + 8]
	if r > 0.0:
		var A: float = v[0] * v[0] + v[2] * v[2]
		var B: float = o[0] * v[0] + o[2] * v[2]
		var C: float = o[0] * o[0] + o[2] * o[2] - r * r
		if A < 0.0000001:
			if C > 0.0:
				return 2.0
		else:
			var D := B * B - A * C
			if D < 0.0:
				return 2.0
			D = sqrt(D)
			t0 = maxf(t0, (-B - D) / A)
			t1 = minf(t1, (-B + D) / A)
	for ax in ([1] if r > 0.0 else [0, 1, 2]):
		if absf(v[ax]) < 0.00001:
			if o[ax] < lo[ax] or o[ax] > hi[ax]:
				return 2.0
		else:
			var u: float = (lo[ax] - o[ax]) / v[ax]
			var w: float = (hi[ax] - o[ax]) / v[ax]
			t0 = maxf(t0, minf(u, w))
			t1 = minf(t1, maxf(u, w))
	return t0 if t1 >= t0 else 2.0
