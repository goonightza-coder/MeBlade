extends "res://scripts/world/map_land.gd"
## Dungeon: a drowned city. Ribs of a whale over the road, gardens of coral, jellyfish for lamps.
## Three black pearls in giant shells keep the veil before the palace of the deep. Nobody needs air here: it is a spell.
const GATE := Vector3(0, 0, 114)
const SUN := Vector3(-0.30, 1.0, 0.25)
const PALACE := Vector2(0, -80)
var corals := [[], [], []]
var weed: Array = []
var ribs: Array = []
var fish: Array = []
var jelly: Array = []
var leaf := ShaderMaterial.new()
var tide := FastNoiseLite.new()

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	return tide.get_noise_2d(x, z) * 9.0 + tide.get_noise_2d(x * 3.3, z * 3.3 + 40.0) * 1.8 + 1.0 + smoothstep(112.0, 150.0, r) * 30.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 19
	tide.seed = 21
	tide.frequency = 0.013
	tide.fractal_octaves = 2
	limit = 126.0
	sky_top = 64.0
	ring = 14.0
	hue = Color(0.75, 0.42, 1.0)
	veil_hue = Vector3(0.16, 0.50, 0.85)
	pale = Color(0.78, 0.98, 0.98)
	slate = Color(0.06, 0.30, 0.38)
	lit = Color(0.40, 0.95, 1.0)
	paths = [[Vector2(0, 118), Vector2(-6, 80), 4.0], [Vector2(-6, 80), Vector2(6, 48), 4.0], [Vector2(6, 48), Vector2(0, 20), 4.0], [Vector2(0, 20), Vector2(0, -60), 5.0],
		[Vector2(6, 48), Vector2(54, 56), 2.8], [Vector2(54, 56), Vector2(78, 14), 2.8], [Vector2(78, 14), Vector2(0, 14), 2.8], [Vector2(0, 14), Vector2(-58, 26), 2.8], [Vector2(-58, 26), Vector2(-78, -34), 2.8], [Vector2(78, 14), Vector2(66, -58), 2.8]]
	level_ground = [[0, 106, 12, 0.8], [78, 14, 12, 1.0], [-78, -34, 12, 1.6], [54, 60, 12, 0.6], [0, 16, 15, 0.4], [0, -32, 21, 0.0], [PALACE.x, PALACE.y, 29, 0.0], [-58, 28, 9, 1.0], [66, -60, 11, 1.4]]
	_raise()
	lord = on(0, -30)
	roots_at = [on(78, 14), on(-78, -34), on(54, 60)]
	_palace()
	_whale()
	_city()
	_fence()
	_plan_seals(2.3, 2.6)
	_garden()
	foes = [on(-4, 84), on(4, 50), on(0, 16), on(50, 54), on(72, 18), on(-52, 24), on(-72, -28), on(66, -54), on(34, 14), on(-30, 20)]
	stones = [[_spot(9, 98, 1.6), 2.6, "ปากทางใต้ทะเล"], [_spot(-11, 22, 1.6), 0.4, "ลานเมืองจม"], [_spot(0, -96.5, 1.4, 12.0), 0.0, "หลังวังบาดาล"]]
	finds = [[Vector3(0, 3.3, -83), 0.0, 2], [_spot(86, 8), -1.0, 0], [_spot(-86, -40), 0.9, 0], [_spot(60, 68), -2.5, 0], [_spot(-20, 78), 1.0, 1], [_spot(70, -68), -0.6, 1], [_spot(-40, -88), 0.5, 0], [_spot(102, 40), 0.5, 0]]
	_door(Vector3(0, 3.3, -91.4), 0.0, "vault", Color(0.45, 0.85, 1.0), 3.0, 4.2)

