extends RefCounted
## The figures made by the art tools: bodies in several outfits, and the weapons and shields they hold.
const Rig = preload("res://scripts/rig.gd")
const Armor = preload("res://scripts/armor.gd")
const Kit = preload("res://scripts/kit.gd")
const D := "res://assets/fig/"
## how the hands carry it while standing: place from the chest and the way the handle points, right and left
const POSE := {"tank": [[Vector3(0.40, 0.06, -0.30), Vector3(0.42, 1, -0.30)], [Vector3(-0.27, 0.07, -0.33), Vector3(-0.04, 1, 0.0)]],
	"swift": [[Vector3(0.36, 0.06, -0.32), Vector3(0.62, 1, -0.45)], [Vector3(-0.36, 0.02, -0.30), Vector3(-0.62, 1, -0.45)]],
	"mage": [[Vector3(0.38, 0.10, -0.32), Vector3(0.10, 1, -0.05)], []],
	"great": [[Vector3(0.09, 0.03, -0.36), Vector3(0.56, 1, 0.12)], []]}
## on the equipment page the shield hangs at the side, so the armour can be seen
const SHOW := {"tank": [[Vector3(0.40, 0.02, -0.24), Vector3(0.50, 1, -0.30)], [Vector3(-0.47, -0.12, -0.10), Vector3(-0.10, 1, 0.10)]], "swift": [[Vector3(0.36, 0.06, -0.32), Vector3(0.62, 1, -0.45)], [Vector3(-0.36, 0.02, -0.30), Vector3(-0.62, 1, -0.45)]]}
const WALK := {"mage": [[Vector3(0.38, 0.06, -0.30), Vector3(0.10, 1, -0.05)], []], "witch": [[Vector3(0.38, 0.06, -0.30), Vector3(0.10, 1, -0.05)], []]}
## while the big button is held
const BRACE := {"swift": [[Vector3(0.13, 0.12, -0.40), Vector3(-0.75, 1, -0.30)], [Vector3(-0.13, 0.06, -0.43), Vector3(0.75, 1, -0.30)]],
	"mage": [[Vector3(0.27, 0.30, -0.40), Vector3(0.04, 1, -0.30)], []],
	"great": [[Vector3(0.24, 0.27, -0.16), Vector3(0.30, 0.85, 0.80)], []]}
static var info := {}
static var mats := {}

static func mat(g: String, near := false) -> ShaderMaterial:
	var key := g + ("+" if near else "")
	if g == "none" and not mats.has(key):
		mats[key] = ShaderMaterial.new()
		mats[key].shader = Shader.new()
		mats[key].shader.code = "shader_type spatial; void vertex() { VERTEX = vec3(0.0); }"
	if mats.has(key):
		return mats[key]
	var s: Shader = load("res://shaders/fig_%s.gdshader" % g)
	if near:
		var c := s.code
		s = Shader.new()
		s.code = c.replace("//NEAR", "#define NEAR")
	var m := ShaderMaterial.new()
	m.shader = s
	match g:
		"stuff":
			m.set_shader_parameter("d", load("res://assets/tex/sheets.png"))
		"head":
			m.set_shader_parameter("a", load("res://assets/tex/head_a.png"))
			m.set_shader_parameter("n", load("res://assets/tex/head_n.png"))
			m.set_shader_parameter("d", load("res://assets/tex/sheets.png"))
		"hair":
			m.set_shader_parameter("t", load("res://assets/tex/strands.png"))
	if g != "head":
		m.set_shader_parameter("pal", _table(g))
	mats[key] = m
	return m

static func _ready_info() -> void:
	if info.is_empty():
		info = bytes_to_var(FileAccess.get_file_as_bytes(D + "figs.bin"))

static func _table(g: String) -> ImageTexture:
	_ready_info()
	var rows: Array = info.pal[g]
	var w: int = rows[0].size() / 4
	var f := PackedFloat32Array()
	for r in rows:
		f.append_array(PackedFloat32Array(r))
	return ImageTexture.create_from_image(Image.create_from_data(w, rows.size(), false, Image.FORMAT_RGBAF, f.to_byte_array()))

static func mesh(n: String) -> MeshInstance3D:
	_ready_info()
	var mi := MeshInstance3D.new()
	mi.mesh = load(D + n + ".res")
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, mat(info.surf[n][i]))
	mi.set_meta("fig", n)
	return mi

