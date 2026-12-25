extends RefCounted
const GEM := {"aqua_gem": [Color(0.02, 0.62, 0.72), 0.6], "sapphire": [Color(0.015, 0.09, 0.85), 0.0], "ruby": [Color(0.80, 0.006, 0.035), 0.0], "emerald": [Color(0.008, 0.50, 0.11), 0.0], "emerald_glow": [Color(0.02, 0.8, 0.15), 1.2], "amethyst": [Color(0.32, 0.045, 0.75), 0.0], "amethyst_glow": [Color(0.40, 0.07, 0.95), 0.5], "topaz": [Color(1.0, 0.42, 0.03), 0.1], "sunstone": [Color(1.0, 0.36, 0.03), 0.55], "diamond": [Color(0.86, 0.92, 1.0), 0.0], "moonstone": [Color(0.55, 0.62, 0.85), 0.15], "ice": [Color(0.45, 0.72, 1.0), 0.1], "raw_crystal": [Color(0.20, 0.50, 0.75), 0.15], "crystal": [Color(0.05, 0.38, 0.95), 0.55], "crystal_star": [Color(0.12, 0.55, 1.0), 1.2], "cloudstone": [Color(0.05, 0.42, 1.0), 0.6], "lava_gem": [Color(1.0, 0.13, 0.01), 0.9]}
static var look := {}
static var tc := {}
static var mc := {}
static func tex(n: String) -> Texture2D:
	if not tc.has(n):
		var i := Image.load_from_file("/home/claude/realm/tex/%s.png" % n); i.generate_mipmaps(); tc[n] = ImageTexture.create_from_image(i)
	return tc[n]
static func S(d: String, col: Color, met: float, rough: float, sc: float, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://stuff.gdshader")
	m.set_shader_parameter("d", tex(d)); m.set_shader_parameter("base", col); m.set_shader_parameter("metal", met); m.set_shader_parameter("rough", rough); m.set_shader_parameter("sc", sc)
	for k in o: m.set_shader_parameter(k, o[k])
	return m
static func get_mat(n: String, k: String) -> Material:
	if mc.has(n + k): return mc[n + k]
	var m: Material
	if n.begins_with("i:"): return get_mat(n.substr(2), "item")
	if GEM.has(n):
		m = ShaderMaterial.new(); m.shader = load("res://gem.gdshader"); m.set_shader_parameter("col", GEM[n][0]); m.set_shader_parameter("lit", GEM[n][1]); m.set_shader_parameter("pale", 1.0 if n in ["diamond", "moonstone", "ice"] else 0.0); mc[n + k] = m
		return m
	var L: Dictionary = look.get(k, {})
	var c3 := func(a: Array) -> Color: return Color(a[0], a[1], a[2])
	if not L.is_empty():
		match n:
			"head":
				m = ShaderMaterial.new(); m.shader = load("res://skin.gdshader"); m.set_shader_parameter("a", tex("head_" + L.head)); m.set_shader_parameter("n", tex("head_%s_n" % L.head)); m.set_shader_parameter("p", tex("skin"))
			"eye":
				m = ShaderMaterial.new(); m.shader = load("res://eye.gdshader"); m.set_shader_parameter("iris", c3.call(L.iris))
			"hair", "hair_solid":
				m = ShaderMaterial.new(); m.shader = load("res://hair.gdshader"); m.set_shader_parameter("t", tex("hair")); m.set_shader_parameter("root", c3.call(L.hc[0])); m.set_shader_parameter("tip", c3.call(L.hc[1]))
			"cap": m = S("leather", c3.call(L.hc[0]).lerp(c3.call(L.hc[1]), 0.22), 0.0, 0.62, 9.0, {"nk": 0.5, "wear": 0.0})
			"body": m = S("skin", c3.call(L.skin), 0.0, 0.50, 24.0, {"grime": 0.6, "pit": 0.08, "wear": 0.0, "deep": c3.call(L.skin) * Color(0.25, 0.15, 0.12), "nk": 0.30})
		if m:
			mc[n + k] = m
			return m
	match n:
		"head":
			m = ShaderMaterial.new(); m.shader = load("res://skin.gdshader"); m.set_shader_parameter("a", tex("head_" + k.split("_")[0])); m.set_shader_parameter("n", tex("head_%s_n" % k.split("_")[0])); m.set_shader_parameter("p", tex("skin"))
		"eye":
			m = ShaderMaterial.new(); m.shader = load("res://eye.gdshader"); m.set_shader_parameter("iris", {"tank": Color(0.20, 0.34, 0.46), "swift": Color(0.42, 0.25, 0.55), "mage": Color(0.25, 0.50, 0.62), "great": Color(0.36, 0.22, 0.08)}.get(k.split("_")[0], Color(0.3, 0.2, 0.1)))
		_:
			var t: Dictionary = load("res://palette.gd").P
			var bs := k.split("_")[0]
			var q: Array = t.get(L.get("pal", k), {}).get(n, t.get(bs, {}).get(n, t["all"].get(n, t["item"].get(n, ["steel", Color(1, 0, 1), 0.0, 0.5, 1.0]))))
			if n.begins_with("hair") or n.begins_with("fur"):
				m = ShaderMaterial.new(); m.shader = load("res://hair.gdshader"); m.set_shader_parameter("t", tex(q[0])); m.set_shader_parameter("root", q[1]); m.set_shader_parameter("tip", q[2])
			else: m = S(q[0], q[1], q[2], q[3], q[4], q[5] if q.size() > 5 else {})
	mc[n + k] = m
	return m
