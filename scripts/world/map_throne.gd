extends "res://scripts/world/map_stone.gd"
## The throne room of the demon lord. Loaded on its own when the door on top of the castle is entered.
const GATE := Vector3(0, 0, 17.6)
const GATE_SCALE := 0.18
const GATE_CALM := true
const RED := Color(1.0, 0.10, 0.08)
const RING := 9.0
var fires: Array = []
var lamps3: Array = []

func plan(s: Solids) -> void:
	solids = s
	soft = true
	pale = Color(0.36, 0.25, 0.32)
	slate = Color(0.10, 0.05, 0.07)
	lit = Color(1.0, 0.05, 0.05)
	var dark := pale * 0.45
	var m := _part(Vector3.ZERO)
	_quad(m, Vector3(-15, 0, 20), Vector3(-15, 0, -25), Vector3(15, 0, -25), Vector3(15, 0, 20), dark, STONE)
	for w in [[Vector3(0, 0, -25.5), Vector3(32, 24, 1)], [Vector3(0, 0, 20.5), Vector3(32, 24, 1)], [Vector3(-15.5, 0, -2.5), Vector3(1, 24, 46)], [Vector3(15.5, 0, -2.5), Vector3(1, 24, 46)]]:
		_plain(m, Transform3D(Basis.IDENTITY, w[0]), w[1], dark * 0.8)
		solids.add(w[0] + Vector3(0, 12, 0), w[1])
	for j in 9:
		var z := j * 4.8 - 21.0
		for q in [-1.0, 1.0]:
			var p := Vector3(10.4 * q, 0, z)
			_plain(m, Transform3D(Basis.IDENTITY, p), Vector3(2.4, 1.4, 2.4), pale * 0.8)
			_turn(m, p + Vector3(0, 1.4, 0), [Vector2(1.05, 0.0), Vector2(0.8, 0.5), Vector2(0.72, 10.5), Vector2(1.25, 11.6), Vector2(1.3, 12.0)], 9, pale)
			solids.add(p + Vector3(0, 0.7, 0), Vector3(2.4, 1.4, 2.4))
			solids.post(p, 0.95, 13.4)
			for k in 6: # pointed ribs that meet above the carpet
				var u := k / 6.0 * PI / 2
				var v := (k + 1) / 6.0 * PI / 2
				var a := Vector3(p.x * cos(u), 13.4 + sin(u) * 7.5, z)
				var b := Vector3(p.x * cos(v), 13.4 + sin(v) * 7.5, z)
				for d in [-0.4, 0.4]: # two thin sides are enough from below
					_quad(m, a + Vector3(0, -0.4, d), a + Vector3(0, 0.4, d), b + Vector3(0, 0.4, d), b + Vector3(0, -0.4, d), pale * 0.5, STONE)
					_quad(m, b + Vector3(0, -0.4, d), b + Vector3(0, 0.4, d), a + Vector3(0, 0.4, d), a + Vector3(0, -0.4, d), pale * 0.5, STONE)
			fires.append([Vector3(9.3 * q, 4.2, z), 0.55, Color(1.0, 0.50, 0.20)])
			if j < 8:
				var g := Vector3(14.98 * q, 4.5, z + 2.4)
				_box(m, _spin(g, -PI / 2 * q), Vector3(1.4, 7.0, 0.1), Color(0.75, 0.03, 0.04), [LIGHT, -1.0, -1.0, -1.0], -1.0)
				if j % 2 == 0:
					_box(m, _spin(Vector3(9.0 * q, 6.0, z), -PI / 2 * q), Vector3(1.4, 5.6, 0.06), Color(0.24, 0.012, 0.025), [WOOD, WOOD, -1.0, -1.0], -1.0)
	_window(m)
	_throne(m)

func _window(m: Array) -> void:
	var o := Vector3(0, 12.6, -24.9)
	for j in 24:
		var a := TAU * j / 24
		for q in 5:
			var r0 := 2.3 + q * 0.76
			var r1 := r0 + 0.62
			var h := TAU / 24 * 0.44
			var u := Vector3(sin(a - h), cos(a - h), 0)
			var v := Vector3(sin(a + h), cos(a + h), 0)
			_quad(m, o + u * r0, o + u * r1, o + v * r1, o + v * r0, Color(1.0, 0.14 + 0.09 * (4 - q), 0.06), LIGHT)
	_box(m, Transform3D(Basis(Vector3(0, 0, 1), PI / 4), o - Vector3(0, 1.2, 0)), Vector3(1.7, 1.7, 0.1), Color(1.0, 0.72, 0.34), [LIGHT, -1.0, -1.0, -1.0], -1.0)
	for r in [[1.5, 2.1], [6.1, 6.9]]:
		for j in 28:
			var a := TAU * j / 28
			var b := TAU * (j + 1) / 28
			var u := Vector3(sin(a), cos(a), 0)
			var v := Vector3(sin(b), cos(b), 0)
			_quad(m, o + u * r[0] + Vector3(0, 0, 0.2), o + u * r[1] + Vector3(0, 0, 0.2), o + v * r[1] + Vector3(0, 0, 0.2), o + v * r[0] + Vector3(0, 0, 0.2), Color(0.46, 0.22, 0.10), WOOD)

