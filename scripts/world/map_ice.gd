extends "res://scripts/world/map_land.gd"
## Dungeon: a land of ice under northern lights. Six-sided pillars, a frozen lake, a wall of ice with a crack to walk through,
## a sword as tall as a tower, and an army that froze where it stood. Three frost hearts keep the veil.
const GATE := Vector3(0, 0, 114)
const SUN := Vector3(-0.55, 0.62, -0.50)
const LAKE := Vector3(34, 30, 19) # x, z, radius
const ICE := Color(0.42, 0.72, 1.0)
var frost := FastNoiseLite.new()
var pillars: Array = []
var spikes: Array = []
var bergs: Array = []
var men: Array = []
var pines: Array = []

func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var n := frost.get_noise_2d(x, z)
	return snappedf(n * 11.0, 1.6) * 0.55 + n * 4.4 + 1.2 + smoothstep(112.0, 152.0, r) * 34.0

func plan(s: Solids) -> void:
	solids = s
	rng.seed = 27
	frost.seed = 15
	frost.frequency = 0.012
	frost.fractal_octaves = 2
	limit = 126.0
	sky_top = 74.0
	ring = 15.0
	hue = Color(0.45, 0.85, 1.0)
	veil_hue = Vector3(0.18, 0.48, 0.90)
	pale = Color(0.72, 0.84, 1.0)
	slate = Color(0.16, 0.26, 0.46)
	lit = Color(0.45, 0.85, 1.0)
	paths = [[Vector2(0, 118), Vector2(-8, 82), 4.0], [Vector2(-8, 82), Vector2(0, 52), 4.0], [Vector2(0, 52), Vector2(0, -14), 5.0], [Vector2(-8, 82), Vector2(-54, 66), 2.8], [Vector2(-54, 66), Vector2(-72, 18), 2.8],
		[Vector2(-72, 18), Vector2(0, 6), 2.8], [Vector2(0, 52), Vector2(34, 30), 3.4], [Vector2(34, 30), Vector2(78, 26), 2.8], [Vector2(78, 26), Vector2(70, -44), 2.8], [Vector2(-72, 18), Vector2(-60, -56), 2.8], [Vector2(0, -44), Vector2(0, -92), 5.0]]
	level_ground = [[0, 106, 12, 1.0], [LAKE.x, LAKE.y, LAKE.z + 1.0, -1.4], [-54, 66, 11, 2.0], [80, 26, 12, 2.6], [-60, -60, 13, 3.0], [70, -46, 9, 3.4], [0, -34, 24, 0.6], [0, 10, 11, 0.6], [0, -96, 13, 2.2]]
	_raise()
	lord = on(0, -34)
	roots_at = [on(80, 26), on(-54, 66), on(-60, -60)]
	_giants()
	_ruin()
	_fence()
	_plan_seals(2.0, 4.4)
	_door(on(0, -106.4), 0.0, "vault", Color(0.45, 0.85, 1.0))
	_scenery()
	foes = [on(-6, 80), on(0, 48), on(0, 14), on(34, 34), on(74, 22), on(-50, 60), on(-68, 20), on(-54, -54), on(68, -40), on(20, 4)]
	stones = [[_spot(9, 100, 1.6), 2.6, "ปากทางน้ำแข็ง"], [_spot(-10, 18, 1.6), 0.4, "ลานกองทัพแช่แข็ง"], [_spot(-7, -92, 1.6), 0.6, "หลังแท่นดาบยักษ์"]]
	finds = [[_spot(5, -98), 0.0, 2], [on(LAKE.x + 9.0, LAKE.y - 7.0), -0.8, 1], [_spot(88, 32), -2.2, 0], [_spot(-62, 74), 2.4, 0], [_spot(-68, -68), 0.8, 1], [_spot(76, -52), -0.6, 0], [_spot(-98, 34), 1.0, 0], [_spot(58, 82), -2.4, 0]]

## A bundle of six-sided pillars; tall in the middle.
func _cluster(x: float, z: float, r: float, h: float, wall := true) -> void:
	var n := int(r * 1.5) + 4
	var mid := on(x, z).y
	for i in n:
		var d := sqrt((i + 0.4) / n) * r
		var a := i * 2.4
		var p := on(x + sin(a) * d, z + cos(a) * d)
		if _on_road(p.x, p.z, 1.6):
			continue
		var w := rng.randf_range(1.0, 1.7) * lerpf(1.3, 0.8, d / r)
		var t := h * lerpf(1.0, 0.28, pow(d / r, 0.8)) * rng.randf_range(0.8, 1.15)
		var foot := minf(p.y, mid) - 3.0 # one bundle, one foot, also on a slope
		t = maxf(mid + t, p.y + 1.5) - foot
		pillars.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, t, w)), Vector3(p.x, foot, p.z)), Color(1, 1, 1).lerp(Color(0.62, 0.80, 1.25), rng.randf())])
		if wall:
			solids.post(Vector3(p.x, foot, p.z), w * 0.94, t)