func _column(p: Vector3, r: float, h: float, broken := false) -> void:
	var m := _part(p)
	if broken:
		h *= rng.randf_range(0.25, 0.7)
		_turn(m, p - Vector3(0, 1.5, 0), [Vector2(r * 1.4, 0), Vector2(r * 1.4, 2.0), Vector2(r, 2.3), Vector2(r * 0.9, h + 1.5), Vector2(r * 0.3, h + 2.0), Vector2(0.01, h + 1.8)], 10, pale * 0.85)
	else:
		_turn(m, p - Vector3(0, 1.5, 0), [Vector2(r * 1.4, 0), Vector2(r * 1.4, 2.0), Vector2(r, 2.3), Vector2(r * 0.84, h * 0.9 + 1.5), Vector2(r * 1.5, h * 0.97 + 1.5), Vector2(r * 1.5, h + 1.5), Vector2(0.01, h + 1.5)], 10, pale)
	solids.post(p - Vector3(0, 1.5, 0), r * 1.1, h + 1.5)

## The palace of the deep: steps, a round hall of columns and a dome of shell.
func _palace() -> void:
	var c := Vector3(PALACE.x, 0, PALACE.y)
	var m := _part(c)
	for i in 6:
		var r := 25.0 - i * 1.1
		_turn(m, c + Vector3(0, i * 0.55 - 0.5, 0), [Vector2(r, 0), Vector2(r, 1.05), Vector2(0.01, 1.05)] if i == 5 else [Vector2(r, 0), Vector2(r, 1.05), Vector2(r - 1.4, 1.05)], 28, pale * (0.80 + 0.03 * i))
		solids.post(c + Vector3(0, -1, 0), r, 1.55 + i * 0.55)
	var y := 3.3
	for i in 14:
		var a := TAU * (i + 0.5) / 14
		_column(c + Vector3(sin(a) * 16.5, y, cos(a) * 16.5), 0.95, 12.0)
	_turn(m, c + Vector3(0, y + 12.0, 0), [Vector2(14.9, 0.0), Vector2(18.4, 0), Vector2(18.4, 2.2), Vector2(19.2, 2.6), Vector2(19.2, 3.2), Vector2(16.6, 3.2)], 28, pale)
	var dome := []
	for i in 9:
		var u := i / 8.0 * PI / 2
		dome.append(Vector2(maxf(cos(u) * 16.6, 0.02), 15.2 + sin(u) * 14.5))
	for i in 8: # ribs of light between bands of shell
		_turn(m, c + Vector3(0, y, 0), [dome[i], dome[i + 1]], 28, slate.lerp(Color(0.16, 0.52, 0.56), i / 8.0), ROOF)
	for i in 14:
		var a := TAU * i / 14
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(cos(a), 0, -sin(a)) * 0.16
		for k in 8:
			var p0: Vector3 = c + Vector3(0, y + dome[k].y + 0.15, 0) + u * (dome[k].x + 0.2)
			var p1: Vector3 = c + Vector3(0, y + dome[k + 1].y + 0.15, 0) + u * (dome[k + 1].x + 0.2)
			_quad(m, p0 - v, p1 - v, p1 + v, p0 + v, Color(0.20, 0.62, 0.68), LIGHT)
	solids.post(c + Vector3(0, y + 12.0, 0), 18.4, 3.2)
	solids.post(c + Vector3(0, y + 15.2, 0), 15.0, 7.0)
	solids.post(c + Vector3(0, y + 22.2, 0), 10.5, 5.5)
	_turn(m, c + Vector3(0, y + 29.4, 0), [Vector2(1.1, 0), Vector2(0.5, 1.4), Vector2(2.1, 3.1), Vector2(2.1, 4.4), Vector2(0.4, 6.0), Vector2(0.01, 9.0)], 12, Color(0.35, 0.90, 1.0), LIGHT)
	# the back wall with the seat and the hidden door
	for i in 7:
		var a := PI + (i - 3) * 0.24
		_box(m, _spin(c + Vector3(sin(a) * 12.4, y, cos(a) * 12.4), a + PI), Vector3(3.1, 10.0 - absi(i - 3) * 1.0, 0.8), pale * 0.75, [STONE, STONE, STONE, STONE], STONE)
		solids.add(c + Vector3(sin(a) * 12.4, y + 5, cos(a) * 12.4), Vector3(3.1, 10, 0.8), a + PI)
	for q in [-1.0, 1.0]: # tall shells beside the steps
		for i in 5:
			var a := (i - 2) * 0.28
			_box(m, Transform3D(Basis(Vector3(0, 0, 1), a * 1.2), Vector3(22.0 * q + a * 3.0, 0.4, PALACE.y + 22.0)), Vector3(1.4, 6.0 - absf(a) * 3.0, 0.5), Color(0.92, 0.62, 0.66), [BARE, BARE, BARE, BARE], BARE)
		solids.add(Vector3(22.0 * q, 2.5, PALACE.y + 22.0), Vector3(5.0, 6.0, 1.0))

