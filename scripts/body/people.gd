extends RefCounted
## Everybody's looks: ten people to be, a coat for each class, what they hold, and the figures of the foes.
const Rig = preload("res://scripts/body/rig.gd")
const Beast = preload("res://scripts/body/beast.gd")
const Sets = preload("res://scripts/play/sets.gd")
const S = preload("res://scripts/play/skills.gd")
const D := "res://assets/people/"
## how the hands carry it: place from the chest and the way the handle points, right and left
const POSE := {"mage": [[Vector3(0.38, 0.06, -0.30), Vector3(0.10, 1, -0.05)], []]}
## sex, meshes of the head, skin, hair at the root and the tip, brow, iris, short hair that stays inside a collar, the hair on the whole.
## These are the colours their paintings have (tools/art/heads/vroid.py prints them); a choice of the player is laid over the paintings.
const WHO := {
	"aria": ["f", "aria", Color(0.996, 0.874, 0.785), Color(0.241, 0.117, 0.308), Color(0.374, 0.204, 0.470), Color(0.145, 0.070, 0.185), Color(0.523, 0.197, 0.228), false, Color(0.311, 0.158, 0.397)],
	"lyra": ["f", "lyra", Color(0.965, 0.892, 0.843), Color(0.087, 0.153, 0.227), Color(0.543, 0.546, 0.605), Color(0.052, 0.092, 0.136), Color(0.386, 0.419, 0.539), false, Color(0.311, 0.352, 0.417)],
	"rin": ["f", "rin", Color(0.966, 0.922, 0.912), Color(0.289, 0.002, 0.111), Color(0.685, 0.008, 0.269), Color(0.173, 0.001, 0.067), Color(0.250, 0.122, 0.292), true, Color(0.535, 0.006, 0.210)],
	"mira": ["f", "mira", Color(0.977, 0.913, 0.861), Color(0.360, 0.352, 0.353), Color(0.539, 0.535, 0.535), Color(0.216, 0.211, 0.212), Color(0.252, 0.051, 0.077), true, Color(0.450, 0.448, 0.448)],
	"neera": ["f", "neera", Color(0.968, 0.879, 0.814), Color(0.717, 0.741, 0.779), Color(0.876, 0.922, 0.933), Color(0.430, 0.445, 0.467), Color(0.387, 0.627, 0.453), true, Color(0.805, 0.837, 0.869)],
	"kael": ["m", "kael", Color(0.996, 0.886, 0.804), Color(0.196, 0.173, 0.165), Color(0.255, 0.224, 0.216), Color(0.118, 0.104, 0.099), Color(0.445, 0.184, 0.184), true, Color(0.221, 0.194, 0.186)],
	"leon": ["m", "leon", Color(0.968, 0.902, 0.835), Color(0.351, 0.248, 0.258), Color(0.823, 0.580, 0.607), Color(0.211, 0.149, 0.155), Color(0.222, 0.222, 0.365), true, Color(0.646, 0.455, 0.474)],
	"rio": ["m", "rio", Color(0.965, 0.892, 0.843), Color(0.246, 0.268, 0.327), Color(0.406, 0.409, 0.459), Color(0.148, 0.161, 0.196), Color(0.386, 0.419, 0.539), true, Color(0.328, 0.341, 0.394)],
	"dorn": ["m", "dorn", Color(0.910, 0.776, 0.658), Color(0.329, 0.325, 0.341), Color(0.478, 0.475, 0.502), Color(0.197, 0.195, 0.205), Color(0.567, 0.454, 0.293), true, Color(0.403, 0.400, 0.424)],
	"shin": ["m", "shin", Color(0.984, 0.896, 0.846), Color(0.243, 0.267, 0.322), Color(0.369, 0.431, 0.486), Color(0.146, 0.160, 0.193), Color(0.468, 0.475, 0.458), true, Color(0.298, 0.337, 0.395)]}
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
	info.body.merge(preload("res://scripts/world/foes.gd").book(), true) # those that were made for the new scenes
	var gods: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes("res://assets/gods/gods.bin"))
	info.body.merge(gods.body, true)
	info.box.merge(gods.box, true)
	var sets: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes("res://assets/sets/sets.bin"))
	info.body.merge(sets.body, true)
	info.box.merge(sets.box, true)
	for n in sets.box: info.box[n].append("sets") # where its file lies
	var robes: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes("res://assets/robes/robes.bin")) # the clothes and the flying arms of the schools
	info.body.merge(robes.body, true)
	info.box.merge(robes.box, true)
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

