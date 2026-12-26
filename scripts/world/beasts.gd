extends RefCounted
## Beasts built from smooth shapes, looking along +Z, in metres. The same bodies wander alive and stand as giants of ice.
const Form = preload("res://scripts/world/form.gd")
const FUR := Color(0.62, 0.68, 0.78)
const DARK := Color(0.10, 0.13, 0.20)
const GLOW := Color(0.45, 0.85, 1.0)

static var fine := true # giants get every facet, the small ones that wander get by with fewer

## A round limb or trunk through points; sizes are widths, or [width, depth].
static func _tube(m: Array, pts: Array, sizes: Array, c: Color, seg := 8, face := Vector3(0, 1, 0.05)) -> void:
	var s := []
	for q in sizes:
		s.append(q if q is Vector2 else Vector2(q, q))
	pts = pts.duplicate()
	for end in [0, 1]: # round off what would be left open
		var w: Vector2 = s[0] if end == 0 else s[s.size() - 1]
		if minf(w.x, w.y) < (0.05 if fine else 0.20):
			continue
		var p: Vector3 = pts[0] if end == 0 else pts[pts.size() - 1]
		var u: Vector3 = (p - (pts[1] if end == 0 else pts[pts.size() - 2])).normalized() * minf(w.x, w.y)
		for q in ([[0.22, 0.72], [0.34, 0.01]] if fine else [[0.26, 0.01]]):
			if end == 0:
				pts.insert(0, p + u * q[0])
				s.insert(0, w * q[1])
			else:
				pts.append(p + u * q[0])
				s.append(w * q[1])
	var at: int = m[0].size()
	Form.sweep(m, pts, s, face, c, c.a if c.a < 1.0 else Form.PLAIN, seg if fine else clampi(seg - 3, 3, 8), 2.0)
	for i in range(at, m[3].size()):
		m[3][i] = Vector2.ZERO

static func _light(m: Array, pts: Array, sizes: Array, c := GLOW, seg := 5) -> void:
	var at: int = m[0].size()
	_tube(m, pts, sizes, c, seg, Vector3(1, 0.1, 0.05))
	for i in range(at, m[2].size()):
		m[2][i] = Color(c.r, c.g, c.b, 1.0)

static func _ball(m: Array, p: Vector3, r: Vector3, c: Color, seg := 10) -> void:
	var rows := []
	var n := 5 if fine else (3 if maxf(r.x, r.y) < 0.12 else 4)
	for i in n + 1:
		var a := PI * i / n
		rows.append([p.y - cos(a) * r.y, maxf(0.004, sin(a) * r.x), maxf(0.004, sin(a) * r.z), 2.0, 0.0, p.x, p.z])
	var at: int = m[0].size()
	Form.loft(m, Transform3D.IDENTITY, rows, seg if fine else (4 if maxf(r.x, r.y) < 0.12 else maxi(6, seg - 3)), c, Form.PLAIN, false)
	for i in range(at, m[3].size()):
		m[3][i] = Vector2.ZERO

## A leg that knows how to walk. phase = 0..1, its turn in the step.
static func _leg(m: Array, hip: Vector3, foot: Vector3, w0: float, w1: float, phase: float, c: Color, hoof := DARK, knee := 0.0) -> void:
	var at: int = m[0].size()
	var mid := hip.lerp(foot, 0.52) + Vector3(0, 0, knee)
	_tube(m, [hip, mid, foot + Vector3(0, w1 * 0.4, 0)], [w0, lerpf(w0, w1, 0.62), w1], c, 6, Vector3(0, 0.05, 1))
	if fine or w1 > 0.2:
		_tube(m, [foot + Vector3(0, w1 * 0.5, 0), foot], [w1 * 1.06, w1 * 1.2], hoof, 6, Vector3(0, 0.05, 1))
	for i in range(at, m[3].size()):
		m[3][i] = Vector2(phase, maxf(0.0, hip.y - 0.1 * w0 - m[0][i].y))

static func _eyes(m: Array, p: Vector3, x: float, r: float, c := DARK) -> void:
	for q in [-1.0, 1.0]:
		var at: int = m[0].size()
		_ball(m, Vector3(x * q, p.y, p.z), Vector3.ONE * r, c, 6)
		if c == GLOW:
			for i in range(at, m[2].size()):
				m[2][i] = Color(c.r, c.g, c.b, 1.0)

