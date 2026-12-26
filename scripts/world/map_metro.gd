extends "res://scripts/world/map_base.gd"
## The home city: towers, avenue, elevated railway and the square where the gate opens.
## Everything is planned first (so walls work at once) and then built a few pieces per frame.
const P := 46.0 # one block and one road
const N := 6 # blocks to each side of the square
const EDGE := 262.0 # how far a person can go
const TOP := 175.0
const GATE := Vector3(0, 0, -6)
const GATE_SCALE := 1.0
const GATE_CALM := false # an open gate turns the sky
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

const Crowd = preload("res://scripts/world/crowd.gd")
const Wreck = preload("res://scripts/world/wreck.gd")
var crowd := Crowd.new()
var wreck := Wreck.new()
var roofs: Array = [] # [middle, size] of flat roofs
var finds: Array = []
var stones: Array = []
var alarmed := 0.0
var gm := ShaderMaterial.new()
var ships: Array = []
var rings: Array = []
var shrubs: Array = []
var pools: Array = []
var night := 0.85
var hard := {} # chunk -> [vertices, normals, colours, uv, uv2, index]
var cars := {} # cell -> [transform, paint]
var signs: Array = [] # [Label3D, words, colour, words in danger]
var train: Node3D
var facade := ShaderMaterial.new()

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 23
	var pal := [Color(0.40, 0.40, 0.42), Color(0.18, 0.27, 0.38), Color(0.46, 0.34, 0.25), Color(0.12, 0.17, 0.27), Color(0.42, 0.24, 0.18), Color(0.10, 0.27, 0.32), Color(0.50, 0.44, 0.36)]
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
	wreck.solids = s
	_door(Vector3(0, 1.36, -35.92), 0.0, "guild", Color(0.25, 0.70, 1.0), 6.0, 6.4)
	_door(Vector3(-31.92, 0, -8), PI / 2, "forge", Color(1.0, 0.55, 0.15))
	_door(Vector3(-31.92, 0, 7), PI / 2, "dojo", Color(1.0, 0.25, 0.45))
	stones = [[_spot(15, 21, 1.6), -2.4, "จัตุรัสกลางเมือง"], [Vector3(-7, 124, -57), 0.0, "ยอดศูนย์ฮันเตอร์"], [_spot(-92, 46, 1.6), 0.0, "สวนตะวันตก"], [_spot(184, 92, 1.6), 0.0, "สวนตะวันออก"], [_spot(-46, 138, 1.6), 0.0, "สวนทางใต้"]]
	finds = [[Vector3(8, 124, -58), 0.6, 2], [_spot(-98, 38), 0.4, 0], [_spot(92, -52), 2.0, 0], [_spot(190, 84), 1.0, 0], [_spot(-40, 146), 2.6, 1]]
	for q in [Vector3(-60, 0, -60), Vector3(70, 0, 40), Vector3(-150, 0, -20), Vector3(140, 0, -140), Vector3(40, 0, 180), Vector3(-130, 0, 170)]: # on roofs, for those who fly
		roofs.sort_custom(func(a, b): return a[0].distance_squared_to(q) < b[0].distance_squared_to(q))
		for i in 5:
			var c: Vector3 = roofs[i][0]
			var e: Vector2 = roofs[i][1] * 0.5 - Vector2.ONE * 1.4
			var done := false
			for k in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var p := Vector3(c.x + e.x * k.x, c.y, c.z + e.y * k.y)
				if not solids.blocked(p.x, p.y, p.z, 1.1):
					finds.append([p, rng.randf() * TAU, 1])
					done = true
					break
			if done:
				roofs.remove_at(i)
				break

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
			roofs.append([Vector3(p.x, h, p.z), s])
			for q in 3:
				box(p + Vector3(rng.randf_range(-0.3, 0.3) * s.x, h + 0.9, rng.randf_range(-0.3, 0.3) * s.y), Vector3(rng.randf_range(2, 4), 1.8, rng.randf_range(2, 4)), DARK, PLAIN)