func _giants() -> void:
	for q in [[20, 74, 6, 17], [-26, 92, 6, 20], [26, 98, 5, 15], [-26, 40, 7, 22], [-40, 34, 5, 14], [16, 38, 4, 9], [58, 52, 7, 24], [62, 6, 6, 18], [44, -8, 6, 20], [-34, -8, 6, 19], [-50, 0, 5, 13], [92, -10, 7, 24], [-92, 0, 7, 26], [-94, 56, 7, 24], [40, -72, 7, 26], [-34, -84, 7, 25], [-88, -44, 7, 25], [94, 58, 7, 24], [20, 118, 5, 16], [-52, 108, 7, 24], [54, 104, 7, 23], [-24, -58, 5, 17], [26, -58, 5, 16], [96, -66, 7, 25]]:
		_cluster(q[0], q[1], q[2], q[3])
	for i in 30: # the rim of the land
		var a := TAU * (i + 0.5) / 30
		if absf(wrapf(a, -PI, PI)) < 0.1:
			continue
		_cluster(sin(a) * 151.0, cos(a) * 151.0, 8.0, rng.randf_range(14, 32), false) # on the crest, against the sky
	for q in [[-14, 64, 0.5], [14, 66, -0.6]]: # two walls of ice lean over the road
		for k in 5:
			var p := on(q[0] + signf(q[0]) * (k * 0.6 - 1.0), q[1] - 10.0 + k * 5.0)
			bergs.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3(0, 0, 1), q[2] * 0.55) * Basis.from_scale(Vector3(3.6, 11.0 + 3.0 * sin(k * 1.7), 3.6)), p - Vector3(0, 1.5, 0)), Color(1.5, 2.1, 2.9)])
			solids.post(p - Vector3(0, 2, 0), 3.0, 9.0)

func _ruin() -> void:
	var o := on(0, -70)
	var m := _part(o) # the sword that fell from the sky, stuck in the ice behind the lord
	var xf := Transform3D(Basis(Vector3(0, 0, 1), 0.13) * Basis(Vector3.RIGHT, 0.10), o + Vector3(1.5, -3, 0))
	var steel := Color(0.36, 0.46, 0.64)
	for q in [1.0, -1.0]:
		var b := xf * Transform3D(Basis(Vector3.UP, 0.0 if q > 0.0 else PI), Vector3.ZERO)
		_quad(m, b * Vector3(-3.0, 0, 0), b * Vector3(-2.7, 30, 0), b * Vector3(0, 30, 0.75), b * Vector3(0, 0, 0.9), steel, STONE)
		_quad(m, b * Vector3(0, 0, 0.9), b * Vector3(0, 30, 0.75), b * Vector3(2.7, 30, 0), b * Vector3(3.0, 0, 0), steel * 0.72, STONE)
		_quad(m, b * Vector3(-0.22, 1, 0.95), b * Vector3(-0.16, 27, 0.80), b * Vector3(0.16, 27, 0.80), b * Vector3(0.22, 1, 0.95), ICE, LIGHT)
	_plain(m, xf.translated_local(Vector3(0, 30, 0)), Vector3(12.0, 1.6, 2.2), Color(0.20, 0.24, 0.36))
	for q in [-1.0, 1.0]:
		_plain(m, xf.translated_local(Vector3(6.4 * q, 29.2, 0)), Vector3(1.6, 3.2, 1.8), Color(0.16, 0.20, 0.31))
	_plain(m, xf.translated_local(Vector3(0, 31.6, 0)), Vector3(1.3, 8.4, 1.3), Color(0.10, 0.12, 0.20))
	_turn(m, xf * Vector3(0, 40, 0), [Vector2(0.4, 0), Vector2(1.5, 1.0), Vector2(1.5, 1.8), Vector2(0.02, 3.0)], 7, ICE, LIGHT)
	solids.post(o - Vector3(0, 3, 0), 3.0, 33)
	for i in 9:
		var a := TAU * i / 9
		var p := o + Vector3(sin(a) * 5.6, 0, cos(a) * 4.6)
		if absf(p.x) < 1.0:
			continue
		spikes.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.45) * Basis.from_scale(Vector3.ONE * rng.randf_range(2.0, 3.6)), p - Vector3(0, 0.4, 0)), Color(0.35, 0.72, 1.0, 0.75)])
		solids.post(p, 0.9, 3.0)
	# the gate posts of a kingdom that is no more
	for q in [Vector2(8, 12), Vector2(-8, 12), Vector2(8.5, -12), Vector2(-8.5, -12), Vector2(7, 102), Vector2(-7, 102)]:
		var p := on(q.x, q.y) - Vector3(0, 0.5, 0)
		m = _part(p)
		_turn(m, p, [Vector2(1.5, 0), Vector2(1.1, 0.8), Vector2(0.9, 6.0), Vector2(1.4, 6.6), Vector2(1.4, 7.2), Vector2(0.02, 9.6)], 6, pale * 0.62)
		_box(m, _spin(p + Vector3(0, 3.0, 0), 0.0), Vector3(0.30, 2.0, 2.0), ICE * 0.9, [LIGHT, LIGHT, -1.0, -1.0], -1.0)
		solids.post(p, 1.2, 9.0)
	var w := on(0, -110.6) # the wall behind the sword with the hidden door
	_box(_part(w), _spin(w - Vector3(0, 2, 0), 0.0), Vector3(16, 13, 8.2), pale * 0.6, [STONE, STONE, STONE, STONE], STONE)
	solids.add(w + Vector3(0, 4.5, 0), Vector3(16, 13, 8.2))
	for q in [-1.0, 1.0]:
		_turn(_part(w), w + Vector3(8.6 * q, -2, 3.4), [Vector2(2.4, 0), Vector2(2.0, 1.4), Vector2(1.9, 13), Vector2(2.5, 14), Vector2(2.5, 15), Vector2(0.02, 20)], 8, pale * 0.66)
		solids.post(w + Vector3(8.6 * q, -2, 3.4), 2.1, 17)

