extends RefCounted
## Smooth shapes for the newer worlds: rings joined into towers, domes and hulls, tubes along a line, crowns of leaves.
## m = [vertices, normals, colours, uv, uv2, index], the same lists that map_stone gathers.
const PLAIN := 0.0
const BARK := 0.031
const ROCK := 0.055
const CARVED := 0.133
const ICE := 0.161
const MASON := 0.1
const GLASS := 0.2
const GARDEN := 0.3
const HOUSE := 0.4
const TILE := 0.5
const GOLD := 0.6
const WOOD := 0.7
const COTTAGE := 0.8
const STAINED := 0.9
const LIGHT := 1.0

static func lists() -> Array:
	return [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]

static func ink(c: Color, kind: float) -> Color:
	return Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1), kind)

## One point of a rounded box: n = 2 is an ellipse, 8 is nearly square.
static func _edge(a: float, x: float, z: float, n: float) -> Vector2:
	var s := sin(a)
	var c := cos(a)
	return Vector2(signf(s) * pow(absf(s), 2.0 / n) * x, signf(c) * pow(absf(c), 2.0 / n) * z)

## Rings from the bottom up: [height, half width, half depth, roundness, turn, shift x, shift z]; the last four may be left out.
static func loft(m: Array, xf: Transform3D, rings: Array, seg: int, col: Color, kind: float, cap := true, from := 0.0) -> void:
	var at: int = m[0].size()
	var pts := []
	for r in rings:
		var l := PackedVector3Array()
		var n: float = r[3] if r.size() > 3 else 2.0
		var t: float = r[4] if r.size() > 4 else 0.0
		var o := Vector3(r[5] if r.size() > 5 else 0.0, r[0], r[6] if r.size() > 6 else 0.0)
		for j in seg + 1:
			var a := TAU * j / seg
			if n > 3.0: # more points where the corner bends
				a -= 0.13 * sin(a * 4.0)
			var e := _edge(a, r[1], r[2], n).rotated(-t)
			l.append(o + Vector3(e.x, 0, e.y))
		pts.append(l)
	var c := ink(col, kind)
	var up := from
	for i in pts.size():
		var run := 0.0
		if i > 0:
			up += pts[i][0].distance_to(pts[i - 1][0])
		for j in seg + 1:
			var p: Vector3 = pts[i][j]
			if j > 0:
				run += p.distance_to(pts[i][j - 1])
			var u: Vector3 = pts[i][(j + 1) % seg] - pts[i][(j - 1 + seg) % seg]
			if u.length_squared() < 0.000001: # a pointed top takes the slope below it
				u = pts[maxi(i - 1, 0)][(j + 1) % seg] - pts[maxi(i - 1, 0)][(j - 1 + seg) % seg]
			var v: Vector3 = pts[mini(i + 1, pts.size() - 1)][j] - pts[maxi(i - 1, 0)][j]
			m[0].append(xf * p)
			m[1].append((xf.basis * v.cross(u)).normalized() * -1.0)
			m[2].append(c)
			m[3].append(Vector2(float(j) / seg, float(i) / maxi(pts.size() - 1, 1)))
			m[4].append(Vector2(run, rings[i][0] + from if kind > 0.15 and kind < 0.45 or kind > 0.75 else up))
	for i in pts.size() - 1:
		for j in seg:
			var k := at + i * (seg + 1) + j
			m[5].append_array(PackedInt32Array([k, k + seg + 1, k + 1, k + 1, k + seg + 1, k + seg + 2]))
	if cap:
		disc(m, xf, pts[pts.size() - 1], col, kind if kind > 0.55 and kind < 0.65 or kind > 0.85 else PLAIN)

static func disc(m: Array, xf: Transform3D, rim: PackedVector3Array, col: Color, kind := PLAIN) -> void:
	var o := Vector3.ZERO
	for i in rim.size() - 1:
		o += rim[i] / (rim.size() - 1)
	var at: int = m[0].size()
	var up := (xf.basis * Vector3.UP).normalized()
	m[0].append(xf * o)
	for p in rim:
		m[0].append(xf * p)
	for i in rim.size() + 1:
		m[1].append(up)
		m[2].append(ink(col, kind))
		m[3].append(Vector2(0.5, 0.5))
		var q: Vector3 = o if i == 0 else rim[i - 1]
		m[4].append(Vector2(q.x, q.z))
	for i in rim.size() - 1:
		m[5].append_array(PackedInt32Array([at, at + i + 2, at + i + 1]))

