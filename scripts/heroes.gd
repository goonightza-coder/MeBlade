extends RefCounted
const Kit = preload("res://scripts/kit.gd")
const Rig = preload("res://scripts/rig.gd")
const A_ = preload("res://scripts/armor.gd")
static func T(x := 0.0, y := 0.0, z := 0.0, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D: return Kit.T(x, y, z, rx, ry, rz)

static func _tab(r: Rig, c: Color) -> void:
	for x in r.b.pelvis.get_children():
		if x.material_override is ShaderMaterial: x.material_override.set_shader_parameter("col", c)

static func tank() -> Rig:
	var r := Rig.new(); r.sh_w = 0.25
	var A = A_.metal(Color(0.84, 0.86, 0.90), 0.72); var B = A_.metal(Color(0.30, 0.40, 0.58), 0.85); var G = A_.metal(Color(0.98, 0.76, 0.38), 0.6); var L = A_.cloth(Color(0.08, 0.08, 0.10))
	A_._body(r, A, B, G, L, 1.17, true)
	var k := Kit.new()
	k.lathe(A, T(0, 0.12, 0), [Vector2(0.112, -0.15), Vector2(0.126, -0.06), Vector2(0.126, 0.07), Vector2(0.112, 0.125), Vector2(0.07, 0.15), Vector2(0.001, 0.158)], 24, {"ez": 1.12, "keel": 0.10})
	k.lathe(G, T(0, 0.12, 0), [Vector2(0.130, 0.005), Vector2(0.131, 0.026)], 24, {"ez": 1.13, "keel": 0.11})
	k.box(G, T(0, 0.10, -0.150), Vector3(0.020, 0.24, 0.02), 0.005)
	for s in [-1.0, 1.0]:
		k.box(A_.metal(Color(0.02, 0.02, 0.03), 1.0), T(0.055 * s, 0.158, -0.128, 0, -24 * s), Vector3(0.075, 0.014, 0.02), 0.003)
		k.tube(G, [Vector3(0.12 * s, 0.17, 0), Vector3(0.19 * s, 0.25, 0.02), Vector3(0.20 * s, 0.36, 0.05)], [0.022, 0.016, 0.002], 8)
	k.commit(r.b.head)
	k.lathe(B, T(0, 0.36, 0), [Vector2(0.20, -0.04), Vector2(0.165, 0.03), Vector2(0.15, 0.11)], 20, {"ez": 0.95, "rim": [G, 0.006]}); k.commit(r.b.chest)
	k.blade(A_.metal(Color(0.88, 0.91, 0.96), 0.42, 1.0, 1.4), 0.09, 0.78, 0.085, 0.020, 0.16, A_.glow(Color(1.0, 0.75, 0.3), 1.2))
	k.box(G, T(0, 0.075, 0), Vector3(0.22, 0.045, 0.05), 0.012); k.lathe(L, T(), [Vector2(0.018, -0.1), Vector2(0.02, 0), Vector2(0.018, 0.06)], 10); k.lathe(G, T(0, -0.12, 0), [Vector2(0.001, -0.03), Vector2(0.03, 0), Vector2(0.015, 0.03)], 10)
	k.commit(r.b.weapon)
	# tower shield
	var W := 0.33; var rows := []
	for i in 13:
		var y := 0.50 - i * 0.085; var w := W * (1.0 if i < 9 else 1.0 - 0.14 * (i - 8)); var row := []
		for j in 13:
			var u := -1.0 + j / 6.0; row.append(Vector3(u * w, y + (0.05 * (1 - u * u) if i == 0 else 0.0) - (0.03 * (1 - u * u) if i == 12 else 0.0), 0.13 * u * u - 0.03))
		rows.append(row)
	for i in 12:
		for j in 12:
			var edge := i in [0, 11] or j in [0, 11]
			k.grp = 1; k._quad(k._s(G if absf(j - 5.5) < 1.0 and i > 1 and i < 10 else (A if edge else B)), rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], Vector2(j, i) * 0.05, Vector2(j + 1, i) * 0.05, Vector2(j + 1, i + 1) * 0.05, Vector2(j, i + 1) * 0.05)
	var e: Array = rows[0].duplicate()
	for i in range(1, 13): e.append(rows[i][12])
	for j in range(11, -1, -1): e.append(rows[12][j])
	for i in range(11, -1, -1): e.append(rows[i][0])
	k.tube(G, e, [0.015], 8)
	k.lathe(G, T(0, 0.06, -0.045, -90), [Vector2(0.115, 0), Vector2(0.105, 0.02), Vector2(0.06, 0.035), Vector2(0.04, 0.07), Vector2(0.001, 0.085)], 16)
	for a in 8: k.lathe(G, Transform3D(Basis(Vector3(0, 0, 1), a * PI / 4), Vector3(0, 0.06, -0.05)), [Vector2(0.018, 0.10), Vector2(0.014, 0.16), Vector2(0.001, 0.25 if a % 2 == 0 else 0.20)], 5, {"ez": 0.6})
	k.commit(r.b.shield)
	A_.flag(r.b.chest, T(0, 0.35, 0.18, -10), 0.42, 0.84, 1.05, Color(0.05, 0.12, 0.36), Color(0.85, 0.62, 0.25), 0.06, 0.05)
	_tab(r, Color(0.05, 0.12, 0.36))
	r.scale = Vector3.ONE * 1.06; r.blade_len = 0.87
	return r

