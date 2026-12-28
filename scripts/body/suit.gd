extends RefCounted
## A nano machine on somebody's body: its plates come flying and close from the feet up, then the person is inside and is not drawn any more.
## Its arms, as long as it is not worn, are in fx/nano_kit.gd.
const People = preload("res://scripts/body/people.gd")
const LIFT := 0.115 # the soles are this thick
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
	m.shader = load("res://shaders/people/%s.gdshader" % {"plate": "nano", "light": "nano_soft", "fire": "nano_jet"}[what])
	m.set_shader_parameter("pal", pal(kind))
	if what == "plate":
		var i := ShaderMaterial.new()
		i.shader = load("res://shaders/people/nano_ink.gdshader")
		m.next_pass = i
	return m
static func dress_mesh(mi: MeshInstance3D, mesh: Mesh, kind: String, own := false) -> void:
	mi.layers = 3
	mi.mesh = mesh
	for i in mesh.get_surface_count(): mi.set_surface_override_material(i, mat(kind, mesh.surface_get_name(i), own))
## One of its arms: s the blade, g the gun, e the shield, d one that flies
static func arm(kind: String, what: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	dress_mesh(mi, load("res://assets/nano/%s_%s.res" % [what, kind]), kind)
	return mi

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
	mi.set_instance_shader_parameter("jet", 0.0)
	var held := [] # what is in the hands is looked after by blade()
	for c in r.get_meta("both", {}): held += r.get_meta("both")[c][0]
	var all: Array = r.get_meta("parts")
	var body: Array = all.filter(func(p): return not p in held)
	r.set_meta("nano", {"mi": mi, "kind": kind, "k": 1.0 if now else 0.0, "to": 1.0, "body": body, "all": all, "jet": 0.0})
	r.set_meta("parts", all + [mi])
	var L: Array = r.get_meta("mats")
	for i in mi.mesh.get_surface_count(): L = L + [mi.get_surface_override_material(i)]
	r.set_meta("mats", L)
	step(r, 0.0, 0.0)
static func off(r: Node3D) -> void:
	var q: Dictionary = r.get_meta("nano", {})
	if not q.is_empty(): q.to = 0.0
static func _away(r: Node3D) -> void:
	var q: Dictionary = r.get_meta("nano")
	r.remove_meta("nano")
	r.set_meta("parts", q.all)
	r.skel.position.y = 0.0
	for p in q.body: if is_instance_valid(p) and q.get("shut", false) and p.get_meta("was_seen", true): p.visible = true
	q.mi.queue_free()
## Every frame, as long as there is one. True when it has just gone away.
static func step(r: Node3D, dt: float, jet: float) -> bool:
	var q: Dictionary = r.get_meta("nano", {})
	if q.is_empty(): return false
	q.k = move_toward(q.k, q.to, dt / (IN if q.to > 0.5 else OUT))
	var shut: bool = q.k > 0.86
	if q.get("shut", false) != shut:
		q.shut = shut
		for p in q.body:
			if not is_instance_valid(p): continue
			if shut:
				p.set_meta("was_seen", p.visible)
				p.visible = false
			elif p.get_meta("was_seen", true): p.visible = true
	r.skel.position.y = LIFT * smoothstep(0.05, 0.5, q.k)
	q.jet = move_toward(q.jet, jet * smoothstep(0.7, 1.0, q.k), dt * 3.0)
	q.mi.set_instance_shader_parameter("form", q.k)
	q.mi.set_instance_shader_parameter("jet", q.jet)
	if q.k <= 0.0 and q.to <= 0.0:
		_away(r)
		return true
	return false
## The blade of the machine in the hand instead of the weapon somebody owns; "" gives him back his own. A machine that is worn has a blade already.
static func blade(r: Node3D, kind: String, cls: String, worn_: bool) -> void:
	var sign_ := "" if kind == "" else ("worn" if worn_ else kind + cls)
	if r.get_meta("blade_of", "") == sign_: return
	var on: bool = r.get_meta("blade_on", false)
	for a in r.get_meta("blade", []):
		on = a.visible
		a.queue_free()
	if not r.has_meta("blade"): on = r.get_meta("arms", []).any(func(a): return a.visible)
	r.set_meta("blade_on", on)
	r.set_meta("blade_of", sign_)
	if kind == "":
		r.remove_meta("blade")
		var both: Dictionary = r.get_meta("both", {})
		if both.has(cls): People.take_arm(r, cls)
		People.show_arms(r, on)
		return
	var L := []
	if not worn_ and cls != "fist": # fists stay fists, the gun and the drones are still there
		for b in (["weapon", "hd_l"] if cls == "swift" else ["weapon"]):
			var m := arm(kind, "s")
			if cls == "great": m.scale = Vector3(1.5, 1.45, 1.5)
			elif cls == "swift": m.scale = Vector3.ONE * 0.82
			r.b[b].add_child(m)
			L.append(m)
	r.set_meta("blade", L)
	r.blade_len = 1.05 * (1.45 if cls == "great" else 1.0) if cls != "fist" or worn_ else 0.08
	People.show_arms(r, on)
static func worn(r: Node3D) -> bool: return r.has_meta("nano")