func _scenery() -> void:
	for p in _scatter(260, 8, 122, 0.6, 0.9): # splinters of ice in the snow
		var s := rng.randf_range(0.35, 1.3) * (2.2 if rng.randf() < 0.13 else 1.0)
		spikes.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3.ONE * s), p - Vector3(0, 0.1, 0)), Color(0.32, 0.66, 1.0, rng.randf_range(0.25, 0.75)) if rng.randf() < 0.85 else Color(0.62, 0.40, 1.0, 0.8)])
		if s > 1.2:
			solids.post(p, 0.35 * s, 1.5 * s)
	for p in _scatter(150, 24, 124, 2.0, 1.8):
		var s := rng.randf_range(0.9, 2.1)
		pines.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.95, 1.25), s)), p - Vector3(0, 0.15, 0)))
		solids.post(p, 0.5 * s, 4.0 * s)
	for i in 54: # the army that froze
		var x := rng.randf_range(-19, 19)
		var z := rng.randf_range(-8, 34)
		if absf(x) < 5.6 or Vector2(x - LAKE.x, z - LAKE.y).length() < LAKE.z + 2.0 or solids.blocked(x, height(x, z), z, 0.8):
			continue
		var p := on(x, z)
		men.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * rng.randf_range(1.05, 1.3)), p), Color(0.20, 0.34, 0.55, 0.30)])
		solids.post(p, 0.4, 2.0)