## Bones over the road.
func _whale() -> void:
	var from := Vector2(-6, 82)
	var to := Vector2(6, 46)
	for i in 9:
		var u := i / 8.0
		var c := from.lerp(to, u)
		var big := sin((u * 0.8 + 0.12) * PI)
		var w := 5.0 + 4.6 * big
		var h := 5.5 + 7.0 * big
		for q in [-1.0, 1.0]:
			var pts := []
			for k in 9:
				var a := k / 8.0 * PI * 0.53
				var x: float = c.x + q * cos(a) * w
				pts.append(Vector3(x + (1.0 - u) * 0.6, height(c.x + q * w, c.y) - 0.8 + sin(a) * h, c.y + sin(a) * 1.8))
			pts.reverse()
			ribs.append([pts, 0.62])
			solids.post(pts[8] - Vector3(0, 1, 0), 0.5, 4.0)
	var back := []
	for i in 14:
		var u := i / 13.0
		var c := from.lerp(to, u * 1.12 - 0.04)
		back.append(Vector3(c.x, height(c.x, c.y) + 4.6 + 7.2 * sin(clampf(u * 0.86 + 0.10, 0, 1) * PI), c.y + 1.6))
	ribs.append([back, 0.9])
	var m := _part(Vector3(9, 0, 88)) # the skull beside the road
	var o := on(13, 86) + Vector3(0, -0.6, 0)
	var xf := _spin(o, 0.6)
	_box(m, xf, Vector3(5.4, 3.6, 6.4), Color(0.86, 0.84, 0.74), [BARE, BARE, BARE, BARE], BARE)
	_box(m, xf.translated_local(Vector3(0, 0, 6.2)), Vector3(3.0, 2.0, 6.4), Color(0.82, 0.80, 0.70), [BARE, BARE, BARE, BARE], BARE)
	for q in [-1.0, 1.0]:
		_box(m, xf.translated_local(Vector3(2.72 * q, 1.4, 1.6)), Vector3(0.1, 1.3, 1.6), Color(0.02, 0.05, 0.07), [WOOD, WOOD, WOOD, WOOD], WOOD)
	solids.add(o + Vector3(0, 1.8, 0), Vector3(5.4, 3.6, 6.4), 0.6)
	solids.add(o + Basis(Vector3.UP, 0.6) * Vector3(0, 1.0, 6.2), Vector3(3.0, 2.0, 6.4), 0.6)

func _city() -> void:
	for i in 12: # the drowned square
		var a := TAU * i / 12
		var p := on(sin(a) * 16.5, 16 + cos(a) * 16.5)
		if _on_road(p.x, p.z, 0.6) and absf(p.x) < 7.0 or absf(p.z - 14.0) < 4.5:
			continue
		_column(p, 0.8, 9.0, i % 3 == 1)
	for q in [[-24, 52, 0.4, 7, 9], [28, 34, 1.2, 8, 12], [-34, -4, 0.2, 9, 14], [36, -14, 2.0, 8, 11], [-50, 62, 0.9, 7, 8], [96, -20, 0.5, 9, 12], [-100, 8, 1.1, 9, 13], [30, 84, 0.7, 7, 8], [-44, -58, 2.4, 8, 12], [46, -90, 0.3, 8, 10], [-86, 44, 0.3, 8, 11]]:
		_drowned(on(q[0], q[1]) - Vector3(0, 1.0, 0), q[2], q[3], q[4])
	for i in 9: # a road of columns to the palace
		for q in [-1.0, 1.0]:
			if i in [3, 4, 5, 6]:
				continue
			_column(on(8.6 * q, 2.0 - i * 6.4), 0.7, 7.5, (i + int(q)) % 4 == 0)

