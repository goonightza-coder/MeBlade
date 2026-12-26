extends "res://scripts/world/map_fair.gd"
## Dungeon: the crystal kingdom. A village deep in snow, warm windows, a frozen lake, arches of ice over the way,
## and on its white cliff the palace that grew instead of being built. Dawn never ends here. Three frost hearts keep the veil.
const GATE := Vector3(0, 1.4, 112)
const SUN := Vector3(-0.75, 0.62, 0.55)
const LAKE := Vector3(42, 22, 21) # x, z, radius
const PALACE := Vector2(0, -88)
const HIGH := 24.0
const ICE := Color(0.36, 0.66, 1.0)
const LILAC := Color(0.66, 0.50, 1.0)
const SNOW := Color(0.70, 0.76, 0.88)

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length() + hills.get_noise_2d(x * 1.6 + 60.0, z * 1.6) * 14.0
	var y := 3.4 + hills.get_noise_2d(x, z) * 7.0 + 5.0 * smoothstep(30.0, -30.0, z)
	y += 10.0 * exp(-Vector2(x + 78, z + 50).length_squared() / 900.0) + 9.0 * exp(-Vector2(x - 84, z + 40).length_squared() / 800.0)
	y = lerpf(y, HIGH, 1.0 - smoothstep(25.0, 34.0, Vector2(x - PALACE.x, (z - PALACE.y) * 1.2).length() + hills.get_noise_2d(x * 3.0, z * 3.0) * 6.0))
	return lerpf(y, -7.0, smoothstep(118.0, 134.0, r))

func _taken(x: float, z: float, _room: float) -> bool:
	return Vector2(x, z).length() > 104.0 or z < -4.0 or Vector2(x - LAKE.x, z - LAKE.y).length() < LAKE.z + 5.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 27
	hills.seed = 15
	hills.frequency = 0.012
	hills.fractal_octaves = 2
	slim_rows = [[[1.5, 1.75, 12, 0.55, 1.7], [2.7, 1.45, 10, 0.5, 1.6], [3.9, 1.15, 9, 0.5, 1.45], [5.1, 0.82, 7, 0.45, 1.25], [6.2, 0.46, 5, 0.45, 1.0], [7.1, 0.12, 3, 0.4, 0.8]], [[2.0, 1.3, 4, 0.8, 2.8], [4.2, 0.8, 3, 0.8, 2.2], [6.2, 0.2, 2, 0.6, 1.6]]]
	land_look = "res://shaders/world/meadow.gdshader"
	limit = 122.0
	sky_top = 96.0
	ring = 15.0
	hue = Color(0.45, 0.85, 1.0)
	veil_hue = Vector3(0.40, 0.72, 1.0)
	white = Color(0.62, 0.68, 0.80)
	golden = Color(0.72, 0.80, 0.95)
	plaster = [Color(0.56, 0.36, 0.26), Color(0.48, 0.32, 0.26), Color(0.60, 0.54, 0.50), Color(0.40, 0.46, 0.56)]
	tiles = [Color(0.18, 0.30, 0.48), Color(0.36, 0.22, 0.42), Color(0.50, 0.18, 0.18), Color(0.14, 0.34, 0.40)]
	tones = [[Color(0.10, 0.26, 0.34), Color(0.80, 0.86, 0.96)], [Color(0.46, 0.44, 0.74), Color(0.92, 0.88, 1.0)]]
	paths = [[Vector2(0, 116), Vector2(-6, 82), 3.8, 1.4, 2.4], [Vector2(-6, 82), Vector2(0, 50), 3.8, 2.4, 3.2], [Vector2(0, 50), Vector2(-4, 14), 3.8, 3.2, 5.0], [Vector2(-4, 14), Vector2(0, -14), 4.0, 5.0, 8.0],
		[Vector2(-6, 82), Vector2(-50, 68), 2.8, 2.4, 3.4], [Vector2(-50, 68), Vector2(-76, 16), 2.8, 3.4, 6.0], [Vector2(-76, 16), Vector2(-4, 14), 2.6, 6.0, 5.0], [Vector2(0, 50), Vector2(24, 34), 2.8, 3.2, 0.6],
		[Vector2(60, 16), Vector2(84, 20), 2.6, 0.6, 4.0], [Vector2(84, 20), Vector2(74, -40), 2.6, 4.0, 11.0], [Vector2(-76, 16), Vector2(-66, -50), 2.6, 6.0, 11.0]]
	level_ground = [[0, 106, 11, 1.4, 0.8], [LAKE.x, LAKE.y, LAKE.z + 1.0, 0.5, 0.0], [-52, 68, 10, 3.4, 0.8], [86, 20, 11, 4.0, 0.8], [-66, -52, 12, 11.0, 0.8], [74, -42, 10, 11.0, 0.8], [0, -30, 20, 8.0, 0.9], [0, 50, 12, 3.2, 0.9], [-4, 14, 8, 5.0, 0.8]]
	_raise()
	lord = on(0, -30)
	roots_at = [on(86, 20), on(-52, 68), on(-66, -52)]
	_palace()
	_door(on(0, -43.0), 0.0, "vault", Color(0.45, 0.85, 1.0))
	for q in [[-1.2, 92, 0.1, 10.0, 9.5], [-1.6, 28, 0.1, 10.0, 9.0], [-3.5, 1, -0.1, 11.0, 10.0], [-66, 40, 0.5, 8.0, 7.5], [80, -10, 0.2, 8.0, 7.5]]:
		_ice_arch(on(q[0], q[1]), q[2], q[3], q[4])
	for i in 13:
		var a := TAU * (i + 0.5) / 13
		_try_house(sin(a) * 19.0, 50 + cos(a) * 19.0, a + PI)
	_rows(0.62)
	_well(on(0, 50))
	_fence()
	_plan_seals(2.0, 4.4)
	_white_wood()
	foes = [on(-5, 78), on(0, 42), on(-4, 14), on(36, 28), on(78, 18), on(-48, 62), on(-72, 20), on(-62, -44), on(72, -36), on(-30, 14)]
	stones = [[_spot(9, 100, 1.6), 2.6, "ปากทางน้ำแข็ง"], [_spot(-9, 46, 1.6), 0.6, "หมู่บ้านหิมะ"], [_spot(60, -46, 1.6), 0.6, "เนินคริสตัล"]]
	finds = [[_spot(82, -48), -0.8, 2], [on(LAKE.x + 11.0, LAKE.y - 8.0), -0.8, 1], [_spot(94, 26), -2.2, 0], [_spot(-60, 76), 2.4, 0], [_spot(-74, -58), 0.8, 1], [_spot(-98, 34), 1.0, 0], [_spot(58, 82), -2.4, 0]]