## The people one can be: sex, hair colours, eye, skin (as painted), and whether the hair is shown under a cloth crown.
const WHO := {
	"aria": ["f", Color(0.030, 0.014, 0.012), Color(0.165, 0.075, 0.052), Color(0.36, 0.19, 0.08), Color(0.76, 0.57, 0.48)],
	"a2": ["f", Color(0.10, 0.018, 0.014), Color(0.52, 0.12, 0.085), Color(0.30, 0.42, 0.16), Color(0.76, 0.57, 0.48)],
	"lyra": ["f", Color(0.30, 0.185, 0.085), Color(0.92, 0.74, 0.48), Color(0.12, 0.42, 0.55), Color(0.77, 0.59, 0.51)],
	"a3": ["f", Color(0.11, 0.052, 0.026), Color(0.50, 0.29, 0.15), Color(0.33, 0.19, 0.08), Color(0.77, 0.59, 0.51)],
	"a4": ["f", Color(0.34, 0.35, 0.42), Color(0.95, 0.97, 1.0), Color(0.45, 0.25, 0.75), Color(0.76, 0.59, 0.52)],
	"kael": ["m", Color(0.012, 0.010, 0.013), Color(0.075, 0.062, 0.075), Color(0.16, 0.30, 0.42), Color(0.69, 0.50, 0.40)],
	"b2": ["m", Color(0.22, 0.12, 0.05), Color(0.80, 0.56, 0.30), Color(0.14, 0.36, 0.24), Color(0.73, 0.56, 0.46)],
	"b3": ["m", Color(0.30, 0.31, 0.35), Color(0.92, 0.94, 0.98), Color(0.60, 0.10, 0.08), Color(0.72, 0.57, 0.51)],
	"dorn": ["m", Color(0.010, 0.008, 0.008), Color(0.050, 0.038, 0.034), Color(0.20, 0.10, 0.04), Color(0.37, 0.225, 0.16)],
	"b4": ["m", Color(0.008, 0.007, 0.007), Color(0.045, 0.036, 0.032), Color(0.26, 0.13, 0.05), Color(0.55, 0.36, 0.26)]}
static var people := {}

static func lin(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)

## The head of a person with the sliders worked in: m = {eye: -1..1, ...}
static func face(who: String, m := {}) -> MeshInstance3D:
	if not people.has(who):
		var f := FileAccess.open_compressed(D + "p_%s.bin" % who, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		people[who] = f.get_var()
	var q: Dictionary = people[who]
	var pos: Array = q.surf.map(func(s): return s[1][Mesh.ARRAY_VERTEX])
	for k in m:
		var v: float = m[k]
		if absf(v) < 0.02 or not q.move.has(k + "+"):
			continue
		for d in q.move[k + ("+" if v > 0.0 else "-")]:
			var p: PackedVector3Array = pos[d[0]]
			var ix: PackedInt32Array = d[1]
			var by: PackedVector3Array = d[2]
			for i in ix.size():
				p[ix[i]] += by[i] * absf(v)
			pos[d[0]] = p
	var mesh := ArrayMesh.new()
	var mi := MeshInstance3D.new()
	for i in q.surf.size():
		var a: Array = q.surf[i][1].duplicate()
		a[Mesh.ARRAY_VERTEX] = pos[i]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], q.surf[i][2])
	mi.mesh = mesh
	for i in q.surf.size():
		mi.set_surface_override_material(i, mat(q.surf[i][0]))
	mi.set_meta("groups", q.surf.map(func(s): return s[0]))
	mi.set_meta("fig", "p_" + who)
	return mi

## look of a hero: cls, outfit ("tank_c", "zeus"), weapon, shield (mesh names), who, hc [root, tip], iris, skin, m {sliders}, tall, wide, crown, back, arms, souls
## a foe has none
static func make(kind: String, look := {}) -> Rig:
	_ready_info()
	var r := Rig.new()
	r.pin = true
	r.set_meta("kind", kind)
	var sk := Skeleton3D.new()
	r.add_child(sk)
	r.skel = sk
	r.set_meta("parts", {})
	r.set_meta("more", {})
	dress(r, look)
	return r

static func _skinned(r: Rig, mi: MeshInstance3D, bind: Array) -> MeshInstance3D:
	r.skel.add_child(mi)
	mi.skeleton = NodePath("..")
	var skin := Skin.new()
	for i in bind.size():
		skin.add_bind(i, bind[i])
	mi.skin = skin
	mi.custom_aabb = AABB(Vector3(-2.2, -0.6, -2.2), Vector3(4.4, 4.4, 4.4))
	return mi

