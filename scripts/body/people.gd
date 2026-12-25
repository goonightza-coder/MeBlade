extends RefCounted
## Everybody's looks: ten people to be, a coat for each class, what they hold, and the figures of the foes.
const Rig = preload("res://scripts/body/rig.gd")
const Beast = preload("res://scripts/body/beast.gd")
const D := "res://assets/people/"
## how the hands carry it: place from the chest and the way the handle points, right and left
const POSE := {"mage": [[Vector3(0.38, 0.06, -0.30), Vector3(0.10, 1, -0.05)], []]}
## sex, meshes of the head, skin, hair at the root and the tip, brow, iris, short hair that stays inside a collar
const WHO := {
	"aria": ["f", "ava", Color(0.93, 0.775, 0.70), Color(0.105, 0.055, 0.050), Color(0.47, 0.27, 0.20), Color(0.24, 0.13, 0.11), Color(0.36, 0.23, 0.48), false],
	"lyra": ["f", "lyra", Color(0.95, 0.81, 0.745), Color(0.40, 0.30, 0.20), Color(0.93, 0.82, 0.62), Color(0.50, 0.38, 0.24), Color(0.13, 0.38, 0.55), true],
	"rin": ["f", "a2", Color(0.95, 0.80, 0.74), Color(0.16, 0.020, 0.040), Color(0.62, 0.085, 0.13), Color(0.30, 0.06, 0.07), Color(0.62, 0.30, 0.08), true],
	"mira": ["f", "a3", Color(0.83, 0.645, 0.545), Color(0.10, 0.055, 0.035), Color(0.42, 0.25, 0.16), Color(0.20, 0.12, 0.08), Color(0.18, 0.44, 0.24), true],
	"neera": ["f", "a4", Color(0.95, 0.82, 0.79), Color(0.33, 0.29, 0.46), Color(0.84, 0.81, 0.96), Color(0.38, 0.34, 0.48), Color(0.60, 0.12, 0.24), false],
	"kael": ["m", "kael", Color(0.89, 0.735, 0.655), Color(0.030, 0.036, 0.042), Color(0.15, 0.185, 0.21), Color(0.07, 0.075, 0.085), Color(0.12, 0.42, 0.38), true],
	"leon": ["m", "b2", Color(0.92, 0.765, 0.685), Color(0.34, 0.21, 0.10), Color(0.90, 0.68, 0.38), Color(0.42, 0.28, 0.14), Color(0.16, 0.40, 0.52), true],
	"rio": ["m", "rio", Color(0.90, 0.745, 0.67), Color(0.30, 0.31, 0.38), Color(0.86, 0.88, 0.96), Color(0.34, 0.33, 0.38), Color(0.62, 0.36, 0.10), true],
	"dorn": ["m", "dorn", Color(0.56, 0.385, 0.30), Color(0.022, 0.018, 0.020), Color(0.12, 0.095, 0.095), Color(0.05, 0.035, 0.035), Color(0.42, 0.22, 0.07), true],
	"shin": ["m", "b4", Color(0.84, 0.675, 0.585), Color(0.045, 0.030, 0.085), Color(0.22, 0.17, 0.36), Color(0.10, 0.075, 0.14), Color(0.42, 0.20, 0.58), false]}
const NAMES := {"aria": "อาเรีย", "lyra": "ไลรา", "rin": "ริน", "mira": "มีรา", "neera": "นีรา", "kael": "เคล", "leon": "ลีออน", "rio": "ริโอ", "dorn": "ดอร์น", "shin": "ชิน"}
const ARMS := {"tank": "w_sword_", "swift": "w_dagger_", "mage": "w_staff_", "great": "w_great_"}
static var info := {}
static var _pal: ImageTexture
static var _body: ShaderMaterial
static var _arm: ShaderMaterial
static var _plain := {} # material -> the same without the drawn line
static var _inked := {} # and back
static var _coats := {}
static var _foes := {} # kind -> its material
static var _heads := {} # head -> its four materials

static func lin(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)

static func _ready_info() -> void:
	if not info.is_empty():
		return
	info = bytes_to_var(FileAccess.get_file_as_bytes(D + "people.bin"))
	info.body.merge(bytes_to_var(FileAccess.get_file_as_bytes("res://assets/foes/foes.bin")).body, true)
	var f := PackedFloat32Array()
	for r in info.pal:
		f.append_array(PackedFloat32Array(r))
	_pal = ImageTexture.create_from_image(Image.create_from_data(4, info.pal.size(), false, Image.FORMAT_RGBAF, f.to_byte_array()))
	_body = _mat("body", {"pal": _pal}, 0.0020)
	_arm = _mat("body", {"pal": _pal}, 0.0014)

