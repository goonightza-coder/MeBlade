extends "res://scripts/world/map_land.gd"
## Dungeon: the forest of giants. Trunks as wide as houses, bridges of root, mushrooms that make a stair up a tree.
## Three spirit stones feed the thorns round the clearing before the heart tree.
const GATE := Vector3(0, 0, 112)
const SUN := Vector3(-0.40, 1.0, 0.30)
const HEART := Vector2(0, -66)
const POND := Vector2(56, -4)
const CLIMB := Vector2(-31, 44) # the tree one can walk up
var giants: Array = [] # [place, radius, height, turn]
var limbs: Array = [] # [points, thickness]
var caps: Array = [] # big shelf mushrooms: [transform, tint]
var crowns: Array = []
var bark := ShaderMaterial.new()
var leaf := ShaderMaterial.new()
var nest := Vector3.ZERO

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	return land_noise.get_noise_2d(x, z) * 7.0 + land_noise.get_noise_2d(x * 3.1 + 90.0, z * 3.1) * 1.6 + 1.0 + smoothstep(118.0, 156.0, r) * 24.0
var land_noise := FastNoiseLite.new()

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 31
	land_noise.seed = 4
	land_noise.frequency = 0.012
	land_noise.fractal_octaves = 2
	limit = 128.0
	sky_top = 62.0
	ring = 14.0
	hue = Color(0.45, 1.0, 0.55)
	veil_hue = Vector3(0.16, 0.62, 0.30)
	pale = Color(0.62, 0.70, 0.62)
	slate = Color(0.13, 0.20, 0.16)
	lit = Color(0.65, 1.0, 0.55)
	paths = [[Vector2(0, 116), Vector2(4, 84), 3.6], [Vector2(4, 84), Vector2(-12, 58), 3.4], [Vector2(-12, 58), Vector2(0, 26), 3.4], [Vector2(0, 26), Vector2(0, -22), 3.6],
		[Vector2(4, 84), Vector2(46, 70), 2.6], [Vector2(46, 70), Vector2(66, 34), 2.6], [Vector2(0, 26), Vector2(66, 34), 2.6], [Vector2(0, 26), Vector2(-40, 14), 2.6], [Vector2(-40, 14), Vector2(-74, -6), 2.6],
		[Vector2(66, 34), Vector2(74, -20), 2.4], [Vector2(74, -20), Vector2(56, -70), 2.4], [Vector2(-74, -6), Vector2(-62, -62), 2.4], [Vector2(-12, 58), Vector2(-31, 52), 2.4]]
	level_ground = [[0, 108, 13, 0.6], [66, 34, 11, 1.6], [-74, -6, 11, 2.2], [56, -72, 11, 2.6], [0, 24, 10, 0.8], [0, -34, 20, 1.4], [-62, -64, 8, 3.0], [46, 72, 7, 1.0], [HEART.x, HEART.y, 16, 2.4], [POND.x, POND.y, 6.0, -1.5], [CLIMB.x, CLIMB.y, 9, 1.4]]
	_raise()
	lord = on(0, -34)
	roots_at = [on(66, 34), on(-74, -6), on(56, -72)]
	_giants()
	_fence()
	_plan_seals(1.7, 5.0)
	_stair()
	_shrines()
	foes = [on(4, 80), on(-6, 46), on(0, 22), on(44, 66), on(60, 28), on(-40, 14), on(-68, -2), on(74, -16), on(54, -64), on(-62, -62)]
	stones = [[_spot(9, 98, 1.6), 2.6, "ปากทางป่ายักษ์"], [_spot(-9, 24, 1.6), 0.0, "ลานกลางป่า"], [nest + Vector3(2.0, 0, 0.6), -1.6, "รังบนยอดไม้"]]
	finds = [[nest + Vector3(-2.2, 0, 0), 1.2, 2], [_spot(72, 40), -2.4, 0], [_spot(-81, -10), 1.2, 0], [_spot(62, -78), -0.6, 1], [_spot(-66, -70), 0.6, 1], [_spot(100, -50), 0.6, 0], [_spot(-100, 60), 0.6, 0]]

