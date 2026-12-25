extends RefCounted
## The figures made by the art tools: bodies in several outfits, and the weapons and shields they hold.
const Rig = preload("res://scripts/rig.gd")
const Armor = preload("res://scripts/armor.gd")
const Kit = preload("res://scripts/kit.gd")
const D := "res://assets/fig/"
## what each class holds: [weapon family, bones that hold it]
const HELD := {"tank": ["sword", ["weapon"]], "swift": ["dagger", ["weapon", "hd_l"]], "mage": ["staff", ["weapon"]], "great": ["great", ["weapon"]]}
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

## look: outfit, weapon, shield, each "c", "r" or "l"
static func make(kind: String, look := {}) -> Rig:
	_ready_info()
	var r := Rig.new()
	r.pin = true
	r.set_meta("kind", kind)
	var sk := Skeleton3D.new()
	r.add_child(sk)
	r.skel = sk
	r.set_meta("parts", {})
	dress(r, look)
	return r

## Changes only what differs, so trying things on is quick.
static func dress(r: Rig, look := {}) -> void:
	var kind: String = r.get_meta("kind")
	var hero := HELD.has(kind)
	var p: Dictionary = r.get_meta("parts")
	var body: String = kind + ("_" + look.get("outfit", "c") if hero else "")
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
		var mi := mesh(body)
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		var skin := Skin.new()
		for i in h.bones.size():
			skin.add_bind(i, h.bind[i])
		mi.skin = skin
		mi.custom_aabb = AABB(Vector3(-2.2, -0.6, -2.2), Vector3(4.4, 4.4, 4.4))
		r.set_meta("body", mi)
		for m in r.cloths:
			if is_instance_valid(m):
				m.free()
		r.cloths = []
		for q in h.flags:
			var x: Array = q[1]
			r.cloths.append(Armor.flag(r.b[q[0]], Kit.T(x[0], x[1], x[2], x[3]), q[2], q[3], q[4], Color(q[5][0], q[5][1], q[5][2]), Color(q[6][0], q[6][1], q[6][2]), q[7], q[8]))
	if hero:
		var w: String = "w_%s_%s" % [HELD[kind][0], look.get("weapon", "c")]
		if p.get("weapon") != w:
			p.weapon = w
			_hold(r, "held", w, HELD[kind][1])
			r.blade_len = info.box[w][1].y
		if kind == "tank":
			var s: String = "w_shield_%s" % look.get("shield", "c")
			if p.get("shield") != s:
				p.shield = s
				_hold(r, "guard", s, ["shield"])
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
	return [r.get_meta("body")] + r.get_meta("held", []) + r.get_meta("guard", [])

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
		for i in s.size():
			q.set_surface_override_material(i, mat(s[i], on))
