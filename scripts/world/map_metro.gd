extends Node3D
## The home city: towers, avenue, elevated railway and the square where the gate opens.
## Everything is planned first (so walls work at once) and then built a few pieces per frame.
const Kit = preload("res://scripts/world/kit.gd")
const Solids = preload("res://scripts/world/solids.gd")
const P := 46.0 # one block and one road
const N := 6 # blocks to each side of the square
const EDGE := 262.0 # how far a person can go
const TOP := 175.0
const GATE := Vector3(0, 0, -6)
const PLAIN := 0.0
const WINDOWS := 0.2
const BANDS := 0.45
const GLASS := 0.7
const LIGHT := 1.0
const CELLS := {0.2: Vector2(2.3, 3.1), 0.45: Vector2(5.2, 3.1), 0.7: Vector2(1.5, 3.3)}
const DARK := Color(0.06, 0.065, 0.08)
const GREY := Color(0.42, 0.43, 0.46)
const SHOPS := [["ตีบวก 24 ชม.", Color(1.0, 0.55, 0.15)], ["ร้านยา", Color(0.25, 1.0, 0.55)], ["โรงฝึกดาบ", Color(1.0, 0.25, 0.45)], ["คาเฟ่เหนือเมฆ", Color(1.0, 0.75, 0.35)], ["ตลาดเวท", Color(0.75, 0.40, 1.0)], ["เกราะมือสอง", Color(0.30, 0.75, 1.0)]]
const SHOP_AT := [[Vector3(-31.4, 9.5, -8), PI / 2], [Vector3(31.4, 10.5, -6), -PI / 2], [Vector3(-31.4, 17, 7), PI / 2], [Vector3(31.4, 18, 8), -PI / 2], [Vector3(-46, 12, -31.4), 0.0], [Vector3(46, 13, -31.4), 0.0]]

var solids: Solids
var rng := RandomNumberGenerator.new()
var hard := {} # chunk -> [vertices, normals, colours, uv, uv2, index]
var trees := {} # cell -> transforms
var lamps := {}
var cars := {} # cell -> [transform, paint]
var signs: Array = [] # [Label3D, words, colour, words in danger]
var train: Node3D
var facade := ShaderMaterial.new()
var prop := ShaderMaterial.new()
var halo := ShaderMaterial.new()
var ranged: Array = [] # [node, far end at full quality]
var _t := 0.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 23
	var pal := [Color(0.34, 0.35, 0.38), Color(0.20, 0.25, 0.32), Color(0.40, 0.36, 0.32), Color(0.13, 0.16, 0.22), Color(0.27, 0.30, 0.34), Color(0.12, 0.20, 0.28)]
	for i in range(-N, N + 1):
		for j in range(-N, N + 1):
			var c := Vector3(i * P, 0, j * P)
			_lamps_of(c, i, j)
			if (i == 0 and j == 0) or (i == 0 and j == -1):
				continue
			if i == 0 and j > 0:
				_avenue(c)
				continue
			if (i == -2 and j == 1) or (i == 2 and j == -1) or (i == -1 and j == 3) or (i == 4 and j == 2):
				for q in 13:
					_tree(c + Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-13, 13)), rng.randf_range(0.8, 1.4))
				continue
			_block(c, i, j, pal)
	_tower()
	_square()
	_railway()
	_cars()