## A house without a roof, or with a round one, windows still alight.
func _drowned(p: Vector3, yaw: float, w: float, h: float) -> void:
	var m := _part(p)
	var xf := _spin(p, yaw) * Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.07, 0.07)), Vector3.ZERO)
	_box(m, xf, Vector3(w, h, w), pale * 0.72, [STONE, STONE, STONE, STONE], STONE)
	_box(m, xf.translated_local(Vector3(0, h, 0)), Vector3(w + 0.8, 0.6, w + 0.8), pale * 0.85, [STONE, STONE, STONE, STONE], STONE)
	if h > 9.5:
		_turn(m, p + Vector3(0, h + 0.4, 0), [Vector2(w * 0.46, 0), Vector2(w * 0.44, 1.6), Vector2(w * 0.34, 3.2), Vector2(w * 0.16, 4.3), Vector2(0.02, 4.9)], 14, slate, ROOF)
	for f in 4:
		for k in 2:
			for y in [2.6, 6.4]:
				if y + 2.0 < h and rng.randf() < 0.7:
					_box(m, xf * _spin(Vector3.ZERO, f * PI / 2) * Transform3D(Basis.IDENTITY, Vector3((k - 0.5) * w * 0.46, y, w * 0.5)), Vector3(0.9, 1.7, 0.12), Color(0.12, 0.42, 0.46) if rng.randf() < 0.6 else Color(0.55, 0.42, 0.18), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	solids.add(p + Vector3(0, h * 0.5 + 0.3, 0), Vector3(w * 1.04, h + 0.6, w * 1.04), yaw)

func _garden() -> void:
	var tint := [Color(1.0, 0.35, 0.42), Color(1.0, 0.62, 0.25), Color(0.85, 0.40, 1.0), Color(0.35, 0.85, 0.90), Color(1.0, 0.82, 0.60)]
	for p in _scatter(330, 8, 124, 0.4, 0.8):
		var k := rng.randi() % 3
		var s := rng.randf_range(0.7, 1.9) * (1.7 if rng.randf() < 0.14 else 1.0)
		corals[k].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3(0, 0.15, 0)), tint[rng.randi() % tint.size()]])
		if s > 1.7:
			solids.post(p, 0.35 * s, 1.0 * s)
	for i in 26: # forests of weed
		var a := rng.randf() * TAU
		var r := rng.randf_range(30, 118)
		for k in 9:
			var x := sin(a) * r + rng.randf_range(-6, 6)
			var z := cos(a) * r + rng.randf_range(-6, 6)
			if _on_road(x, z, 1.0) or solids.blocked(x, height(x, z), z, 0.5):
				continue
			weed.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.6, 1.5), 1)), on(x, z)), Color(1, 1, 1).lerp(Color(1.7, 1.0, 0.5), rng.randf())])
	for i in 9: # shoals
		var a := TAU * i / 9
		var c := Vector3(sin(a) * rng.randf_range(20, 85), 0, cos(a) * rng.randf_range(20, 85))
		c.y = height(c.x, c.z) + rng.randf_range(9, 24)
		var r := rng.randf_range(6, 16)
		var part := rng.randf()
		for k in 16:
			fish.append([Transform3D(Basis.IDENTITY, c + Vector3(0, rng.randf_range(-1.6, 1.6), 0)), Color(part + rng.randf_range(-0.10, 0.10) * 6.0 / r, r + rng.randf_range(-1.8, 1.8), 1.0, 0.0)])
	for i in 34:
		var a := rng.randf() * TAU
		var r := rng.randf_range(12, 115)
		var p := on(sin(a) * r, cos(a) * r)
		var s := rng.randf_range(0.7, 2.2)
		if Vector2(p.x - lord.x, p.z - lord.z).length() < ring + 4.0 or solids.blocked(p.x, p.y, p.z, 2.0):
			continue
		p.y += rng.randf_range(5.0, 18.0)
		jelly.append([Transform3D(Basis.from_scale(Vector3.ONE * s), p), Color(rng.randf(), 0.0, 1.2, 1.0)])

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	mat.set_shader_parameter("caustic", 1.0)
	mat.set_shader_parameter("bright", 2.3)
	_earth(noise)
	land.set_shader_parameter("one", Vector3(0.20, 0.27, 0.26))
	land.set_shader_parameter("two", Vector3(0.40, 0.43, 0.36))
	land.set_shader_parameter("path", Vector3(0.28, 0.36, 0.36))
	land.set_shader_parameter("caustic", 1.0)
	land.set_shader_parameter("paved", 0.85)
	await get_tree().process_frame
	for k in hard:
		_commit(hard[k], mat, true)
	hard.clear()
	_hang_doors(Color(0.30, 0.42, 0.42, 0.0))
	thorn.albedo_color = Color(0.80, 0.78, 0.66)
	thorn.roughness = 0.8
	for r in ribs:
		_stem(r[0], r[1])
	await get_tree().process_frame
	leaf.shader = load("res://shaders/world/sway.gdshader")
	leaf.set_shader_parameter("wind", 0.55)
	leaf.set_shader_parameter("slow", 0.8)
	var still := ShaderMaterial.new()
	still.shader = leaf.shader
	still.set_shader_parameter("wind", 0.06)
	still.set_shader_parameter("through", 0.9)
	still.set_shader_parameter("shy", 5.6)
	_sow(_branch(), corals[0], still, 75.0)
	_sow(_fan(), corals[1], still, 75.0)
	_sow(_pipes(), corals[2], still, 75.0)
	_sow(_kelp(), weed, leaf, 105.0)
	await get_tree().process_frame
	var swim := ShaderMaterial.new()
	swim.shader = load("res://shaders/world/swim.gdshader")
	var f := _many(_fish(), fish, swim, Color.WHITE)
	f.custom_aabb = AABB(Vector3(-130, 0, -130), Vector3(260, 70, 260))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	var by := {}
	for q in jelly:
		_put(by, q[0].origin, q)
	for k in by:
		_ranged(_many(_jelly(), by[k], swim, Color.WHITE), 0.0, 130.0, false)
		var h := []
		for q in by[k]:
			h.append(Transform3D(Basis.from_scale(Vector3.ONE * q[0].basis.x.length() * 5.0), q[0].origin))
		_ranged(_many(QuadMesh.new(), h, halo, Color(0.55, 0.45, 1.0, 0.26)), 0.0, 130.0, false)
	for i in roots_at.size():
		_seal(i, _shell(), 1.5, 0.85)
	_curtain(noise)
	_wonders(noise)
	_shafts([[on(0, 104), 62.0, 12.0], [on(-4, 66), 62.0, 12.0], [on(0, 18), 62.0, 18.0], [on(78, 14), 60.0, 12.0], [on(-78, -34), 60.0, 12.0], [on(54, 60), 60.0, 12.0], [on(8, -30), 62.0, 16.0], [on(-12, -70), 62.0, 14.0], [on(16, -84), 62.0, 12.0], [on(-40, 20), 60.0, 10.0]], Color(0.10, 0.34, 0.38))
	_air(80, Color(0.60, 0.92, 1.0, 0.8), 0.16, Vector3(0.0, 0.9, 0.0), 0.5, 7.0)

