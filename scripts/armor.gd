extends RefCounted
## Builds the two fighters (and the stone statues) from plates. All shapes are made here, no imported models.
const Kit = preload("res://scripts/kit.gd")
const Rig = preload("res://scripts/rig.gd")

static func metal(col: Color, rough := 1.0, met := 1.0, uv := 2.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = load("res://assets/tex/metal_a.png")
	m.metallic = met
	m.roughness = rough
	m.roughness_texture = load("res://assets/tex/metal_r.png")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/tex/metal_n.png")
	m.normal_scale = 0.55
	m.uv1_scale = Vector3.ONE * uv
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _near(m)

static func cloth(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.95
	m.normal_enabled = true
	m.normal_texture = load("res://assets/tex/cloth_n.png")
	m.uv1_scale = Vector3.ONE * 5.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _near(m)

static func glow(col: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = e
	return _near(m)

## Whoever stands right in front of the camera thins out, so the fight stays in view.
static func _near(m: StandardMaterial3D) -> StandardMaterial3D:
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 2.0
	m.distance_fade_max_distance = 3.6
	return m

static func flag(parent: Node3D, xf: Transform3D, w0: float, w1: float, h: float, col: Color, trim: Color, amp: float, ragged := 0.0) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	pm.subdivide_width = 12
	pm.subdivide_depth = 18
	pm.orientation = PlaneMesh.FACE_Z
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cloth.gdshader")
	for k in {"w0": w0, "w1": w1, "len": h, "col": col, "trim": trim, "amp": amp, "ragged": ragged, "weave": load("res://assets/tex/cloth_n.png")}.keys():
		m.set_shader_parameter(k, {"w0": w0, "w1": w1, "len": h, "col": col, "trim": trim, "amp": amp, "ragged": ragged, "weave": load("res://assets/tex/cloth_n.png")}[k])
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.transform = xf
	mi.custom_aabb = AABB(Vector3(-2, -h - 1, -2), Vector3(4, h + 2, 4))
	mi.set_meta("spec", [xf, w0, w1, h, col, trim, amp, ragged])
	parent.add_child(mi)
	return mi

static func hero() -> Rig:
	var r := Rig.new()
	var A := metal(Color(0.80, 0.82, 0.86), 0.75)
	var B := metal(Color(0.50, 0.54, 0.62), 0.9)
	var G := metal(Color(0.95, 0.70, 0.36), 0.7)
	var L := cloth(Color(0.10, 0.075, 0.065))
	_body(r, A, B, G, L, 1.0, false)
	var k := Kit.new()
	# helmet: smooth skull, raised comb, pointed visor
	k.lathe(A, Kit.T(0, 0.12, 0.01), [Vector2(0.092, -0.12), Vector2(0.108, -0.05), Vector2(0.113, 0.02), Vector2(0.104, 0.08), Vector2(0.078, 0.125), Vector2(0.04, 0.148), Vector2(0.001, 0.155)], 24, {"ez": 1.18, "keel": 0.05})
	k.lathe(B, Kit.T(0, 0.10, 0.0), [Vector2(0.075, -0.10), Vector2(0.115, -0.05), Vector2(0.122, 0.0), Vector2(0.117, 0.028)], 16, {"ez": 1.22, "keel": 0.32, "a0": -78, "a1": 78, "rim": [G, 0.004]})
	k.lathe(B, Kit.T(0, 0.10, 0.0), [Vector2(0.119, 0.046), Vector2(0.121, 0.085), Vector2(0.108, 0.115)], 16, {"ez": 1.2, "keel": 0.1, "a0": -72, "a1": 72, "rim": [G, 0.004]})
	k.lathe(A, Kit.T(0, 0.02, 0.015), [Vector2(0.108, 0.03), Vector2(0.125, -0.02), Vector2(0.15, -0.055)], 16, {"ez": 1.15, "a0": 75, "a1": 285, "rim": [G, 0.005]})
	var comb := []
	for i in 11:
		var a := deg_to_rad(-65.0 + 19.0 * i)
		comb.append(Vector3(0, 0.12 + cos(a) * 0.158, 0.01 + sin(a) * 0.142))
	k.tube(G, comb, [0.004, 0.009, 0.012, 0.014, 0.014, 0.014, 0.014, 0.013, 0.011, 0.008, 0.004], 6)
	k.commit(r.b.head)
	flag(r.b.head, Kit.T(0, 0.27, 0.10, -28), 0.05, 0.16, 0.42, Color(0.50, 0.04, 0.05), Color(0.35, 0.02, 0.03), 0.09, 0.25)
	# sword
	k.blade(metal(Color(0.88, 0.91, 0.96), 0.42, 1.0, 1.4), 0.09, 0.86, 0.062, 0.016, 0.15, glow(Color(0.35, 0.65, 1.0), 0.9))
	k.box(G, Kit.T(0, 0.075, 0), Vector3(0.11, 0.035, 0.04), 0.008)
	for s in [-1.0, 1.0]:
		k.tube(G, [Vector3(0.04 * s, 0.075, 0), Vector3(0.09 * s, 0.08, 0), Vector3(0.125 * s, 0.10, 0), Vector3(0.135 * s, 0.125, 0)], [0.015, 0.012, 0.010, 0.013], 8)
	k.lathe(L, Kit.T(), [Vector2(0.016, -0.09), Vector2(0.019, 0.0), Vector2(0.016, 0.065)], 10)
	k.lathe(G, Kit.T(0, -0.115, 0), [Vector2(0.001, -0.03), Vector2(0.022, -0.018), Vector2(0.027, 0.0), Vector2(0.02, 0.018), Vector2(0.012, 0.028)], 12, {"ez": 0.7})
	k.commit(r.b.weapon)
	# kite shield, front -Z
	_shield(r.b.shield, A, B, G)
	flag(r.b.chest, Kit.T(0, 0.35, 0.155, -11), 0.34, 0.74, 1.06, Color(0.36, 0.028, 0.04), Color(0.75, 0.48, 0.18), 0.075, 0.12)
	r.blade_len = 0.95
	return r

static func _shield(n: Node3D, A: Material, B: Material, G: Material) -> void:
	var k := Kit.new()
	var W := 0.235
	var rows := []
	for i in 13:
		var y := 0.33 - i * 0.07
		var w := W * (1.0 if y > 0.05 else sqrt(maxf(1.0 - pow((0.05 - y) / 0.57, 1.8), 0.0)))
		if i == 0:
			w = W * 0.96
		var row := []
		for j in 11:
			var u := -1.0 + j * 0.2
			row.append(Vector3(u * w, y + (0.03 * (1.0 - u * u) if i == 0 else 0.0), 0.075 * u * u * (w / W) - 0.03 * exp(-u * u * 25.0) - 0.02))
		rows.append(row)
	for i in 12:
		for j in 10:
			var mat: Material = A if (absf(j - 4.5) < 1.6 or absf(i - 3.5) < 1.1) else B
			k.grp = 1
			k._quad(k._s(mat), rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], Vector2(rows[i][j].x, i * 0.07), Vector2(rows[i][j + 1].x, i * 0.07), Vector2(rows[i + 1][j + 1].x, i * 0.07 + 0.07), Vector2(rows[i + 1][j].x, i * 0.07 + 0.07))
	var edge := []
	for j in 11:
		edge.append(rows[0][j])
	for i in range(1, 13):
		edge.append(rows[i][10])
	for i in range(11, -1, -1):
		edge.append(rows[i][0])
	k.tube(G, edge, [0.011], 8)
	k.lathe(G, Kit.T(0, 0.085, -0.045, -90), [Vector2(0.075, 0.0), Vector2(0.07, 0.012), Vector2(0.045, 0.022), Vector2(0.03, 0.045), Vector2(0.001, 0.055)], 16)
	k.commit(n)

static func titan() -> Rig:
	var r := Rig.new()
	r.sh_w = 0.255
	r.two_handed = true
	var A := metal(Color(0.46, 0.45, 0.48), 0.9)
	var B := metal(Color(0.24, 0.23, 0.26), 1.0)
	var G := metal(Color(0.78, 0.47, 0.20), 0.85)
	var L := cloth(Color(0.05, 0.045, 0.05))
	var E := glow(Color(1.0, 0.42, 0.10), 5.0)
	r.set_meta("glow", E)
	_body(r, A, B, G, L, 1.2, true)
	var k := Kit.new()
	# tall closed helm with a burning slit and two swept horns
	k.lathe(A, Kit.T(0, 0.12, 0.0), [Vector2(0.10, -0.13), Vector2(0.115, -0.05), Vector2(0.118, 0.05), Vector2(0.105, 0.13), Vector2(0.07, 0.20), Vector2(0.03, 0.25), Vector2(0.001, 0.27)], 24, {"ez": 1.15, "keel": 0.10})
	k.lathe(B, Kit.T(0, 0.10, -0.004), [Vector2(0.07, -0.15), Vector2(0.118, -0.06), Vector2(0.126, 0.012)], 16, {"ez": 1.2, "keel": 0.30, "a0": -80, "a1": 80, "rim": [G, 0.005]})
	k.lathe(B, Kit.T(0, 0.10, -0.004), [Vector2(0.126, 0.042), Vector2(0.128, 0.08), Vector2(0.115, 0.15)], 16, {"ez": 1.2, "keel": 0.18, "a0": -80, "a1": 80, "rim": [G, 0.005]})
	k.lathe(E, Kit.T(0, 0.10, 0.0), [Vector2(0.1235, 0.016), Vector2(0.1235, 0.038)], 14, {"ez": 1.18, "keel": 0.14, "a0": -58, "a1": 58})
	for s in [-1.0, 1.0]:
		var pts := []
		var rad := []
		for i in 13:
			var t := i / 12.0
			pts.append(Vector3(s * (0.10 + 0.19 * sin(t * 2.1)), 0.20 + 0.36 * t * t + 0.02 * t, 0.02 + 0.16 * sin(t * PI) - 0.12 * t))
			rad.append((0.034 * (1.0 - t) + 0.002) * (1.0 + 0.10 * (i % 2)))
		k.tube(metal(Color(0.20, 0.16, 0.13), 1.0, 0.25), pts, rad, 10)
		k.lathe(G, Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-62.0 * s)), Vector3(s * 0.105, 0.20, 0.02)), [Vector2(0.044, -0.012), Vector2(0.046, 0.0), Vector2(0.041, 0.015)], 12)
	k.commit(r.b.head)
	# gorget
	k.lathe(B, Kit.T(0, 0.36, 0), [Vector2(0.20, -0.04), Vector2(0.16, 0.03), Vector2(0.142, 0.10)], 20, {"ez": 0.95, "keel": 0.1, "rim": [G, 0.006]})
	# burning heart in the breastplate
	k.lathe(G, Kit.T(0, 0.24, -0.168, -90), [Vector2(0.062, -0.02), Vector2(0.060, 0.012), Vector2(0.040, 0.018)], 8)
	k.lathe(E, Kit.T(0, 0.24, -0.168, -90), [Vector2(0.040, 0.010), Vector2(0.024, 0.018), Vector2(0.001, 0.022)], 8)
	k.commit(r.b.chest)
	# shoulder spikes
	for q in [["ua_r", 1.0], ["ua_l", -1.0]]:
		for i in 3:
			k.lathe(A, Kit.T(0.07 * q[1] * (0.4 + i * 0.35), 0.13 - i * 0.045, -0.02 + 0.02 * i, 0, 0, -q[1] * (18 + i * 27)), [Vector2(0.026, -0.03), Vector2(0.02, 0.02), Vector2(0.001, 0.15 - i * 0.025)], 8)
		k.commit(r.b[q[0]])
	# greatsword
	var S := metal(Color(0.50, 0.50, 0.54), 0.75, 1.0, 1.2)
	k.blade(S, 0.16, 1.30, 0.150, 0.030, 0.26, E)
	k.box(B, Kit.T(0, 0.135, 0), Vector3(0.20, 0.07, 0.065), 0.014)
	for s in [-1.0, 1.0]:
		k.tube(G, [Vector3(0.08 * s, 0.135, 0), Vector3(0.17 * s, 0.13, 0), Vector3(0.235 * s, 0.165, 0), Vector3(0.25 * s, 0.215, 0)], [0.026, 0.02, 0.015, 0.003], 8)
		k.lathe(S, Kit.T(0.062 * s, 0.25, 0, 0, 0, -58 * s), [Vector2(0.016, 0.0), Vector2(0.012, 0.04), Vector2(0.001, 0.10)], 6, {"ez": 0.6})
	k.lathe(L, Kit.T(), [Vector2(0.019, -0.32), Vector2(0.022, -0.1), Vector2(0.02, 0.11)], 10)
	k.lathe(G, Kit.T(0, -0.35, 0), [Vector2(0.001, -0.05), Vector2(0.03, -0.025), Vector2(0.036, 0.0), Vector2(0.024, 0.025), Vector2(0.018, 0.035)], 8)
	k.commit(r.b.weapon)
	flag(r.b.chest, Kit.T(0, 0.36, 0.17, -9), 0.46, 0.80, 1.02, Color(0.045, 0.04, 0.055), Color(0.30, 0.10, 0.04), 0.07, 0.5)
	r.blade_len = 1.44
	return r