static func swift() -> Rig:
	var r := Rig.new(); r.sh_w = 0.19
	var A = A_.metal(Color(0.20, 0.20, 0.24), 1.0, 0.7); var B = A_.metal(Color(0.10, 0.10, 0.13), 1.1, 0.5); var G = A_.metal(Color(0.62, 0.20, 0.55), 0.7); var L = A_.cloth(Color(0.07, 0.06, 0.09)); var V = A_.cloth(Color(0.15, 0.07, 0.20))
	A_._body(r, A, B, G, L, 0.90, false)
	var k := Kit.new()
	k.lathe(L, T(0, 0.11, 0), [Vector2(0.06, -0.12), Vector2(0.092, -0.04), Vector2(0.094, 0.05), Vector2(0.06, 0.11), Vector2(0.001, 0.13)], 18, {"ez": 1.1})
	k.lathe(V, T(0, 0.12, 0.012, 6), [Vector2(0.15, -0.20), Vector2(0.118, -0.10), Vector2(0.126, 0.02), Vector2(0.105, 0.11), Vector2(0.05, 0.165), Vector2(0.001, 0.18)], 22, {"ez": 1.22, "a0": 38, "a1": 322, "rim": [V, 0.009], "sides": true})
	k.lathe(B, T(0, 0.055, -0.004), [Vector2(0.07, -0.09), Vector2(0.104, -0.03), Vector2(0.104, 0.02)], 14, {"ez": 1.15, "keel": 0.18, "a0": -70, "a1": 70})
	for s in [-1.0, 1.0]: k.lathe(A_.glow(Color(0.85, 0.35, 1.0), 4.0), T(0.036 * s, 0.122, -0.103, -90), [Vector2(0.013, 0), Vector2(0.001, 0.006)], 8, {"ez": 0.45})
	k.commit(r.b.head)
	for h in ["weapon", "hd_l"]:
		k.blade(A_.metal(Color(0.75, 0.75, 0.85), 0.4, 1.0, 1.4), 0.07, 0.62, 0.055, 0.013, 0.24, A_.glow(Color(0.8, 0.3, 1.0), 2.2))
		k.tube(G, [Vector3(-0.07, 0.10, 0), Vector3(0, 0.06, 0), Vector3(0.07, 0.10, 0)], [0.004, 0.013, 0.004], 8); k.lathe(L, T(), [Vector2(0.014, -0.08), Vector2(0.017, 0), Vector2(0.014, 0.05)], 8)
		k.commit(r.b[h])
	A_.flag(r.b.chest, T(-0.05, 0.40, 0.10, -34), 0.10, 0.20, 1.10, Color(0.40, 0.08, 0.42), Color(0.6, 0.2, 0.6), 0.16, 0.3)
	A_.flag(r.b.chest, T(0.06, 0.40, 0.10, -26), 0.09, 0.17, 0.90, Color(0.40, 0.08, 0.42), Color(0.6, 0.2, 0.6), 0.16, 0.3)
	_tab(r, Color(0.20, 0.06, 0.26))
	r.scale = Vector3.ONE * 0.97; r.blade_len = 0.69
	return r