## Pines under snow, islands of ice with frozen falls, and a palace of crystal on the horizon.
func _wonders(cm: ShaderMaterial) -> void:
	var st := _start()
	var c := CylinderMesh.new()
	c.radial_segments = 7
	c.rings = 0
	c.top_radius = 0.0
	c.bottom_radius = 0.5
	c.height = 1.0
	_cube(st, Vector3(0, 0.6, 0), Vector3(0.28, 1.4, 0.28), Color(0.16, 0.11, 0.12, 0.0))
	for i in 4:
		var w := 3.0 - i * 0.62
		var y := 1.1 + i * 1.05
		_prim(st, c, Transform3D(Basis(Vector3.UP, i * 0.5) * Basis.from_scale(Vector3(w, 1.9, w)), Vector3(0, y + 0.95, 0)), Color(0.06, 0.17, 0.22, 0.0))
		_prim(st, c, Transform3D(Basis(Vector3.UP, i * 0.5 + 0.2) * Basis.from_scale(Vector3(w * 0.80, 1.55, w * 0.80)), Vector3(0, y + 1.20, 0)), Color(0.80, 0.86, 0.98, 0.0))
	var by := {}
	for x in pines:
		_put(by, x.origin, x)
	var me := _end(st)
	for k in by:
		_ranged(_many(me, by[k]), 0.0, 210.0, true)
	var D = load(Decor)
	var l := []
	var water := []
	for i in 9:
		var a := TAU * i / 9 + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(170, 290)
		var s := rng.randf_range(14, 30)
		var p := Vector3(sin(a) * r, rng.randf_range(48, 120), cos(a) * r)
		l.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
		if i % 2 == 0:
			water.append([p - Vector3(sin(a), 0, cos(a)) * s * 0.97, s * 0.36, s * 2.6, a + PI])
	_scenery_of(D.isle(9, Color(0.70, 0.78, 0.95), Color(0.90, 0.93, 1.0), Color(0.16, 0.26, 0.48), Color(0.40, 0.56, 0.82), Color(0.60, 0.72, 0.92, 0), Color(0.92, 0.95, 1.0, 0), 4), l)
	_cascades(water, Vector3(0.62, 0.82, 1.0))
	l = []
	for i in 15: # the palace: a crown of crystals behind the last hills
		var x := (i - 7) * 11.0
		var s := 26.0 * exp(-pow((i - 7) / 4.2, 2.0)) + 9.0 + 4.0 * sin(i * 2.7)
		l.append([Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3(s * 1.1, s * 2.3, s * 1.1)), Vector3(x, 18.0 - absf(i - 7) * 1.5, -205.0 - 7.0 * cos(i * 2.0))), Color(0.40, 0.66, 1.0, 0.55) if i % 3 else Color(0.70, 0.52, 1.0, 0.6)])
	var n := _many(_crystal_mesh(5), l, cm)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_ranged(_many(QuadMesh.new(), [Transform3D(Basis.from_scale(Vector3(230, 150, 1)), Vector3(0, 50, -212))], halo, Color(0.45, 0.62, 1.0, 0.30)), 0.0, 900.0, false)

# ---------------------------------------------------------------- building it
func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	mat.set_shader_parameter("bright", 1.35)
	_earth(noise)
	land.set_shader_parameter("one", Vector3(0.30, 0.42, 0.66))
	land.set_shader_parameter("two", Vector3(0.58, 0.70, 0.90))
	land.set_shader_parameter("path", Vector3(0.40, 0.52, 0.72))
	land.set_shader_parameter("ripple", 0.5)
	land.set_shader_parameter("frost", 1.0)
	await get_tree().process_frame
	for k in hard:
		_commit(hard[k], mat, true)
	hard.clear()
	_hang_doors(Color(0.24, 0.32, 0.48, 0.0))
	var basalt := ShaderMaterial.new()
	basalt.shader = load("res://shaders/world/basalt.gdshader")
	basalt.set_shader_parameter("noise", noise)
	_sow(_pillar_mesh(), pillars, basalt, 330.0, true)
	await get_tree().process_frame
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/world/crystal.gdshader")
	_sow(_crystal_mesh(5), spikes, cm, 120.0)
	_sow(_berg(), bergs, basalt, 260.0, true)
	_sow(_man(), men, cm, 90.0, true)
	var g := {}
	for q in spikes:
		var s: float = q[0].basis.x.length()
		if s > 1.6:
			_put(g, q[0].origin, Transform3D(Basis.from_scale(Vector3.ONE * s * 3.6), q[0].origin + Vector3(0, s * 0.8, 0)))
	for k in g:
		_ranged(_many(QuadMesh.new(), g[k], halo, Color(0.25, 0.60, 1.0, 0.22)), 0.0, 130.0, false)
	_lake(noise)
	_lights(noise)
	_wonders(cm)
	for i in roots_at.size():
		_seal(i, _frost_heart(cm), 2.4, 0.75)
	_curtain(noise)
	_shafts([[on(0, 60), 60.0, 10.0], [on(0, 8), 62.0, 15.0], [on(80, 26), 60.0, 11.0], [on(-54, 66), 60.0, 11.0], [on(-60, -60), 60.0, 11.0], [on(3, -36), 64.0, 16.0], [on(-3, -70), 64.0, 12.0]], Color(0.07, 0.15, 0.27))
	_air(90, Color(0.80, 0.92, 1.0, 0.9), 0.13, Vector3(0.5, -0.9, 0.2), 0.8, 7.0)