## Colours one can choose from: [root, tip] of the hair, the eyes, the skin.
const HAIRS := [[Color(0.030, 0.036, 0.042), Color(0.15, 0.185, 0.21)], [Color(0.105, 0.055, 0.050), Color(0.47, 0.27, 0.20)], [Color(0.34, 0.21, 0.10), Color(0.90, 0.68, 0.38)], [Color(0.33, 0.34, 0.40), Color(0.88, 0.90, 0.98)], [Color(0.16, 0.020, 0.040), Color(0.62, 0.085, 0.13)], [Color(0.06, 0.10, 0.28), Color(0.25, 0.45, 0.92)], [Color(0.20, 0.06, 0.28), Color(0.66, 0.38, 0.92)], [Color(0.34, 0.10, 0.20), Color(0.98, 0.58, 0.72)], [Color(0.03, 0.16, 0.13), Color(0.20, 0.62, 0.50)]]
const EYES := [Color(0.12, 0.42, 0.38), Color(0.13, 0.38, 0.65), Color(0.62, 0.36, 0.10), Color(0.62, 0.12, 0.18), Color(0.45, 0.22, 0.65), Color(0.18, 0.48, 0.20), Color(0.30, 0.20, 0.14), Color(0.85, 0.62, 0.14)]
const SKINS := [Color(0.95, 0.82, 0.79), Color(0.93, 0.775, 0.70), Color(0.89, 0.735, 0.655), Color(0.83, 0.645, 0.545), Color(0.70, 0.50, 0.40), Color(0.56, 0.385, 0.30)]
## Who somebody is once the choices of the player are laid over the born colours.
static func look(who: String, me := {}) -> Array:
	var w: Array = WHO[who].duplicate()
	if me.get("skin", -1) >= 0: w[2] = SKINS[me.skin]
	if me.get("hc", -1) >= 0:
		w[3] = HAIRS[me.hc][0]
		w[4] = HAIRS[me.hc][1]
		w[5] = w[3].lerp(w[4], 0.35)
	if me.get("iris", -1) >= 0: w[6] = EYES[me.iris]
	return w

static func _head_mats(who_: String, me := {}) -> Array:
	var who := "%s%d%d%d" % [who_, me.get("skin", -1), me.get("hc", -1), me.get("iris", -1)]
	if not _heads.has(who):
		var w: Array = look(who_, me)
		var born: Array = WHO[who_]
		var lum := func(c: Color) -> float: return maxf(lin(c).dot(Vector3(0.30, 0.55, 0.15)), 0.004)
		_heads[who] = [
			_mat("skin", {"a": load(D + "face_%s.png" % w[1]), "ref": lin(born[2]), "tone": lin(w[2])}, 0.0010),
			_mat("mane", {"h": load(D + "hair_%s.png" % w[1]), "hc0": lin(w[3]), "hc1": lin(w[4]), "dye": 1.0 if me.get("hc", -1) >= 0 else 0.0, "mid": lum.call(born[8])}, 0.0008),
			_mat("eye", {"t": load(D + "eyes_%s.png" % w[1]), "col": lin(w[6]), "dye": 1.0 if me.get("iris", -1) >= 0 else 0.0, "mid": lum.call(born[6])}),
			_mat("line", {"t": load(D + "eyes_%s.png" % w[1]), "brow": lin(w[5]), "dye": 1.0 if me.get("hc", -1) >= 0 else 0.0})]
		_heads[who][0].next_pass.set_shader_parameter("face", 1.0)
		_heads[who][0].next_pass.set_shader_parameter("col", Vector3(0.10, 0.028, 0.030))
		_heads[who][1].next_pass.set_shader_parameter("col", lin(w[3]) * 0.22 + Vector3(0.006, 0.004, 0.010))
	return _heads[who]

