extends RefCounted
## Everything one can bump into or stand on: upright boxes in a coarse grid. No physics engine, so bots can test it fast.
const CELL := 16.0
const REACH := 1.5 # boxes are also listed in cells this close, so one look-up is enough
const STEP := 0.6 # anything lower than this is a step, not a wall
const TALL := 1.8 # height of a person
var b := PackedFloat32Array() # x0 y0 z0 x1 y1 z1 of every box
var grid := {}

func clear() -> void:
	b.clear()
	grid.clear()

func count() -> int:
	return b.size() / 6

## A box by its middle and size.
func add(c: Vector3, s: Vector3) -> void:
	var id := b.size()
	var h := s * 0.5
	b.append_array(PackedFloat32Array([c.x - h.x, c.y - h.y, c.z - h.z, c.x + h.x, c.y + h.y, c.z + h.z]))
	for i in range(floori((c.x - h.x - REACH) / CELL), floori((c.x + h.x + REACH) / CELL) + 1):
		for j in range(floori((c.z - h.z - REACH) / CELL), floori((c.z + h.z + REACH) / CELL) + 1):
			var k := Vector2i(i, j)
			var l: PackedInt32Array = grid.get(k, PackedInt32Array())
			l.append(id)
			grid[k] = l

func _near(x: float, z: float) -> PackedInt32Array:
	return grid.get(Vector2i(floori(x / CELL), floori(z / CELL)), PackedInt32Array())

## The highest surface that feet at height y can stand on. ground = the bare earth there.
func floor_at(x: float, y: float, z: float, ground: float) -> float:
	var best := ground
	for i in _near(x, z):
		if x > b[i] - 0.2 and x < b[i + 3] + 0.2 and z > b[i + 2] - 0.2 and z < b[i + 5] + 0.2:
			var t := b[i + 4]
			if t <= y + STEP and t > best:
				best = t
	return best

func blocked(x: float, y: float, z: float, r: float) -> bool:
	for i in _near(x, z):
		if b[i + 4] <= y + STEP or b[i + 1] >= y + TALL:
			continue
		var dx := x - clampf(x, b[i], b[i + 3])
		var dz := z - clampf(z, b[i + 2], b[i + 5])
		if dx * dx + dz * dz < r * r:
			return true
	return false

## Moves a round body sideways until it touches nothing.
func push(p: Vector3, r: float) -> Vector3:
	for pass_no in 4:
		var hit := false
		for i in _near(p.x, p.z):
			if b[i + 4] <= p.y + STEP or b[i + 1] >= p.y + TALL:
				continue
			var cx := clampf(p.x, b[i], b[i + 3])
			var cz := clampf(p.z, b[i + 2], b[i + 5])
			var dx := p.x - cx
			var dz := p.z - cz
			var d2 := dx * dx + dz * dz
			if d2 >= r * r:
				continue
			hit = true
			if d2 > 0.000001:
				var d := sqrt(d2)
				p.x = cx + dx / d * (r + 0.001)
				p.z = cz + dz / d * (r + 0.001)
			else: # the middle is inside: leave by the nearest side
				var w := p.x - b[i]
				var e := b[i + 3] - p.x
				var n := p.z - b[i + 2]
				var s := b[i + 5] - p.z
				var m := minf(minf(w, e), minf(n, s))
				if m == w:
					p.x = b[i] - r - 0.001
				elif m == e:
					p.x = b[i + 3] + r + 0.001
				elif m == n:
					p.z = b[i + 2] - r - 0.001
				else:
					p.z = b[i + 5] + r + 0.001
		if not hit:
			break
	return p

## How far a straight line gets before it meets something, 0..1. For the camera and for shots.
func ray(a: Vector3, c: Vector3) -> float:
	var d := c - a
	var best := 1.0
	if c.y < 0.0 and a.y > 0.0:
		best = a.y / (a.y - c.y)
	var n := maxi(1, ceili(Vector2(d.x, d.z).length() / (CELL * 0.5)))
	var seen := {}
	for k in n + 1:
		var q := a + d * (float(k) / n)
		for i in _near(q.x, q.z):
			if seen.has(i):
				continue
			seen[i] = true
			var t0 := 0.0
			var t1 := best
			for ax in 3:
				var lo := b[i + ax]
				var hi := b[i + 3 + ax]
				if absf(d[ax]) < 0.00001:
					if a[ax] < lo or a[ax] > hi:
						t1 = -1.0
						break
				else:
					var u := (lo - a[ax]) / d[ax]
					var v := (hi - a[ax]) / d[ax]
					t0 = maxf(t0, minf(u, v))
					t1 = minf(t1, maxf(u, v))
			if t1 >= t0 and t0 < best:
				best = t0
	return best