## Changes only what differs, so trying things on is quick.
static func dress(r: Rig, look := {}) -> void:
	var kind: String = r.get_meta("kind")
	var hero := not look.is_empty()
	var p: Dictionary = r.get_meta("parts")
	var who: Array = WHO[look.who] if hero else []
	var body: String = "o_%s_%s" % [who[0], look.outfit] if hero else kind
	if p.get("body") != body:
		p.body = body
		var h: Dictionary = info.body[body]
		r.sh_w = h.sh
		r.two_handed = h.two
		r.blade_len = h.blade
		r.fa_len = h.fa
		r.scale = Vector3.ONE * h.scale
		r.wr_len = h.wr[0]
		r.wr_at = [h.wr[1], h.wr[2]]
		var sk := r.skel
		if sk.get_bone_count() == 0:
			for b in h.bones:
				sk.add_bone(b)
			r._names = h.bones
		if r.has_meta("body"):
			r.get_meta("body").free()
		r.set_meta("body", _skinned(r, mesh(body), h.bind))
		for m in r.cloths:
			if is_instance_valid(m):
				m.free()
		r.cloths = []
		for q in h.flags:
			var x: Array = q[1]
			r.cloths.append(Armor.flag(r.b[q[0]], Kit.T(x[0], x[1], x[2], x[3]), q[2], q[3], q[4], Color(q[5][0], q[5][1], q[5][2]), Color(q[6][0], q[6][1], q[6][2]), q[7], q[8]))
	if hero:
		r.scale = Vector3(look.get("wide", 1.0), 1.0, look.get("wide", 1.0)) * (1.03 if who[0] == "m" else 0.98) * look.get("tall", 1.0)
		r.set_meta("cls", look.cls)
		r.two_handed = false
		var w: String = look.weapon + ":" + look.cls
		if p.get("weapon") != w:
			p.weapon = w
			_hold(r, "held", look.weapon, ["weapon", "hd_l"] if look.cls == "swift" else ["weapon"])
			r.blade_len = info.box[look.weapon][1].y
		if p.get("shield", "") != look.get("shield", ""):
			p.shield = look.get("shield", "")
			_hold(r, "guard", p.shield, ["shield"] if p.shield != "" else [])
		var more: Dictionary = r.get_meta("more")
		var fk := "%s|%s" % [look.who, look.get("m", {})]
		if p.get("face") != fk:
			p.face = fk
			if more.has("face"):
				more.face.free()
			more.face = _skinned(r, face(look.who, look.get("m", {})), people[look.who].bind)
		for k in ["crown", "back", "arms", "souls"]:
			if p.get(k, "") != look.get(k, ""):
				p[k] = look.get(k, "")
				if more.has(k):
					more[k].free()
					more.erase(k)
				if p[k] != "":
					var n: String = "x_%s_%s" % [k, p[k]]
					more[k] = _skinned(r, mesh(n), info.body[n].bind)
		var hc: Array = look.get("hc", [who[1], who[2]])
		var skin: Color = look.get("skin", who[4])
		var own := lin(who[4])
		var want := lin(skin)
		for m in [r.get_meta("body")] + more.values():
			m.set_instance_shader_parameter("tone", want)
			m.set_instance_shader_parameter("hcap", lin(hc[0]).lerp(lin(hc[1]), 0.22))
		var f: MeshInstance3D = more.face
		var g: Array = f.get_meta("groups")
		f.set_instance_shader_parameter("tone", want / own if false else want)
		f.set_instance_shader_parameter("face", want / own)
		f.set_instance_shader_parameter("hc0", lin(hc[0]))
		f.set_instance_shader_parameter("hc1", lin(hc[1]))
		f.set_instance_shader_parameter("crop", 0.0 if look.outfit.ends_with("_c") or look.outfit.ends_with("_r") else 1.0)
		f.set_instance_shader_parameter("iris", lin(look.get("iris", who[3])))
		# a cloth crown hides the hair
		f.set_surface_override_material(g.find("hair"), mat("none") if p.get("crown", "") == "anubis" else mat("hair"))
	r.set_meta("near", false)
	r._nd = []

static func _hold(r: Rig, slot: String, n: String, bones: Array) -> void:
	for m in r.get_meta(slot, []):
		m.free()
	var out := []
	for b in bones:
		var m := mesh(n)
		r.b[b].add_child(m)
		out.append(m)
	r.set_meta(slot, out)

static var _shine: ShaderMaterial
## Light on a strengthened weapon or shield: slot "held" or "guard".
static func shine(r: Rig, slot: String, c: Color, k: float) -> void:
	if _shine == null:
		_shine = ShaderMaterial.new()
		_shine.shader = load("res://shaders/fig_shine.gdshader")
		_shine.set_shader_parameter("noise", load("res://assets/tex/fx_noise.png"))
	for m in r.get_meta(slot, []):
		m.material_overlay = _shine if k > 0.0 else null
		if k > 0.0:
			m.set_instance_shader_parameter("c1", c)
			m.set_instance_shader_parameter("k", k)

static func parts(r: Rig) -> Array:
	return [r.get_meta("body")] + r.get_meta("held", []) + r.get_meta("guard", []) + r.get_meta("more", {}).values()

static func heat(r: Rig, v: float) -> void:
	for m in parts(r):
		m.set_instance_shader_parameter("heat", v)

static func cover(r: Rig, m: Material) -> void:
	for q in parts(r):
		q.material_override = m

## The see-through version costs more, so it is only worn right in front of the camera.
static func near(r: Rig, on: bool) -> void:
	if r.get_meta("near", false) == on:
		return
	r.set_meta("near", on)
	for q in parts(r):
		var s: Array = info.surf[q.get_meta("fig")]
		if q.has_meta("groups") and q.get_surface_override_material(s.find("hair")) == mat("none"):
			continue
		for i in s.size():
			q.set_surface_override_material(i, mat(s[i], on))

## Has the meshes of a look ready before they are needed.
static var kept := {}
static func fetch(look: Dictionary) -> void:
	_ready_info()
	var L := ["o_%s_%s" % [WHO[look.who][0], look.outfit], look.weapon, look.get("shield", "")]
	for k in ["crown", "back", "arms", "souls"]:
		if look.get(k, "") != "":
			L.append("x_%s_%s" % [k, look[k]])
	for n in L:
		if n != "" and not kept.has(n):
			kept[n] = load(D + n + ".res")