func _avenue(c: Vector3) -> void:
	for q in 8:
		_tree(c + Vector3((1.0 if q % 2 == 0 else -1.0) * rng.randf_range(10.5, 13.0), 0, -13.5 + q * 3.8), rng.randf_range(0.75, 1.1))
	for q in [-1.0, 1.0]:
		box(c + Vector3(4.45 * q, 0.25, 0), Vector3(0.5, 0.5, 27), GREY, PLAIN)
		box(c + Vector3(0, 0.25, 13.25 * q), Vector3(9.4, 0.5, 0.5), GREY, PLAIN)
		for i in 9:
			shrubs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), c + Vector3(6.4 * q, 0, -12.0 + i * 3.0)))
	solids.add(c + Vector3(0, 0.22, 0), Vector3(8.6, 0.44, 26.6))
	pools.append(c + Vector3(0, 0.42, 0))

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
		_tree(p + Vector3(0, 0.6, 0), 0.95, false)
		for k in 4:
			shrubs.append(Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3.ONE * 0.75), p + Vector3(1.0 * (1 if k % 2 else -1), 0.85, 1.0 * (1 if k > 1 else -1))))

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
	_materials()
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1500, 1500)
	g.mesh = pm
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
	_wonders()
	await get_tree().process_frame
	_grow(Color(0.20, 0.14, 0.10, 0), Color(0.07, 0.17, 0.05, 0), Color(0.26, 0.42, 0.11, 0))
	await get_tree().process_frame
	_light_lamps(_lamp_mesh(), Vector3(1.9, 7.3, 0), 5.0, Color(1.0, 0.72, 0.42, 0.42))
	await get_tree().process_frame
	var car := _car_mesh()
	for c in cars:
		_ranged(_many(car, cars[c]), 0.0, 170.0, false)
	_train()
	_hang_doors()
	add_child(wreck)
	add_child(crowd)
	crowd.start(car, prop, GATE)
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
	crowd.tick(dt)
	wreck.tick(dt)
	for q in ships:
		var a: float = q[3] + _t * q[4]
		q[0].transform = Transform3D(Basis(Vector3.UP, a - PI / 2), Vector3(sin(a) * q[1], q[2] + sin(_t * 0.2 + q[3]) * 2.0, cos(a) * q[1]))
	for i in rings.size():
		rings[i].rotation.y = _t * (0.25 if i == 0 else -0.4)
	if train:
		train.position = Vector3(fposmod(_t * 17.0, 900.0) - 450.0, 12.7, P * 1.5)

## The city notices the gate: signs warn, shop fronts turn red, windows light up.
func danger(on: bool, k: float) -> void:
	facade.set_shader_parameter("alarm", k)
	alarmed = k
	daylight(night)
	crowd.set_alarm(on)
	for s in signs:
		var l: Label3D = s[0]
		var c: Color = Color(1.0, 0.20, 0.14) if on and s[3] != s[1] else s[2]
		l.text = s[3] if on else s[1]
		l.modulate = Color(c.r * 1.5 + 0.12, c.g * 1.5 + 0.12, c.b * 1.5 + 0.12)

## Lamps and windows follow the hour, and the gate darkens every day.
func daylight(n: float) -> void:
	night = n
	var k := lerpf(n, 1.0, alarmed)
	facade.set_shader_parameter("night", k)
	gm.set_shader_parameter("glow", lerpf(0.25, 1.5, k))
	prop.set_shader_parameter("shine", lerpf(0.12, 1.0, smoothstep(0.1, 0.7, k)))
	halo.set_shader_parameter("shine", smoothstep(0.15, 0.8, k))