# ---------------------------------------------------------------- the giants
func _giant(x: float, z: float, r: float, h: float) -> void:
	var p := on(x, z) - Vector3(0, 0.6, 0)
	giants.append([p, r, h, rng.randf() * TAU])
	solids.post(p - Vector3(0, 4, 0), r * 1.02, h + 4.0)
	var n := 5 + rng.randi() % 3
	for i in n: # roots that run out over the ground
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / n
		var l := r * rng.randf_range(1.7, 2.7)
		var pts := []
		var bend := rng.randf_range(-0.5, 0.5)
		for k in 7:
			var u := k / 6.0
			var b := a + bend * u * u
			var d := r * 0.75 + l * u
			var q := on(x + sin(b) * d, z + cos(b) * d)
			if _on_road(q.x, q.z, 0.3) and k > 1: # paths stay open
				break
			pts.append(q + Vector3(0, r * 0.75 * pow(1.0 - u, 2.2) - 0.25 * u, 0))
		if pts.size() < 3:
			continue
		limbs.append([pts, r * 0.34])
		for k in range(1, pts.size()):
			var t := lerpf(r * 0.34, r * 0.07, float(k) / pts.size())
			solids.post(pts[k] - Vector3(0, 3.0, 0), t * 0.9, 3.0 + t * 0.8)
	for i in (5 if Vector2(x, z).length() < 130.0 else 3): # what one sees of the crown from below
		var a := TAU * i / 5 + rng.randf()
		var d := r * rng.randf_range(1.6, 3.0)
		crowns.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(r * rng.randf_range(3.4, 4.8), r * rng.randf_range(1.7, 2.5), r * rng.randf_range(3.4, 4.8))), p + Vector3(sin(a) * d, h * rng.randf_range(0.80, 1.02), cos(a) * d)))
	for i in 3:
		var a := rng.randf() * TAU
		var y := h * rng.randf_range(0.50, 0.74)
		var pts := []
		for k in 5:
			var u := k / 4.0
			pts.append(p + Vector3(sin(a) * (r * 0.5 + u * r * 3.0), y + u * u * r * 1.6 + u * r * 0.6, cos(a) * (r * 0.5 + u * r * 3.0)))
		limbs.append([pts, r * 0.24])

func _giants() -> void:
	_giant(HEART.x, HEART.y, 12.5, 96)
	_giant(CLIMB.x, CLIMB.y, 5.0, 74)
	for q in [[24, 56, 5.4, 78], [-26, 78, 4.6, 70], [30, 96, 5.0, 72], [-34, 104, 5.4, 74], [26, 6, 4.8, 72], [-24, -4, 5.6, 80], [44, 14, 4.4, 66], [-52, 40, 5.4, 76], [90, 54, 5.6, 78], [92, 6, 5.0, 74], [50, -28, 5.8, 80], [-46, -36, 5.8, 80], [-96, 22, 5.6, 76], [-98, -40, 5.6, 78], [34, -92, 5.4, 78], [-32, -104, 5.8, 80], [86, -62, 5.2, 74], [-78, -92, 5.4, 78], [72, 92, 5.4, 74], [-74, 84, 5.6, 78]]:
		_giant(q[0] + rng.randf_range(-2, 2), q[1] + rng.randf_range(-2, 2), q[2], q[3])
	for i in 26: # the rim of the wood
		var a := TAU * (i + 0.5) / 26
		var r := rng.randf_range(136, 142)
		if absf(wrapf(a, -PI, PI)) < 0.08:
			continue
		_giant(sin(a) * r, cos(a) * r, rng.randf_range(4.5, 6.0), rng.randf_range(66, 82))
	# a bridge of root over the path and one to crawl under
	for q in [[Vector3(-17, 0, 70), Vector3(14, 0, 74), 11.0, 1.5], [Vector3(-13, 0, 6), Vector3(14, 0, 2), 9.5, 1.3], [Vector3(54, 0, 46), Vector3(78, 0, 48), 9.0, 1.2]]:
		var pts := []
		for k in 15:
			var u := k / 14.0
			var g: Vector3 = (q[0] as Vector3).lerp(q[1], u)
			pts.append(Vector3(g.x, height(g.x, g.z) - 1.5 + sin(u * PI) * q[2], g.z + sin(u * 7.0) * 1.2))
		limbs.append([pts, q[3]])
		for k in pts.size():
			var t: float = lerpf(q[3], q[3] * 0.18, k / 14.0)
			if pts[k].y - t > height(pts[k].x, pts[k].z) + 2.4 or not _on_road(pts[k].x, pts[k].z, 0.0):
				solids.post(pts[k] - Vector3(0, t, 0), t * 0.9, t * 1.9)