static func mammoth(eye := GLOW) -> Array:
	var m := Form.lists()
	var c := Color(0.085, 0.105, 0.155)
	var d := Color(0.050, 0.062, 0.100)
	_tube(m, [Vector3(0, 2.05, -2.0), Vector3(0, 2.25, -1.5), Vector3(0, 2.45, -0.5), Vector3(0, 2.75, 0.6), Vector3(0, 2.85, 1.3), Vector3(0, 2.75, 1.7)], [0.7, Vector2(1.6, 1.7), Vector2(1.95, 2.1), Vector2(2.0, 2.35), Vector2(1.6, 1.8), 0.9], c, 12)
	for q in 9: # shaggy skirts
		var z := -1.5 + q * 0.33
		for s in [-1.0, 1.0]:
			_tube(m, [Vector3(0.82 * s, 2.1, z), Vector3(0.98 * s, 1.6, z), Vector3(0.90 * s, 1.0 + 0.12 * (q % 3), z)], [Vector2(0.60, 0.5), Vector2(0.62, 0.34), Vector2(0.16, 0.06)], d, 5, Vector3(1, 0, 0.1))
	_ball(m, Vector3(0, 3.25, 2.05), Vector3(0.72, 0.85, 0.75), c, 12)
	_ball(m, Vector3(0, 3.95, 1.85), Vector3(0.45, 0.42, 0.45), d, 10)
	_tube(m, [Vector3(0, 3.0, 2.6), Vector3(0, 2.3, 3.0), Vector3(0, 1.5, 3.05), Vector3(0, 0.9, 3.15), Vector3(0, 0.75, 3.5)], [0.62, 0.48, 0.36, 0.28, 0.20], c, 8, Vector3(0, 0.1, 1))
	for s in [-1.0, 1.0]:
		_tube(m, [Vector3(0.42 * s, 2.7, 2.5), Vector3(0.72 * s, 1.9, 3.1), Vector3(0.95 * s, 1.5, 3.9), Vector3(0.80 * s, 1.8, 4.6), Vector3(0.45 * s, 2.4, 4.8)], [0.30, 0.28, 0.23, 0.16, 0.03], Color(0.80, 0.90, 1.0), 7, Vector3(1, 0.1, 0.1))
		_tube(m, [Vector3(0.62 * s, 3.5, 1.9), Vector3(1.05 * s, 3.2, 1.7), Vector3(1.12 * s, 2.6, 1.65)], [Vector2(0.5, 0.10), Vector2(0.75, 0.12), Vector2(0.25, 0.06)], d, 6, Vector3(1, 0.2, 0.3))
		_leg(m, Vector3(0.80 * s, 2.0, 0.95), Vector3(0.86 * s, 0, 1.0), 0.80, 0.56, 0.0 if s > 0 else 0.5, c)
		_leg(m, Vector3(0.78 * s, 1.9, -1.35), Vector3(0.86 * s, 0, -1.4), 0.86, 0.56, 0.5 if s > 0 else 0.0, c)
	if not fine: # those that live wear a coat
		for i in m[4].size():
			m[4][i] = Vector2.ZERO
		_fur(m, 0, 200, 0.62, 0.24, 5, 0.9, 1.7)
	_crest(m, [Vector3(0, 3.70, 0.95), Vector3(0, 3.72, 0.35), Vector3(0, 3.48, -0.25), Vector3(0, 3.20, -0.85), Vector3(0, 2.95, -1.4)], 0.95)
	_tube(m, [Vector3(0, 2.4, -2.0), Vector3(0, 1.7, -2.35), Vector3(0, 1.1, -2.3)], [0.18, 0.12, 0.20], d, 5, Vector3(0, 0.1, 1))
	_eyes(m, Vector3(0, 3.25, 2.62), 0.46, 0.09, eye)
	return m

## Locks of fur on whatever the lists hold from "at" on: n of them, as long as l, combed down and back.
static func _fur(m: Array, at: int, n: int, l: float, w: float, seed_: int, low := -99.0, tip := 1.35) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var tri: PackedInt32Array = PackedInt32Array(m[5]).slice(at)
	var sum := PackedFloat32Array()
	var all := 0.0
	for i in range(0, tri.size(), 3):
		var c: Color = m[2][tri[i]]
		var a: Vector3 = m[0][tri[i]]
		all += 0.0 if c.a > 0.9 or a.y < low else (m[0][tri[i + 1]] - a).cross(m[0][tri[i + 2]] - a).length()
		sum.append(all)
	for i in n:
		var k := mini(sum.bsearch(r.randf() * all), sum.size() - 1) * 3
		var u := r.randf()
		var v := r.randf() * (1.0 - u)
		var p: Vector3 = m[0][tri[k]] * (1.0 - u - v) + m[0][tri[k + 1]] * u + m[0][tri[k + 2]] * v
		var out: Vector3 = (m[1][tri[k]] as Vector3).normalized()
		var fall := (out * 0.42 + Vector3(r.randf_range(-0.18, 0.18), -1.0, -0.30 + r.randf_range(-0.2, 0.2)))
		fall = (fall - out * minf(fall.dot(out) - 0.25, 0.0)).normalized()
		var side := fall.cross(out).normalized() * w * r.randf_range(0.7, 1.3)
		var c: Color = m[2][tri[k]] * r.randf_range(0.80, 1.18)
		var long := l * r.randf_range(0.6, 1.25)
		var o: int = m[0].size()
		var mid := p + fall * long * 0.55 + out * w * 0.7
		var end := p + (fall + Vector3(0, -0.35, 0)).normalized() * long + out * w * 0.2
		for q in [[p + side * 0.5, 0.0, 0.92], [p - side * 0.5, 0.0, 0.92], [mid + side * 0.42, 0.45, 1.05], [mid - side * 0.42, 0.45, 1.05], [end, 1.0, tip]]:
			m[0].append(q[0])
			m[1].append((out + Vector3(0, 0.25, 0)).normalized())
			m[2].append(Color(c.r * q[2], c.g * q[2], c.b * q[2], Form.PLAIN))
			m[3].append(Vector2.ZERO)
			m[4].append(Vector2(q[1] * long, 0))
		_outward(m, o, out)