func turf(x: float, z: float) -> float:
	var b := Vector2i(roundi(x / P), roundi(z / P))
	var g := Vector2(absf(x - b.x * P), absf(z - b.y * P))
	if maxf(g.x, g.y) > 13.3:
		return 0.0
	if b.x == 0 and b.y > 0:
		return 0.0 if g.x < 5.9 else 0.75
	return 0.75 if b in [Vector2i(-2, 1), Vector2i(2, -1), Vector2i(-1, 3), Vector2i(4, 2)] and minf(g.x, g.y) > 1.8 else 0.0

## Green, water, ships of the air, turning rings over the tower and a landmark on the horizon.
func _wonders() -> void:
	var D = load(Decor)
	_meadow({"root": Vector3(0.060, 0.125, 0.030), "tip": Vector3(0.28, 0.44, 0.11), "dry": Vector3(0.50, 0.52, 0.18), "bloom_a": Vector3(1.0, 0.95, 0.90), "bloom_b": Vector3(1.0, 0.78, 0.25), "flowers": 0.10, "tall": 0.7})
	var by := {}
	for x in shrubs:
		_put(by, x.origin, x)
	for k in by:
		_ranged(_many(D.bush(Color(0.05, 0.14, 0.04, 0), Color(0.22, 0.38, 0.10, 0), Color(0.95, 0.42, 0.55, 0.0)), by[k]), 0.0, 85.0, false)
	for p in pools:
		_water(p, Vector2(8.5, 26.1), Vector3(0.02, 0.15, 0.24), Vector3(0.16, 0.30, 0.44), 0.45)
	var green := [] # gardens on the roofs
	for q in roofs:
		if q[0].length() < 230.0 and rng.randf() < 0.45:
			var e: Vector2 = q[1] * 0.5 - Vector2.ONE * 2.0
			for k in 3:
				green.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.6, 2.8)), q[0] + Vector3(e.x * (1 if k % 2 else -1), 0, e.y * (1 if k > 1 else -1))))
	_scenery_of(D.bush(Color(0.05, 0.14, 0.04, 0), Color(0.22, 0.38, 0.10, 0)), green, 260.0)
	var ship: Mesh = D.airship(Color(0.62, 0.66, 0.74), Color(0.12, 0.20, 0.34), Color(0.35, 0.80, 1.0))
	for i in 3:
		var n := _scenery_of(ship, [Transform3D(Basis.from_scale(Vector3.ONE * (2.2 + 0.5 * i)), Vector3.ZERO)])
		ships.append([n, 95.0 + i * 48.0, 96.0 + i * 26.0, i * 2.2, 0.020 - i * 0.004])
	for i in 2: # rings of light that turn round the spire
		var st := _start()
		var r := 15.0 - i * 4.5
		for k in 30:
			var a := TAU * k / 30
			if k % 10 == 9:
				continue
			_prim(st, BoxMesh.new(), Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(TAU * r / 30.0 * 0.96, 0.7 - 0.2 * i, 0.25)), Vector3(sin(a) * r, 0, cos(a) * r)), Color(0.30, 0.74, 1.0, 1.0))
		var m := MeshInstance3D.new()
		m.mesh = _end(st)
		m.material_override = prop
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(0, 131.0 + i * 6.0, -P - 6)
		add_child(m)
		rings.append(m)
	var st := _start() # the old broadcasting tower, far behind the houses
	for k in 4:
		var a := k * PI / 2 + PI / 4
		for j in 9:
			var w0 := 26.0 * pow(1.0 - j / 9.0, 1.7) + 1.4
			var w1 := 26.0 * pow(1.0 - (j + 1) / 9.0, 1.7) + 1.4
			var y0 := j * 26.0
			var y1 := (j + 1) * 26.0
			var u := Vector3(sin(a), 0, cos(a))
			var v := Vector3(sin(a + PI / 2), 0, cos(a + PI / 2))
			var c := Color(0.80, 0.20, 0.12, 0.0) if j % 2 == 0 else Color(0.80, 0.80, 0.82, 0.0)
			for e in [[u * w0 + Vector3(0, y0, 0), u * w1 + Vector3(0, y1, 0), 1.5], [u * w0 + Vector3(0, y0, 0), v * w1 + Vector3(0, y1, 0), 0.6], [v * w0 + Vector3(0, y0, 0), u * w1 + Vector3(0, y1, 0), 0.6], [u * w1 + Vector3(0, y1, 0), v * w1 + Vector3(0, y1, 0), 0.7]]:
				var d: Vector3 = e[1] - e[0]
				var y := d.normalized()
				var x := y.cross(Vector3(0.1, 0.2, 0.97)).normalized()
				_prim(st, BoxMesh.new(), Transform3D(Basis(x * e[2], d, x.cross(y) * e[2]), (e[0] + e[1]) * 0.5), c)
	_cube(st, Vector3(0, 142, 0), Vector3(15, 7, 15), Color(0.80, 0.82, 0.86, 0.0))
	_cube(st, Vector3(0, 142, 0), Vector3(15.3, 1.6, 15.3), Color(1.0, 0.72, 0.40, 1.0))
	_cube(st, Vector3(0, 254, 0), Vector3(1.2, 46, 1.2), Color(0.80, 0.20, 0.12, 0.0))
	_cube(st, Vector3(0, 278, 0), Vector3(2.2, 2.2, 2.2), Color(1.0, 0.20, 0.12, 1.0))
	var t := MeshInstance3D.new()
	t.mesh = _end(st)
	t.material_override = prop
	t.position = Vector3(-250, 0, -300)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t)