## A shell of which only some parts still stand. rings as in loft; keep(i, j) tells whether the piece between ring i and i + 1 is left.
static func broken(m: Array, xf: Transform3D, rings: Array, seg: int, col: Color, kind: float, thick: float, keep: Callable) -> void:
	var pts := []
	var run := [0.0]
	for r in rings:
		var n: float = r[3] if r.size() > 3 else 2.0
		var l := []
		for j in seg + 1:
			var a := TAU * j / seg
			if n > 3.0:
				a -= 0.13 * sin(a * 4.0)
			var e := _edge(a, r[1], r[2], n)
			var i := _edge(a, maxf(0.01, r[1] - thick), maxf(0.01, r[2] - thick), n)
			l.append([Vector3(e.x, r[0], e.y), Vector3(i.x, r[0] - (thick * 0.5 if r[1] < thick else 0.0), i.y)])
		pts.append(l)
	for j in seg:
		run.append(run[j] + pts[0][j][0].distance_to(pts[0][j + 1][0]))
	for i in rings.size() - 1:
		for j in seg:
			if not keep.call(i, j):
				continue
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
			if i > 0 and i < rings.size() - 1 and (i == rings.size() - 2 or not keep.call(i + 1, j)): # the break runs up and down
				var g := []
				for k in 2:
					var f := 0.72 * fposmod(sin((j + k) % seg * 12.9 + pts[0][0][0].x * 7.0) * 43758.5, 1.0)
					g.append([(q[1 + k][0] as Vector3).lerp(q[0 if k == 0 else 3][0], f), (q[1 + k][1] as Vector3).lerp(q[0 if k == 0 else 3][1], f)])
				q[1] = g[0]
				q[2] = g[1]
			var at: int = m[0].size()
			quad(m, xf * q[0][0], xf * q[1][0], xf * q[2][0], xf * q[3][0], col, kind)
			for k in 4: # the pattern runs on from piece to piece
				m[4][at + k] = Vector2(run[j if k < 2 else j + 1], rings[i if k == 0 or k == 3 else i + 1][0])
			quad(m, xf * q[3][1], xf * q[2][1], xf * q[1][1], xf * q[0][1], col * 0.72, PLAIN if kind != TILE else MASON)
			if i == rings.size() - 2 or not keep.call(i + 1, j):
				quad(m, xf * q[1][0], xf * q[1][1], xf * q[2][1], xf * q[2][0], col * 1.12, PLAIN)
			if not keep.call(i, (j + seg - 1) % seg):
				quad(m, xf * q[0][1], xf * q[1][1], xf * q[1][0], xf * q[0][0], col * 0.95, PLAIN)
			if not keep.call(i, (j + 1) % seg):
				quad(m, xf * q[3][0], xf * q[2][0], xf * q[2][1], xf * q[3][1], col * 0.95, PLAIN)

## Corners as seen from outside: bottom left, top left, top right, bottom right.
static func quad(m: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, kind := PLAIN) -> void:
	var at: int = m[0].size()
	var n := (c - a).cross(b - d).normalized()
	m[0].append_array(PackedVector3Array([a, b, c, d]))
	m[1].append_array(PackedVector3Array([n, n, n, n]))
	var k := ink(col, kind)
	m[2].append_array(PackedColorArray([k, k, k, k]))
	var w := a.distance_to(d)
	var h := a.distance_to(b)
	m[3].append_array(PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]))
	m[4].append_array(PackedVector2Array([Vector2(0, 0), Vector2(0, h), Vector2(w, h), Vector2(w, 0)]))
	m[5].append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))