func _throne(m: Array) -> void:
	for j in 5:
		var s := Vector3(15 - j * 1.4, 0.45, 9.5 - j * 1.3)
		var p := Vector3(0, j * 0.45, -20.0 + j * 0.0)
		_plain(m, Transform3D(Basis.IDENTITY, p), s, pale)
		solids.add(p + Vector3(0, 0.225, 0), s)
	var P := Vector3(0, 2.25, -21.4)
	var black := Color(0.09, 0.06, 0.07)
	_plain(m, Transform3D(Basis.IDENTITY, P), Vector3(3.4, 1.7, 2.4), black, WOOD)
	_plain(m, Transform3D(Basis.IDENTITY, P + Vector3(0, 1.0, -1.2)), Vector3(3.4, 6.6, 0.6), black, WOOD)
	solids.add(P + Vector3(0, 3.5, -0.4), Vector3(3.8, 7.0, 2.8))
	for q in [-1.0, 1.0]:
		_plain(m, Transform3D(Basis.IDENTITY, P + Vector3(1.9 * q, 1.2, 0)), Vector3(0.55, 1.3, 2.5), black, WOOD)
		var c := P + Vector3(5.0 * q, 0, 2.0)
		c.y = 0.0
		_turn(m, c, [Vector2(0.9, 0), Vector2(0.3, 0.6), Vector2(0.3, 3.6), Vector2(1.0, 4.4), Vector2(0.1, 4.3)], 8, black, WOOD)
		solids.post(c, 0.5, 4.4)
		fires.append([c + Vector3(0, 5.0, 0), 1.5, Color(1.0, 0.26, 0.12)])

func build() -> void:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	_stone_material(noise)
	thorn.albedo_color = Color(0.10, 0.06, 0.07)
	thorn.roughness = 0.4
	for k in hard:
		_commit(hard[k], mat, true)
	hard.clear()
	await get_tree().process_frame
	for q in [-1.0, 1.0]: # blades fanned behind the seat
		for j in 6:
			var a := 0.16 + j * 0.21
			var n := Vector3(sin(a) * q, cos(a), 0)
			var o := Vector3(0.7 * q, 4.6, -22.9)
			_stem([o, o + n * (3.0 - j * 0.15), o + n * (6.0 - j * 0.35), o + n * (8.6 - j * 0.6)], 0.42)
	var ring := PlaneMesh.new()
	ring.size = Vector2.ONE * RING * 2.0
	var rm := ShaderMaterial.new()
	rm.shader = load("res://shaders/world/arena.gdshader")
	rm.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	rm.set_shader_parameter("hue", Vector3(1.0, 0.10, 0.08))
	rm.set_shader_parameter("size", RING)
	ring.material = rm
	var mi := MeshInstance3D.new()
	mi.mesh = ring
	mi.position.y = 0.04
	add_child(mi)
	var st := _start()
	var s := SphereMesh.new()
	s.radial_segments = 6
	s.rings = 2
	_prim(st, s, Transform3D(Basis.from_scale(Vector3(0.5, 0.9, 0.5)), Vector3.ZERO), Color(1, 1, 1, 1), 1.0)
	var l := []
	for f in fires:
		l.append([Transform3D(Basis.from_scale(Vector3.ONE * f[1]), f[0]), f[2]])
	_ranged(_many(_end(st), l), 0.0, 90.0, false)
	var h := []
	for f in fires:
		h.append(Transform3D(Basis.from_scale(Vector3.ONE * 6.0 * f[1]), f[0]))
	_ranged(_many(QuadMesh.new(), h, halo, Color(1.0, 0.34, 0.14, 0.45)), 0.0, 90.0, false)
	for q in [[Vector3(0, 10, -18), Color(1.0, 0.18, 0.12), 26.0, 11.0], [Vector3(-6, 6, 0), Color(1.0, 0.44, 0.24), 17.0, 5.0], [Vector3(6, 6, 0), Color(1.0, 0.44, 0.24), 17.0, 5.0], [Vector3(0, 7, 12), Color(0.72, 0.66, 1.0), 17.0, 4.0]]:
		var o := OmniLight3D.new()
		o.position = q[0]
		o.light_color = q[1]
		o.omni_range = q[2]
		o.light_energy = q[3]
		add_child(o)
		lamps3.append([o, q[3]])
	await get_tree().process_frame

func tick(dt: float) -> void:
	_t += dt
	for i in lamps3.size():
		lamps3[i][0].light_energy = lamps3[i][1] * (0.92 + 0.08 * sin(_t * (5.0 + i * 1.7)))

func top() -> float:
	return 12.0

func bound(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -14.4, 14.4), p.y, clampf(p.z, -24.4, 19.4))

func boss_pos(_floor := -1) -> Vector3:
	return Vector3(0, 0, -6)

func exits() -> Array:
	return [{"pos": GATE, "size": Vector3(3.0, 5.0, 1.4), "to": "castle"}]

func spawn() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 13))

func reach() -> float:
	return 27.0