## The coat of the old one is a mesh of its own: it needs no shadow.
static var coat: Array = []

## The oldest of them all. Snow has lain on its back so long that a glacier grew there. Four tusks, a coat to the knees.
static func titan() -> Array:
	var m := Form.lists()
	var c := Color(0.47, 0.60, 0.72)
	var d := Color(0.24, 0.35, 0.48)
	var dark := Color(0.115, 0.145, 0.205)
	_tube(m, [Vector3(0, 1.75, -2.25), Vector3(0, 2.0, -1.75), Vector3(0, 2.25, -0.7), Vector3(0, 2.85, 0.55), Vector3(0, 3.05, 1.25), Vector3(0, 2.75, 1.85)], [0.8, Vector2(1.75, 1.75), Vector2(2.15, 2.15), Vector2(2.50, 2.70), Vector2(2.15, 2.35), 1.1], c, 16)
	for s in [-1.0, 1.0]:
		_ball(m, Vector3(0.95 * s, 2.55, 0.95), Vector3(0.62, 0.95, 0.75), c, 12)
		_ball(m, Vector3(0.80 * s, 1.95, -1.35), Vector3(0.55, 0.80, 0.70), c, 12)
		_leg(m, Vector3(0.98 * s, 2.2, 0.98), Vector3(1.05 * s, 0, 1.08), 1.05, 0.66, 0.0, d, dark, 0.05)
		_leg(m, Vector3(0.84 * s, 1.9, -1.35), Vector3(0.95 * s, 0, -1.42), 1.0, 0.62, 0.0, d, dark, -0.10)
	# a low, heavy head
	_tube(m, [Vector3(0, 2.95, 1.45), Vector3(0, 2.90, 2.10), Vector3(0, 2.62, 2.75)], [Vector2(1.5, 1.6), Vector2(1.30, 1.45), 0.70], c, 14)
	_ball(m, Vector3(0, 3.55, 2.02), Vector3(0.52, 0.46, 0.50), d, 12)
	var hair: int = m[5].size()
	var nose := _bow([Vector3(0, 2.80, 2.70), Vector3(0, 2.25, 3.12), Vector3(0, 1.50, 3.20), Vector3(0, 0.85, 3.12), Vector3(0, 0.48, 3.30), Vector3(0.10, 0.42, 3.62)], [0.74, 0.56, 0.42, 0.32, 0.24, 0.12])
	for i in nose[1].size(): # folds of old skin
		nose[1][i] *= 1.06 if i % 2 else 0.94
	_tube(m, nose[0], nose[1], dark * 1.5, 11, Vector3(0, 0.1, 1))
	_ball(m, Vector3(0, 2.98, 2.62), Vector3(0.46, 0.44, 0.28), dark * 1.5, 12) # the dark mask
	for s in [-1.0, 1.0]:
		_ball(m, Vector3(0.36 * s, 2.99, 2.68), Vector3(0.17, 0.10, 0.12), dark * 0.6, 9)
		_light(m, [Vector3(0.265 * s, 2.955, 2.80), Vector3(0.35 * s, 2.985, 2.808), Vector3(0.435 * s, 3.02, 2.765)], [0.012, Vector2(0.062, 0.05), 0.010], Color(0.55, 0.98, 1.0), 6)
		_tube(m, [Vector3(0.10 * s, 2.98, 2.90), Vector3(0.24 * s, 3.05, 2.90), Vector3(0.44 * s, 3.15, 2.79), Vector3(0.66 * s, 3.18, 2.48)], [0.07, Vector2(0.15, 0.17), Vector2(0.17, 0.16), 0.05], d * 0.8, 7, Vector3(0, 0.1, 1))
		_tube(m, [Vector3(0.66 * s, 3.35, 1.95), Vector3(1.10 * s, 3.05, 1.80), Vector3(1.22 * s, 2.40, 1.78)], [Vector2(0.5, 0.12), Vector2(0.80, 0.14), Vector2(0.25, 0.06)], d, 7, Vector3(1, 0.2, 0.3))
		# great tusks, and small ones that point forward
		var t := _bow([Vector3(0.46 * s, 2.50, 2.72), Vector3(0.92 * s, 1.70, 3.25), Vector3(1.30 * s, 1.18, 4.05), Vector3(1.18 * s, 1.25, 4.95), Vector3(0.68 * s, 1.85, 5.45), Vector3(0.30 * s, 2.50, 5.50)], [0.36, 0.36, 0.31, 0.24, 0.15, 0.02])
		_tube(m, t[0], t[1], Color(0.34, 0.60, 0.76), 9, Vector3(1, 0.1, 0.1))
		t = _bow([Vector3(0.30 * s, 2.32, 2.90), Vector3(0.50 * s, 1.95, 3.35), Vector3(0.58 * s, 1.88, 3.85), Vector3(0.52 * s, 2.08, 4.25)], [0.20, 0.18, 0.12, 0.01], 3)
		_tube(m, t[0], t[1], Color(0.34, 0.60, 0.76), 7, Vector3(1, 0.1, 0.1))
		for i in 7: # icicles on the tusks
			var u := (i + 1) / 8.0
			var p := Vector3(0.86 * s, 1.70, 3.25).lerp(Vector3(1.14 * s, 1.16, 4.85), u) + Vector3(0, -0.22 * sin(u * PI) - 0.10, 0)
			_tube(m, [p, p - Vector3(0, 0.20 + 0.30 * absf(sin(i * 2.1)), 0)], [0.075, 0.004], Color(0.55, 0.82, 0.95), 4, Vector3(0, 0.1, 1))
	for i in range(m[4].size()):
		m[4][i] = Vector2.ZERO
	var skin: int = m[5].size()
	_tube(m, [Vector3(0, 2.0, -2.2), Vector3(0, 1.4, -2.6), Vector3(0, 0.8, -2.55)], [0.26, 0.16, 0.26], d, 6, Vector3(0, 0.1, 1))
	for i in range(m[4].size()):
		m[4][i] = Vector2.ZERO
	# the coat: only on what lies before the face in the lists
	var body := [m[0], m[1], m[2], m[3], m[4], m[5].slice(0, hair)]
	var had: int = body[5].size()
	_fur(body, 0, 3000, 0.60, 0.150, 4, 0.75)
	var skin_end: int = m[5].size()
	m[5].append_array(body[5].slice(had))
	for q in [1.0, -1.0]: # a skirt along the belly and a beard
		for i in 60:
			var z := lerpf(-1.9, 1.7, i / 59.0)
			var x: float = q * (1.02 + 0.16 * sin(z * 1.3 + 0.8))
			var p := Vector3(x, 1.55 + 0.32 * smoothstep(-1.0, 1.2, z), z)
			var h := 0.85 + 0.35 * absf(sin(i * 1.9))
			_lock(m, p, p + Vector3(q * 0.10, -h, -0.10), Vector3(0, 0, 0.20), Vector3(q, 0.2, 0), c.lerp(d, 0.5 * absf(sin(i * 2.7))), h)
	for i in 26:
		var a := lerpf(-1.25, 1.25, i / 25.0)
		var p := Vector3(sin(a) * 0.62, 2.35 - 0.10 * cos(a), 2.05 + cos(a) * 0.55)
		var h := 0.75 + 0.45 * cos(a) + 0.18 * sin(i * 2.3)
		_lock(m, p, p + Vector3(sin(a) * 0.12, -h, -0.05), Vector3(cos(a), 0, -sin(a)) * 0.17, Vector3(sin(a), 0.1, cos(a)), c.lerp(d, 0.4 * float(i % 3)), h)
	for i in 34: # a fringe over the brow
		var a := lerpf(-1.35, 1.35, i / 33.0)
		var p := Vector3(sin(a) * 0.56, 3.66 - 0.16 * absf(sin(a)), 2.18 + cos(a) * 0.42)
		var h := 0.50 + 0.20 * absf(sin(i * 2.3)) + 0.25 * absf(sin(a))
		_lock(m, p, p + Vector3(sin(a) * 0.20, -h, 0.20 * cos(a)), Vector3(cos(a), 0, -sin(a)) * 0.15, Vector3(sin(a), 0.3, cos(a)), c.lerp(d, 0.35 * float(i % 3)), h)
	coat = [m[0], m[1], m[2], m[3], m[4], m[5].slice(skin_end)]
	m = [m[0].duplicate(), m[1].duplicate(), m[2].duplicate(), m[3].duplicate(), m[4].duplicate(), m[5].slice(0, skin_end)]
	# the glacier: spires that lean back, tall over the shoulders, and light under them
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 46:
		var u := pow(i / 45.0, 0.9)
		var z := lerpf(1.10, -1.95, u)
		var x := r.randf_range(-1.0, 1.0) * lerpf(0.95, 0.60, u)
		var top := lerpf(4.10, 2.75, smoothstep(0.05, 0.85, u)) - 0.42 * x * x - 0.30
		var h := (0.60 + 2.90 * exp(-pow((u - 0.26) / 0.24, 2.0))) * r.randf_range(0.55, 1.15) * (1.0 - 0.42 * absf(x))
		var lean := Vector3(x * 0.62, 1.0, -0.50 - 0.35 * u).normalized()
		var p := Vector3(x, top, z)
		var side := lean.cross(Vector3(0, 0, 1)).normalized()
		var bend := Vector3(-x * 0.10, 0.12, 0.10) * h
		var k := Color(0.30, 0.66, 0.84).lerp(Color(0.13, 0.42, 0.66), r.randf())
		_ice(m, [p, p + lean * h * 0.40 + bend * 0.3, p + lean * h * 0.78 + bend, p + lean * h + bend * 1.8], [h * 0.15 + 0.12, h * 0.15 + 0.07, h * 0.085, 0.004], side, k)
	for i in 5:
		_light(m, [Vector3(0.18 * (i - 2), 3.75, 0.95 - 0.35 * absf(i - 2.0)), Vector3(0.22 * (i - 2), 4.35, 0.62 - 0.35 * absf(i - 2.0))], [0.16, 0.01], Color(0.55, 0.95, 1.0), 5)
	return m