# ---------------------------------------------------------------- the palace that grew
func _palace() -> void:
	var c := Vector3(PALACE.x, HIGH, PALACE.y)
	var m := _of(stone, c)
	Form.loft(m, _at(c), [[-6.0, 17.0, 13.0, 3.0], [4.0, 15.5, 11.5, 3.0], [14.0, 14.0, 10.0, 3.0]], 26, white, Form.MASON, false)
	Form.loft(m, _at(c), [[13.0, 14.1, 10.1, 3.0], [14.2, 15.4, 11.4, 3.0], [15.0, 15.4, 11.4, 3.0]], 26, SNOW, Form.PLAIN)
	solids.add(c + Vector3(0, 7.0, 0), Vector3(29, 16.0, 21))
	for q in [[0.0, 6.0, 12.4, 1.8, 7.0], [-6.5, 5.6, 11.4, 1.0, 5.0], [6.5, 5.6, 11.4, 1.0, 5.0]]:
		var o := _at(c + Vector3(q[0], q[1], q[2]))
		Form.quad(m, o * Vector3(-q[3], -q[4] * 0.5, 0), o * Vector3(-q[3], q[4] * 0.5, 0), o * Vector3(q[3], q[4] * 0.5, 0), o * Vector3(q[3], -q[4] * 0.5, 0), Color(0.50, 0.74, 1.0), Form.STAINED)
		Form.quad(m, o * Vector3(-q[3], q[4] * 0.5, 0), o * Vector3(0, q[4] * 0.5 + q[3] * 2.0, 0), o * Vector3(0, q[4] * 0.5 + q[3] * 2.0, 0), o * Vector3(q[3], q[4] * 0.5, 0), Color(0.50, 0.74, 1.0), Form.STAINED)
	# spires of crystal: three or four shards in each, the tallest in the middle
	for q in [[0, -1, 7.0, 74], [-9, 2, 4.2, 46], [9, 2, 4.4, 50], [-15, -6, 3.8, 38], [15, -6, 3.8, 40], [-4.5, 7, 2.8, 32], [4.5, 7, 2.8, 32], [-21, 3, 3.0, 25], [21, 3, 3.0, 24], [-8, -9, 3.6, 54], [8, -9, 3.6, 58], [-25, -8, 2.4, 18], [25, -8, 2.4, 19]]:
		var p := c + Vector3(q[0], -4.0, q[1])
		for k in 4:
			var a: float = k * 2.3 + q[0]
			var u: float = 1.0 if k == 0 else 0.62 - 0.10 * k
			var out: Vector3 = Vector3(sin(a), 0, cos(a)) * q[2] * (0.0 if k == 0 else 0.75)
			_shard(m, Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), 0.0 if k == 0 else 0.09) * Basis(Vector3.UP, a), p + out), q[2] * (0.80 if k == 0 else 0.52), (q[3] + 4.0) * u, ICE.lerp(LILAC, fposmod(q[0] * 0.13 + k * 0.4, 1.0) * 0.8))
		solids.post(p, q[2] * 0.95, q[3] * 0.8)
	var g := on(0, -46.6) # the gate house in the cliff
	var n := _of(stone, g)
	Form.loft(n, _at(g), [[-2.0, 8.0, 3.2, 6.0], [10.0, 7.6, 3.0, 6.0]], 22, white, Form.MASON, false)
	Form.loft(n, _at(g), [[9.4, 7.7, 3.1, 6.0], [10.2, 8.7, 4.1, 6.0], [11.0, 8.7, 4.1, 6.0]], 22, SNOW, Form.PLAIN)
	solids.add(g + Vector3(0, 4.6, 0), Vector3(15.4, 13.0, 6.2))
	for q in [-1.0, 1.0]:
		for k in 3:
			_shard(n, Transform3D(Basis(Vector3(0, 0, 1), -0.10 * k * q), g + Vector3((8.4 + k * 1.7) * q, -1.5, 0.6)), 1.7 - k * 0.35, 19.0 - k * 5.0, ICE.lerp(LILAC, k * 0.4))
		solids.post(g + Vector3(9.2 * q, -2, 0.6), 1.9, 14.0)
		falls.append([Vector3(25.0 * q, HIGH - 0.5, -68.5), 5.0, HIGH - 9.0, 0.4 * q])
	for i in 7:
		_shard(n, Transform3D(Basis.IDENTITY, g + Vector3((i - 3) * 2.2, 10.8, 0.4)), 0.8, 7.5 - absf(i - 3) * 1.5, ICE.lerp(LILAC, 0.5 * (i % 2)))