## The same coats with other trimmings: the better the piece, the more it shines.
static func _coat(g: String) -> ImageTexture:
	if g == "r":
		return _pal
	if g.length() > 1:
		return _coat_of_set(g)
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

## The coat in the colours of a set: cloth, second cloth, metal, light.
static func _coat_of_set(g: String) -> ImageTexture:
	if not _coats.has(g):
		var c: Array = Sets.SET[g].col.map(func(x): return Color(x))
		var f := PackedFloat32Array()
		for i in info.pal.size():
			var q: Array = info.pal[i].duplicate()
			var to := []
			if i in [1, 2, 0, 8]: to = [c[0], 1.0 if i in [1, 2] else 0.72, 0.0]
			elif i in [3, 9, 13, 15]: to = [c[1], 1.0 if i != 15 else 0.7, 0.0]
			elif i in [4, 10, 18, 6]: to = [c[2], 1.0, 1.0]
			elif i in [5, 11, 17]: to = [c[1], 0.55, 0.0]
			elif i in [7, 12, 19]: to = [c[3], 1.0, 1.0]
			elif i == 14: to = [c[4], 1.0, 0.0]
			if not to.is_empty():
				var l: Vector3 = lin(to[0]) * float(to[1])
				for k in 3:
					q[k] = l[k]
					q[12 + k] = l[k] * 0.2
					q[4 + k] = minf(1.0, l[k] * 1.5 + 0.12)
				q[3] = to[2]
				if i in [4, 10, 18, 6]: q[7] = 0.8
				if i == 14:
					for k in 3: q[8 + k] = l[k]
					q[11] = 2.2
			f.append_array(PackedFloat32Array(q))
		_coats[g] = ImageTexture.create_from_image(Image.create_from_data(4, info.pal.size(), false, Image.FORMAT_RGBAF, f.to_byte_array()))
	return _coats[g]

static var _own := {} # figure -> its own table of colours
static func _pal_of(n: String, q: Array) -> ImageTexture:
	if not _own.has(n):
		var f := PackedFloat32Array()
		for r in q:
			f.append_array(PackedFloat32Array(r))
		_own[n] = ImageTexture.create_from_image(Image.create_from_data(4, q.size(), false, Image.FORMAT_RGBAF, f.to_byte_array()))
	return _own[n]

## Clothes that are a body of their own instead of armour over the coat.
static func robe(coat: String) -> bool: return coat.length() > 1 and info.body.has("o_m_" + coat) and info.body["o_m_" + coat].has("lin")
static var _robes := {}
## The painted stuff of a flying arm; one for all that look the same.
static var _painted := {}
static func painted(tex: String, power := 1.0) -> ShaderMaterial:
	var k := tex + str(power)
	if not _painted.has(k): _painted[k] = _mat("silk", {"c": load("res://assets/robes/%s_c.png" % tex), "e": load("res://assets/robes/%s_e.png" % tex), "power": power}, 0.0014)
	return _painted[k]
static func _robe_mats(n: String, w: Array) -> Array:
	var h: Dictionary = info.body[n]
	if not _robes.has(n):
		var L := PackedVector4Array()
		for q in h.lin: L.append(Vector4(q[0], q[1], q[2], q[3]))
		while L.size() < 8: L.append(Vector4.ZERO)
		_robes[n] = {}
		for k in ["silk", "gauze"]:
			if k in h.parts: _robes[n][k] = {"c": load("res://assets/robes/%s_c.png" % n), "e": load("res://assets/robes/%s_e.png" % n), "lin": L}
	var o := []
	for k in h.parts:
		match k:
			"silk": o.append(_mat("silk", _robes[n].silk, 0.0018)) # the player thins out alone
			"gauze": o.append(_mat("gauze", _robes[n].gauze))
			"hair": o.append(_mat("hair", {"hc0": lin(w[3]), "hc1": lin(w[4]), "strands": load(D + "strands.png")}, 0.0016))
			"hand": o.append(_mat("body", {"pal": _pal_of(n, h.pal)}, 0.0016))
	return o