func turf(x: float, z: float) -> float:
	return clampf(0.95 - _path(x, z) * 2.4, 0.0, 1.0) * (0.35 + 0.65 * smoothstep(-0.2, 0.5, sin(x * 0.07) + cos(z * 0.09 + x * 0.03))) if Vector2(x - lord.x, z - lord.z).length() > ring + 0.5 and Vector2(x - PALACE.x, z - PALACE.y).length() > 26.0 else 0.0

## Sea grass with small lights, the moving surface far above, and a whale that crosses it.
func _wonders(noise: Texture2D) -> void:
	_meadow({"root": Vector3(0.10, 0.20, 0.17), "tip": Vector3(0.18, 0.66, 0.46), "dry": Vector3(0.62, 0.42, 0.72), "bloom_a": Vector3(0.55, 1.0, 0.95), "bloom_b": Vector3(1.0, 0.55, 0.80), "flowers": 0.12, "tall": 1.3, "shine": 0.8})
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/world/surface.gdshader")
	sm.set_shader_parameter("noise", noise)
	var s := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(700, 700)
	s.mesh = pm
	s.material_override = sm
	s.position.y = 82.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	var st := _start()
	var prof := [[-11.5, 0.05, 0.05, 0.0], [-10.6, 1.7, 1.2, -0.1], [-7.5, 2.6, 2.1, 0.0], [-3.0, 2.9, 2.5, 0.1], [2.0, 2.3, 2.1, 0.2], [6.5, 1.2, 1.3, 0.4], [10.0, 0.42, 0.55, 0.7]]
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * j / 12
		return Vector3(sin(a) * prof[i][1], cos(a) * prof[i][2] + prof[i][3], prof[i][0])
	for i in 6:
		for j in 12:
			var lowside := cos(TAU * (j + 0.5) / 12) < -0.25
			var c := Color(0.62, 0.78, 0.84, 0.10) if lowside else Color(0.07, 0.20, 0.32, 0.10)
			for v in [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1)]:
				st.set_color(c)
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3(v.x, v.y, 0).normalized())
				st.add_vertex(v)
	for q in [-1.0, 1.0]:
		for t in [[Vector3(0.1 * q, 0.7, 9.6), Vector3(4.6 * q, 0.9, 13.4), Vector3(0.2 * q, 0.8, 11.6)], [Vector3(2.4 * q, -0.9, -5.5), Vector3(7.4 * q, -2.0, -1.6), Vector3(2.3 * q, -1.0, -3.0)]]:
			for v in [t[0], t[1], t[2], t[2], t[1], t[0]]:
				st.set_color(Color(0.07, 0.20, 0.32, 0.10))
				st.set_uv(Vector2.ZERO)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/world/swim.gdshader")
	wm.set_shader_parameter("speed", 0.55)
	var w := _many(_end(st), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.8), Vector3(6, 50, -10)), Color(0.35, 30.0, 1.2, 0.0)], [Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(2, 45, -6)), Color(0.40, 57.0, 1.6, 0.0)]], wm, Color.WHITE)
	w.custom_aabb = AABB(Vector3(-90, 30, -90), Vector3(180, 40, 180))
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)