static func _lock(m: Array, p: Vector3, e: Vector3, side: Vector3, out: Vector3, c: Color, h: float) -> void:
	var o: int = m[0].size()
	for q in [[p + side * 0.5, 0.0, 0.85], [p - side * 0.5, 0.0, 0.85], [p.lerp(e, 0.55) + side * 0.45 + out * 0.05, 0.4, 1.0], [p.lerp(e, 0.55) - side * 0.45 + out * 0.05, 0.4, 1.0], [e, 1.0, 1.3]]:
		m[0].append(q[0])
		m[1].append(out.normalized())
		m[2].append(Color(c.r * q[2], c.g * q[2], c.b * q[2], Form.PLAIN))
		m[3].append(Vector2.ZERO)
		m[4].append(Vector2(q[1] * h, 0))
	_outward(m, o, out)

static func _outward(m: Array, o: int, out: Vector3) -> void: # the three faces of a lock, seen from outside
	for t in [[0, 2, 1], [1, 2, 3], [2, 4, 3]]:
		var f: Vector3 = (m[0][o + t[1]] - m[0][o + t[0]]).cross(m[0][o + t[2]] - m[0][o + t[0]])
		m[5].append(o + t[0])
		m[5].append(o + (t[2] if f.dot(out) > 0.0 else t[1]))
		m[5].append(o + (t[1] if f.dot(out) > 0.0 else t[2]))