## The file of a weapon: "l" and the like are steps of the class's own kind, longer words are weapons of the gods.
static func arm_of(cls: String, tier: String) -> String:
	return "w_" + tier if tier.length() > 1 else ARMS[cls] + tier # only the spear and Gungnir have files of their own

## What can be changed in a face, each from -1 to 1.
const FACE := {"eye": "ตาโต", "jaw": "แก้มกว้าง", "chin": "คางยาว", "nose": "จมูกโด่ง", "mouth": "ปากกว้าง"}
static var _marks := {} # head -> where its eyes, nose, mouth and chin are
static func _mark(head: String) -> Dictionary:
	if _marks.has(head):
		return _marks[head]
	var a: Array = (load(D + "e_%s.res" % head) as ArrayMesh).surface_get_arrays(0)
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var C: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var s := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var n := [0, 0, 0]
	for i in P.size():
		var k := 2 if C[i].b > 0.75 else ((0 if P[i].x < 0.0 else 1) if C[i].b > 0.25 else -1)
		if k >= 0:
			s[k] += P[i]
			n[k] += 1
	for k in 3: s[k] /= maxf(n[k], 1.0)
	var F: PackedVector3Array = (load(D + "h_%s.res" % head) as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var f := signf(s[0].z) # which way the face looks
	var nose: Vector3 = s[2]
	var chin := 9.0
	for p in F:
		if absf(p.x) < 0.012 and p.z * f > 0.0:
			if p.y < s[0].y - 0.01 and p.y > s[2].y + 0.008 and p.z * f > nose.z * f: nose = p
			if p.z * f > s[2].z * f - 0.05 and p.y < s[2].y: chin = minf(chin, p.y)
	_marks[head] = {"eyes": [s[0], s[1]], "mouth": s[2], "nose": nose, "chin": maxf(chin, s[2].y - 0.06), "f": f}
	return _marks[head]

## A head with the sliders worked in; the coarser versions keep working because only points are moved.
static func _shaped(n: String, head: String, m: Dictionary) -> ArrayMesh:
	var from: ArrayMesh = load(D + n + ".res")
	if m.values().all(func(v): return absf(v) < 0.03):
		return from
	var q := _mark(head)
	var o: ArrayMesh = from.duplicate()
	var L: Array = from.get("_surfaces").duplicate(true)
	var eye: float = m.get("eye", 0.0)
	var jaw: float = m.get("jaw", 0.0)
	var chin: float = m.get("chin", 0.0)
	var nose: float = m.get("nose", 0.0)
	var mouth: float = m.get("mouth", 0.0)
	var low: float = q.chin
	var mid: float = q.eyes[0].y
	for s in L:
		var nv: int = s.vertex_count
		var b: PackedByteArray = s.vertex_data
		var P := b.slice(0, nv * 12).to_float32_array()
		for i in nv:
			var p := Vector3(P[i * 3], P[i * 3 + 1], P[i * 3 + 2])
			var front: float = smoothstep(-0.01, 0.05, p.z * q.f)
			if front <= 0.0: continue
			var d := Vector3.ZERO
			if eye != 0.0:
				for c in q.eyes:
					var v: Vector3 = p - c
					var u: float = clampf(1.0 - v.length_squared() / 0.0030, 0.0, 1.0)
					d += Vector3(v.x, v.y * 1.25, 0) * 0.30 * eye * u * u
			var under: float = smoothstep(mid - 0.01, lerpf(mid, low, 0.75), p.y) * smoothstep(low - 0.045, low - 0.005, p.y)
			d.x += p.x * 0.11 * jaw * under * front
			d.y -= 0.014 * chin * smoothstep(q.mouth.y + 0.006, low, p.y) * smoothstep(low - 0.05, low - 0.005, p.y) * front
			var v: Vector3 = p - q.nose
			var u: float = clampf(1.0 - v.length_squared() / 0.0009, 0.0, 1.0)
			d += Vector3(v.x * 0.18, 0.0, 0.0055 * q.f) * nose * u * u
			v = p - q.mouth
			u = clampf(1.0 - v.length_squared() / 0.0014, 0.0, 1.0)
			d.x += v.x * 0.28 * mouth * u * u
			P[i * 3] += d.x
			P[i * 3 + 1] += d.y
			P[i * 3 + 2] += d.z
		s.vertex_data = P.to_byte_array() + b.slice(nv * 12)
	o.set("_surfaces", L)
	return o

static var _none: ShaderMaterial
static func _nothing() -> ShaderMaterial:
	if _none == null:
		_none = ShaderMaterial.new()
		_none.shader = Shader.new()
		_none.shader.code = "shader_type spatial; void vertex() { VERTEX = vec3(0.0); }"
	return _none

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
		var m := _part("res://assets/%s/%s.res" % [info.box[mesh][3] if info.box[mesh].size() > 3 else ("gods" if info.box[mesh].size() > 2 else "arms"), mesh], [mat])
		r.b[b].add_child(m)
		o.append(m)
	return o

## A person: who (WHO), cls (tank ..), tier of the weapon (c r l n g, or the name of a god's weapon).
## own: what the player has made of the person: hc, iris, skin (numbers of a colour, -1 the born one), tall, wide, shape, shield (tier).
## cut: the shape of the coat (tank ..), other: [kind, tier] of the second weapon, which is there but put away
## god: parts of the shape of a god: outfit, crown, back, arms, souls
static func make(who: String, cls: String, tier := "l", coat := "r", me := {}, god := {}) -> Rig:
	var w: Array = look(who, me)
	var suit: bool = god.has("outfit")
	_ready_info()
	var silk: bool = not suit and robe(coat)
	var body := "o_%s_%s" % [w[0], god.outfit if suit else (coat if silk else me.get("cut", cls))]
	var r := _frame(body)
	r.scale = Vector3(1.0 + 0.07 * me.get("wide", 0.0), 1.0 + 0.07 * me.get("tall", 0.0), 1.0 + 0.07 * me.get("wide", 0.0)) * (1.03 if w[0] == "m" else 0.98)
	r.two_handed = false
	r.neck = 0.03
	var wear: Array = _robe_mats(body, w) if silk else [_mat("body", {"pal": _pal_of(body, info.body[body].pal) if suit else _coat(coat)}, 0.0020)] # the player thins out alone
	var arm := _mat("body", {"pal": _pal}, 0.0014)
	var b := _part(("res://assets/gods/" if suit else ("res://assets/robes/" if silk else D)) + body + ".res", wear)
	b.set_instance_shader_parameter("tone", lin(w[2]))
	_wear(r, b, info.body[body].bind)
	var hm := _head_mats(who, me)
	var h := _part(D + "h_%s.res" % w[1], [hm[0], hm[1]])
	h.mesh = _shaped("h_" + w[1], w[1], me.get("m", {}))
	h.set_instance_shader_parameter("tuck", 1.0 if w[7] and not suit else 0.0)
	_wear(r, h, info.body["h_" + w[1]].bind)
	h.set_meta("hair", true)
	if god.get("crown", "") == "anubis": # a cloth crown leaves no room for hair
		h.set_surface_override_material(1, _nothing())
	var e := _part(D + "e_%s.res" % w[1], [hm[2], hm[3]], false)
	e.mesh = _shaped("e_" + w[1], w[1], me.get("m", {}))
	_wear(r, e, info.body["e_" + w[1]].bind)
	var extra: Array = [] # materials that came with single pieces
	var both := {} # kind of weapon -> [its pieces, how long the blade is]
	var shield := [] # one for all weapons that leave a hand free
	var board: String = me.shield if me.has("shield") else (tier if tier.length() == 1 else "g") if cls == "tank" else ""
	if board != "" and ([cls] + ([me.other[0]] if me.has("other") else [])).any(func(c): return c in S.ONE):
		board = "w_" + board if board.length() > 1 else "w_shield_" + board
		var arm3: ShaderMaterial = _mat("body", {"pal": _pal_of(board, info.box[board][2])}, 0.0014) if info.box[board].size() > 2 else arm
		if arm3 != arm: extra.append(arm3)
		shield = _hold(r, board, ["shield"], arm3)
	r.set_meta("board", not shield.is_empty())
	for q in [[cls, tier]] + ([me.other] if me.has("other") else []):
		if q[0] == "fist": # nothing in the hands, but they close
			both.fist = [[], 0.08, ""]
			continue
		if q[1].begins_with("n_"): # a nano weapon, see suit.gd
			var hands := []
			for at in (["weapon", "hd_l"] if q[0] == "swift" else ["weapon"]):
				var m: MeshInstance3D = load("res://scripts/body/suit.gd").arm(q[1].substr(2), q[0], true)
				r.b[at].add_child(m)
				hands.append(m)
				for i in m.mesh.get_surface_count(): extra.append(m.get_surface_override_material(i))
			if q[0] in S.ONE: hands += shield
			both[q[0]] = [hands, hands[0].mesh.get_aabb().end.y * hands[0].scale.y, ""]
			continue
		var held := arm_of(q[0], q[1])
		var arm2: ShaderMaterial = arm
		if info.box[held].size() > 4: arm2 = _mat("silk", {"c": load("res://assets/robes/%s_c.png" % held), "e": load("res://assets/robes/%s_e.png" % held)}, 0.0014)
		elif info.box[held].size() > 2: arm2 = _mat("body", {"pal": _pal_of(held, info.box[held][2])}, 0.0014)
		if arm2 != arm: extra.append(arm2)
		var arms := _hold(r, held, ["weapon", "hd_l"] if q[0] == "swift" else ["weapon"], arm2)
		if q[0] in S.ONE: arms += shield
		both[q[0]] = [arms, info.box[held][1].y, q[1] if info.box[held].size() > 4 else ""] # the last: what flies along with it, see fx/swarm.gd
	r.set_meta("both", both)
	take_arm(r, cls)
	var more := []
	var mats: Array = wear + [arm] + extra + hm
	if not suit and not silk and coat.length() > 1: # armour of a set goes over the coat, and what floats behind when the set is whole
		for n in ["x_suit_" + coat] + (["x_whole_" + coat] if me.get("whole", "") == coat else []):
			var m := _mat("body", {"pal": _pal_of(n, info.body[n].pal)}, 0.0013)
			var x := _part("res://assets/sets/%s.res" % n, [m])
			_wear(r, x, info.body["o_m_tank"].bind)
			x.custom_aabb = AABB(Vector3(-1.8, -0.4, -1.8), Vector3(3.6, 3.4, 3.6))
			more.append(x)
			mats.append(m)
	for k in ["crown", "back", "arms", "souls"]:
		if god.get(k, "") != "":
			var n: String = "x_%s_%s" % [k, god[k]]
			var m := _mat("body", {"pal": _pal_of(n, info.body[n].pal)}, 0.0016 if k in ["crown", "arms"] else 0.0)
			var x := _part("res://assets/gods/%s.res" % n, [m])
			var bind: Array = info.body[n].bind
			if n == "x_crown_anubis": # a little wider, so that no scalp shows
				var c := Transform3D(Basis(), Vector3(0, 1.62, 0))
				bind = bind.map(func(b): return b * c * Transform3D(Basis.from_scale(Vector3.ONE * 1.08), Vector3.ZERO) * c.inverse())
			_wear(r, x, bind)
			x.custom_aabb = AABB(Vector3(-2.2, -0.6, -2.2), Vector3(4.4, 4.4, 4.4))
			if k == "back": x.set_meta("bind", bind)
			more.append(x)
			mats.append(m)
	var every := []
	for c in both: for a in both[c][0]: if not a in every: every.append(a)
	r.set_meta("parts", [b, h, e] + every + more)
	r.set_meta("mats", mats)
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
	var b := _part(preload("res://scripts/world/foes.gd").file(kind, h), [_foes[kind]])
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
## Only the part of a figure on this side of a break is there. Without a way out: all of it.
static func cut(r: Node3D, at := Vector3.ZERO, out := Vector3.ZERO) -> void:
	for p in parts(r):
		p.set_instance_shader_parameter("cut", Vector4(out.x, out.y, out.z, at.dot(out)))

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

## Which of the two weapons is in the hand.
static func take_arm(r: Rig, cls: String) -> void:
	var both: Dictionary = r.get_meta("both", {})
	for c in both:
		if c != cls:
			for a in both[c][0]: a.visible = false
	if both.has(cls):
		r.set_meta("arms", both[cls][0])
		r.blade_len = both[cls][1]
		r.set_meta("swarm", both[cls][2])
		for a in both[cls][0]: a.visible = true
## What make() has to know besides the person himself, out of a look (main.look_of).
static func more_of(q: Dictionary) -> Dictionary:
	var o: Dictionary = q.me.duplicate()
	o.shield = q.get("shield", "")
	if q.has("cut"): o.cut = q.cut
	if q.has("other"): o.other = q.other
	return o

## The hands of all outfits hold a handle. For bare hands the fingers close: the same mesh with the loop of the fingers drawn tight.
static var _closed := {} # mesh -> the same with fists
static func fists(r: Rig, on: bool) -> void:
	var L: Array = r.get_meta("parts", [])
	if L.is_empty() or r.get_meta("fists", false) == on: return
	r.set_meta("fists", on)
	var b: MeshInstance3D = L[0]
	if on:
		if not _closed.has(b.mesh): _closed[b.mesh] = _close(b.mesh, b.skin, r.skel)
		r.set_meta("open", b.mesh)
		_swap(b, _closed[b.mesh])
	else: _swap(b, r.get_meta("open"))
static func _swap(b: MeshInstance3D, m: Mesh) -> void:
	var mats := range(b.mesh.get_surface_count()).map(func(i): return b.get_surface_override_material(i))
	b.mesh = m
	for i in mats.size(): b.set_surface_override_material(i, mats[i])
static func _close(from: ArrayMesh, skin: Skin, skel: Skeleton3D) -> ArrayMesh:
	var m: ArrayMesh = from.duplicate()
	var hand := {} # number of the bone in the skin -> 1 right, -1 left
	for i in skin.get_bind_count():
		var n: String = skel.get_bone_name(skin.get_bind_bone(i)) if skin.get_bind_bone(i) >= 0 else String(skin.get_bind_name(i))
		if n in ["hd_r", "hd_l"]: hand[i] = 1.0 if n == "hd_r" else -1.0
	for s in m.get_surface_count():
		if m.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES: continue
		var a := m.surface_get_arrays(s)
		var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var k := B.size() / V.size()
		var moved := false
		for i in V.size():
			for j in k:
				if W[i * k + j] < 0.6 or not hand.has(B[i * k + j]): continue
				var t := skin.get_bind_pose(B[i * k + j])
				var p := t * V[i]
				var sg: float = hand[B[i * k + j]]
				if p.x < -0.045: break
				var u := atan2(p.x, p.z * sg) # round the handle: 0 the back of the hand, a quarter the fingers in front, half the palm
				if u < 0.0: u += TAU
				var c := smoothstep(0.5, 2.0, u) * (1.0 - smoothstep(4.0, 4.7, u)) * smoothstep(-0.045, -0.015, p.x)
				p = Vector3(lerpf(p.x, p.x * 0.60 - 0.004, c), p.y * (1.0 - 0.06 * c), lerpf(p.z, p.z * 0.88, c))
				V[i] = t.affine_inverse() * p
				moved = true
				break
		if moved: m.surface_update_vertex_region(s, 0, V.to_byte_array())
	return m

static func show_arms(r: Rig, on: bool) -> void:
	for a in r.get_meta("arms", []):
		a.visible = on