static func mage() -> Rig:
	var r := Rig.new(); r.sh_w = 0.185
	var R = A_.cloth(Color(0.07, 0.10, 0.30)); var D = A_.cloth(Color(0.04, 0.05, 0.14)); var G = A_.metal(Color(0.95, 0.74, 0.38), 0.6); var S = A_.cloth(Color(0.55, 0.38, 0.28)); var W = A_.metal(Color(0.24, 0.15, 0.09), 1.1, 0.1); var E = A_.glow(Color(0.30, 0.75, 1.0), 4.0)
	R.roughness = 0.75
	var k := Kit.new(); var rm := [G, 0.006]
	k.lathe(R, T(), [Vector2(0.135, -0.02), Vector2(0.140, 0.10), Vector2(0.168, 0.24), Vector2(0.165, 0.32), Vector2(0.10, 0.40), Vector2(0.06, 0.44)], 24, {"ez": 0.78})
	k.lathe(D, T(), [Vector2(0.23, 0.27), Vector2(0.20, 0.35), Vector2(0.10, 0.43)], 24, {"ez": 0.85, "rim": rm})
	k.lathe(E, T(0, 0.30, -0.175, -90), [Vector2(0.032, 0), Vector2(0.02, 0.015), Vector2(0.001, 0.02)], 8); k.lathe(G, T(0, 0.30, -0.165, -90), [Vector2(0.046, 0), Vector2(0.044, 0.012), Vector2(0.03, 0.016)], 12)
	k.commit(r.b.chest)
	k.lathe(R, T(), [Vector2(0.142, 0.12), Vector2(0.146, 0.04), Vector2(0.19, -0.15), Vector2(0.24, -0.45), Vector2(0.33, -0.86)], 40, {"flute": 0.10, "fn": 22.0, "ez": 0.95, "a0": 14, "a1": 346, "rim": [G, 0.007], "sides": true})
	k.lathe(D, T(), [Vector2(0.135, 0.10), Vector2(0.17, -0.15), Vector2(0.21, -0.45), Vector2(0.28, -0.86)], 30, {"flute": 0.08, "fn": 18.0, "ez": 0.9})
	k.lathe(G, T(), [Vector2(0.152, 0.02), Vector2(0.158, 0.04), Vector2(0.152, 0.07)], 24, {"ez": 0.9})
	k.commit(r.b.pelvis)
	k.lathe(S, T(0, 0.10, 0), [Vector2(0.05, -0.11), Vector2(0.082, -0.04), Vector2(0.086, 0.05), Vector2(0.05, 0.11), Vector2(0.001, 0.12)], 18, {"ez": 1.12})
	k.lathe(A_.cloth(Color(0.72, 0.74, 0.80)), T(0, 0.05, -0.055, 12), [Vector2(0.072, 0.03), Vector2(0.066, -0.08), Vector2(0.03, -0.24), Vector2(0.001, -0.30)], 14, {"ez": 0.75, "flute": 0.14, "fn": 14.0})
	for s in [-1.0, 1.0]: k.lathe(E, T(0.034 * s, 0.115, -0.092, -90), [Vector2(0.011, 0), Vector2(0.001, 0.006)], 8, {"ez": 0.6})
	k.lathe(D, T(0, 0.17, 0.0, 4), [Vector2(0.245, -0.03), Vector2(0.17, 0.0), Vector2(0.108, 0.02), Vector2(0.095, 0.10), Vector2(0.065, 0.22), Vector2(0.035, 0.33)], 24, {"rim": [G, 0.006]})
	k.lathe(G, T(0, 0.17, 0.0, 4), [Vector2(0.111, 0.018), Vector2(0.109, 0.045)], 24)
	k.tube(D, [Vector3(0, 0.47, 0.02), Vector3(0, 0.55, 0.05), Vector3(0.01, 0.60, 0.11), Vector3(0.02, 0.60, 0.17)], [0.038, 0.028, 0.018, 0.003], 10)
	k.commit(r.b.head)
	for s in ["r", "l"]:
		k.lathe(R, T(), [Vector2(0.072, 0.04), Vector2(0.066, -0.12), Vector2(0.060, -0.31)], 14); k.commit(r.b["ua_" + s])
		k.lathe(R, T(), [Vector2(0.060, 0.03), Vector2(0.072, -0.12), Vector2(0.125, -0.27)], 18, {"flute": 0.08, "fn": 10.0, "rim": rm}); k.commit(r.b["fa_" + s])
		k.box(S, T(0, 0, -0.005), Vector3(0.055, 0.085, 0.06), 0.015); k.commit(r.b["hd_" + s])
		k.box(W, T(0, -0.05, -0.05), Vector3(0.09, 0.07, 0.24), 0.02); k.commit(r.b["ft_" + s])
	k.tube(W, [Vector3(0, -0.95, 0), Vector3(0.008, -0.4, 0), Vector3(-0.006, 0.1, 0), Vector3(0.004, 0.52, 0)], [0.016, 0.019, 0.018, 0.022], 8)
	for i in 4:
		var a := i * PI / 2; var q := Vector3(cos(a), 0, sin(a)); k.tube(G, [Vector3(0, 0.50, 0), q * 0.085 + Vector3(0, 0.56, 0), q * 0.095 + Vector3(0, 0.68, 0), q * 0.03 + Vector3(0, 0.80, 0)], [0.014, 0.012, 0.009, 0.003], 6)
	k.lathe(E, T(0, 0.66, 0), [Vector2(0.001, -0.11), Vector2(0.052, -0.02), Vector2(0.046, 0.03), Vector2(0.001, 0.12)], 6)
	k.commit(r.b.weapon); r.blade_len = 0.7
	A_.flag(r.b.chest, T(0, 0.38, 0.14, -9), 0.30, 0.62, 1.12, Color(0.05, 0.07, 0.24), Color(0.9, 0.7, 0.3), 0.07, 0.1)
	return r