## A smooth line through the points, with its widths.
static func _bow(pts: Array, w: Array, n := 4) -> Array:
	var p := []
	var s := []
	for i in pts.size() - 1:
		for k in n:
			var u := float(k) / n
			p.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], u))
			s.append(lerpf(w[i], w[i + 1], u))
	return [p + [pts[pts.size() - 1]], s + [w[w.size() - 1]]]

## A spire with flat faces.
static func _ice(m: Array, pts: Array, w: Array, side: Vector3, c: Color, n := 5) -> void:
	for i in pts.size() - 1:
		var u: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var a := (side - u * side.dot(u)).normalized()
		var b := u.cross(a)
		for j in n:
			var q := []
			for t in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var an: float = TAU * t[1] / n
				q.append(pts[t[0]] + (a * cos(an) + b * sin(an)) * w[t[0]])
			var f: Vector3 = (q[2] - q[0]).cross(q[3] - q[1]).normalized()
			if f.dot(q[0] + q[1] + q[2] + q[3] - (pts[i] + pts[i + 1]) * 2.0) < 0.0:
				f = -f
			var o: int = m[0].size()
			var k := 0.72 + 0.40 * absf(f.dot(Vector3(0.5, 0.6, 0.62))) + 0.25 * i / pts.size()
			for v in q:
				m[0].append(v)
				m[1].append(f)
				m[2].append(Color(c.r * k, c.g * k, c.b * k, Form.ICE))
				m[3].append(Vector2.ZERO)
				m[4].append(Vector2.ZERO)
			var turn: bool = (q[1] - q[0]).cross(q[2] - q[0]).dot(f) > 0.0
			for t in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
				m[5].append(o + t)

