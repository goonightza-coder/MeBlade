extends RefCounted
## Builds each figure once, welds its plates into one skinned mesh (a few draw calls instead of sixty) and hands out copies.
const Rig = preload("res://scripts/rig.gd")
const Armor = preload("res://scripts/armor.gd")
const Heroes = preload("res://scripts/heroes.gd")
static var cache := {}

static func make(kind: String) -> Rig:
	if not cache.has(kind):
		cache[kind] = _weld(_build(kind))
	var c: Dictionary = cache[kind]
	var r := Rig.new()
	r.sh_w = c.sh_w
	r.two_handed = c.two
	r.blade_len = c.blade
	r.scale = Vector3.ONE * c.size
	r.pin = true
	r.set_meta("kind", kind)
	var sk := Skeleton3D.new()
	for n in c.names:
		sk.add_bone(n)
	r.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.custom_aabb = AABB(Vector3(-2.2, -0.6, -2.2), Vector3(4.4, 4.4, 4.4))
	r.skel = sk
	r._names = c.names
	r.set_meta("body", mi)
	if c.glow >= 0:
		var g: StandardMaterial3D = c.mesh.surface_get_material(c.glow).duplicate()
		mi.set_surface_override_material(c.glow, g)
		r.set_meta("glow", g)
	for f in c.flags:
		var s: Array = f[1]
		Armor.flag(r.b[f[0]], s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7])
	return r

static func _build(kind: String) -> Rig:
	match kind:
		"tank": return Heroes.tank()
		"swift": return Heroes.swift()
		"mage": return Heroes.mage()
		"great": return Heroes.great()
		"guard": return Armor.titan()
	return Armor.frost()

static func _weld(r: Rig) -> Dictionary:
	var names: Array = r.b.keys()
	var by := {} # material -> arrays
	var order := []
	var flags := []
	for bi in names.size():
		for m in r.b[names[bi]].get_children():
			if m.has_meta("spec"):
				var s: Array = m.get_meta("spec").duplicate()
				s[4] = m.material_override.get_shader_parameter("col")
				flags.append([names[bi], s])
				continue
			var nb: Basis = m.transform.basis.orthonormalized()
			for i in m.mesh.get_surface_count():
				var mat: Material = m.mesh.surface_get_material(i)
				if not by.has(mat):
					by[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "u": PackedVector2Array(), "i": PackedInt32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array()}
					order.append(mat)
				var o: Dictionary = by[mat]
				var a: Array = m.mesh.surface_get_arrays(i)
				var at: int = o.v.size()
				var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var ts: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
				for k in vs.size():
					o.v.append(m.transform * vs[k])
					o.n.append(nb * ns[k])
					var t := nb * Vector3(ts[k * 4], ts[k * 4 + 1], ts[k * 4 + 2])
					o.t.append_array(PackedFloat32Array([t.x, t.y, t.z, ts[k * 4 + 3]]))
					o.b.append_array(PackedInt32Array([bi, 0, 0, 0]))
					o.w.append_array(PackedFloat32Array([1, 0, 0, 0]))
				o.u.append_array(a[Mesh.ARRAY_TEX_UV])
				for k in a[Mesh.ARRAY_INDEX]:
					o.i.append(at + k)
	var mesh := ArrayMesh.new()
	var glow := -1
	for mat in order:
		var o: Dictionary = by[mat]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = o.v
		a[Mesh.ARRAY_NORMAL] = o.n
		a[Mesh.ARRAY_TANGENT] = o.t
		a[Mesh.ARRAY_TEX_UV] = o.u
		a[Mesh.ARRAY_INDEX] = o.i
		a[Mesh.ARRAY_BONES] = o.b
		a[Mesh.ARRAY_WEIGHTS] = o.w
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		if r.has_meta("glow") and r.get_meta("glow") == mat:
			glow = mesh.get_surface_count() - 1
	var out := {"names": names, "mesh": mesh, "glow": glow, "flags": flags, "sh_w": r.sh_w, "two": r.two_handed, "blade": r.blade_len, "size": r.scale.x}
	r.free()
	return out
