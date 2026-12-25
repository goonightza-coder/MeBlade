extends Node3D
## What every map shares: plants, lamps, copies that hide when far away, and the small mesh helpers.
const Kit = preload("res://scripts/world/kit.gd")
const Solids = preload("res://scripts/world/solids.gd")
const GRID := 92.0 # copies are gathered in squares of this size
var solids: Solids
var rng := RandomNumberGenerator.new()
var trees := {} # square -> transforms
var lamps := {}
var prop := ShaderMaterial.new()
var halo := ShaderMaterial.new()
var ranged: Array = [] # things that show from afar only on good phones
var _t := 0.0

func _materials() -> void:
	prop.shader = load("res://shaders/world/prop.gdshader")
	halo.shader = load("res://shaders/world/halo.gdshader")
	halo.set_shader_parameter("glow", load("res://assets/world/glow.png"))

func _grow(bark: Color, c1: Color, c2: Color) -> void:
	var t_near := _tree_mesh(3, 6, 3, bark, c1, c2)
	var t_far := _tree_mesh(1, 5, 2, bark, c1.lerp(c2, 0.4), c2)
	for c in trees:
		_ranged(_many(t_near, trees[c]), 0.0, 105.0, true)
		_ranged(_many(t_far, trees[c]), 105.0, 330.0, false)

func _light_lamps(lamp: Mesh, at: Vector3, size: float, c: Color) -> void:
	var quad := QuadMesh.new()
	for k in lamps:
		_ranged(_many(lamp, lamps[k]), 0.0, 170.0, false)
		var l := []
		for x in lamps[k]:
			l.append(Transform3D(Basis.from_scale(Vector3.ONE * size), x * at))
		_ranged(_many(quad, l, halo, c), 0.0, 200.0, false)

func _tree(p: Vector3, s: float, wall := true) -> void:
	_put(trees, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	if wall:
		solids.add(p + Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.5))

func _put(d: Dictionary, p: Vector3, what) -> void:
	var c := Vector2i(floori((p.x + GRID * 0.25) / GRID), floori((p.z + GRID * 0.25) / GRID))
	if not d.has(c):
		d[c] = []
	d[c].append(what)

func _many(me: Mesh, l: Array, mat: Material = null, tint := Color.WHITE) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = mat != null
	mm.mesh = me
	mm.instance_count = l.size()
	for i in l.size():
		var pair: bool = l[i] is Array
		mm.set_instance_transform(i, l[i][0] if pair else l[i])
		mm.set_instance_custom_data(i, l[i][1] if pair else Color.WHITE)
		if mat:
			mm.set_instance_color(i, tint)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat if mat else prop
	return mi

func _ranged(n: GeometryInstance3D, from: float, to: float, shade: bool) -> void:
	n.visibility_range_begin = from
	n.visibility_range_end = to
	if not shade:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("to", to)
	add_child(n)
	if from == 0.0 and to != 105.0:
		ranged.append(n)

static func _prim(st: SurfaceTool, me: PrimitiveMesh, xf: Transform3D, c: Color, paint := 0.0) -> void:
	var a := me.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_color(c)
		st.set_uv(Vector2(paint, 0))
		st.set_normal((xf.basis.inverse().transposed() * a[Mesh.ARRAY_NORMAL][i]).normalized())
		st.add_vertex(xf * a[Mesh.ARRAY_VERTEX][i])

static func _cube(st: SurfaceTool, at: Vector3, s: Vector3, c: Color, paint := 0.0) -> void:
	_prim(st, BoxMesh.new(), Transform3D(Basis.from_scale(s), at), c, paint)

static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _end(st: SurfaceTool) -> Mesh:
	st.index()
	return st.commit()

static func _tree_mesh(blobs: int, seg: int, rings: int, bark: Color, c1: Color, c2: Color) -> Mesh:
	var st := _start()
	var t := CylinderMesh.new()
	t.radial_segments = 5 if blobs > 1 else 3
	t.rings = 0
	t.cap_top = false
	t.cap_bottom = false
	t.top_radius = 0.16
	t.bottom_radius = 0.30
	t.height = 3.6
	_prim(st, t, Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0)), bark)
	var b := SphereMesh.new()
	b.radial_segments = seg
	b.rings = rings
	for q in blobs:
		var a := q * 2.1
		var u := Vector3(sin(a) * 0.95, 4.5 + (q % 2) * 0.9, cos(a) * 0.95) if blobs > 1 else Vector3(0, 4.7, 0)
		var z := Vector3(2.7, 2.4, 2.7) if blobs > 1 else Vector3(3.9, 3.5, 3.9)
		_prim(st, b, Transform3D(Basis(Vector3.UP, a).scaled(z), u), c1.lerp(c2, 0.5 * q))
	return _end(st)

static func _lamp_mesh() -> Mesh:
	var st := _start()
	_cube(st, Vector3(0, 3.6, 0), Vector3(0.2, 7.2, 0.2), Color(0.10, 0.11, 0.13, 0.0))
	_cube(st, Vector3(1.0, 7.3, 0), Vector3(2.0, 0.12, 0.14), Color(0.10, 0.11, 0.13, 0.0))
	_cube(st, Vector3(1.9, 7.2, 0), Vector3(0.9, 0.12, 0.36), Color(1.0, 0.78, 0.50, 1.0))
	return _end(st)


# ---------------------------------------------------------------- answers a map may change
func height(_x: float, _z: float) -> float:
	return 0.0

## Keeps a place inside the map.
func bound(p: Vector3) -> Vector3:
	return p

func danger(_on: bool, _k: float) -> void:
	pass

func targets() -> Array:
	return []

func focus(_p: Vector3, _v: Vector3) -> void:
	pass

func tick(dt: float) -> void:
	_t += dt

func set_quality(level: int) -> void:
	for n in ranged:
		n.visibility_range_end = n.get_meta("to") * [0.65, 0.85, 1.0][level]

## How high one may fly right now.
func top() -> float:
	return 100.0

## Ways to other maps: [{pos, size, to}]. "gate" means wherever the open gate leads.
func exits() -> Array:
	return []

func camps(_floor := 0) -> Array:
	return []

## Lava and other ground that burns.
func hurts(_p: Vector3) -> bool:
	return false