func focus(p: Vector3, _v: Vector3) -> void:
	crowd.here = p

func push(p: Vector3, r: float) -> Vector3:
	return crowd.push(p, r)

func set_quality(level: int) -> void:
	super.set_quality(level)
	crowd.set_quality(level)

## Leaves rubble and fire. Shop fronts get soot on the wall as well.
func strike(p: Vector3, size: float) -> int:
	var n := Vector3.ZERO
	for i in SHOP_AT.size():
		if p.distance_to(targets()[i + 1]) < 4.0:
			n = Basis(Vector3.UP, SHOP_AT[i][1]) * Vector3(0, 0, 1)
	return wreck.strike(p, size, n)

func chests() -> Array:
	return finds

func warps() -> Array:
	return stones

func reach() -> float:
	return EDGE + 6.0

func chart_ground(p: Vector3) -> Color:
	if maxf(absf(p.x), absf(p.z)) < 30.0:
		return Color(0.30, 0.34, 0.42)
	var g := Vector2(absf(fposmod(p.x + P * 0.5, P) - P * 0.5), absf(fposmod(p.z + P * 0.5, P) - P * 0.5))
	if maxf(g.x, g.y) > 16.0:
		return Color(0.10, 0.12, 0.16)
	var b := Vector2i(roundi(p.x / P), roundi(p.z / P))
	return Color(0.12, 0.24, 0.16) if (b.x == 0 and b.y > 0) or b in [Vector2i(-2, 1), Vector2i(2, -1), Vector2i(-1, 3), Vector2i(4, 2)] else Color(0.17, 0.20, 0.27)

func spawn() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 25))

## Shop doors round the square and the hunters' tower: what the monsters go for.
func targets() -> Array:
	var o := [Vector3(0, 0, -29)]
	for q in SHOP_AT:
		var n := Basis(Vector3.UP, q[1]) * Vector3(0, 0, 1)
		o.append(Vector3(q[0].x, 0, q[0].z) + n * 1.6)
	return o

func bound(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -EDGE, EDGE), p.y, clampf(p.z, -EDGE, EDGE))

func top() -> float:
	return TOP

## The gate is the only way out, and where it leads is decided when it opens.
func exits() -> Array:
	return [{"pos": GATE, "size": Vector3(14.0, 28.0, 1.6), "to": "gate"}] + doors