static func _tri(st: SurfaceTool, l: Array, c: Array, uv: Array) -> void:
	var n: Vector3 = (l[2] - l[0]).cross(l[1] - l[0]).normalized()
	for k in 3:
		st.set_color(c[k])
		st.set_uv(Vector2(0, uv[k]))
		st.set_normal(n)
		st.add_vertex(l[k])

static func _branch() -> Mesh:
	var st := _start()
	for i in 7:
		var a := TAU * i / 7
		var o := Vector3.ZERO
		var d := (Vector3(sin(a) * 0.7, 1.1, cos(a) * 0.7)).normalized()
		for k in 3:
			var e := o + d * (0.75 - k * 0.14)
			var x := d.cross(Vector3(0.3, 0.2, 0.9)).normalized()
			var y := x.cross(d)
			var r0 := 0.13 - k * 0.03
			for j in 4:
				var u := x * cos(j * PI / 2) + y * sin(j * PI / 2)
				var v := x * cos((j + 1) * PI / 2) + y * sin((j + 1) * PI / 2)
				var c0 := Color(0.45, 0.45, 0.45, 0.0)
				var c1 := Color(0.95, 0.95, 0.95, 0.05 + 0.10 * k)
				_tri(st, [o + u * r0, e + u * r0 * 0.7, e + v * r0 * 0.7], [c0, c1, c1], [0, 0, 0])
				_tri(st, [o + u * r0, e + v * r0 * 0.7, o + v * r0], [c0, c1, c0], [0, 0, 0])
			o = e
			d = (d + Vector3(sin(a * 2.0 + k * 2.2), 0.7, cos(a * 3.0 + k)) * 0.65).normalized()
	return _end(st)

