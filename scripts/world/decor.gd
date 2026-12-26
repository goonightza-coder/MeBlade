extends RefCounted
## Big and small things that make a world worth looking at. All of them are plain meshes with painted corners.
const Base = preload("res://scripts/world/map_base.gd")

## An island that hangs in the air: about two units wide, grown over, a long root of rock below.
static func isle(seed_: int, grass1: Color, grass2: Color, rock1: Color, rock2: Color, leaf1: Color, leaf2: Color, trees := 4) -> Mesh:
	var st := Base._start()
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var n := 14
	var rim := []
	for i in n:
		rim.append(r.randf_range(0.78, 1.12))
	var rows := [[1.0, 0.0], [1.04, -0.10], [0.80, -0.36], [0.52, -0.72], [0.24, -1.15], [0.0, -1.55]]
	var at := func(k: int, j: int) -> Vector3:
		var a := TAU * (j % n) / n
		var w: float = rows[k][0] * rim[(j + k * 3) % n if k > 1 else j % n]
		return Vector3(sin(a) * w, rows[k][1] + (0.10 * sin(j * 2.6 + k * 1.7) if k > 1 else 0.0), cos(a) * w)
	for j in n:
		var q := [Vector3(0, 0.10, 0), at.call(0, j), at.call(0, j + 1)]
		_tri(st, q[0], q[2], q[1], Vector3(0, 1, 0), grass2.lerp(grass1, 0.5 * (j % 3) / 2.0))
		for k in 5:
			var a: Vector3 = at.call(k, j)
			var b: Vector3 = at.call(k + 1, j)
			var c: Vector3 = at.call(k + 1, j + 1)
			var d: Vector3 = at.call(k, j + 1)
			var col: Color = grass1 if k == 0 else rock1.lerp(rock2, fposmod(j * 0.37 + k * 0.29, 1.0))
			var out := (a + b + c + d) * Vector3(1, 0, 1)
			_tri(st, a, b, c, out, col)
			_tri(st, a, c, d, out, col * 0.94)
	for i in trees:
		var a := TAU * i / maxf(trees, 1) + r.randf()
		var d := r.randf_range(0.25, 0.68)
		var s := r.randf_range(0.16, 0.30)
		Base._leaves(st, Vector3(sin(a) * d, s * 1.25, cos(a) * d), Vector3(s, s * 0.85, s), 16, leaf1, leaf2, 0.8)
		Base._cube(st, Vector3(sin(a) * d, s * 0.35, cos(a) * d), Vector3(s * 0.22, s * 0.9, s * 0.22), rock1 * 0.6)
	return Base._end(st)

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	var l := [a, b, c]
	if n.dot(out) < 0.0:
		n = -n
		l = [a, c, b]
	for p in l:
		st.set_color(Color(col.r, col.g, col.b, 0.0))
		st.set_uv(Vector2.ZERO)
		st.set_normal(n)
		st.add_vertex(p)

static func bush(c1: Color, c2: Color, bloom := Color(0, 0, 0, -1)) -> Mesh:
	var st := Base._start()
	Base._leaves(st, Vector3(0, 0.42, 0), Vector3(0.62, 0.48, 0.58), 20, c1, c2, 0.75)
	Base._leaves(st, Vector3(0.55, 0.30, 0.18), Vector3(0.42, 0.34, 0.40), 11, c1, c2, 0.8)
	if bloom.a >= 0.0:
		for i in 13:
			var y := 1.0 - 1.1 * (i + 0.5) / 13
			var a := i * 2.4
			var u := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var t := u.cross(Vector3(0.2, 0.9, 0.3)).normalized()
			var p := Vector3(0, 0.42, 0) + u * Vector3(0.70, 0.56, 0.66)
			for q in 5:
				var e := TAU * q / 5
				var f := TAU * (q + 0.8) / 5
				for v in [p + u * 0.05, p + (t * cos(f) + u.cross(t) * sin(f)) * 0.12, p + (t * cos(e) + u.cross(t) * sin(e)) * 0.12]:
					st.set_color(bloom)
					st.set_uv(Vector2.ZERO)
					st.set_normal(u)
					st.add_vertex(v)
	return Base._end(st)

## A ship of the air with a glowing belt, twelve metres long at scale 1.
static func airship(hull: Color, trim: Color, light: Color) -> Mesh:
	var st := Base._start()
	var s := SphereMesh.new()
	s.radial_segments = 12
	s.rings = 7
	Base._prim(st, s, Transform3D(Basis.from_scale(Vector3(3.6, 3.6, 12.0)), Vector3.ZERO), Color(hull, 0.0))
	for i in 6:
		var a := TAU * i / 6
		Base._prim(st, BoxMesh.new(), Transform3D(Basis(Vector3(0, 0, 1), a) * Basis.from_scale(Vector3(0.10, 3.64, 6.4)), Vector3.ZERO), Color(trim, 0.0))
	for i in 4:
		var a := TAU * i / 4 + PI / 4
		Base._prim(st, BoxMesh.new(), Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(sin(-a) * 1.5, cos(a) * 1.5, 4.9)).scaled_local(Vector3(0.12, 1.9, 2.2)), Color(trim, 0.0))
	Base._cube(st, Vector3(0, -2.15, -0.6), Vector3(1.1, 0.8, 3.6), Color(trim * 0.6, 0.0))
	Base._cube(st, Vector3(0, -2.05, -0.6), Vector3(1.14, 0.22, 3.3), Color(light, 1.0))
	for q in [-1.0, 1.0]:
		Base._cube(st, Vector3(1.82 * q, 0.1, -0.4), Vector3(0.05, 0.9, 5.2), Color(light, 1.0))
	return Base._end(st)

## Birds: two wings that beat in the swim shader's cousin; here they simply glide.
static func bird(c: Color) -> Mesh:
	var st := Base._start()
	for q in [-1.0, 1.0]:
		_tri(st, Vector3(0, 0, -0.25), Vector3(0, 0, 0.25), Vector3(0.9 * q, 0.28, 0.12), Vector3.UP, c)
		_tri(st, Vector3(0, 0, 0.25), Vector3(0, 0, -0.25), Vector3(0.9 * q, 0.28, 0.12), Vector3.DOWN, c * 0.7)
	return Base._end(st)

## A long bow in the sky.
static func bow(r: float, w: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n + 1:
		var a := PI * i / n
		for q in 2:
			st.set_uv(Vector2(float(i) / n, q))
			st.add_vertex(Vector3(cos(a) * (r + w * q), sin(a) * (r + w * q), 0))
	for i in n:
		for k in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + k)
	return st.commit()