static func _pillar_mesh() -> Mesh:
	var st := _start()
	for j in 6:
		var u := Vector3(sin(j * PI / 3), 0, cos(j * PI / 3))
		var v := Vector3(sin((j + 1) * PI / 3), 0, cos((j + 1) * PI / 3))
		var n := (u + v).normalized()
		for q in [[u, 0.0], [u, 1.0], [v, 1.0], [u, 0.0], [v, 1.0], [v, 0.0]]:
			st.set_normal(n)
			st.set_uv(Vector2(0.0 if q[0] == u else 1.0, q[1]))
			st.add_vertex(q[0] + Vector3(0, q[1], 0))
		for q in [Vector3.ZERO, v, u]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5 if q == Vector3.ZERO else 0.0, 1.0))
			st.add_vertex(q + Vector3(0, 1, 0))
	return _end(st)

static func _tri(st: SurfaceTool, l: Array, y: Array) -> void:
	var n: Vector3 = (l[2] - l[0]).cross(l[1] - l[0]).normalized()
	for k in 3:
		st.set_normal(n)
		st.set_uv(Vector2(0, y[k]))
		st.add_vertex(l[k])

## A leaning tooth of clear ice.
static func _berg() -> Mesh:
	var st := _start()
	var rows := [[1.0, 0.0], [0.86, 0.42], [0.55, 0.78], [0.0, 1.0]]
	for i in 3:
		for j in 6:
			var a := func(k: int, r: int) -> Vector3:
				var t := TAU * k / 6 + 0.3 * r
				var w: float = rows[r][0] * (1.0 + 0.22 * sin(k % 6 * 2.7 + r))
				return Vector3(sin(t) * w, rows[r][1], cos(t) * w)
			_tri(st, [a.call(j, i), a.call(j, i + 1), a.call(j + 1, i + 1)], [rows[i][1], rows[i + 1][1], rows[i + 1][1]])
			_tri(st, [a.call(j, i), a.call(j + 1, i + 1), a.call(j + 1, i)], [rows[i][1], rows[i + 1][1], rows[i][1]])
	return _end(st)

## A soldier under a coat of ice, with a spear.
static func _man() -> Mesh:
	var st := _start()
	for q in [[Vector3(-0.13, 0.45, 0), Vector3(0.22, 0.9, 0.26)], [Vector3(0.13, 0.45, 0.06), Vector3(0.22, 0.9, 0.26)], [Vector3(0, 1.2, 0), Vector3(0.62, 0.72, 0.38)], [Vector3(-0.42, 1.2, -0.08), Vector3(0.20, 0.72, 0.24)], [Vector3(0.44, 1.25, -0.16), Vector3(0.20, 0.55, 0.40)], [Vector3(0, 1.74, 0), Vector3(0.30, 0.34, 0.32)], [Vector3(0, 1.98, 0.02), Vector3(0.08, 0.26, 0.36)], [Vector3(0.52, 1.3, -0.36), Vector3(0.06, 2.9, 0.06)], [Vector3(0.52, 2.9, -0.36), Vector3(0.16, 0.42, 0.05)], [Vector3(-0.55, 1.1, -0.20), Vector3(0.08, 0.9, 0.62)]]:
		var b := BoxMesh.new()
		var a := b.get_mesh_arrays()
		var xf := Transform3D(Basis(Vector3.UP, 0.12).scaled(q[1]), q[0])
		for i in a[Mesh.ARRAY_INDEX]:
			var p: Vector3 = xf * (a[Mesh.ARRAY_VERTEX][i] as Vector3)
			st.set_normal((xf.basis.inverse().transposed() * a[Mesh.ARRAY_NORMAL][i]).normalized())
			st.set_uv(Vector2(0, clampf(p.y / 2.0, 0, 1)))
			st.add_vertex(p)
	return _end(st)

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

func _frost_heart(cm: ShaderMaterial) -> Node3D:
	var o := Node3D.new()
	var m := _lists()
	_turn(m, Vector3(0, -0.5, 0), [Vector2(3.0, 0), Vector2(2.6, 0.8), Vector2(1.6, 1.0), Vector2(0.01, 1.0)], 6, pale * 0.6)
	_commit(m, mat, true).reparent(o, false)
	var l := []
	for i in 8:
		var a := TAU * i / 8
		l.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.42) * Basis.from_scale(Vector3.ONE * (1.7 + 0.6 * (i % 2))), Vector3(sin(a) * 1.5, 0.2, cos(a) * 1.5)), Color(0.35, 0.72, 1.0, 0.9)])
	o.add_child(_many(_crystal_mesh(3), l, cm))
	return o

func chart_ground(p: Vector3) -> Color:
	if Vector2(p.x - LAKE.x, p.z - LAKE.y).length() < LAKE.z:
		return Color(0.22, 0.42, 0.62)
	return super.chart_ground(p)
