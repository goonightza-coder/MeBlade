extends RefCounted
## What a nano weapon turns into on somebody's body (play/nano.gd): its plates come flying and close from the feet up, then the person is inside
## and is not drawn any more. The wings are a piece of their own: in the air without the suit they are all that comes out.
const People = preload("res://scripts/body/people.gd")
const LEG := 1.20 # how much longer the legs of a suit are; tools/art/nano/studio/togame.py knows it too
const IN := 1.05 # seconds it takes to close
const OUT := 0.55
static var info := {}
static var _pal := {}
static func _ready_info() -> void:
	if info.is_empty(): info = bytes_to_var(FileAccess.get_file_as_bytes("res://assets/nano/nano.bin"))
static func pal(kind: String) -> ImageTexture:
	_ready_info()
	if not _pal.has(kind):
		var f: PackedFloat32Array = info[kind].pal
		_pal[kind] = ImageTexture.create_from_image(Image.create_from_data(f.size() / 4, 1, false, Image.FORMAT_RGBAF, f.to_byte_array()))
	return _pal[kind]
static var _one := {}
static func mat(kind: String, what: String, own := false) -> ShaderMaterial:
	if not own:
		if not _one.has(kind + what): _one[kind + what] = mat(kind, what, true)
		return _one[kind + what]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/people/%s.gdshader" % {"plate": "nano", "gem": "nano_gem", "cast": "nano"}[what])
	if what != "gem":
		m.set_shader_parameter("pal", pal(kind))
		var i := ShaderMaterial.new()
		i.shader = load("res://shaders/people/nano_ink.gdshader")
		if what == "plate": m.next_pass = i
	return m
static func dress_mesh(mi: MeshInstance3D, mesh: Mesh, kind: String, own := false) -> void:
	mi.layers = 3
	mi.mesh = mesh
	for i in mesh.get_surface_count(): mi.set_surface_override_material(i, mat(kind, mesh.surface_get_name(i), own))
## What throws the shadow in its place: a sixth of the triangles, and nobody sees the difference.
static func _shade(mi: MeshInstance3D, n: String, kind: String) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := MeshInstance3D.new()
	c.mesh = load("res://assets/nano/%s_%s.res" % [n, kind])
	c.set_surface_override_material(0, mat(kind, "cast"))
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	c.layers = 3
	c.custom_aabb = mi.custom_aabb
	c.visible = false
	return c