## Shelf mushrooms wind round a trunk; each is a step.
func _stair() -> void:
	var c := on(CLIMB.x, CLIMB.y)
	var y := c.y
	var n := 58
	var a := 0.4
	for i in n:
		y += 0.46
		var p := Vector3(c.x + sin(a) * 6.3, y, c.z + cos(a) * 6.3)
		solids.post(p - Vector3(0, 0.42, 0), 1.5, 0.42)
		caps.append([Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.75, 1.0, 1.75)), p), Color(0.95, 0.62, 0.40).lerp(Color(0.55, 0.85, 0.75), fposmod(i * 0.17, 1.0))])
		a += 0.235
	nest = Vector3(c.x + sin(a + 0.35) * 8.6, y + 0.2, c.z + cos(a + 0.35) * 8.6)
	solids.post(nest - Vector3(0, 0.7, 0), 5.0, 0.7)
	var m := _part(nest)
	_turn(m, nest, [Vector2(0.6, -2.6), Vector2(4.4, -0.9), Vector2(5.1, -0.5), Vector2(5.1, 0.0), Vector2(0.01, 0.0)], 14, Color(0.30, 0.20, 0.12), WOOD)
	for i in 9:
		var b := TAU * i / 9
		var q := nest + Vector3(sin(b) * 4.8, 0, cos(b) * 4.8)
		if Vector2(q.x - c.x, q.z - c.z).length() > 7.9:
			_plain(m, _spin(q, b), Vector3(0.18, 1.2, 0.18), Color(0.24, 0.15, 0.09), WOOD)

func _shrines() -> void:
	var g := on(-62, -71.5) - Vector3(0, 0.8, 0) # a grave of the old ones; its door is the hidden way
	var h := _part(g)
	_box(h, _spin(g, 0.0), Vector3(7.6, 6.4, 6.0), pale * 0.62, [STONE, STONE, STONE, STONE], STONE)
	solids.add(g + Vector3(0, 3.2, 0), Vector3(7.6, 6.4, 6.0))
	for q in [-1.0, 1.0]:
		_box(h, _spin(g + Vector3(3.3 * q, 0, 3.2), 0.12 * q), Vector3(1.7, 6.8, 1.6), pale * 0.72, [STONE, STONE, STONE, STONE], STONE)
		_box(h, _spin(g + Vector3(3.3 * q, 2.4, 3.3), 0.12 * q), Vector3(0.3, 2.4, 1.62), lit * 0.8, [LIGHT, -1.0, -1.0, -1.0], -1.0)
		solids.add(g + Vector3(3.3 * q, 3.4, 3.2), Vector3(1.8, 6.8, 1.7))
	_box(h, _spin(g + Vector3(0, 6.2, 1.6), 0.05), Vector3(10.4, 1.5, 6.4), pale * 0.66, [STONE, STONE, STONE, STONE], STONE)
	solids.add(g + Vector3(0, 6.95, 1.6), Vector3(10.4, 1.5, 6.4))
	_door(on(-62, -68.42), 0.0, "vault", Color(0.45, 1.0, 0.55))
	for q in [Vector2(9, 32), Vector2(-9, 32), Vector2(10, 14), Vector2(-10, 14), Vector2(6.4, 100), Vector2(-6.4, 100), Vector2(17, -14), Vector2(-17, -14)]: # old gate posts
		var p := on(q.x, q.y) - Vector3(0, 0.4, 0)
		var m := _part(p)
		_turn(m, p, [Vector2(1.1, 0), Vector2(0.75, 0.7), Vector2(0.62, 4.0), Vector2(0.95, 4.4), Vector2(0.95, 4.9), Vector2(0.01, 5.6)], 7, pale)
		_box(m, _spin(p + Vector3(0, 2.0, 0), atan2(-q.x, 0.0)), Vector3(0.34, 1.2, 1.42), lit * 0.8, [LIGHT, LIGHT, -1.0, -1.0], -1.0)
		solids.post(p, 0.85, 5.4)

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	bark.shader = load("res://shaders/world/bark.gdshader")
	bark.set_shader_parameter("noise", noise)
	leaf.shader = load("res://shaders/world/sway.gdshader")
	_earth(noise)
	land.set_shader_parameter("one", Vector3(0.040, 0.066, 0.030))
	land.set_shader_parameter("two", Vector3(0.095, 0.135, 0.050))
	land.set_shader_parameter("path", Vector3(0.165, 0.130, 0.088))
	await get_tree().process_frame
	for i in giants.size():
		_trunk(giants[i])
		if i % 8 == 7:
			await get_tree().process_frame
	for k in hard:
		_commit(hard[k], mat, true)
	hard.clear()
	var st := {}
	for l in limbs:
		_limb(st, l[0], l[1])
	for k in st:
		var mi := MeshInstance3D.new()
		st[k].generate_normals()
		st[k].index()
		mi.mesh = st[k].commit()
		mi.material_override = bark
		add_child(mi)
	limbs.clear()
	await get_tree().process_frame
	var cr := []
	for x in crowns:
		cr.append([x, Color(1, 1, 1).lerp(Color(0.62, 0.86, 0.60), rng.randf())])
	_sow(_crown(), cr, leaf, 330.0)
	_sow(_cap(), caps, leaf, 170.0, true)
	await get_tree().process_frame
	_hang_doors(Color(0.17, 0.21, 0.17, 0.0))
	_undergrowth()
	_wonders()
	for i in roots_at.size():
		_seal(i, _spirit(), 3.6, 0.55)
	_curtain(noise)
	_shafts([[on(4, 82), 60.0, 9.0], [on(0, 24), 62.0, 13.0], [on(64, 36), 60.0, 9.0], [on(-72, -4), 60.0, 9.0], [on(6, -30), 64.0, 15.0], [on(-8, -40), 64.0, 9.0], [on(56, -70), 60.0, 9.0], [on(-34, 52), 60.0, 7.0], [on(26, 70), 60.0, 8.0]], Color(0.26, 0.27, 0.10))
	_air(110, Color(0.95, 1.0, 0.45), 0.30, Vector3(0.05, 0.03, 0.02), 0.7, 7.0)

