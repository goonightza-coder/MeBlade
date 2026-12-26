extends "res://scripts/world/map_base.gd"
## Tools for the maps of stone: flat faces gathered per part of the map, towers, thorny stems.
## The shader paints beams, windows, doors and tiles; the numbers below tell it which.
const STONE := 0.0
const UPPER := 0.2
const BARE := 0.3
const DOOR := 0.4
const ROOF := 0.55
const WOOD := 0.7
const LIGHT := 1.0
var pale := Color(1.05, 0.95, 0.95) # stone, roofs and window light of this map
var slate := Color(0.12, 0.18, 0.34)
var lit := Color(1.0, 0.55, 0.24)
var hard := {} # part of the map -> mesh lists
var mat := ShaderMaterial.new()
var thorn := StandardMaterial3D.new()
var soft := false # smooth shapes and gentle light for this map

## The painter's numbers of the old shader in the words of the new one.
static func _kind(k: float) -> float:
	if k > 0.9:
		return Shapes.LIGHT
	if k > 0.75:
		return Shapes.CARVED
	if k > 0.6:
		return Shapes.WOOD
	if k > 0.5:
		return Shapes.TILE
	if k > 0.04 and k < 0.07:
		return Shapes.ROCK
	return Shapes.MASON if k < 0.1 else Shapes.PLAIN

func _stone_material(noise: Texture2D) -> void:
	if soft:
		mat.shader = load("res://shaders/world/form.gdshader")
		mat.set_shader_parameter("noise", noise)
		return
	mat.shader = load("res://shaders/world/tale.gdshader")
	mat.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	mat.set_shader_parameter("noise", noise)

static func _lists() -> Array:
	return [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]

## The lists that a piece at p belongs to. Every map cuts itself up in its own way.
func _part(_p: Vector3) -> Array:
	if not hard.has(0):
		hard[0] = _lists()
	return hard[0]

## Corners as seen from outside: bottom left, top left, top right, bottom right.
## from = metres already drawn to the left, so that a wall of many narrow faces shows one pattern.
func _quad(m: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, kind: float, from := 0.0) -> void:
	if soft:
		Shapes.quad(m, a, b, c, d, col, _kind(kind))
		return
	var n := (c - a).cross(b - d).normalized()
	col = Color(minf(col.r, 1.0), minf(col.g, 1.0), minf(col.b, 1.0), kind)
	var size := Vector2(maxf(a.distance_to(d), b.distance_to(c)), (a.distance_to(b) + d.distance_to(c)) * 0.5)
	var u := from / maxf(size.x, 0.01)
	var at: int = m[0].size()
	m[0].append_array(PackedVector3Array([a, b, c, d]))
	m[1].append_array(PackedVector3Array([n, n, n, n]))
	m[2].append_array(PackedColorArray([col, col, col, col]))
	m[3].append_array(PackedVector2Array([Vector2(u, 0), Vector2(u, 1), Vector2(u + 1, 1), Vector2(u + 1, 0)]))
	m[4].append_array(PackedVector2Array([size, size, size, size]))
	m[5].append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))

## A box standing on xf. sides = kinds of front, back, left, right; top < 0 leaves the top out.
func _box(m: Array, xf: Transform3D, s: Vector3, col: Color, sides: Array, top := 0.0) -> void:
	var x := s.x * 0.5
	var z := s.z * 0.5
	var y := s.y
	for f in [[Vector3(-x, 0, z), Vector3(x, 0, z), sides[0]], [Vector3(x, 0, -z), Vector3(-x, 0, -z), sides[1]], [Vector3(-x, 0, -z), Vector3(-x, 0, z), sides[2]], [Vector3(x, 0, z), Vector3(x, 0, -z), sides[3]]]:
		if f[2] < 0.0:
			continue
		var u := Vector3(0, y, 0)
		_quad(m, xf * f[0], xf * (f[0] + u), xf * (f[1] + u), xf * f[1], col, f[2])
	if top >= 0.0:
		_quad(m, xf * Vector3(-x, y, z), xf * Vector3(-x, y, -z), xf * Vector3(x, y, -z), xf * Vector3(x, y, z), col, top)