## A box standing on xf.
static func block(m: Array, xf: Transform3D, s: Vector3, col: Color, kind := PLAIN, under := false) -> void:
	var x := s.x * 0.5
	var z := s.z * 0.5
	var u := Vector3(0, s.y, 0)
	for f in [[Vector3(-x, 0, z), Vector3(x, 0, z)], [Vector3(x, 0, -z), Vector3(-x, 0, -z)], [Vector3(-x, 0, -z), Vector3(-x, 0, z)], [Vector3(x, 0, z), Vector3(x, 0, -z)]]:
		quad(m, xf * f[0], xf * (f[0] + u), xf * (f[1] + u), xf * f[1], col, kind)
	quad(m, xf * Vector3(-x, s.y, z), xf * Vector3(-x, s.y, -z), xf * Vector3(x, s.y, -z), xf * Vector3(x, s.y, z), col, LIGHT if kind == LIGHT else PLAIN)
	if under:
		quad(m, xf * Vector3(-x, 0, -z), xf * Vector3(-x, 0, z), xf * Vector3(x, 0, z), xf * Vector3(x, 0, -z), col, LIGHT if kind == LIGHT else PLAIN)

## A band along a line. size = [width, thickness] at every point or one for all; face = where its broad side looks.
static func sweep(m: Array, pts: Array, size: Array, face: Vector3, col: Color, kind := PLAIN, seg := 6, round_ := 2.6) -> void:
	var at: int = m[0].size()
	var n := pts.size()
	var run := 0.0
	var c := ink(col, kind)
	for i in n:
		var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := t.cross(face).normalized()
		var y := x.cross(t).normalized()
		var s: Vector2 = size[mini(i, size.size() - 1)]
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		for j in seg + 1:
			var a := TAU * j / seg
			var e := _edge(a, s.x * 0.5, s.y * 0.5, round_)
			m[0].append(pts[i] + x * e.x + y * e.y)
			m[1].append((x * sin(a) / maxf(s.x, 0.01) + y * cos(a) / maxf(s.y, 0.01)).normalized())
			m[2].append(c)
			m[3].append(Vector2(float(j) / seg, float(i) / maxi(n - 1, 1)))
			m[4].append(Vector2(a * (s.x + s.y) * 0.25, run))
	for i in n - 1:
		for j in seg:
			var k := at + i * (seg + 1) + j
			m[5].append_array(PackedInt32Array([k, k + seg + 1, k + 1, k + 1, k + seg + 1, k + seg + 2]))

static func mesh(m: Array, mat: Material = null) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for q in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_COLOR, 2], [Mesh.ARRAY_TEX_UV, 3], [Mesh.ARRAY_TEX_UV2, 4], [Mesh.ARRAY_INDEX, 5]]:
		a[q[0]] = m[q[1]]
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mat:
		me.surface_set_material(0, mat)
	return me

## A cloud of leaf cards. tile: 0 leaves, 1 blossom, 2 leaves with flowers, 3 hanging ivy. c1 below, c2 above.
static func puff(m: Array, at: Vector3, r: Vector3, n: int, size: float, tile: int, c1: Color, c2: Color, wind := 0.5, low := -1.0) -> void:
	var u0 := Vector2(tile % 2, tile / 2) * 0.5
	for i in n:
		var y := 1.0 - (1.0 - low) * (i + 0.5) / n
		var a := i * 2.39996 + at.x
		var u := Vector3(cos(a) * sqrt(maxf(0.0, 1.0 - y * y)), y, sin(a) * sqrt(maxf(0.0, 1.0 - y * y)))
		var k := 0.62 + 0.30 * fposmod(sin(i * 12.9 + at.z) * 4375.8, 1.0)
		var p := at + u * r * k
		var s := size * (0.80 + 0.40 * fposmod(sin(i * 7.7 + at.x) * 917.3, 1.0)) * 0.5
		var c := c1.lerp(c2, clampf(0.45 + 0.55 * y + 0.18 * sin(i * 5.7), 0.0, 1.0))
		var t := i * 1.9 if tile != 3 else 0.0
		var nn := (u * Vector3(1.0 / r.x, 1.0 / r.y, 1.0 / r.z) * r.x + Vector3(0, 0.25, 0)).normalized()
		var b: int = m[0].size()
		for q in 4:
			var e: Vector2 = [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)][q]
			m[0].append(p)
			m[1].append(nn)
			m[2].append(Color(c.r, c.g, c.b, wind))
			m[3].append(u0 + (Vector2(e.x, -e.y) * 0.485 + Vector2(0.5, 0.5)) * 0.5)
			m[4].append(e.rotated(t) * s)
		m[5].append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