func _trunk(g: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var seg := 18 if g[1] < 9.0 else 30
	var rows := [[1.75, -3.0], [1.42, 1.2], [1.14, 5.0], [1.0, 11.0], [0.92, 26.0], [0.80, 48.0], [0.62, 66.0], [0.20, 1.0]]
	for i in rows.size():
		var y: float = rows[i][1] if i < rows.size() - 1 else g[2]
		if i > 3 and i < rows.size() - 1:
			y = y / 74.0 * g[2]
		for j in seg + 1:
			var a: float = TAU * (j % seg) / seg
			var fold := 1.0 + (0.16 * sin(a * 5.0 + g[3]) + 0.07 * sin(a * 11.0 + g[3] * 3.0 + y * 0.08)) * (1.25 - minf(i, 5) * 0.17)
			var r: float = g[1] * rows[i][0] * fold
			var twist := y * 0.006
			st.set_uv(Vector2(a / TAU * roundf(TAU * g[1] / 6.25) * 6.25, y))
			if j == seg:
				st.set_uv(Vector2(roundf(TAU * g[1] / 6.25) * 6.25, y))
			st.add_vertex(g[0] + Vector3(sin(a + twist) * r, y, cos(a + twist) * r))
	for i in rows.size() - 1:
		for j in seg:
			var a := i * (seg + 1) + j
			for q in [a, a + seg + 1, a + 1, a + 1, a + seg + 1, a + seg + 2]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = bark
	add_child(mi)

func _limb(all: Dictionary, pts: Array, r: float) -> void:
	var k := Vector2i(floori((pts[0].x + 50.0) / 100.0), floori((pts[0].z + 50.0) / 100.0))
	if not all.has(k):
		all[k] = SurfaceTool.new()
		all[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = all[k]
	st.set_smooth_group(0)
	var side := 7
	var rows := []
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := t.cross(Vector3(0.21, 0.95, 0.13)).normalized()
		var y := x.cross(t)
		var w := lerpf(r, r * 0.18, float(i) / (pts.size() - 1))
		var row := []
		for j in side + 1:
			var a := TAU * (j % side) / side
			row.append([pts[i] + (x * cos(a) + y * sin(a)) * w, Vector2(j * TAU * r / side, i * r * 2.0)])
		rows.append(row)
	for i in pts.size() - 1:
		for j in side:
			for q in [rows[i][j], rows[i + 1][j], rows[i][j + 1], rows[i][j + 1], rows[i + 1][j], rows[i + 1][j + 1]]:
				st.set_uv(q[1])
				st.add_vertex(q[0])

static func _crown() -> Mesh:
	var st := _start()
	var s := SphereMesh.new()
	s.radial_segments = 9
	s.rings = 4
	var a := s.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		var v: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		var lump := 1.0 + 0.22 * sin(v.x * 9.0 + v.z * 7.0) + 0.13 * sin(v.z * 13.0 - v.y * 8.0)
		st.set_color(Color(0.050, 0.105, 0.030, 0.0).lerp(Color(0.24, 0.36, 0.09, 0.02), clampf(v.y + 0.5 + 0.3 * sin(v.x * 11.0) * sin(v.z * 12.0), 0, 1)))
		st.set_uv(Vector2(0, 0.4))
		st.set_normal(a[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(v * lump)
	return _end(st)

static func _cap() -> Mesh:
	var st := _start()
	var prof := [Vector2(0.10, -0.95), Vector2(0.30, -0.45), Vector2(0.86, -0.26), Vector2(1.0, -0.12), Vector2(0.88, 0.0), Vector2(0.01, 0.03)]
	var tone := [Color(0.55, 0.50, 0.42, 0), Color(0.75, 0.62, 0.45, 0.10), Color(0.95, 0.80, 0.55, 0.28), Color(0.80, 0.36, 0.20, 0.02), Color(0.72, 0.30, 0.16, 0.0)]
	for i in 5:
		for j in 11:
			var a := TAU * j / 11
			var b := TAU * (j + 1) / 11
			var u := Vector3(sin(a), 0, cos(a))
			var v := Vector3(sin(b), 0, cos(b))
			var q := [u * prof[i].x + Vector3(0, prof[i].y, 0), u * prof[i + 1].x + Vector3(0, prof[i + 1].y, 0), v * prof[i + 1].x + Vector3(0, prof[i + 1].y, 0), v * prof[i].x + Vector3(0, prof[i].y, 0)]
			var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[3]).normalized() * (1.0 if i < 5 else -1.0)
			if (i >= 3 and n.y < 0.0) or (i < 3 and n.y > 0.0):
				n = -n
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_color(tone[i] * (0.85 + 0.3 * float((j * 7) % 5) / 5.0) if i == 4 else tone[i])
				st.set_uv(Vector2.ZERO)
				st.set_normal(n)
				st.add_vertex(q[k])
	return _end(st)

static func _fern(n: int, l: float, c: Color) -> Mesh:
	var st := _start()
	for i in n:
		var a := TAU * i / n + 0.3 * sin(i * 5.0)
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(cos(a), 0, -sin(a))
		var p0 := Vector3(0, 0, 0)
		var p1 := u * l * 0.45 + Vector3(0, l * 0.55, 0)
		var p2 := u * l + Vector3(0, l * 0.36, 0)
		var w := l * 0.105
		for q in [[p0, 0.0], [p1 - v * w, 0.5], [p1 + v * w, 0.5], [p1 - v * w, 0.5], [p2, 1.0], [p1 + v * w, 0.5]]:
			st.set_color(Color(c * (0.55 + 0.75 * q[1]), 0.0))
			st.set_uv(Vector2(0, q[1]))
			st.set_normal((Vector3.UP + u * 0.4).normalized())
			st.add_vertex(q[0])
	return _end(st)

static func _shroom() -> Mesh:
	var st := _start()
	for q in [[Vector3(0, 0, 0), 1.0], [Vector3(0.42, 0, 0.16), 0.62], [Vector3(-0.26, 0, 0.36), 0.46]]:
		var c := CylinderMesh.new()
		c.radial_segments = 5
		c.rings = 0
		c.top_radius = 0.05
		c.bottom_radius = 0.08
		c.height = 0.6
		c.cap_bottom = false
		_prim(st, c, Transform3D(Basis.from_scale(Vector3.ONE * q[1]), q[0] + Vector3(0, 0.3 * q[1], 0)), Color(0.6, 0.7, 0.65, 0.15))
		var h := SphereMesh.new()
		h.is_hemisphere = true
		h.radius = 0.32
		h.height = 0.30
		h.radial_segments = 8
		h.rings = 2
		_prim(st, h, Transform3D(Basis.from_scale(Vector3.ONE * q[1]), q[0] + Vector3(0, 0.52 * q[1], 0)), Color(0.30, 0.85, 0.75, 0.85))
	return _end(st)

func _undergrowth() -> void:
	var l := []
	for p in _scatter(520, 6, 128, 0.2, 0.5):
		l.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.7)), p - Vector3(0, 0.05, 0)), Color(1, 1, 1).lerp(Color(1.25, 1.1, 0.55), rng.randf())])
	var low := ShaderMaterial.new()
	low.shader = leaf.shader
	low.set_shader_parameter("shy", 6.2)
	_sow(_fern(12, 1.25, Color(0.13, 0.27, 0.07)), l, low, 62.0)
	l = []
	var h := []
	for p in _scatter(150, 6, 126, 0.0, 0.4):
		var c := Color(1, 1, 1) if rng.randf() < 0.6 else Color(2.2, 0.55, 1.1)
		var s := rng.randf_range(0.7, 2.4)
		l.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p), c])
		if s > 1.6:
			h.append([Transform3D(Basis.from_scale(Vector3.ONE * s * 2.4), p + Vector3(0, s * 0.6, 0)), Color.WHITE])
	_sow(_shroom(), l, low, 95.0)
	var by := {}
	for q in h:
		_put(by, q[0].origin, q)
	for k in by:
		_ranged(_many(QuadMesh.new(), by[k], halo, Color(0.30, 0.95, 0.80, 0.30)), 0.0, 110.0, false)
	l = []
	for i in 46: # curtains of vines from the boughs
		var g: Array = giants[rng.randi() % giants.size()]
		var a := rng.randf() * TAU
		var d: float = g[1] * rng.randf_range(1.4, 2.8)
		l.append([Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.0, rng.randf_range(0.7, 1.3), 1.0)), g[0] + Vector3(sin(a) * d, g[2] * 0.66, cos(a) * d)), Color.WHITE])
	_sow(_hanging(), l, leaf, 150.0)