## The lighter foe: blue steel, finned helm, longsword.
static func frost() -> Rig:
	var r := Rig.new()
	r.sh_w = 0.225
	r.two_handed = true
	var A := metal(Color(0.52, 0.62, 0.74), 0.8)
	var B := metal(Color(0.20, 0.25, 0.34), 0.95)
	var G := metal(Color(0.72, 0.80, 0.88), 0.6)
	var L := cloth(Color(0.04, 0.05, 0.07))
	var E := glow(Color(0.25, 0.62, 1.0), 2.4)
	r.set_meta("glow", E)
	_body(r, A, B, G, L, 1.06, false)
	var k := Kit.new()
	k.lathe(A, Kit.T(0, 0.12, 0.0), [Vector2(0.095, -0.13), Vector2(0.110, -0.05), Vector2(0.114, 0.03), Vector2(0.100, 0.10), Vector2(0.06, 0.16), Vector2(0.001, 0.20)], 24, {"ez": 1.2, "keel": 0.12})
	k.lathe(B, Kit.T(0, 0.10, -0.004), [Vector2(0.06, -0.17), Vector2(0.114, -0.06), Vector2(0.122, 0.014)], 16, {"ez": 1.25, "keel": 0.38, "a0": -75, "a1": 75, "rim": [G, 0.0045]})
	k.lathe(E, Kit.T(0, 0.10, 0.0), [Vector2(0.119, 0.018), Vector2(0.119, 0.034)], 14, {"ez": 1.22, "keel": 0.16, "a0": -55, "a1": 55})
	k.commit(r.b.head)
	for s in [-1.0, 0.0, 1.0]:
		k.blade(G if s == 0.0 else A, 0.0, 0.30 - absf(s) * 0.07, 0.055, 0.010, 0.18)
		var fin := k.commit(r.b.head)
		fin.transform = Kit.T(0.085 * s, 0.22, 0.03, 38, 90, -24 * s)
	for q in [["ua_r", 1.0], ["ua_l", -1.0]]:
		k.lathe(G, Kit.T(0.06 * q[1], 0.09, 0, 0, 0, -q[1] * 38), [Vector2(0.024, -0.03), Vector2(0.016, 0.04), Vector2(0.001, 0.17)], 5, {"ez": 0.5})
		k.commit(r.b[q[0]])
	k.blade(metal(Color(0.72, 0.84, 0.95), 0.45, 1.0, 1.2), 0.12, 1.10, 0.080, 0.020, 0.22, E)
	k.box(B, Kit.T(0, 0.10, 0), Vector3(0.13, 0.05, 0.05), 0.01)
	for s in [-1.0, 1.0]:
		k.tube(G, [Vector3(0.05 * s, 0.10, 0), Vector3(0.12 * s, 0.09, 0), Vector3(0.19 * s, 0.06, 0)], [0.018, 0.014, 0.004], 8)
	k.lathe(L, Kit.T(), [Vector2(0.017, -0.27), Vector2(0.020, -0.1), Vector2(0.017, 0.08)], 10)
	k.lathe(G, Kit.T(0, -0.29, 0), [Vector2(0.001, -0.04), Vector2(0.026, -0.01), Vector2(0.016, 0.03)], 8)
	k.commit(r.b.weapon)
	flag(r.b.chest, Kit.T(0, 0.35, 0.155, -10), 0.34, 0.60, 0.80, Color(0.05, 0.12, 0.22), Color(0.4, 0.6, 0.8), 0.07, 0.45)
	r.blade_len = 1.2
	return r