static func _fan() -> Mesh:
	var st := _start()
	for q in [[Vector3.ZERO, 0.0, 1.0], [Vector3(0.3, 0, 0.35), 1.1, 0.7]]:
		var b := Basis(Vector3.UP, q[1]).scaled(Vector3.ONE * q[2])
		for i in 9:
			var a0 := (i - 4.5) * 0.27
			var a1 := (i - 3.5) * 0.27
			var r0 := 1.7 + 0.28 * sin(i * 2.6)
			var r1 := 1.7 + 0.28 * sin((i + 1) * 2.6)
			var z := 0.12 * (1 if i % 2 else -1)
			_tri(st, [q[0], q[0] + b * Vector3(sin(a0) * r0, cos(a0) * r0, z), q[0] + b * Vector3(sin(a1) * r1, cos(a1) * r1, -z)], [Color(0.35, 0.35, 0.35, 0.0), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.10)], [0.0, 1.0, 1.0])
	return _end(st)

static func _pipes() -> Mesh:
	var st := _start()
	for i in 7:
		var a := i * 2.4
		var o := Vector3(sin(a), 0, cos(a)) * (0.18 * sqrt(i) * 1.5)
		var h := 1.5 - 0.17 * i + 0.3 * sin(i * 3.0)
		for j in 6:
			var u := Vector3(sin(j * TAU / 6), 0, cos(j * TAU / 6))
			var v := Vector3(sin((j + 1) * TAU / 6), 0, cos((j + 1) * TAU / 6))
			var c0 := Color(0.32, 0.32, 0.32, 0.0)
			var c1 := Color(0.95, 0.95, 0.95, 0.10)
			var top := Vector3(0, h, 0)
			_tri(st, [o + u * 0.13, o + top + u * 0.20, o + top + v * 0.20], [c0, c1, c1], [0, 0, 0])
			_tri(st, [o + u * 0.13, o + top + v * 0.20, o + v * 0.13], [c0, c1, c0], [0, 0, 0])
			_tri(st, [o + top + u * 0.20, o + top - Vector3(0, 0.2, 0), o + top + v * 0.20], [c1, Color(0.05, 0.05, 0.05, 0), c1], [0, 0, 0])
	return _end(st)

static func _kelp() -> Mesh:
	var st := _start()
	for i in 3:
		var a := i * 2.1
		var o := Vector3(sin(a) * 0.4, 0, cos(a) * 0.4)
		var v := Vector3(cos(a), 0, -sin(a))
		var l := 9.0 + 3.0 * sin(i * 2.0)
		for k in 7:
			var y0 := l * k / 7.0
			var y1 := l * (k + 1) / 7.0
			var w0 := 0.30 * sin(PI * (k + 0.6) / 7.8) * (1.0 if k % 2 else 0.6)
			var w1 := 0.30 * sin(PI * (k + 1.6) / 7.8) * (0.6 if k % 2 else 1.0) if k < 6 else 0.0
			var c0 := Color(0.07, 0.20, 0.08, 0.0).lerp(Color(0.24, 0.44, 0.13, 0.06), k / 7.0)
			var u := k / 7.0 * 1.6
			_tri(st, [o + v * -w0 + Vector3(0, y0, 0), o + v * -w1 + Vector3(0, y1, 0), o + v * w1 + Vector3(0, y1, 0)], [c0, c0, c0], [u, u + 0.23, u + 0.23])
			_tri(st, [o + v * -w0 + Vector3(0, y0, 0), o + v * w1 + Vector3(0, y1, 0), o + v * w0 + Vector3(0, y0, 0)], [c0, c0, c0], [u, u + 0.23, u])
	return _end(st)

