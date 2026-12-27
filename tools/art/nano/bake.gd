extends SceneTree
## The machines and their arms (tools/art/nano/nanogame.py, first argument: its folder) as engine meshes. Surfaces: 0 plates, 1 light, 2 fire.
const V = preload("res://tools/art/wuxia/bake_robes.gd")
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var pal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/pal.json"))
	var info := {}
	for k in pal:
		var f := PackedFloat32Array()
		for q in pal[k]: for x in q: f.append(x)
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/m_%s_bind.json" % k))
		var bind := []
		for q in j.at: bind.append(Transform3D(Basis(Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]), Vector3(q[9], q[10], q[11])), Vector3(q[0], q[1], q[2])).affine_inverse())
		info[k] = {"pal": f, "bones": j.bones, "bind": bind}
	for n in DirAccess.get_files_at(dir):
		if not n.ends_with(".bin"): continue
		var b := FileAccess.get_file_as_bytes(dir + "/" + n)
		var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + n.get_basename() + ".json"))
		var rig: bool = h.bones != null
		var at := 0
		var mesh := ArrayMesh.new()
		for s in h.surf:
			var nv := int(s[1])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			for q in [[Mesh.ARRAY_VERTEX, 3], [Mesh.ARRAY_NORMAL, 3], [Mesh.ARRAY_TANGENT, 4], [Mesh.ARRAY_COLOR, 4], [Mesh.ARRAY_TEX_UV, 2], [Mesh.ARRAY_TEX_UV2, 2], [Mesh.ARRAY_BONES, 4], [Mesh.ARRAY_WEIGHTS, 4]]:
				var raw := b.slice(at, at + nv * 4 * q[1])
				at += nv * 4 * q[1]
				if q[0] == Mesh.ARRAY_BONES:
					if rig: a[q[0]] = raw.to_int32_array()
				elif q[0] == Mesh.ARRAY_WEIGHTS:
					if rig: a[q[0]] = raw.to_float32_array()
				elif q[0] == Mesh.ARRAY_TANGENT: a[q[0]] = raw.to_float32_array()
				elif q[1] == 3: a[q[0]] = V._v3(raw.to_float32_array())
				elif q[1] == 2: a[q[0]] = V._v2(raw.to_float32_array())
				else:
					var v := raw.to_float32_array()
					var c := PackedColorArray()
					c.resize(nv)
					for i in nv: c[i] = Color(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3])
					a[q[0]] = c
			a[Mesh.ARRAY_INDEX] = b.slice(at, at + int(s[2]) * 4).to_int32_array()
			at += int(s[2]) * 4
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_name(mesh.get_surface_count() - 1, ["plate", "light", "fire"][int(s[0])])
		assert(at == b.size())
		ResourceSaver.save(mesh, "res://assets/nano/%s.res" % n.get_basename(), ResourceSaver.FLAG_COMPRESS)
		print(n, " ", mesh.get_aabb())
	var w := FileAccess.open("res://assets/nano/nano.bin", FileAccess.WRITE)
	w.store_buffer(var_to_bytes(info))
	w.close()
	quit()
