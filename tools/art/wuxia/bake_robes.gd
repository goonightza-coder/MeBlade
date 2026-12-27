extends SceneTree
## The clothes of the schools (tools/art/wuxia/robes.py, first argument: its folder) as engine meshes: surfaces silk, gauze, hair, hand.
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var info := {"body": {}, "box": {}}
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".bin"): continue
		var n := f.get_basename()
		var b := FileAccess.get_file_as_bytes(dir + "/" + f)
		var hn := b.decode_u32(0)
		var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8())
		var at := 4 + hn
		var rig := h.has("bones")
		var mesh := ArrayMesh.new()
		var parts := []
		for s in h.surf:
			var nv := int(s[1])
			var ni := int(s[2])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			for q in [[Mesh.ARRAY_VERTEX, 3], [Mesh.ARRAY_NORMAL, 3], [Mesh.ARRAY_TEX_UV, 2], [Mesh.ARRAY_TEX_UV2, 2], [Mesh.ARRAY_COLOR, 4], [Mesh.ARRAY_BONES, 4], [Mesh.ARRAY_WEIGHTS, 4]]:
				var raw := b.slice(at, at + nv * 4 * q[1])
				at += nv * 4 * q[1]
				if not rig and q[0] in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_TEX_UV2]: continue
				if q[0] == Mesh.ARRAY_BONES: a[q[0]] = raw.to_int32_array()
				elif q[0] == Mesh.ARRAY_WEIGHTS: a[q[0]] = raw.to_float32_array()
				elif q[1] == 3: a[q[0]] = _v3(raw.to_float32_array())
				elif q[1] == 2: a[q[0]] = _v2(raw.to_float32_array())
				else:
					var v := raw.to_float32_array()
					var c := PackedColorArray()
					c.resize(nv)
					for i in nv: c[i] = Color(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3])
					a[q[0]] = c
			a[Mesh.ARRAY_INDEX] = b.slice(at, at + ni * 4).to_int32_array()
			at += ni * 4
			var lods := {}
			var had := ni
			for q in s[3]:
				var k := int(q[1])
				var ix := b.slice(at, at + k * 4).to_int32_array()
				at += k * 4
				if k > 2 and k < had:
					lods[float(q[0])] = ix
					had = k
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
			parts.append(s[0])
		assert(at == b.size())
		ResourceSaver.save(mesh, "res://assets/robes/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
		for q in ["_c", "_e"]:
			var from: String = h.get("tex", n) + q + ".png"
			DirAccess.copy_absolute(dir + "/" + from, ProjectSettings.globalize_path("res://assets/robes/" + from))
		print(n, " ", parts)
		if not rig:
			info.box[n] = [Vector3(h.lo[0], h.lo[1], h.lo[2]), Vector3(h.hi[0], h.hi[1], h.hi[2]), [], "robes", h.tex]
			continue
		var bind := []
		for x in h.bones:
			var m: Array = h.bind[x]
			bind.append(Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10])), Vector3(m[12], m[13], m[14])).affine_inverse())
		info.body[n] = {"bones": h.bones, "bind": bind, "pal": h.pal, "lin": h.lin, "parts": parts, "scale": h.scale, "sh": h.sh, "fa": h.fa, "two": h.two, "wr": [h.wr[0], Vector3(h.wr[1][0], h.wr[1][1], h.wr[1][2]), Vector3(h.wr[2][0], h.wr[2][1], h.wr[2][2])]}
	var w := FileAccess.open("res://assets/robes/robes.bin", FileAccess.WRITE)
	w.store_buffer(var_to_bytes(info))
	w.close()
	quit()

static func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(f.size() / 3)
	for i in o.size(): o[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return o
static func _v2(f: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.resize(f.size() / 2)
	for i in o.size(): o[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return o