func _plain(m: Array, xf: Transform3D, s: Vector3, col: Color, kind := STONE) -> void:
	_box(m, xf, s, col, [kind, kind, kind, kind], kind)

## A profile of (radius, height) turned round an upright axis.
func _turn(m: Array, p: Vector3, prof: Array, seg: int, col: Color, kind := STONE) -> void:
	if soft: # one smooth skin from edge to edge; a sharp bend begins a new one
		var run := []
		for i in prof.size():
			run.append([prof[i].y, prof[i].x, prof[i].x])
			var last := i == prof.size() - 1
			if last or i > 0 and absf((prof[i] - prof[i - 1]).angle_to(prof[i + 1] - prof[i])) > 0.75:
				if run.size() > 1:
					Shapes.loft(m, _spin(p, 0.0), run, maxi(seg, 12), col, _kind(kind), false)
				run = [[prof[i].y, prof[i].x, prof[i].x]]
		return
	for i in prof.size() - 1:
		for j in seg:
			var a := TAU * j / seg
			var b := TAU * (j + 1) / seg
			var u := Vector3(sin(a), 0, cos(a))
			var v := Vector3(sin(b), 0, cos(b))
			var y0 := Vector3(0, prof[i].y, 0)
			var y1 := Vector3(0, prof[i + 1].y, 0)
			_quad(m, p + u * prof[i].x + y0, p + u * prof[i + 1].x + y1, p + v * prof[i + 1].x + y1, p + v * prof[i].x + y0, col, kind, (j + 1) * TAU * maxf(prof[i].x, prof[i + 1].x) / seg)

func _spin(p: Vector3, a: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a), p)

func _tower(p: Vector3, r: float, h: float, spire: float, seg := 10) -> void:
	var m := _part(p)
	_turn(m, p, [Vector2(r * 1.25, 0), Vector2(r, h * 0.14), Vector2(r * 0.94, h * 0.80), Vector2(r * 1.22, h * 0.90), Vector2(r * 1.25, h)], seg, pale * 0.86)
	_turn(m, p, [Vector2(r * 1.36, h * 0.985), Vector2(r * 0.70, h + spire * 0.30), Vector2(r * 0.28, h + spire * 0.64), Vector2(0.02, h + spire)], seg, slate, ROOF)
	for i in 5:
		var a := TAU * i / 5 + 0.3
		for y in [0.42, 0.66]:
			_box(m, _spin(p + Vector3(sin(a) * r * 0.92, h * y, cos(a) * r * 0.92), a), Vector3(r * 0.22, r * 0.62, 0.3), lit, [LIGHT, -1.0, -1.0, -1.0], -1.0)
	solids.post(p, r * 1.08, h)

