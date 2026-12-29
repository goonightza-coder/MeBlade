extends SceneTree
## Slimmer people under the same clothes: every coat, robe, shape of a god and suit of a set is drawn in round the bones it hangs on.
## Run it once after bake.gd (a mesh that has been through it carries the mark "slim" and is left alone):  godot --headless --script res://tools/art/slender.gd
const SHOULDER := {"f": 0.015, "m": 0.009} # how much closer the arms sit, see sh in the .bin files
const LIMB := {"f": {"ua": 0.82, "fa": 0.84, "th": 0.90, "sn": 0.86, "ft": 0.94}, "m": {"ua": 0.88, "fa": 0.90, "th": 0.93, "sn": 0.91, "ft": 0.97}}
## height over the hips, width, depth
const TRUNK := {"f": [[-0.9, 0.95, 0.95], [-0.05, 0.94, 0.94], [0.14, 0.85, 0.88], [0.34, 0.90, 0.95], [0.48, 0.915, 0.92], [0.60, 0.93, 0.94]], "m": [[-0.9, 0.96, 0.96], [-0.05, 0.95, 0.95], [0.14, 0.90, 0.92], [0.34, 0.95, 0.95], [0.48, 0.955, 0.94], [0.60, 0.95, 0.95]]}

func _init() -> void:
	var books := {}
	for d in ["people", "gods", "robes", "sets"]:
		books[d] = bytes_to_var(FileAccess.get_file_as_bytes("res://assets/%s/%s.bin" % [d, d]))
		for f in DirAccess.get_files_at("res://assets/" + d):
			if not f.ends_with(".res"): continue
			var n := f.get_basename()
			if n.begins_with("o_"): _draw_in("res://assets/%s/%s" % [d, f], books[d].body[n], n[2])
			elif n.begins_with("x_suit") or n.begins_with("x_whole"): _draw_in("res://assets/%s/%s" % [d, f], books[d].body[n], "m")
	for d in books: # the arms sit closer; the mark keeps it from happening twice
		var b: Dictionary = books[d]
		if b.has("slim"): continue
		for n in b.body:
			if n.begins_with("o_"): b.body[n].sh -= SHOULDER[n[2]]
		b.slim = true
		var w := FileAccess.open("res://assets/%s/%s.bin" % [d, d], FileAccess.WRITE)
		w.store_buffer(var_to_bytes(b))
		w.close()
	quit()

func _draw_in(path: String, h: Dictionary, sex: String) -> void:
	var m: ArrayMesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if m.has_meta("slim"): return
	var rest: Array = h.bind.map(func(t): return t.affine_inverse())
	var L: Array = m.get("_surfaces").duplicate(true)
	for k in L.size():
		var s: Dictionary = L[k]
		var a := m.surface_get_arrays(k)
		var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var nv: int = s.vertex_count
		var b: PackedByteArray = s.vertex_data
		assert(b.size() >= nv * 12 and B.size() == nv * 4)
		var P := b.slice(0, nv * 12).to_float32_array()
		for i in nv:
			var p := Vector3(P[i * 3], P[i * 3 + 1], P[i * 3 + 2])
			var d := Vector3.ZERO
			for j in 4:
				var w := W[i * 4 + j]
				if w > 0.0: d += (_to(p, h.bones[B[i * 4 + j]], rest[B[i * 4 + j]], rest[0].origin, sex) - p) * w
			P[i * 3] = p.x + d.x
			P[i * 3 + 1] = p.y + d.y
			P[i * 3 + 2] = p.z + d.z
		s.vertex_data = P.to_byte_array() + b.slice(nv * 12)
	m.set("_surfaces", L)
	m.set_meta("slim", true)
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	print(path.get_file())

func _to(p: Vector3, bone: String, r: Transform3D, hip: Vector3, sex: String) -> Vector3:
	if bone == "chest" or bone == "pelvis":
		var T: Array = TRUNK[sex]
		var y := p.y - hip.y
		var k := 0
		while k < T.size() - 2 and y > T[k + 1][0]: k += 1
		var u := smoothstep(0.0, 1.0, clampf((y - T[k][0]) / (T[k + 1][0] - T[k][0]), 0.0, 1.0))
		return Vector3(p.x * lerpf(T[k][1], T[k + 1][1], u), p.y, hip.z + (p.z - hip.z) * lerpf(T[k][2], T[k + 1][2], u))
	var c: float = LIMB[sex].get(bone.left(2), 1.0)
	if c == 1.0: return p
	var q := p - r.origin
	var ax := r.basis.y.normalized()
	var al := ax * q.dot(ax)
	return r.origin + al + (q - al) * c