func _ice_arch(p: Vector3, yaw: float, w: float, h: float) -> void:
	_arch(p, yaw, w, h, ICE.lerp(Color(0.8, 0.9, 1.0), 0.3), Form.ICE, 1.7, -1)
	for i in 5: # icicles
		var a := PI * (i + 1.0) / 6.0
		_shard(_of(stone, p), Transform3D(Basis(Vector3(1, 0, 0), PI), _at(p, yaw) * Vector3(-cos(a) * w * 0.52, sin(a) * h + 0.4, 0)), 0.22, 1.2 + 0.8 * (i % 2), Color(0.70, 0.88, 1.0), Form.ICE, 5)
	for q in [-1.0, 1.0]:
		_crystals(_at(p, yaw) * Vector3(q * (w * 0.5 + 2.6), 0, 0.8), 1.5, ICE if q > 0 else LILAC, 5)

func _well(c: Vector3) -> void: # a crystal star over a round basin in the middle of the village
	var m := _of(stone, c)
	Form.loft(m, _at(c), [[0.0, 4.4, 4.4], [0.9, 4.4, 4.4], [0.9, 3.7, 3.7], [0.5, 3.7, 3.7]], 24, white, Form.PLAIN, false)
	Form.loft(m, _at(c), [[0.0, 3.7, 3.7], [0.55, 3.7, 3.7]], 24, Color(0.30, 0.62, 0.95), Form.LIGHT)
	solids.post(c, 4.3, 0.9)
	_crystals(c + Vector3(0, 0.4, 0), 3.4, ICE, 7)
	glows.append(Transform3D(Basis.from_scale(Vector3.ONE * 14.0), c + Vector3(0, 5.0, 0)))

func _white_wood() -> void:
	for i in 430:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 118.0
		var x := sin(a) * r
		var z := cos(a) * r
		if not _soil(x, z, 1.6, 2.2, 1.8) or Vector2(x - LAKE.x, z - LAKE.y).length() < LAKE.z + 3.0:
			continue
		var p := on(x, z)
		if i % 9 == 0:
			_crystals(p, rng.randf_range(1.0, 2.8), ICE.lerp(LILAC, rng.randf()), 6)
			continue
		var s := rng.randf_range(0.85, 1.6)
		_put(blossom if i % 7 == 1 else slim, p, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), p))
		solids.post(p - Vector3(0, 1, 0), 0.5 * s, 4.0)
	for q in [[96, -14, 5.0], [-104, -10, 5.5], [60, 66, 4.0], [-92, 66, 4.4], [104, 46, 4.2], [-34, -44, 3.6], [38, -50, 3.6], [22, 10, 2.0]]: # great growths
		_crystals(on(q[0], q[1]), q[2], ICE.lerp(LILAC, rng.randf()), 9)