static func great() -> Rig:
	var r := Rig.new(); r.sh_w = 0.235; r.two_handed = true
	var A = A_.metal(Color(0.62, 0.34, 0.24), 0.85); var B = A_.metal(Color(0.22, 0.15, 0.14), 1.0); var G = A_.metal(Color(0.85, 0.66, 0.42), 0.7); var L = A_.cloth(Color(0.12, 0.07, 0.05)); var H = A_.cloth(Color(0.17, 0.085, 0.045)); var S = A_.cloth(Color(0.60, 0.40, 0.29))
	A_._body(r, A, B, G, L, 1.10, false)
	var k := Kit.new()
	k.lathe(S, T(0, 0.10, 0), [Vector2(0.055, -0.12), Vector2(0.084, -0.04), Vector2(0.088, 0.05), Vector2(0.05, 0.11), Vector2(0.001, 0.12)], 18, {"ez": 1.12})
	k.lathe(H, T(0, 0.045, -0.035, 6), [Vector2(0.092, 0.03), Vector2(0.088, -0.07), Vector2(0.04, -0.17), Vector2(0.001, -0.20)], 14, {"ez": 0.95, "flute": 0.12, "fn": 14.0})
	k.lathe(H, T(0, 0.12, 0.02), [Vector2(0.115, -0.18), Vector2(0.112, 0.0), Vector2(0.09, 0.10), Vector2(0.001, 0.13)], 20, {"ez": 1.15, "a0": 62, "a1": 298, "flute": 0.12, "fn": 20.0})
	k.lathe(B, T(0, 0.135, 0), [Vector2(0.108, -0.01), Vector2(0.112, 0.03), Vector2(0.10, 0.08), Vector2(0.05, 0.13), Vector2(0.001, 0.14)], 20, {"ez": 1.14, "rim": [G, 0.006]})
	k.box(B, T(0, 0.10, -0.128), Vector3(0.018, 0.09, 0.012), 0.004)
	for s in [-1.0, 1.0]: k.tube(A_.metal(Color(0.80, 0.74, 0.62), 0.9, 0.1), [Vector3(0.10 * s, 0.17, 0), Vector3(0.19 * s, 0.19, -0.01), Vector3(0.24 * s, 0.28, -0.04), Vector3(0.23 * s, 0.37, -0.09)], [0.030, 0.025, 0.015, 0.002], 10)
	k.commit(r.b.head)
	for q in [["ua_r", 1.0], ["ua_l", -1.0]]:
		k.lathe(H, T(0.02 * q[1], 0.03, 0, 0, 0, 10 * q[1]), [Vector2(0.03, 0.12), Vector2(0.12, 0.07), Vector2(0.15, -0.02), Vector2(0.13, -0.06)], 20, {"flute": 0.18, "fn": 22.0}); k.commit(r.b[q[0]])
	var M = A_.metal(Color(0.72, 0.72, 0.76), 0.65, 1.0, 1.2)
	k.blade(M, 0.16, 1.34, 0.20, 0.034, 0.24, A_.glow(Color(1.0, 0.30, 0.08), 2.6)); k.box(B, T(0, 0.135, 0), Vector3(0.24, 0.08, 0.07), 0.016)
	for s in [-1.0, 1.0]: k.tube(G, [Vector3(0.10 * s, 0.135, 0), Vector3(0.20 * s, 0.10, 0), Vector3(0.27 * s, 0.14, 0)], [0.028, 0.022, 0.004], 8)
	k.lathe(L, T(), [Vector2(0.019, -0.34), Vector2(0.022, -0.1), Vector2(0.02, 0.1)], 10); k.lathe(G, T(0, -0.37, 0), [Vector2(0.001, -0.05), Vector2(0.038, 0), Vector2(0.018, 0.035)], 8)
	k.commit(r.b.weapon); r.blade_len = 1.48
	A_.flag(r.b.chest, T(0, 0.33, 0.165, -8), 0.36, 0.52, 0.62, Color(0.34, 0.12, 0.04), Color(0.6, 0.35, 0.15), 0.06, 0.6)
	r.scale = Vector3.ONE * 1.05
	return r