func turf(x: float, z: float) -> float:
	if Vector2(x, z).length() > 130.0 or height(x, z) < 0.05 and Vector2(x - POND.x, z - POND.y).length() < 14.0:
		return 0.0
	return clampf(1.25 - _path(x, z) * 2.6, 0.0, 1.0) if Vector2(x - lord.x, z - lord.z).length() > ring + 0.5 else 0.0

## A pond with lilies under a waterfall of light, lantern fruit in the boughs, glowing meadows.
func _wonders() -> void:
	_meadow({"root": Vector3(0.040, 0.066, 0.030), "tip": Vector3(0.20, 0.42, 0.09), "dry": Vector3(0.52, 0.58, 0.18), "bloom_a": Vector3(0.45, 0.85, 1.0), "bloom_b": Vector3(1.0, 0.85, 0.45), "flowers": 0.13, "tall": 1.25, "shine": 0.9})
	var y := -0.25
	_water(Vector3(POND.x, y, POND.y), Vector2(28, 28), Vector3(0.01, 0.16, 0.17), Vector3(0.16, 0.42, 0.36), 0.5)
	var st := _start()
	for i in 16: # lily pads and their flowers
		var a := i * 2.4
		var d := 1.6 + 1.25 * sqrt(i) * 1.6
		var p := Vector3(sin(a) * d, 0.03, cos(a) * d)
		var r := 0.42 + 0.22 * sin(i * 3.0)
		for k in 7:
			var e := TAU * k / 8 + a
			var f := TAU * (k + 1) / 8 + a
			for v in [p, p + Vector3(sin(f) * r, 0, cos(f) * r), p + Vector3(sin(e) * r, 0, cos(e) * r)]:
				st.set_color(Color(0.10, 0.30, 0.10, 0.0))
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		if i % 3 == 0:
			for k in 7:
				var e := TAU * k / 7
				var u := Vector3(sin(e), 0, cos(e))
				var w := Vector3(cos(e), 0, -sin(e)) * 0.10
				for v in [p + u * 0.05 - w, p + u * 0.34 + Vector3(0, 0.26, 0), p + u * 0.05 + w, p + u * 0.05 + w, p + u * 0.34 + Vector3(0, 0.26, 0), p + u * 0.05 - w]:
					st.set_color(Color(1.0, 0.62, 0.82, 0.35))
					st.set_uv(Vector2.ZERO)
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
	var lily := MeshInstance3D.new()
	lily.mesh = _end(st)
	lily.material_override = prop
	lily.position = Vector3(POND.x, y, POND.y)
	lily.visibility_range_end = 90.0
	add_child(lily)
	var l := []
	var g := {}
	for i in 64: # fruit like lanterns, hung on threads from the crowns
		var q: Array = giants[rng.randi() % giants.size()]
		if Vector2(q[0].x, q[0].z).length() > 118.0:
			continue
		var a := rng.randf() * TAU
		var d: float = q[1] * rng.randf_range(1.5, 3.2)
		var p: Vector3 = q[0] + Vector3(sin(a) * d, rng.randf_range(11.0, 27.0), cos(a) * d)
		var s := rng.randf_range(0.8, 1.7)
		l.append(Transform3D(Basis.from_scale(Vector3.ONE * s), p))
		_put(g, p, Transform3D(Basis.from_scale(Vector3.ONE * s * 5.0), p + Vector3(0, -0.4 * s, 0)))
	st = _start()
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	_prim(st, ball, Transform3D(Basis.from_scale(Vector3(0.75, 1.0, 0.75)), Vector3(0, -0.45, 0)), Color(1.0, 0.74, 0.30, 1.0))
	_cube(st, Vector3(0, 0.10, 0), Vector3(0.36, 0.12, 0.36), Color(0.12, 0.24, 0.06, 0.0))
	_cube(st, Vector3(0, 11.0, 0), Vector3(0.035, 22.0, 0.035), Color(0.10, 0.20, 0.05, 0.0))
	_scenery_of(_end(st), l, 260.0)
	for k in g:
		_ranged(_many(QuadMesh.new(), g[k], halo, Color(1.0, 0.72, 0.28, 0.34)), 0.0, 150.0, false)
	_cascades([[Vector3(HEART.x + 13.4, 46.0, HEART.y + 5.0), 5.0, 46.0, 1.2], [Vector3(HEART.x - 13.0, 52.0, HEART.y + 6.5), 4.0, 52.0, -1.1]], Vector3(0.55, 0.95, 0.80)) # sap of light runs down the heart tree