static func stag(eye := GLOW) -> Array:
	var m := Form.lists()
	var c := Color(0.15, 0.20, 0.30)
	_tube(m, [Vector3(0, 1.32, -0.95), Vector3(0, 1.36, -0.65), Vector3(0, 1.30, 0.0), Vector3(0, 1.36, 0.5), Vector3(0, 1.45, 0.80)], [0.18, Vector2(0.52, 0.60), Vector2(0.48, 0.56), Vector2(0.52, 0.72), 0.34], c, 10)
	_tube(m, [Vector3(0, 1.45, 0.62), Vector3(0, 1.85, 0.92), Vector3(0, 2.25, 1.05)], [Vector2(0.36, 0.50), Vector2(0.27, 0.36), 0.24], c, 8, Vector3(0, 0.3, 1))
	_ball(m, Vector3(0, 1.62, 0.92), Vector3(0.20, 0.34, 0.20), Color(0.84, 0.90, 0.97), 8) # a mane of rime
	_tube(m, [Vector3(0, 2.34, 0.92), Vector3(0, 2.32, 1.15), Vector3(0, 2.22, 1.42), Vector3(0, 2.18, 1.56)], [0.20, Vector2(0.27, 0.28), Vector2(0.17, 0.18), 0.10], c, 8)
	for s in [-1.0, 1.0]:
		_leg(m, Vector3(0.17 * s, 1.25, 0.55), Vector3(0.17 * s, 0, 0.58), 0.22, 0.09, 0.0 if s > 0 else 0.5, c, DARK, 0.03)
		_leg(m, Vector3(0.18 * s, 1.28, -0.68), Vector3(0.18 * s, 0, -0.75), 0.30, 0.09, 0.5 if s > 0 else 0.0, c, DARK, -0.12)
		_tube(m, [Vector3(0.10 * s, 2.40, 1.0), Vector3(0.30 * s, 2.50, 0.92)], [Vector2(0.12, 0.08), 0.02], c, 5)
		var a := [Vector3(0.07 * s, 2.42, 1.05), Vector3(0.30 * s, 2.80, 0.85), Vector3(0.62 * s, 3.15, 0.75), Vector3(0.60 * s, 3.65, 0.90)]
		_light(m, a, [0.085, 0.075, 0.06, 0.015])
		for q in [[1, Vector3(0.22 * s, 3.05, 1.25)], [1, Vector3(0.62 * s, 2.86, 1.15)], [2, Vector3(1.00 * s, 3.45, 0.70)], [2, Vector3(0.40 * s, 3.50, 0.60)]]:
			_light(m, [a[q[0]], (a[q[0]] as Vector3).lerp(q[1], 0.6) + Vector3(0.05 * s, 0, 0), q[1]], [0.06, 0.045, 0.012])
	if not fine:
		_fur(m, 0, 60, 0.28, 0.13, 6, 1.0, 1.7)
	_crest(m, [Vector3(0, 1.62, 0.25), Vector3(0, 1.58, -0.05), Vector3(0, 1.58, -0.35)], 0.30)
	_tube(m, [Vector3(0, 1.45, -0.95), Vector3(0, 1.35, -1.15)], [0.14, 0.04], Color(0.88, 0.93, 0.98), 5)
	_eyes(m, Vector3(0, 2.36, 1.20), 0.125, 0.03, eye)
	return m

static func bear(eye := GLOW) -> Array:
	var m := Form.lists()
	var c := Color(0.48, 0.66, 0.90)
	_tube(m, [Vector3(0, 1.0, -1.25), Vector3(0, 1.15, -0.85), Vector3(0, 1.15, 0.0), Vector3(0, 1.25, 0.70), Vector3(0, 1.22, 1.15)], [0.4, Vector2(1.10, 1.15), Vector2(1.12, 1.05), Vector2(0.98, 1.10), 0.62], c, 11)
	_tube(m, [Vector3(0, 1.25, 1.0), Vector3(0, 1.32, 1.45), Vector3(0, 1.30, 1.75), Vector3(0, 1.20, 2.10), Vector3(0, 1.17, 2.22)], [0.66, Vector2(0.60, 0.56), Vector2(0.44, 0.42), Vector2(0.26, 0.26), 0.14], c, 9)
	_ball(m, Vector3(0, 1.24, 2.23), Vector3(0.09, 0.07, 0.06), DARK, 6)
	for s in [-1.0, 1.0]:
		_ball(m, Vector3(0.22 * s, 1.60, 1.42), Vector3(0.10, 0.11, 0.06), c * 0.9, 6)
		_leg(m, Vector3(0.36 * s, 1.0, 0.80), Vector3(0.38 * s, 0, 0.88), 0.46, 0.32, 0.0 if s > 0 else 0.5, c)
		_leg(m, Vector3(0.36 * s, 0.98, -0.85), Vector3(0.40 * s, 0, -0.90), 0.54, 0.34, 0.5 if s > 0 else 0.0, c)
	if not fine:
		_fur(m, 0, 140, 0.32, 0.16, 7, 0.35)
	_crest(m, [Vector3(0, 1.76, 0.70), Vector3(0, 1.70, 0.35), Vector3(0, 1.64, 0.0), Vector3(0, 1.66, -0.35), Vector3(0, 1.62, -0.7)], 0.55)
	_eyes(m, Vector3(0, 1.40, 1.72), 0.15, 0.035, eye)
	return m