# ---------------------------------------------------------------- what stands where
func _block(c: Vector3, i: int, j: int, pal: Array) -> void:
	var tall := clampf(1.35 - Vector2(i, j).length() * 0.16, 0.32, 1.0)
	if j > 0 and absi(i) <= 1: # keep the view from the avenue to the square open
		tall *= 0.42
	var lots: Array
	match rng.randi() % 3:
		0: lots = [[Vector3.ZERO, Vector2(28, 28)]]
		1: lots = [[Vector3(-7.4, 0, 0), Vector2(13.4, 28)], [Vector3(7.4, 0, 0), Vector2(13.4, 28)]]
		_: lots = [[Vector3(-7.4, 0, -7.4), Vector2(13.4, 13.4)], [Vector3(7.4, 0, -7.4), Vector2(13.4, 13.4)], [Vector3(-7.4, 0, 7.4), Vector2(13.4, 13.4)], [Vector3(7.4, 0, 7.4), Vector2(13.4, 13.4)]]
	for l in lots:
		var p: Vector3 = c + l[0]
		var s: Vector2 = l[1]
		var h := (rng.randf_range(16, 40) + pow(rng.randf(), 1.8) * 112.0 * tall) * lerpf(0.6, 1.0, tall)
		var col: Color = pal[rng.randi() % pal.size()] * rng.randf_range(0.8, 1.15)
		var kind: float = [WINDOWS, WINDOWS, BANDS, GLASS][rng.randi() % 4] if h > 40.0 else WINDOWS
		if h > 62.0: # towers step back as they rise
			box(p + Vector3(0, h * 0.13, 0), Vector3(s.x, h * 0.26, s.y), col, kind)
			box(p + Vector3(0, h * 0.57, 0), Vector3(s.x * 0.84, h * 0.62, s.y * 0.84), col, kind)
			box(p + Vector3(0, h * 0.94, 0), Vector3(s.x * 0.60, h * 0.12, s.y * 0.60), col, kind)
			box(p + Vector3(0, h + 5, 0), Vector3(0.35, 10, 0.35), DARK, PLAIN, false)
			box(p + Vector3(0, h + 10.3, 0), Vector3(0.7, 0.7, 0.7), Color(1.0, 0.12, 0.08), LIGHT, false)
			var e: Color = [Color(0.2, 0.7, 1.0), Color(1.0, 0.35, 0.7), Color(1.0, 0.7, 0.3), Color(0.4, 1.0, 0.8)][rng.randi() % 4]
			box(p + Vector3(0, h * 0.88 + 0.1, 0), Vector3(s.x * 0.86, 0.35, s.y * 0.86), e, LIGHT, false)
		else:
			box(p + Vector3(0, h * 0.5, 0), Vector3(s.x, h, s.y), col, kind)
			for q in 3:
				box(p + Vector3(rng.randf_range(-0.3, 0.3) * s.x, h + 0.9, rng.randf_range(-0.3, 0.3) * s.y), Vector3(rng.randf_range(2, 4), 1.8, rng.randf_range(2, 4)), DARK, PLAIN)

func _avenue(c: Vector3) -> void:
	for q in 8:
		_tree(c + Vector3((1.0 if q % 2 == 0 else -1.0) * rng.randf_range(10.5, 13.0), 0, -13.5 + q * 3.8), rng.randf_range(0.75, 1.1))
	box(c + Vector3(0, 0.25, 0), Vector3(9.4, 0.5, 27), GREY, PLAIN)
	box(c + Vector3(0, 0.5, 0), Vector3(8.4, 0.06, 26), Color(0.03, 0.10, 0.16), PLAIN, false)

## The hunters' tower: tasks, team, forge and training are all inside.
func _tower() -> void:
	var c := Vector3(0, 0, -P - 4)
	var g := Color(0.16, 0.24, 0.36)
	box(c + Vector3(0, 9, 0), Vector3(38, 18, 28), g, GLASS)
	box(c + Vector3(0, 71, -2), Vector3(22, 106, 20), g, GLASS)
	box(c + Vector3(-13, 51, -2), Vector3(6, 66, 14), g, GLASS)
	box(c + Vector3(13, 57, -2), Vector3(6, 78, 14), g, GLASS)
	var blue := Color(0.25, 0.70, 1.0)
	for x in [-11.2, 11.2]:
		box(c + Vector3(x, 71, 8.2), Vector3(0.5, 106, 0.5), blue, LIGHT, false)
	box(c + Vector3(0, 18.4, 14.1), Vector3(38.4, 0.5, 0.4), blue, LIGHT, false)
	box(c + Vector3(0, 124.3, 8.2), Vector3(22.8, 0.5, 0.4), blue, LIGHT, false)
	box(c + Vector3(0, 134, -2), Vector3(0.9, 20, 0.9), DARK, PLAIN)
	_sign(c + Vector3(0, 13.4, 14.3), 0.0, "ศูนย์ฮันเตอร์", 4.2, blue, "ศูนย์ฮันเตอร์")
	for i in 4:
		box(c + Vector3(0, 0.2 + i * 0.32, 18.2 - i * 0.9), Vector3(24, 0.4, 6 - i * 0.6), GREY, PLAIN)

func _square() -> void:
	for i in SHOPS.size():
		var at: Array = SHOP_AT[i]
		_sign(at[0], at[1], SHOPS[i][0], 2.7, SHOPS[i][1], "เตือนภัย" if i % 2 == 0 else "ประตูเปิด")
	for i in 12:
		var a := TAU * (i + 0.5) / 12
		var p := Vector3(sin(a) * 27.5, 0, cos(a) * 27.5)
		if absf(p.x) < 9.0:
			continue
		box(p + Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 3.2), GREY, PLAIN)
		_tree(p + Vector3(0, 0.6, 0), 0.85, false)