static func _mat(s: String, p: Dictionary, line := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/people/%s.gdshader" % s)
	for k in p:
		m.set_shader_parameter(k, p[k])
	if line > 0.0:
		var i := ShaderMaterial.new()
		i.shader = load("res://shaders/people/ink.gdshader")
		i.set_shader_parameter("w", line)
		m.next_pass = i
	return m

static func _head_mats(who: String) -> Array:
	if not _heads.has(who):
		var w: Array = WHO[who]
		_heads[who] = [
			_mat("skin", {"a": load(D + "face_%s.png" % w[1]), "ref": lin(Color(0.925, 0.775, 0.705)), "tone": lin(w[2])}, 0.0016),
			_mat("hair", {"hc0": lin(w[3]), "hc1": lin(w[4]), "strands": load(D + "strands.png")}, 0.0016),
			_mat("eye", {"col": lin(w[6]), "t": load(D + "iris.png")}),
			_mat("line", {"brow": lin(w[5]), "t": load(D + "lines_%s.png" % w[0])})]
	return _heads[who]

## The same coats with other trimmings: the better the piece, the more it shines.
static func _coat(g: String) -> ImageTexture:
	if g == "r":
		return _pal
	if not _coats.has(g):
		var f := PackedFloat32Array()
		for i in info.pal.size():
			var q: Array = info.pal[i].duplicate()
			var edge: bool = i in [4, 10, 14, 18]
			if edge or i in [5, 11, 17]: # edges, and the cloth inside
				var c := Color(q[0], q[1], q[2])
				var top := maxf(maxf(c.r, c.g), c.b)
				match g:
					"c": c = c.lerp(Color(0.30, 0.32, 0.38) * (1.0 if edge else 0.4), 0.8)
					"l": c = Color(1.0, 0.56, 0.12) if edge else Color(0.16, 0.05, 0.01)
					"n": c = c / maxf(top, 0.01) * (1.0 if edge else 0.25)
					"g": c = Color(1.0, 0.20, 0.10) if edge else Color(0.22, 0.01, 0.015)
				for k in 3:
					q[k] = c[k]
					q[4 + k] = minf(1.0, c[k] * 1.6 + 0.1)
				if edge:
					var e: float = {"c": 0.0, "l": 0.35, "n": 1.7, "g": 2.2}[g]
					for k in 3: q[8 + k] = c[k]
					q[11] = e
			f.append_array(PackedFloat32Array(q))
		_coats[g] = ImageTexture.create_from_image(Image.create_from_data(4, info.pal.size(), false, Image.FORMAT_RGBAF, f.to_byte_array()))
	return _coats[g]

static func _part(path: String, mats: Array, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load(path)
	mi.layers = 3
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, mats[i])
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _wear(r: Node3D, mi: MeshInstance3D, bind: Array) -> void:
	r.skel.add_child(mi)
	mi.skeleton = NodePath("..")
	var skin := Skin.new()
	for i in bind.size():
		skin.add_bind(i, bind[i])
	mi.skin = skin
	mi.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.4), Vector3(2.8, 2.9, 2.8))

static func _frame(body: String) -> Rig:
	_ready_info()
	var h: Dictionary = info.body[body]
	var r := Rig.new()
	r.pin = true
	r.sh_w = h.sh
	r.fa_len = h.fa
	r.wr_len = h.wr[0]
	r.wr_at = [h.wr[1], h.wr[2]]
	r.two_handed = h.two
	r.scale = Vector3.ONE * h.scale
	r.skel = Skeleton3D.new()
	for b in h.bones:
		r.skel.add_bone(b)
	r._names = h.bones
	r.add_child(r.skel)
	return r

static func _hold(r: Rig, mesh: String, bones: Array, mat: Material) -> Array:
	var o := []
	for b in bones:
		var m := _part("res://assets/arms/%s.res" % mesh, [mat])
		r.b[b].add_child(m)
		o.append(m)
	return o