static func _hanging() -> Mesh:
	var st := _start()
	for k in 3:
		var o := Vector3(k * 0.9 - 0.9, 0, sin(k * 2.0) * 0.8)
		var l := 18.0 + 7.0 * sin(k * 3.0)
		for i in 5:
			var y0 := -l * i / 5.0
			var y1 := -l * (i + 1) / 5.0
			var w := 0.10 + 0.12 * (i % 2)
			for q in [Vector3(-w, y0, 0), Vector3(w, y0, 0), Vector3(0.0, y1, 0.05)]:
				st.set_color(Color(0.10, 0.20, 0.05, 0.0))
				st.set_uv(Vector2(0, -q.y / 14.0))
				st.set_normal(Vector3(0, 0.4, 0.9).normalized())
				st.add_vertex(o + q)
	return _end(st)

func _spirit() -> Node3D:
	var o := Node3D.new()
	var m := _lists()
	_turn(m, Vector3.ZERO, [Vector2(2.6, -0.4), Vector2(2.3, 0.35), Vector2(1.9, 0.4), Vector2(1.7, 0.8), Vector2(0.01, 0.8)], 11, pale * 0.8)
	for i in 5:
		var a := TAU * i / 5
		_box(m, _spin(Vector3(sin(a) * 1.5, 0.6, cos(a) * 1.5), a) * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3.ZERO), Vector3(0.95, 4.6 - (i % 2) * 1.1, 0.5), pale * 0.75, [STONE, STONE, STONE, STONE], STONE)
		_box(m, _spin(Vector3(sin(a) * 1.5, 1.4, cos(a) * 1.5), a) * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0, 0.02)), Vector3(0.16, 2.0, 0.54), Color(0.35, 1.0, 0.5), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	var mi := _commit(m, mat, true)
	mi.reparent(o, false)
	return o