func _railway() -> void:
	var z := P * 1.5
	for i in range(-6, 6):
		box(Vector3((i + 0.5) * P, 10.2, z), Vector3(P, 1.4, 6.4), GREY, PLAIN)
		for q in [-3.1, 3.1]:
			box(Vector3((i + 0.5) * P, 11.4, z + q), Vector3(P, 1.0, 0.25), DARK, PLAIN)
	for i in range(-12, 12):
		box(Vector3(i * 23.0 + 11.5, 4.75, z), Vector3(1.8, 9.5, 1.8), GREY, PLAIN)

func _lamps_of(c: Vector3, i: int, j: int) -> void:
	for q in [Vector3(15.2, 0, 15.2), Vector3(-15.2, 0, -15.2), Vector3(15.2, 0, -15.2), Vector3(-15.2, 0, 15.2)]:
		if i == 0 and j == 0: # the square stays free for fights
			continue
		var p: Vector3 = c + q
		_put(lamps, p, Transform3D(Basis(Vector3.UP, 0.0 if q.x > 0 else PI), p))
		solids.add(p + Vector3(0, 3.5, 0), Vector3(0.26, 7, 0.26))

func _cars() -> void:
	var paint := [Color(0.75, 0.76, 0.80), Color(0.06, 0.07, 0.09), Color(0.50, 0.06, 0.05), Color(0.08, 0.18, 0.42), Color(0.85, 0.52, 0.08), Color(0.32, 0.34, 0.38)]
	var taken := {}
	for n in 210:
		var road := (rng.randi_range(-5, 4) + 0.5) * P
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var slot := rng.randi_range(-40, 40)
		var u := slot * 6.0
		if absf(wrapf(u, -P * 0.5, P * 0.5)) > 12.5: # not on a crossing
			continue
		if absf(road) < 30.0 and absf(u) < 34.0: # not round the square
			continue
		var along := rng.randf() < 0.5
		var key := Vector3i(int(road + side), slot, int(along))
		if taken.has(key):
			continue
		taken[key] = true
		var at := road + side * 5.7
		var p := Vector3(u, 0, at) if along else Vector3(at, 0, u)
		var yaw := (PI / 2 if side > 0 else -PI / 2) if along else (PI if side > 0 else 0.0)
		_put(cars, p, [Transform3D(Basis(Vector3.UP, yaw), p), paint[rng.randi() % paint.size()]])
		solids.add(p + Vector3(0, 0.8, 0), Vector3(4.4, 1.6, 1.9) if along else Vector3(1.9, 1.6, 4.4))

func _tree(p: Vector3, s: float, wall := true) -> void:
	_put(trees, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	if wall:
		solids.add(p + Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.5))

func _put(d: Dictionary, p: Vector3, what) -> void:
	var c := Vector2i(floori((p.x + P * 0.5) / (P * 2.0)), floori((p.z + P * 0.5) / (P * 2.0)))
	if not d.has(c):
		d[c] = []
	d[c].append(what)

func _sign(p: Vector3, yaw: float, t: String, size: float, c: Color, danger: String) -> void:
	var w := t.length() * size * 0.62 + size * 0.7
	var across := Vector3(w, size * 1.75, 0.5) if absf(sin(yaw)) < 0.5 else Vector3(0.5, size * 1.75, w)
	box(p, across, DARK, PLAIN, false)
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/world/chonburi.ttf")
	l.font_size = 80
	l.pixel_size = size / 80.0
	l.outline_size = 0
	l.double_sided = false
	l.shaded = false
	l.transform = Transform3D(Basis(Vector3.UP, yaw), p + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.30))
	l.visibility_range_end = 190.0
	add_child(l)
	signs.append([l, t, c, danger])

## One upright box: seen by everyone and, if wanted, felt by everyone.
func box(c: Vector3, s: Vector3, col: Color, kind: float, wall := true) -> void:
	if wall:
		solids.add(c, s)
	var key := Vector2i(floori((c.x + P * (N + 0.5)) / (P * 3.0)), floori((c.z + P * (N + 0.5)) / (P * 3.0)))
	if not hard.has(key):
		hard[key] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	_faces(hard[key], c, s, col, kind)

