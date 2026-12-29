extends RefCounted
## What is left of a house that a fight has torn open: walls with a hole in them, floors that hang in the air, a heap in the street.
## It is worked out from the measures of the house while the game runs on (in a thread), so any house of the city can fall.
## In here the front looks to +z, u runs along it, d goes into the house.
const Form = preload("res://scripts/world/form.gd")
const CONC := Color(0.42, 0.405, 0.38)
const DARK := Color(0.055, 0.05, 0.047)
const RUST := Color(0.17, 0.065, 0.035)

## s: x z n seg h col (the house as it was built), yaw (its front), at (u of the blow), stage 1 a hole, 2 it falls, tower (something stands on it), seed
## -> {shell, heap: lists, panels: [Transform3D], floors: [[y, u0, u1, d0]], deep, wide}
static func build(s: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = s.seed
	var m := Form.lists()
	var turned := absf(sin(s.yaw)) > 0.5
	var W: float = s.z if turned else s.x
	var D: float = s.x if turned else s.z
	var h: float = s.h
	var full: bool = s.stage == 2
	var deep := minf(3.3 if s.tower else (8.6 if full else 4.6), D * 2.0 - 2.4)
	var room_ := maxf(0.0, W - 5.6)
	var at := clampf(s.at, -room_, room_)
	var high := minf(5.4, h * 0.6)
	var rad := 5.0 if not s.tower else 4.6
	# how deep the house is gone at this place of the front; less than nothing = it stands
	var gone := func(u: float, y: float) -> float:
		if full:
			return minf((4.2 + y * 0.27 - absf(u - at)) * 1.25, deep)
		return minf((rad - Vector2(u - at, (y - high) * 0.92).length()) * 1.3, deep)
	var lo := func(u: float) -> float: # the round corners: how far the wall lies behind the front
		return D - D * pow(maxf(0.0, 1.0 - pow(minf(absf(u) / W, 1.0), s.n)), 1.0 / s.n)
	var stone: Color = s.col
	# ---- the walls: the outline as loft() makes it, so that every window stays where it was
	var line := []
	var run := 0.0
	var back_turn := Basis(Vector3.UP, -float(s.yaw))
	for j in int(s.seg) + 1:
		var a: float = TAU * j / s.seg
		if s.n > 3.0:
			a -= 0.13 * sin(a * 4.0)
		var e := Form._edge(a, s.x, s.z, s.n)
		var p := back_turn * Vector3(e.x, 0, e.y)
		if j > 0:
			run += p.distance_to(line[j - 1][0])
		line.append([p, run])
	var rows := [0.0, 4.72]
	var y := 6.8
	while y < h - 1.0:
		rows.append(y)
		y += 3.4
	rows.append(h)
	var panels := []
	for j in int(s.seg):
		var p0: Vector3 = line[j][0]
		var p1: Vector3 = line[j + 1][0]
		var r0: float = line[j][1]
		var r1: float = line[j + 1][1]
		if r1 - r0 < 0.01:
			continue
		if D - maxf(p0.z, p1.z) > deep + 0.5: # far from it: whole
			_wall(m, p0, p1, r0, r1, 0.0, h, stone, Form.HOUSE)
			_rim(m, p0, p1, h, r)
			continue
		var x := r0
		while x < r1 - 0.001:
			var nx := minf(r1, (floorf(x / 2.7 + 0.001) + 1.0) * 2.7)
			var a := p0.lerp(p1, (x - r0) / (r1 - r0))
			var b := p0.lerp(p1, (nx - r0) / (r1 - r0))
			var mid := (a + b) * 0.5
			var was := true
			for k in rows.size() - 1:
				var y0: float = rows[k]
				var y1: float = rows[k + 1]
				var loss: float = gone.call(mid.x, (y0 + y1) * 0.5) - (D - mid.z) + r.randf_range(-0.8, 0.8)
				var stands := loss <= 0.0
				if stands:
					_wall(m, a, b, x, nx, y0, y1, stone, Form.HOUSE)
					_wall(m, _in(b, D), _in(a, D), 0.0, nx - x, y0, y1, Color(0.30, 0.285, 0.26), Form.PLAIN)
				elif loss < 2.4: # a stump, or a piece that still hangs from above
					var part := r.randf_range(0.18, 0.6) * (y1 - y0)
					_wall(m, a, b, x, nx, y0, y0 + part, stone, Form.HOUSE)
					_wall(m, _in(b, D), _in(a, D), 0.0, nx - x, y0, y0 + part, Color(0.30, 0.285, 0.26), Form.PLAIN)
					for q in 3:
						chunk(m, r, a.lerp(b, r.randf()) * Vector3(0.985, 1, 0.985) + Vector3(0, y0 + part, 0), Vector3(0.75, 0.55, 0.45), stone * 0.9)
				if stands and absf(loss) < 2.6: # the torn rim
					for q in 3:
						var side := a if absf(a.x - at) < absf(b.x - at) else b
						chunk(m, r, side * Vector3(0.985, 1, 0.985) + Vector3(0, r.randf_range(y0, y1), 0), Vector3(0.6, 0.7, 0.42), stone * 0.92)
				if not stands and y0 > 0.0 and D - mid.z < 1.0 and panels.size() < 9:
					panels.append(Transform3D(Basis.IDENTITY, Vector3(mid.x, (y0 + y1) * 0.5, D - 0.1)))
				was = stands
			if was:
				_rim(m, a, b, h, r)
			x = nx
	# ---- the floors, strip by strip, each torn at another place
	var n := ceili(W * 2.0 / 1.5)
	var w := W * 2.0 / n
	var levels := []
	y = 4.7
	while y < h - 1.0:
		levels.append(y)
		y += 3.4
	levels.append(h + 0.25)
	var floors := []
	for k in levels.size():
		var top: bool = k == levels.size() - 1
		y = levels[k]
		var span := [INF, -INF, 0.0, 0]
		for i in n:
			var u := -W + (i + 0.5) * w
			var cut: float = gone.call(u, y) + r.randf_range(-0.9, 0.7)
			if cut <= 0.0 and not top:
				continue
			var d0 := maxf(lo.call(u), cut)
			var d1: float = (D * 2.0 - lo.call(u)) if top else deep + 0.7
			if cut > 0.3:
				span = [minf(span[0], u - w * 0.5), maxf(span[1], u + w * 0.5), span[2] + d0, span[3] + 1]
			if d1 - d0 < 0.3:
				continue
			Form.block(m, Transform3D(Basis.IDENTITY, Vector3(u, y - 0.34, D - (d0 + d1) * 0.5)), Vector3(w + 0.02, 0.34, d1 - d0), Color(0.23, 0.225, 0.215) if top else CONC, Form.PLAIN, true)
			if cut > 1.0 and r.randf() < 0.5: # a torn end that hangs on its irons
				var tip := r.randf_range(0.5, 1.15)
				var long := r.randf_range(0.9, 2.3)
				var o := Vector3(u, y - 0.2, D - d0)
				Form.block(m, Transform3D(Basis(Vector3.RIGHT, tip), o + Vector3(0, -sin(tip), cos(tip)) * long * 0.5 - Vector3(0, 0.1, 0)), Vector3(w * 0.8, 0.22, long), CONC * 0.88, Form.PLAIN, true)
				_iron(m, r, o + Vector3(r.randf_range(-0.4, 0.4), -sin(tip) * long, cos(tip) * long), Vector3(0, -0.8, 0.5))
			elif cut > 0.6:
				_iron(m, r, Vector3(u + r.randf_range(-0.5, 0.5), y - 0.2, D - d0), Vector3(0, -0.3, 0.9))
			if cut > 0.3 and r.randf() < 0.75: # what lies about on it
				chunk(m, r, Vector3(u, y + 0.12, D - minf(d0 + r.randf_range(0.2, 2.0), d1 - 0.3)), Vector3.ONE * r.randf_range(0.3, 0.9), [CONC * 0.7, stone * 0.8, DARK * 2.0][r.randi() % 3])
		if span[3] > 1:
			floors.append([y, span[0], span[1], span[2] / span[3]])
	# ---- the rooms behind: walls of other colours, black doors
	var foot := 0.0
	for k in levels.size():
		var head: float = levels[k] - 0.34
		var wide := 2.0 * W / 4.0
		for q in 4:
			var u0 := -W + 0.35 + q * (wide - 0.175)
			var u1 := u0 + wide - 0.175
			var paint: Color = [Color(0.36, 0.31, 0.21), Color(0.17, 0.26, 0.28), Color(0.37, 0.345, 0.30), Color(0.30, 0.165, 0.125)][r.randi() % 4]
			_wall(m, Vector3(u0, 0, D - deep - 0.6), Vector3(u1, 0, D - deep - 0.6), 0.0, u1 - u0, foot, head, paint, Form.PLAIN)
			if r.randf() < 0.6:
				var ux := lerpf(u0 + 0.8, u1 - 0.8, r.randf())
				_wall(m, Vector3(ux - 0.5, 0, D - deep - 0.55), Vector3(ux + 0.5, 0, D - deep - 0.55), 0.0, 1.0, foot, foot + 2.1, DARK, Form.PLAIN)
		foot = levels[k]
	for u: float in [-W + 0.9, at - 5.4, at + 5.4, W - 0.9]: # posts
		if absf(u) > W - 0.8:
			continue
		for d: float in [0.7, deep * 0.62]:
			var up := 0.0
			while up < h and gone.call(u, up) < d + 0.4:
				up += 1.7
			if up < 1.0:
				up = r.randf_range(0.8, 2.6)
			up = minf(up, h)
			Form.block(m, Transform3D(Basis.IDENTITY, Vector3(u, 0, D - d)), Vector3(0.55, up, 0.55), CONC * 0.85)
			if up < h - 0.5:
				for q in 3:
					_iron(m, r, Vector3(u + r.randf_range(-0.2, 0.2), up, D - d + r.randf_range(-0.2, 0.2)), Vector3(0, 0.9, 0))
	# ---- the heap: large pieces first, small ones on top and all round
	var g := Form.lists()
	var out := 5.0 if full else 2.6
	var peak := (3.0 if full else 0.9) * clampf(h / 14.0, 0.55, 1.1)
	for i in (150 if full else 60):
		var a := r.randf() * TAU
		var e := pow(r.randf(), 0.62)
		var big := i < (16 if full else 4)
		var sz := r.randf_range(0.9, 1.9) if big else r.randf_range(0.18, 0.75)
		var p := Vector3(at + sin(a) * e * (6.6 if full else 3.4), 0, D - 0.4 + cos(a) * e * out)
		p.y = peak * pow(1.0 - e, 1.15) * r.randf_range(0.6, 1.0) + sz * 0.12
		chunk(g, r, p, Vector3(sz, sz * 0.55, sz * 0.85), [CONC, CONC * 0.72, stone, stone * 1.12, Color(0.24, 0.215, 0.18)][r.randi() % 5])
	if full:
		for q in [[Vector3(at - 2.6, peak * 0.55, D + 1.0), Vector3(0.42, 0.4, 0.12), Vector3(2.8, 0.34, 3.8)], [Vector3(at + 3.0, peak * 0.5, D + 0.6), Vector3(0.52, -0.6, -0.16), Vector3(2.4, 0.34, 3.9)], [Vector3(at + 0.6, peak * 0.8, D - 2.2), Vector3(0.35, 1.3, 0.25), Vector3(3.4, 0.34, 2.6)]]:
			var xf := Transform3D(Basis.from_euler(q[1]), q[0])
			Form.block(g, xf, q[2], CONC * 1.05, Form.PLAIN, true)
			for k in 4:
				_iron(g, r, xf * Vector3((k - 1.5) * 0.6, 0.17, q[2].z * 0.5), xf.basis * Vector3(0, 0.1, 0.8))
		for i in 9:
			var b := Basis.from_euler(Vector3(r.randf_range(-0.6, 0.6), r.randf() * 3.0, r.randf_range(-0.5, 0.5)))
			Form.block(g, Transform3D(b, Vector3(at + r.randf_range(-5, 5), r.randf_range(0.3, peak), D + r.randf_range(-2.5, 3))), Vector3(r.randf_range(1.8, 4.0), 0.14, 0.14), RUST, Form.PLAIN, true)
	return {"shell": m, "heap": g, "panels": panels, "floors": floors, "deep": deep, "at": at, "W": W, "D": D, "peak": peak}

## A little further in than p.
static func _in(p: Vector3, _d: float) -> Vector3:
	var q := p - Vector3(p.x, 0, p.z).normalized() * 0.36
	return q

static func _wall(m: Array, a: Vector3, b: Vector3, r0: float, r1: float, y0: float, y1: float, col: Color, kind: float) -> void:
	var i: int = m[0].size()
	Form.quad(m, a + Vector3(0, y0, 0), a + Vector3(0, y1, 0), b + Vector3(0, y1, 0), b + Vector3(0, y0, 0), col, kind)
	for k in 4:
		m[4][i + k] = Vector2(r0 if k < 2 else r1, y0 if k == 0 or k == 3 else y1)

## The edge of the roof over one piece of wall.
static func _rim(m: Array, a: Vector3, b: Vector3, h: float, _r: RandomNumberGenerator) -> void:
	var o := (b - a).cross(Vector3.UP).normalized() * -0.55
	if o.dot(a + b) < 0.0:
		o = -o
	var c := Color(0.50, 0.495, 0.48)
	var lift := Vector3(0, h - 0.5, 0)
	var top := Vector3(0, h + 0.25, 0)
	Form.quad(m, a + lift, a + o + top, b + o + top, b + lift, c)
	Form.quad(m, a + o + top, a - o * 0.6 + top, b - o * 0.6 + top, b + o + top, c)

static func _iron(m: Array, r: RandomNumberGenerator, a: Vector3, way: Vector3) -> void:
	var mid := a + way * 0.5 + Vector3(r.randf_range(-0.2, 0.2), r.randf_range(-0.1, 0.1), r.randf_range(-0.2, 0.2))
	Form.sweep(m, [a, mid, mid + way * r.randf_range(0.2, 0.7) + Vector3(r.randf_range(-0.3, 0.3), -0.1, 0)], [Vector2(0.06, 0.06)], Vector3(0.3, 0, 1), RUST * 0.6, Form.PLAIN, 3, 2.0)

## A rough piece of stone: a box with every corner pushed about.
static func chunk(m: Array, r: RandomNumberGenerator, at: Vector3, s: Vector3, col: Color) -> void:
	var b := Basis.from_euler(Vector3(r.randf() * 3.0, r.randf() * 6.0, r.randf() * 3.0))
	var p := []
	for i in 8:
		var v := Vector3(-0.5 if i & 1 == 0 else 0.5, -0.5 if i & 2 == 0 else 0.5, -0.5 if i & 4 == 0 else 0.5)
		v += Vector3(r.randf_range(-0.22, 0.22), r.randf_range(-0.22, 0.22), r.randf_range(-0.22, 0.22))
		p.append(at + b * (v * s))
	for f in [[4, 6, 7, 5], [1, 3, 2, 0], [0, 2, 6, 4], [5, 7, 3, 1], [6, 2, 3, 7], [0, 4, 5, 1]]:
		Form.quad(m, p[f[0]], p[f[1]], p[f[2]], p[f[3]], col * r.randf_range(0.85, 1.12))

## One piece of a front with its window, middle at zero: what comes down.
static func panel(col: Color) -> Array:
	var m := Form.lists()
	var x := 1.35
	var y := 1.7
	_wall(m, Vector3(-x, 0, 0.17), Vector3(x, 0, 0.17), 0.0, 2.7, -y, y, col, Form.HOUSE)
	for k in range(m[4].size() - 4, m[4].size()):
		m[4][k].y += 6.8 + y
	Form.quad(m, Vector3(x, -y, -0.17), Vector3(x, y, -0.17), Vector3(-x, y, -0.17), Vector3(-x, -y, -0.17), CONC * 0.8)
	Form.quad(m, Vector3(-x, y, 0.17), Vector3(-x, y, -0.17), Vector3(x, y, -0.17), Vector3(x, y, 0.17), col)
	Form.quad(m, Vector3(-x, -y, -0.17), Vector3(-x, -y, 0.17), Vector3(x, -y, 0.17), Vector3(x, -y, -0.17), col)
	Form.quad(m, Vector3(-x, -y, -0.17), Vector3(-x, y, -0.17), Vector3(-x, y, 0.17), Vector3(-x, -y, 0.17), col)
	Form.quad(m, Vector3(x, -y, 0.17), Vector3(x, y, 0.17), Vector3(x, y, -0.17), Vector3(x, -y, -0.17), col)
	return m