func _commit(m: Array, mt: Material, shade: bool) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for q in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_COLOR, 2], [Mesh.ARRAY_TEX_UV, 3], [Mesh.ARRAY_TEX_UV2, 4], [Mesh.ARRAY_INDEX, 5]]:
		a[q[0]] = m[q[1]]
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	me.surface_set_material(0, mt)
	var mi := MeshInstance3D.new()
	mi.mesh = me
	if not shade:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _stem(pts: Array, r: float, parent: Node3D = self) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(thorn)
	var n := pts.size()
	var side := 6
	for i in n:
		var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := t.cross(Vector3(0.31, 0.9, 0.2)).normalized()
		var y := x.cross(t)
		var w := lerpf(r, r * 0.18, float(i) / (n - 1))
		for j in side:
			var a := TAU * j / side
			st.set_smooth_group(0)
			st.add_vertex(pts[i] + (x * cos(a) + y * sin(a)) * w)
	for i in n - 1:
		for j in side:
			var a := i * side + j
			var b := i * side + (j + 1) % side
			for q in [a, a + side, b, b, a + side, b + side]:
				st.add_index(q)
	var at := n * side
	for i in range(1, n - 1):
		var t: Vector3 = (pts[i + 1] - pts[i - 1]).normalized()
		var x := t.cross(Vector3(0.31, 0.9, 0.2)).normalized().rotated(t, i * 2.4)
		var y := x.cross(t)
		var w := lerpf(r, r * 0.18, float(i) / (n - 1))
		var o: Vector3 = pts[i] + x * w * 0.7
		st.set_smooth_group(-1)
		for v in [o + t * w * 0.45, o - t * w * 0.35 + y * w * 0.4, o - t * w * 0.35 - y * w * 0.4, o + x * w * 1.7 + t * w * 0.5]:
			st.add_vertex(v)
		for q in [0, 1, 3, 1, 2, 3, 2, 0, 3]:
			st.add_index(at + q)
		at += 4
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	parent.add_child(mi)
	return mi

## A tuft of crystals, about two metres high.
static func _crystal_mesh(n := 6, side := 5) -> Mesh:
	var st := _start()
	for i in n:
		var a := i * 2.4
		var lean := 0.0 if i == 0 else 0.32 + 0.12 * (i % 3)
		var h := 2.1 if i == 0 else 1.5 - 0.13 * i
		var r := h * 0.15
		var axis := Vector3(sin(a) * lean, 1.0, cos(a) * lean).normalized()
		var x := axis.cross(Vector3(0.2, 0.1, 0.97)).normalized()
		var z := x.cross(axis)
		var o := Vector3(sin(a), 0, cos(a)) * (0.0 if i == 0 else 0.22)
		for j in side:
			var u := x * cos(j * TAU / side) + z * sin(j * TAU / side)
			var v := x * cos((j + 1) * TAU / side) + z * sin((j + 1) * TAU / side)
			var top := o + axis * h
			var k := h * 0.72
			for t in [[o + u * r * 0.75, o + axis * k + u * r, o + axis * k + v * r, 0.0, k / h, k / h], [o + u * r * 0.75, o + axis * k + v * r, o + v * r * 0.75, 0.0, k / h, 0.0], [o + axis * k + u * r, top, o + axis * k + v * r, k / h, 1.0, k / h]]:
				var nn: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
				if nn.dot(u + v) < 0.0:
					nn = -nn
				for q in 3:
					st.set_uv(Vector2(0, t[3 + q]))
					st.set_normal(nn)
					st.add_vertex(t[q])
	return _end(st)

static func _torch_mesh() -> Mesh:
	var st := _start()
	_cube(st, Vector3(0, 2.0, 0), Vector3(0.18, 4.0, 0.18), Color(0.08, 0.06, 0.09, 0))
	_cube(st, Vector3(0, 4.05, 0), Vector3(0.44, 0.14, 0.44), Color(0.08, 0.06, 0.09, 0))
	_cube(st, Vector3(0, 4.35, 0), Vector3(0.26, 0.46, 0.26), Color(1.0, 0.55, 0.26, 1))
	return _end(st)

func _ring(rows: Array, seg: int, mt: Material, move: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mt)
	for i in rows.size():
		for j in seg + 1:
			var a := TAU * (j % seg) / seg
			var u := Vector3(sin(a), 0, cos(a))
			var p: Vector3 = move.call(i, u, u * rows[i][0] + Vector3(0, rows[i][1], 0))
			st.set_color(Color(0.20, 0.15, 0.28).lerp(Color(0.62, 0.46, 0.58), smoothstep(30.0, 90.0, p.y)))
			st.set_smooth_group(0 if rows.size() == 9 else -1)
			st.add_vertex(p)
	for r in rows.size() - 1:
		for j in seg:
			var a := r * (seg + 1) + j
			for q in [a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)
	return mi