static func _body(r: Rig, A: Material, B: Material, G: Material, L: Material, w: float, big: bool) -> void:
	var k := Kit.new()
	var rm := [G, 0.0055 if big else 0.0045]
	# breastplate and layered belly
	var c := func(v: Array, s: float) -> Array: return v.map(func(q): return Vector2(q.x * s, q.y))
	k.lathe(A, Kit.T(), c.call([Vector2(0.150, 0.10), Vector2(0.176, 0.155), Vector2(0.192, 0.225), Vector2(0.188, 0.29), Vector2(0.160, 0.355), Vector2(0.115, 0.395), Vector2(0.072, 0.415)], w), 28, {"ez": 0.80, "keel": 0.10, "rim": rm})
	for i in 3:
		k.lathe(B if i % 2 == 0 else A, Kit.T(), c.call([Vector2(0.148 + 0.004 * i, 0.10 - i * 0.045), Vector2(0.158 + 0.004 * i, 0.055 - i * 0.045)], w), 24, {"ez": 0.80, "keel": 0.07})
	k.lathe(L, Kit.T(), c.call([Vector2(0.07, 0.38), Vector2(0.066, 0.46)], 1.0), 14)
	for s in [-1.0, 1.0]:
		k.tube(G, [Vector3(0.02 * s, 0.385, -0.128 * w), Vector3(0.09 * s * w, 0.30, -0.150 * w), Vector3(0.14 * s * w, 0.20, -0.118 * w), Vector3(0.05 * s * w, 0.135, -0.146 * w)], [0.003, 0.0045, 0.0045, 0.003], 6)
	k.commit(r.b.chest)
	# belt, skirt plates, tabard
	k.lathe(L, Kit.T(), c.call([Vector2(0.14, 0.10), Vector2(0.152, 0.0), Vector2(0.13, -0.10)], w), 20, {"ez": 0.8})
	k.lathe(G, Kit.T(), c.call([Vector2(0.163, 0.02), Vector2(0.170, 0.035), Vector2(0.163, 0.055)], w), 24, {"ez": 0.82})
	for i in 3:
		var y := 0.02 - i * 0.045
		for q in [[28, 152], [208, 332]]:
			k.lathe(A if i % 2 == 0 else B, Kit.T(), c.call([Vector2(0.160 + i * 0.012, y), Vector2(0.182 + i * 0.013, y - 0.058)], w), 12, {"ez": 0.88, "a0": q[0], "a1": q[1], "rim": rm, "sides": true})
	k.lathe(G, Kit.T(0, 0.035, -0.142 * w, -90), [Vector2(0.036, 0.0), Vector2(0.033, 0.012), Vector2(0.001, 0.02)], 8)
	k.commit(r.b.pelvis)
	flag(r.b.pelvis, Kit.T(0, 0.02, -0.150 * w, 5), 0.16 * w, 0.20 * w, 0.52, Color(0.36, 0.028, 0.04) if not big else Color(0.16, 0.035, 0.03), G.albedo_color * 0.8 if G is StandardMaterial3D else Color.WHITE, 0.03, 0.15 if not big else 0.5)
	for q in [["r", 1.0], ["l", -1.0]]:
		var s: float = q[1]
		# upper arm with layered pauldron
		k.lathe(L, Kit.T(), [Vector2(0.056 * w, 0.02), Vector2(0.055 * w, -0.15), Vector2(0.045 * w, -0.30)], 12)
		k.lathe(B, Kit.T(), [Vector2(0.060 * w, -0.12), Vector2(0.062 * w, -0.18), Vector2(0.053 * w, -0.255)], 14, {"rim": rm})
		var ps := 1.0 if not big else 1.38
		k.lathe(A, Kit.T(0.012 * s, 0.015, 0, 0, 0, 12 * s), c.call([Vector2(0.001, 0.088 * ps), Vector2(0.045, 0.078 * ps), Vector2(0.082, 0.045 * ps), Vector2(0.098, 0.0), Vector2(0.099, -0.035)], ps), 20, {"rim": rm, "ez": 1.08})
		for i in 2:
			k.lathe(B if i == 0 else A, Kit.T(0.012 * s, 0.015, 0, 0, 0, 10 * s), c.call([Vector2(0.090 - i * 0.008, -0.025 - i * 0.045), Vector2(0.098 - i * 0.010, -0.085 - i * 0.045)], ps), 18, {"rim": rm, "ez": 1.05})
		k.commit(r.b["ua_" + q[0]])
		# forearm: elbow cop and flared vambrace
		k.lathe(L, Kit.T(), [Vector2(0.046 * w, 0.03), Vector2(0.044 * w, -0.1), Vector2(0.033 * w, -0.27)], 12)
		k.lathe(A, Kit.T(0, 0.0, -0.012, -90), c.call([Vector2(0.062, -0.03), Vector2(0.058, 0.012), Vector2(0.036, 0.042), Vector2(0.001, 0.062)], w), 14, {"rim": rm})
		k.lathe(A, Kit.T(), c.call([Vector2(0.058, -0.065), Vector2(0.058, -0.12), Vector2(0.045, -0.20), Vector2(0.050, -0.245)], w), 16, {"rim": rm, "keel": 0.12})
		k.commit(r.b["fa_" + q[0]])
		# gauntlet closed round a grip along Y
		k.box(B, Kit.T(0, 0.0, 0.035), Vector3(0.085, 0.098, 0.035) * Vector3(w, w, 1), 0.012)
		for i in 4:
			k.box(A, Kit.T(0.0, 0.036 * w - i * 0.024 * w, -0.012), Vector3(0.072 * w, 0.021 * w, 0.064), 0.008)
		k.commit(r.b["hd_" + q[0]])
		# thigh
		k.lathe(L, Kit.T(), [Vector2(0.088 * w, 0.03), Vector2(0.082 * w, -0.15), Vector2(0.06 * w, -0.44)], 14)
		k.lathe(A, Kit.T(), c.call([Vector2(0.094, -0.09), Vector2(0.090, -0.18), Vector2(0.080, -0.29), Vector2(0.073, -0.37)], w), 16, {"a0": -125, "a1": 125, "rim": rm, "sides": true, "keel": 0.07})
		k.lathe(B, Kit.T(0.015 * s, 0, 0), c.call([Vector2(0.108, -0.02), Vector2(0.116, -0.12), Vector2(0.104, -0.19)], w), 12, {"a0": -62 + 22 * s, "a1": 62 + 22 * s, "rim": rm, "sides": true})
		k.commit(r.b["th_" + q[0]])
		# shin: knee cop, greave
		k.lathe(A, Kit.T(0, 0.0, -0.018, -90), c.call([Vector2(0.074, -0.035), Vector2(0.070, 0.012), Vector2(0.044, 0.048), Vector2(0.001, 0.070)], w), 14, {"rim": rm})
		k.lathe(L, Kit.T(), [Vector2(0.062 * w, 0.03), Vector2(0.06 * w, -0.14), Vector2(0.042 * w, -0.42)], 12)
		k.lathe(A, Kit.T(0, 0, 0.004), c.call([Vector2(0.064, -0.07), Vector2(0.074, -0.15), Vector2(0.064, -0.27), Vector2(0.049, -0.38), Vector2(0.062, -0.43)], w), 18, {"rim": rm, "keel": 0.14})
		k.commit(r.b["sn_" + q[0]])
		# boot: overlapping toe plates
		k.box(B, Kit.T(0, -0.045, 0.02), Vector3(0.095 * w, 0.085, 0.13), 0.02, Vector2(0.85, 0.8))
		for i in 4:
			k.box(A if i % 2 == 0 else B, Kit.T(0, -0.045 - i * 0.008, -0.05 - i * 0.045, -14), Vector3((0.098 - i * 0.010) * w, 0.070 - i * 0.010, 0.066), 0.014, Vector2(0.75, 0.9))
		k.commit(r.b["ft_" + q[0]])

static func statue(r: Rig, mat: Material) -> void:
	for n in r.find_children("*", "MeshInstance3D", true, false):
		if n.material_override is ShaderMaterial:
			n.queue_free()
		else:
			n.material_override = mat