## A person: who (WHO), cls (tank ..), tier of the weapon (c r l n)
static func make(who: String, cls: String, tier := "l", coat := "r") -> Rig:
	var w: Array = WHO[who]
	var body := "o_%s_%s" % [w[0], cls]
	var r := _frame(body)
	r.scale = Vector3.ONE * (1.03 if w[0] == "m" else 0.98)
	r.two_handed = false
	var own := _mat("body", {"pal": _coat(coat)}, 0.0020) # the player thins out alone
	var arm := _mat("body", {"pal": _pal}, 0.0014)
	var b := _part(D + body + ".res", [own])
	b.set_instance_shader_parameter("tone", lin(w[2]))
	_wear(r, b, info.body[body].bind)
	var hm := _head_mats(who)
	var h := _part(D + "h_%s.res" % w[1], [hm[0], hm[1]])
	h.set_instance_shader_parameter("tuck", 1.0 if w[7] else 0.0)
	_wear(r, h, info.body["h_" + w[1]].bind)
	var e := _part(D + "e_%s.res" % w[1], [hm[2], hm[3]], false)
	_wear(r, e, info.body["e_" + w[1]].bind)
	var arms := _hold(r, ARMS[cls] + tier, ["weapon", "hd_l"] if cls == "swift" else ["weapon"], arm)
	r.blade_len = info.box[ARMS[cls] + tier][1].y
	if cls == "tank":
		arms += _hold(r, "w_shield_" + tier, ["shield"], arm)
	r.set_meta("arms", arms)
	r.set_meta("parts", [b, h, e] + arms)
	r.set_meta("mats", [own, arm] + hm)
	for p in parts(r):
		p.lod_bias = 0.6 # the camera never comes near enough to tell
	return r

## A foe of any kind; those with a "beast" in their description walk on other legs than ours.
static func foe(kind: String) -> Node3D:
	_ready_info()
	var h: Dictionary = info.body["f_" + kind]
	if not _foes.has(kind):
		var f := PackedFloat32Array()
		for q in h.pal:
			f.append_array(PackedFloat32Array(q))
		var tex := ImageTexture.create_from_image(Image.create_from_data(4, h.pal.size(), false, Image.FORMAT_RGBAF, f.to_byte_array()))
		_foes[kind] = _mat("body", {"pal": tex}, 0.0022)
	var r: Node3D
	if h.has("beast"):
		r = Beast.new()
		r.setup(h)
		r.scale = Vector3.ONE * h.scale
	else:
		r = _frame("f_" + kind)
	var b := _part("res://assets/foes/f_%s.res" % kind, [_foes[kind]])
	_wear(r, b, h.bind)
	if h.has("beast") or h.scale > 1.4: # wings and horns reach far
		b.custom_aabb = AABB(Vector3(-1.8, -0.4, -1.8), Vector3(3.6, 3.4, 3.6))
	r.blade_len = 1.05
	r.set_meta("arms", [])
	r.set_meta("parts", [b])
	return r

static func parts(r: Node3D) -> Array:
	return r.get_meta("parts", [])

## Light over the whole figure, for a blow.
static func flash(r: Node3D, c: Color, k: float) -> void:
	for p in parts(r):
		p.set_instance_shader_parameter("hit", Vector3(c.r, c.g, c.b) * k)

## A figure far away goes without its drawn line and its shadow and with coarser meshes.
static func plain(r: Node3D, on: bool) -> void:
	if r.has_meta("plain") and r.get_meta("plain") == on:
		return
	r.set_meta("plain", on)
	for p in parts(r):
		p.lod_bias = 0.25 if on else 0.45
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in p.mesh.get_surface_count():
			var m: Material = p.get_surface_override_material(i)
			if on and not _plain.has(m):
				var q: Material = m.duplicate()
				q.next_pass = null
				_plain[m] = q
				_inked[q] = m
			p.set_surface_override_material(i, _plain[m] if on else _inked.get(m, m))

## Thins the player out: 0 solid, 1 gone.
static func fade(r: Rig, k: float) -> void:
	if absf(r.get_meta("fade", 0.0) - k) < 0.02:
		return
	r.set_meta("fade", k)
	for m in r.get_meta("mats", []):
		m.set_shader_parameter("near_fade", k)
		if m.next_pass:
			m.next_pass.set_shader_parameter("near_fade", k)

static func show_arms(r: Rig, on: bool) -> void:
	for a in r.get_meta("arms", []):
		a.visible = on
