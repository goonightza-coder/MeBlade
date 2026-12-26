extends RefCounted
## Big and small things that make a world worth looking at. All of them are plain meshes with painted corners.
const Base = preload("res://scripts/world/map_base.gd")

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