## The weapon itself, handle in the middle; cls: the daggers are small, the great sword is long.
static func arm(kind: String, cls := "", own := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	dress_mesh(mi, load("res://assets/nano/s_%s.res" % kind), kind, own)
	mi.scale = Vector3.ONE * SIZE.get(cls, 1.0)
	return mi
const SIZE := {"tank": 1.22, "swift": 0.88, "great": 1.36, "mage": 1.08}

static func _mats(r: Node3D, mi: MeshInstance3D, on: bool) -> void: # whoever fades or flashes takes these with him
	var L: Array = r.get_meta("mats", []).duplicate()
	for i in mi.mesh.get_surface_count():
		var m := mi.get_surface_override_material(i)
		if on: L.append(m)
		else: L.erase(m)
	r.set_meta("mats", L)

# ---------------------------------------------------------------- the suit
## Puts it on. now: it is there at once.
static func put(r: Node3D, kind: String, now := false) -> void:
	_ready_info()
	var had: Dictionary = r.get_meta("nano", {})
	if had.has("mi") and had.kind == kind:
		had.to = 1.0
		return
	if had.has("mi"): _away(r)
	var mi := MeshInstance3D.new()
	dress_mesh(mi, load("res://assets/nano/m_%s.res" % kind), kind, true)
	r.skel.add_child(mi)
	mi.skeleton = NodePath("..")
	var s := Skin.new()
	for i in info[kind].bones.size(): s.add_bind(r.skel.find_bone(info[kind].bones[i]), info[kind].bind[i])
	mi.skin = s
	mi.custom_aabb = AABB(Vector3(-2.0, -0.8, -2.0), Vector3(4.0, 4.0, 4.0))
	mi.set_instance_shader_parameter("form", 1.0 if now else 0.0)
	var cast := _shade(mi, "c", kind)
	r.skel.add_child(cast)
	cast.skeleton = NodePath("..")
	cast.skin = s
	cast.set_instance_shader_parameter("form", 1.0)
	var held := [r.get_meta("vanes").mi] if r.has_meta("vanes") else [] # what is in the hands stays to be seen, and the wings
	for c in r.get_meta("both", {}): held += r.get_meta("both")[c][0]
	var all: Array = r.get_meta("parts")
	r.set_meta("nano", {"mi": mi, "cast": cast, "kind": kind, "k": 1.0 if now else 0.0, "to": 1.0, "body": all.filter(func(p): return not p in held)})
	r.set_meta("parts", all + [mi])
	_mats(r, mi, true)
	step(r, 0.0)
static func off(r: Node3D) -> void:
	var q: Dictionary = r.get_meta("nano", {})
	if not q.is_empty(): q.to = 0.0
static func _away(r: Node3D) -> void:
	var q: Dictionary = r.get_meta("nano")
	r.remove_meta("nano")
	r.set_meta("parts", r.get_meta("parts").filter(func(p): return p != q.mi))
	_mats(r, q.mi, false)
	r.leg = 1.0
	for p in q.body: if is_instance_valid(p) and q.get("shut", false) and p.get_meta("was_seen", true): p.visible = true
	q.mi.queue_free()
	q.cast.queue_free()
## Every frame, as long as there is one. True when it has just gone away.
static func step(r: Node3D, dt: float) -> bool:
	var q: Dictionary = r.get_meta("nano", {})
	if q.is_empty(): return false
	q.k = move_toward(q.k, q.to, dt / (IN if q.to > 0.5 else OUT))
	var shut: bool = q.k > 0.86
	if q.get("shut", false) != shut:
		q.shut = shut
		q.cast.visible = shut
		for p in q.body:
			if not is_instance_valid(p): continue
			if shut:
				p.set_meta("was_seen", p.visible)
				p.visible = false
			elif p.get_meta("was_seen", true): p.visible = true
	r.leg = lerpf(1.0, LEG, smoothstep(0.30, 0.86, q.k))
	q.mi.set_instance_shader_parameter("form", q.k)
	if q.k <= 0.0 and q.to <= 0.0:
		_away(r)
		return true
	return false
static func worn(r: Node3D) -> bool: return r.has_meta("nano")

# ---------------------------------------------------------------- the wings
## Lets them grow out of the back or fold away. kind "": away.
static func wings(r: Node3D, kind: String, now := false) -> void:
	var had: Dictionary = r.get_meta("vanes", {})
	if had.has("mi"):
		if had.kind == kind:
			had.to = 1.0
			return
		had.to = 0.0
		if kind == "" and not now: return
		_shed(r)
	if kind == "": return
	_ready_info()
	var mi := MeshInstance3D.new()
	dress_mesh(mi, load("res://assets/nano/v_%s.res" % kind), kind, true)
	r.b.chest.add_child(mi)
	mi.custom_aabb = AABB(Vector3(-2.2, -2.0, -2.0), Vector3(4.4, 4.0, 4.0))
	mi.set_instance_shader_parameter("form", 1.0 if now else 0.0)
	var cast := _shade(mi, "d", kind)
	mi.add_child(cast)
	cast.set_instance_shader_parameter("form", 1.0)
	r.set_meta("vanes", {"mi": mi, "cast": cast, "kind": kind, "k": 1.0 if now else 0.0, "to": 1.0, "t": 0.0, "a": 0.0})
	r.set_meta("parts", r.get_meta("parts") + [mi])
	_mats(r, mi, true)
	r._nd = [] # the rig looks again which of its parts carry something
static func _shed(r: Node3D) -> void:
	var q: Dictionary = r.get_meta("vanes")
	r.remove_meta("vanes")
	r.set_meta("parts", r.get_meta("parts").filter(func(p): return p != q.mi))
	_mats(r, q.mi, false)
	q.mi.queue_free()
## haste: how fast he flies (0 .. 1), up: does he hang in the air
static func beat(r: Node3D, dt: float, haste: float, up: bool) -> void:
	var q: Dictionary = r.get_meta("vanes", {})
	if q.is_empty(): return
	q.k = move_toward(q.k, q.to, dt / (0.55 if q.to > 0.5 else 0.40))
	q.t += dt * (lerpf(3.4, 7.0, haste) if up else 1.3)
	var a: float = sin(q.t) * (lerpf(0.26, 0.12, haste) if up else 0.05) - (0.42 * haste if up else 0.16) # swept back at speed, half folded on the ground
	q.a = lerpf(q.a, a, 1.0 - exp(-dt * 10.0))
	q.mi.set_instance_shader_parameter("form", q.k)
	q.mi.set_instance_shader_parameter("flap", q.a if absf(q.a) > 0.001 else 0.001)
	q.cast.visible = q.k > 0.5
	if q.cast.visible: q.cast.set_instance_shader_parameter("flap", q.a if absf(q.a) > 0.001 else 0.001)
	if q.k <= 0.0 and q.to <= 0.0: _shed(r)