# ---------------------------------------------------------------- building it
func build() -> void:
	var noise := _begin(Vector3(1.0, 0.84, 0.88), Vector3(0.30, 0.46, 0.92))
	fm.set_shader_parameter("snow", 1.0)
	fm.set_shader_parameter("mossy", Vector3(SNOW.r, SNOW.g, SNOW.b))
	for q in [["one", Vector3(0.40, 0.48, 0.66)], ["two", Vector3(0.56, 0.62, 0.75)], ["path", Vector3(0.34, 0.38, 0.52)], ["rock", Vector3(0.26, 0.36, 0.56)], ["sand", Vector3(0.62, 0.68, 0.80)], ["bloom_a", Vector3(0.80, 0.86, 1.0)], ["bloom_b", Vector3(0.78, 0.76, 0.98)]]:
		land.set_shader_parameter(q[0], q[1])
	await get_tree().process_frame
	var leaf := _leaf_material(Vector3(0.90, 0.88, 1.0), 0.08)
	await _raise_walls(leaf)
	_groves(slim, leaf, 0, Color(0.035, 0.17, 0.22), Color(0.74, 0.82, 0.94), Color(0.26, 0.20, 0.20), true)
	_groves(blossom, leaf, 1, Color(0.36, 0.38, 0.66), Color(0.86, 0.86, 1.0), Color(0.34, 0.28, 0.34))
	await get_tree().process_frame
	_lake(noise)
	_lights(noise)
	_hang_doors(Color(0.56, 0.64, 0.78, 0.0))
	for i in roots_at.size():
		_seal(i, _circle(ICE, Form.ICE, 4.6, white), 2.6, 0.7)
	_curtain(noise)
	_sheet(Vector3.ZERO, Vector2(2200, 2200), Vector3(0.22, 0.56, 0.72), Vector3(0.10, 0.26, 0.56), Vector3(0.92, 0.80, 0.92), Vector3(1.0, 0.84, 0.80))
	_ridges(fm, -4.0, [Color(0.34, 0.44, 0.66), Color(0.44, 0.48, 0.74), Color(0.62, 0.56, 0.80)], [Color(0.72, 0.78, 0.92), Color(0.78, 0.80, 0.94), Color(0.92, 0.80, 0.90)])
	_cascades(falls, Vector3(0.84, 0.92, 1.0))
	_isles(leaf, 6, Color(0.36, 0.44, 0.62), SNOW, true)
	_lit(Color(0.50, 0.78, 1.0, 0.30))
	_shafts([[on(0, 50), 56.0, 11.0], [on(LAKE.x, LAKE.y), 58.0, 15.0], [on(-54, 66), 56.0, 10.0], [on(3, -30), 60.0, 16.0]], Color(0.20, 0.17, 0.20))
	_air(90, Color(0.95, 0.97, 1.0, 0.9), 0.13, Vector3(0.5, -0.9, 0.2), 0.8, 7.0)
	petals.queue_free()

func turf(_x: float, _z: float) -> float:
	return 0.0

func focus(p: Vector3, _v: Vector3) -> void:
	motes.global_position = p + Vector3(0, 5, 0)

func set_quality(level: int) -> void:
	for q in rich:
		q[0].visible = level > 0
		q[1].visibility_range_begin = 66.0 if level > 0 else 0.0
	motes.emitting = level > 0
	motes.visible = level > 0

func _lake(noise: Texture2D) -> void:
	var m := MeshInstance3D.new()
	var c := PlaneMesh.new()
	c.size = Vector2.ONE * LAKE.z * 2.3
	m.mesh = c
	var w := ShaderMaterial.new()
	w.shader = load("res://shaders/world/frozen.gdshader")
	w.set_shader_parameter("noise", noise)
	m.material_override = w
	m.position = Vector3(LAKE.x, height(LAKE.x, LAKE.y) + 0.06, LAKE.y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

## Northern lights: three long curtains high above the land.
func _lights(noise: Texture2D) -> void:
	var am := ShaderMaterial.new()
	am.shader = load("res://shaders/world/aurora.gdshader")
	am.set_shader_parameter("noise", noise)
	for q in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 26
		for i in n + 1:
			var u := float(i) / n
			var a := lerpf(-1.25, 1.25, u) + PI + q * 0.35 - 0.3
			var r := 330.0 + q * 70.0 + 50.0 * sin(u * 9.0 + q * 2.0)
			var p := Vector3(sin(a) * r, 95.0 + q * 28.0 + 16.0 * sin(u * 6.0 + q), cos(a) * r)
			st.set_uv(Vector2(u * 5.0 + q * 0.37, 1.0))
			st.add_vertex(p)
			st.set_uv(Vector2(u * 5.0 + q * 0.37, 0.0))
			st.add_vertex(p + Vector3(0, 125.0, 0))
		for i in n:
			for k in [0, 1, 2, 2, 1, 3]:
				st.add_index(i * 2 + k)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = am
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

func chart_ground(p: Vector3) -> Color:
	if Vector2(p.x - LAKE.x, p.z - LAKE.y).length() < LAKE.z:
		return Color(0.22, 0.42, 0.62)
	return super.chart_ground(p)