## Fox or, with a raised head, a howling wolf.
static func fox(howl := false, eye := GLOW) -> Array:
	var m := Form.lists()
	var c := Color(0.42, 0.62, 0.92) if not howl else Color(0.14, 0.27, 0.58)
	var pale := Color(0.88, 0.92, 0.98)
	_tube(m, [Vector3(0, 0.62, -0.55), Vector3(0, 0.66, -0.35), Vector3(0, 0.62, 0.0), Vector3(0, 0.68, 0.35), Vector3(0, 0.72, 0.55)], [0.12, Vector2(0.30, 0.34), Vector2(0.28, 0.32), Vector2(0.34, 0.46), 0.22], c, 9)
	var n := Vector3(0, 0.98, 0.70)
	_tube(m, [Vector3(0, 0.72, 0.42), n], [Vector2(0.36, 0.42), 0.24], c, 8, Vector3(0, 0.3, 1))
	var u := Vector3(0, 0.10, 1.0).normalized() if not howl else Vector3(0, 0.86, 0.50).normalized()
	var up := Vector3(0, 1, 0) if not howl else Vector3(0, 0.5, -0.86)
	var h := n + u * 0.05
	_tube(m, [h - u * 0.16, h + u * 0.04, h + u * 0.22, h + u * 0.42], [0.16, Vector2(0.28, 0.24), Vector2(0.15, 0.13), 0.05], c, 8, up)
	_ball(m, h + u * 0.43, Vector3.ONE * 0.028, DARK, 5)
	for s in [-1.0, 1.0]:
		var e: Vector3 = h + Vector3(0.09 * s, 0, 0) + up * 0.09 - u * 0.02
		_tube(m, [e, e + up * 0.20 + Vector3(0.03 * s, 0, 0)], [Vector2(0.12, 0.06), 0.01], c * 0.85, 4, u)
		_leg(m, Vector3(0.11 * s, 0.60, 0.36), Vector3(0.11 * s, 0, 0.38), 0.13, 0.075, 0.0 if s > 0 else 0.5, c, DARK, 0.02)
		_leg(m, Vector3(0.11 * s, 0.62, -0.38), Vector3(0.12 * s, 0, -0.42), 0.18, 0.075, 0.5 if s > 0 else 0.0, c, DARK, -0.06)
		_ball(m, h + Vector3(0.085 * s, 0, 0) + up * 0.05 + u * 0.10, Vector3.ONE * 0.022, eye, 5)
	_crest(m, [Vector3(0, 0.88, 0.32), Vector3(0, 0.82, 0.08), Vector3(0, 0.80, -0.16)], 0.24 if howl else 0.16)
	_tube(m, [Vector3(0, 0.66, -0.50), Vector3(0, 0.62, -0.75), Vector3(0, 0.60, -1.0), Vector3(0, 0.74, -1.25)], [0.10, 0.22, 0.24, 0.03], pale, 7)
	return m

static func penguin() -> Array:
	var m := Form.lists()
	var c := Color(0.14, 0.20, 0.34)
	Form.loft(m, Transform3D.IDENTITY, [[0.06, 0.10, 0.09], [0.14, 0.20, 0.18], [0.38, 0.24, 0.21], [0.62, 0.19, 0.17], [0.76, 0.125, 0.12], [0.88, 0.14, 0.14], [0.98, 0.10, 0.10], [1.03, 0.01, 0.01]], 10 if fine else 7, c, Form.PLAIN, false)
	_ball(m, Vector3(0, 0.42, 0.065), Vector3(0.185, 0.33, 0.165), Color(0.86, 0.90, 0.95), 8)
	_ball(m, Vector3(0, 0.89, 0.075), Vector3(0.105, 0.08, 0.075), Color(0.86, 0.90, 0.95), 7)
	_tube(m, [Vector3(0, 0.89, 0.13), Vector3(0, 0.87, 0.26)], [0.06, 0.012], Color(0.96, 0.62, 0.20), 5)
	for i in m[3].size():
		m[3][i] = Vector2.ZERO
	for s in [-1.0, 1.0]:
		_tube(m, [Vector3(0.19 * s, 0.66, 0), Vector3(0.28 * s, 0.45, 0.0), Vector3(0.29 * s, 0.26, -0.03)], [Vector2(0.13, 0.05), Vector2(0.12, 0.04), 0.02], c, 5, Vector3(1, 0.1, 0))
		_leg(m, Vector3(0.09 * s, 0.14, 0.03), Vector3(0.10 * s, 0.0, 0.07), 0.08, 0.10, 0.0 if s > 0 else 0.5, Color(0.96, 0.62, 0.20), Color(0.96, 0.62, 0.20))
		_ball(m, Vector3(0.055 * s, 0.93, 0.125), Vector3.ONE * 0.017, DARK, 5)
	return m

static func seal() -> Array:
	var m := Form.lists()
	var c := Color(0.30, 0.46, 0.72)
	_tube(m, [Vector3(0, 0.16, -1.05), Vector3(0, 0.24, -0.7), Vector3(0, 0.34, 0.0), Vector3(0, 0.42, 0.45), Vector3(0, 0.62, 0.72), Vector3(0, 0.68, 0.95), Vector3(0, 0.62, 1.10)], [0.10, 0.34, Vector2(0.66, 0.60), Vector2(0.56, 0.54), 0.36, 0.30, 0.12], c, 9)
	for s in [-1.0, 1.0]:
		_tube(m, [Vector3(0.24 * s, 0.24, 0.30), Vector3(0.52 * s, 0.06, 0.20)], [Vector2(0.24, 0.10), Vector2(0.10, 0.03)], c * 0.8, 5)
		_tube(m, [Vector3(0.03 * s, 0.14, -0.98), Vector3(0.20 * s, 0.05, -1.30)], [Vector2(0.14, 0.06), Vector2(0.22, 0.03)], c * 0.8, 5)
	_ball(m, Vector3(0, 0.66, 1.12), Vector3(0.05, 0.04, 0.03), DARK, 6)
	_eyes(m, Vector3(0, 0.75, 1.02), 0.09, 0.028)
	return m