static func _faces(m: Array, c: Vector3, s: Vector3, col: Color, kind: float) -> void:
	col = Color(minf(col.r, 1.0), minf(col.g, 1.0), minf(col.b, 1.0), kind)
	var h := s * 0.5
	var cell: Vector2 = CELLS.get(kind, Vector2(3, 3))
	for f in [[Vector3(1, 0, 0), Vector3(0, 0, -1), s.z], [Vector3(-1, 0, 0), Vector3(0, 0, 1), s.z], [Vector3(0, 0, 1), Vector3(1, 0, 0), s.x], [Vector3(0, 0, -1), Vector3(-1, 0, 0), s.x], [Vector3(0, 1, 0), Vector3(1, 0, 0), s.x]]:
		var n: Vector3 = f[0]
		var x: Vector3 = f[1]
		var y := n.cross(x)
		var o := c + n * h
		var a := x * h.dot(x.abs())
		var b := y * h.dot(y.abs())
		var w: float = f[2]
		var cols := maxf(1.0, roundf(w / cell.x)) # whole windows only
		var y0 := c.y - h.y if n.y < 0.5 else 0.0
		var y1 := c.y + h.y if n.y < 0.5 else s.z
		var at: int = m[0].size()
		m[0].append_array(PackedVector3Array([o - a - b, o - a + b, o + a + b, o + a - b]))
		m[1].append_array(PackedVector3Array([n, n, n, n]))
		m[2].append_array(PackedColorArray([col, col, col, col]))
		m[3].append_array(PackedVector2Array([Vector2(0, y0 / cell.y), Vector2(0, y1 / cell.y), Vector2(cols, y1 / cell.y), Vector2(cols, y0 / cell.y)]))
		var shift := absf(c.x * 0.37 + c.z * 0.61) # so that neighbours do not have the same shops
		m[4].append_array(PackedVector2Array([Vector2(shift, y0), Vector2(shift, y1), Vector2(shift + w, y1), Vector2(shift + w, y0)]))
		m[5].append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))

# ---------------------------------------------------------------- building it
## Yields between pieces so that the loading screen keeps moving.
func build() -> void:
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	facade.shader = load("res://shaders/world/facade.gdshader")
	facade.set_shader_parameter("noise", noise)
	prop.shader = load("res://shaders/world/prop.gdshader")
	halo.shader = load("res://shaders/world/halo.gdshader")
	halo.set_shader_parameter("glow", load("res://assets/world/glow.png"))
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1500, 1500)
	g.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/world/street.gdshader")
	gm.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	gm.set_shader_parameter("noise", noise)
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	for key in hard:
		_mesh(hard[key], true)
		await get_tree().process_frame
	hard.clear()
	_far_city()
	_emblem()
	await get_tree().process_frame
	var t_near := _tree_mesh(3, 6, 3)
	var t_far := _tree_mesh(1, 5, 2)
	for c in trees:
		_ranged(_many(t_near, trees[c]), 0.0, 105.0, true)
		_ranged(_many(t_far, trees[c]), 105.0, 330.0, false)
	await get_tree().process_frame
	var lamp := _lamp_mesh()
	var quad := QuadMesh.new()
	for c in lamps:
		_ranged(_many(lamp, lamps[c]), 0.0, 170.0, false)
		var l := []
		for x in lamps[c]:
			l.append(Transform3D(Basis.from_scale(Vector3.ONE * 5.0), x * Vector3(1.9, 7.3, 0)))
		var h := _many(quad, l, halo, Color(1.0, 0.72, 0.42, 0.42))
		_ranged(h, 0.0, 200.0, false)
	await get_tree().process_frame
	var car := _car_mesh()
	for c in cars:
		_ranged(_many(car, cars[c]), 0.0, 170.0, false)
	_train()
	danger(false, 0.0)

func _mesh(m: Array, shade: bool) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m[0]
	a[Mesh.ARRAY_NORMAL] = m[1]
	a[Mesh.ARRAY_COLOR] = m[2]
	a[Mesh.ARRAY_TEX_UV] = m[3]
	a[Mesh.ARRAY_TEX_UV2] = m[4]
	a[Mesh.ARRAY_INDEX] = m[5]
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	me.surface_set_material(0, facade)
	var mi := MeshInstance3D.new()
	mi.mesh = me
	if not shade:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _far_city() -> void:
	var m := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	for i in 330:
		var a := rng.randf() * TAU
		var r := rng.randf_range(400, 720)
		var h := rng.randf_range(20, 70) + pow(rng.randf(), 3.0) * 120.0
		_faces(m, Vector3(sin(a) * r, h * 0.5 - 1, cos(a) * r), Vector3(rng.randf_range(14, 30), h, rng.randf_range(14, 30)), Color(0.24, 0.26, 0.32), WINDOWS)
	_mesh(m, false)