static func _fish() -> Mesh:
	var st := _start()
	var nose := Vector3(0, 0, -0.62)
	var tail := Vector3(0, 0, 0.42)
	var ringp := [Vector3(0, 0.24, -0.1), Vector3(0.10, 0, -0.1), Vector3(0, -0.22, -0.1), Vector3(-0.10, 0, -0.1)]
	var a := Color(0.95, 0.62, 0.22, 0.12)
	var b := Color(0.75, 0.90, 1.0, 0.12)
	for i in 4:
		var c := b if i in [1, 2] else a
		_tri(st, [nose, ringp[i], ringp[(i + 1) % 4]], [c, c, c], [0, 0, 0])
		_tri(st, [tail, ringp[(i + 1) % 4], ringp[i]], [c, c, c], [0, 0, 0])
	_tri(st, [tail - Vector3(0, 0, 0.05), Vector3(0, 0.26, 0.74), Vector3(0, -0.26, 0.74)], [a, a, a], [0, 0, 0])
	return _end(st)

static func _jelly() -> Mesh:
	var st := _start()
	var prof := [Vector2(0.62, -0.10), Vector2(0.72, 0.12), Vector2(0.52, 0.44), Vector2(0.02, 0.58)]
	for i in 3:
		for j in 9:
			var u := Vector3(sin(j * TAU / 9), 0, cos(j * TAU / 9))
			var v := Vector3(sin((j + 1) * TAU / 9), 0, cos((j + 1) * TAU / 9))
			var c0 := Color(0.62, 0.40, 1.0, 0.95).lerp(Color(0.30, 0.65, 1.0, 0.7), i / 3.0)
			var q := [u * prof[i].x + Vector3(0, prof[i].y, 0), u * prof[i + 1].x + Vector3(0, prof[i + 1].y, 0), v * prof[i + 1].x + Vector3(0, prof[i + 1].y, 0), v * prof[i].x + Vector3(0, prof[i].y, 0)]
			_tri(st, [q[0], q[1], q[2]], [c0, c0 * 0.7, c0 * 0.7], [0, 0, 0])
			_tri(st, [q[0], q[2], q[3]], [c0, c0 * 0.7, c0], [0, 0, 0])
	for i in 7:
		var o := Vector3(sin(i * TAU / 7) * 0.4, -0.05, cos(i * TAU / 7) * 0.4)
		var c := Color(0.75, 0.50, 1.0, 0.8)
		for k in 3:
			var w := 0.05 - k * 0.013
			_tri(st, [o + Vector3(-w, -k * 0.8, 0), o + Vector3(0, -(k + 1) * 0.8, 0.05), o + Vector3(w, -k * 0.8, 0)], [c, c * 0.6, c], [0, 0, 0])
	return _end(st)

## A giant shell, wide open, with the pearl in it.
func _shell() -> Node3D:
	var o := Node3D.new()
	var m := _lists()
	_turn(m, Vector3(0, -0.6, 0), [Vector2(3.0, 0), Vector2(2.5, 0.8), Vector2(0.01, 0.8)], 12, pale * 0.7)
	var pink := Color(0.98, 0.66, 0.72)
	for half in [0.18, 1.25]: # lower and upper valve
		var tilt := Basis(Vector3.RIGHT, -half)
		for i in 9:
			var a0 := (i - 4.5) * 0.31
			var a1 := (i - 3.5) * 0.31
			var rows := [0.0, 1.5, 2.9, 3.7]
			for k in 3:
				var p := []
				for q in [[a0, rows[k]], [a0, rows[k + 1]], [a1, rows[k + 1]], [a1, rows[k]]]:
					var r: float = q[1]
					var bump := 0.22 * (1.0 if (q[0] == a0) == (i % 2 == 0) else -1.0) * r / 3.7
					var y := (0.55 * sin(r / 3.7 * PI * 0.9)) * (-1.0 if half < 1.0 else 1.0) + bump
					p.append(tilt * Vector3(sin(q[0]) * r, y, cos(q[0]) * r) + Vector3(0, 0.75, -1.7))
				var c := pink.lerp(Color(0.60, 0.50, 0.70), k / 3.0)
				_quad(m, p[0], p[1], p[2], p[3], c, BARE)
				_quad(m, p[3], p[2], p[1], p[0], c * 0.85, BARE)
	_commit(m, mat, true).reparent(o, false)
	return o