## Ten metres long, bent as it leaps. Its nose points to +Z.
static func whale(eye := GLOW) -> Array:
	var m := Form.lists()
	var c := Color(0.30, 0.42, 0.62)
	_tube(m, [Vector3(0, -0.9, -5.2), Vector3(0, -0.45, -4.0), Vector3(0, 0.05, -2.4), Vector3(0, 0.30, -0.4), Vector3(0, 0.20, 1.8), Vector3(0, -0.10, 3.6), Vector3(0, -0.40, 4.7)], [0.30, 0.62, Vector2(1.5, 1.4), Vector2(2.4, 2.2), Vector2(2.4, 2.1), Vector2(1.7, 1.4), 0.4], c, 14)
	_tube(m, [Vector3(0, -0.70, -1.8), Vector3(0, -0.72, 0.6), Vector3(0, -0.80, 2.6), Vector3(0, -0.75, 4.3)], [0.3, Vector2(1.9, 0.9), Vector2(1.8, 0.8), 0.3], Color(0.80, 0.87, 0.95), 10)
	for s in [-1.0, 1.0]:
		_tube(m, [Vector3(0, -0.85, -5.0), Vector3(0.9 * s, -0.75, -5.6), Vector3(1.9 * s, -0.45, -6.3)], [Vector2(0.9, 0.22), Vector2(0.9, 0.16), Vector2(0.1, 0.04)], c, 6)
		_tube(m, [Vector3(1.0 * s, -0.35, 1.6), Vector3(2.3 * s, -0.9, 0.9), Vector3(3.6 * s, -1.0, -0.2)], [Vector2(0.9, 0.26), Vector2(0.85, 0.18), Vector2(0.15, 0.05)], c, 6)
	_tube(m, [Vector3(0, 1.15, -1.8), Vector3(0, 1.65, -2.5)], [Vector2(0.18, 0.8), Vector2(0.04, 0.10)], c, 5, Vector3(0, 0.1, 1))
	_eyes(m, Vector3(0, -0.10, 3.0), 0.92, 0.10, eye)
	return m

## An owl that sits with folded wings.
static func owl(eye := GLOW) -> Array:
	var m := Form.lists()
	var c := Color(0.70, 0.77, 0.88)
	Form.loft(m, Transform3D.IDENTITY, [[0.0, 0.22, 0.20], [0.12, 0.34, 0.32], [0.55, 0.42, 0.38], [0.95, 0.34, 0.32], [1.12, 0.30, 0.29], [1.35, 0.34, 0.31], [1.55, 0.24, 0.22], [1.62, 0.02, 0.02]], 12, c, Form.PLAIN, false)
	for i in m[3].size():
		m[3][i] = Vector2.ZERO
	for s in [-1.0, 1.0]:
		_tube(m, [Vector3(0.30 * s, 1.05, 0.02), Vector3(0.46 * s, 0.65, -0.05), Vector3(0.34 * s, 0.05, -0.22)], [Vector2(0.30, 0.16), Vector2(0.50, 0.16), Vector2(0.06, 0.04)], c * 0.78, 6, Vector3(1, 0.1, 0))
		_tube(m, [Vector3(0.17 * s, 1.50, 0.10), Vector3(0.27 * s, 1.78, 0.06)], [0.14, 0.01], c * 0.8, 4, Vector3(0, 0.1, 1))
		_ball(m, Vector3(0.135 * s, 1.36, 0.245), Vector3(0.13, 0.13, 0.06), Color(0.90, 0.94, 0.99), 8)
	_eyes(m, Vector3(0, 1.36, 0.30), 0.135, 0.06, eye)
	_tube(m, [Vector3(0, 1.30, 0.30), Vector3(0, 1.18, 0.38)], [0.09, 0.01], DARK, 5, Vector3(0, 0.1, 1))
	return m

## Shards that grow out of a back, tallest in the middle.
static func _crest(m: Array, line: Array, tall: float, c := GLOW) -> void:
	for i in line.size():
		var k := sin(PI * (i + 0.7) / (line.size() + 0.4))
		for s in ([-1.0, 0.0, 1.0] if fine else [0.0]):
			var h: float = tall * k * (1.0 if s == 0.0 else 0.62)
			var o: Vector3 = line[i] + Vector3(tall * 0.24 * s, -tall * 0.14, tall * 0.10 * s)
			var u := Vector3(0.42 * s, 1.0, -0.38).normalized()
			_light(m, [o, o + u * h * 0.62, o + u * h], [h * 0.22, h * 0.26, 0.004], c.lerp(Color(0.62, 0.55, 1.0), 0.5 * absf(s)) * 0.72, 4)

## Puts a body into the lists of a place. ice = turned to ice of this colour; its light stays.
static func set_up(m: Array, body: Array, xf: Transform3D, ice := Color(0, 0, 0, 0)) -> void:
	var at: int = m[0].size()
	var b := xf.basis.orthonormalized()
	for i in body[0].size():
		m[0].append(xf * body[0][i])
		m[1].append(b * body[1][i])
		var c: Color = body[2][i]
		if ice.a > 0.0 and c.a < 0.9:
			var l := 0.62 + 0.62 * c.get_luminance()
			c = Form.ink(ice * l, Form.ICE)
		m[2].append(c)
		m[3].append(Vector2.ZERO)
		m[4].append(Vector2.ZERO)
	for i in body[5]:
		m[5].append(at + i)