func _emblem() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(19, 19)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/emblem.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = Vector3(0, 98, -P - 4 + 8.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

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

static func _tree_mesh(blobs: int, seg: int, rings: int) -> Mesh:
	var st := _start()
	var t := CylinderMesh.new()
	t.radial_segments = 5 if blobs > 1 else 3
	t.rings = 0
	t.cap_top = false
	t.cap_bottom = false
	t.top_radius = 0.16
	t.bottom_radius = 0.30
	t.height = 3.6
	_prim(st, t, Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0)), Color(0.20, 0.14, 0.10, 0))
	var b := SphereMesh.new()
	b.radial_segments = seg
	b.rings = rings
	for q in blobs:
		var a := q * 2.1
		var u := Vector3(sin(a) * 0.95, 4.5 + (q % 2) * 0.9, cos(a) * 0.95) if blobs > 1 else Vector3(0, 4.7, 0)
		var z := Vector3(2.7, 2.4, 2.7) if blobs > 1 else Vector3(3.9, 3.5, 3.9)
		_prim(st, b, Transform3D(Basis(Vector3.UP, a).scaled(z), u), Color(0.07, 0.15, 0.06, 0).lerp(Color(0.14, 0.25, 0.08, 0), 0.5 * q))
	return _end(st)

static func _lamp_mesh() -> Mesh:
	var st := _start()
	_cube(st, Vector3(0, 3.6, 0), Vector3(0.2, 7.2, 0.2), Color(0.10, 0.11, 0.13, 0.0))
	_cube(st, Vector3(1.0, 7.3, 0), Vector3(2.0, 0.12, 0.14), Color(0.10, 0.11, 0.13, 0.0))
	_cube(st, Vector3(1.9, 7.2, 0), Vector3(0.9, 0.12, 0.36), Color(1.0, 0.78, 0.50, 1.0))
	return _end(st)

static func _car_mesh() -> Mesh:
	var st := _start()
	_cube(st, Vector3(0, 0.72, 0), Vector3(1.9, 0.72, 4.4), Color(1, 1, 1, 0), 1.0)
	_cube(st, Vector3(0, 1.36, 0.25), Vector3(1.62, 0.6, 2.3), Color(0.03, 0.04, 0.06, 0))
	_cube(st, Vector3(0, 0.3, 0), Vector3(1.96, 0.5, 3.3), Color(0.02, 0.02, 0.025, 0))
	for q in [-0.62, 0.62]:
		_cube(st, Vector3(q, 0.8, -2.2), Vector3(0.42, 0.2, 0.08), Color(1.0, 0.95, 0.8, 1))
		_cube(st, Vector3(q, 0.85, 2.2), Vector3(0.42, 0.16, 0.08), Color(1.0, 0.06, 0.04, 1))
	return _end(st)

func _train() -> void:
	var st := _start()
	for i in 4:
		var x := (i - 1.5) * 17.4
		_cube(st, Vector3(x, 0, 0), Vector3(16.8, 3.4, 3.2), Color(0.62, 0.64, 0.68, 0))
		_cube(st, Vector3(x, 0.45, 0), Vector3(15.0, 1.1, 3.3), Color(0.42, 0.28, 0.14, 1))
		_cube(st, Vector3(x, -0.9, 0), Vector3(16.8, 0.2, 3.3), Color(0.12, 0.42, 0.75, 1))
	var mi := MeshInstance3D.new()
	mi.mesh = _end(st)
	mi.material_override = prop
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	train = mi
	add_child(mi)

# ---------------------------------------------------------------- living in it
func tick(dt: float) -> void:
	_t += dt
	if train:
		train.position = Vector3(fposmod(_t * 17.0, 900.0) - 450.0, 12.7, P * 1.5)

## The city notices the gate: signs warn, shop fronts turn red, windows light up.
func danger(on: bool, k: float) -> void:
	facade.set_shader_parameter("alarm", k)
	facade.set_shader_parameter("night", lerpf(0.85, 1.0, k))
	for s in signs:
		var l: Label3D = s[0]
		var c: Color = Color(1.0, 0.20, 0.14) if on and s[3] != s[1] else s[2]
		l.text = s[3] if on else s[1]
		l.modulate = Color(c.r * 1.5 + 0.12, c.g * 1.5 + 0.12, c.b * 1.5 + 0.12)

func set_quality(level: int) -> void:
	for n in ranged:
		n.visibility_range_end = n.get_meta("to") * [0.65, 0.85, 1.0][level]

func height(_x: float, _z: float) -> float:
	return 0.0

func spawn() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 25))

## Shop doors round the square and the hunters' tower: what the monsters go for.
func targets() -> Array:
	var o := [Vector3(0, 0, -29)]
	for q in SHOP_AT:
		var n := Basis(Vector3.UP, q[1]) * Vector3(0, 0, 1)
		o.append(Vector3(q[0].x, 0, q[0].z) + n * 1.6)
	return o
