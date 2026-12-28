extends SceneTree
## The four nano weapons (studio: tools/art/nano/studio, its togame.py writes the folder that is the first argument) as engine meshes.
## m_ the suit, skinned; v_ its wings, they hang on the chest; s_ the weapon, handle in the middle. c_ and d_ (plain.py): suit and wings with few triangles, for their shadow and for ghosts. Surfaces: "plate" and "gem".
const V = preload("res://tools/art/wuxia/bake_robes.gd")
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var info := {}
	for k in ["rose", "flare", "demon", "volt"]:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s_pal.json" % [dir, k]))
		var f := PackedFloat32Array()
		for q in j.pal: for x in q: f.append(x)
		var bind := []
		for q in j.at: bind.append(Transform3D(Basis(Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]), Vector3(q[9], q[10], q[11])), Vector3(q[0], q[1], q[2])).affine_inverse())
		info[k] = {"pal": f, "bones": j.bones, "bind": bind}
		for part in ["m_", "v_", "s_", "c_", "d_"]: _mesh(dir, part + k)
	var w := FileAccess.open("res://assets/nano/nano.bin", FileAccess.WRITE)
	w.store_buffer(var_to_bytes(info))
	w.close()
	quit()
func _mesh(dir: String, n: String) -> void:
	var b := FileAccess.get_file_as_bytes(dir + "/" + n + ".bin")
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + n + ".json"))
	var rig: bool = n.begins_with("m_") or n.begins_with("c_")
	var at := 0
	var tris := 0
	var got := [[], []] # everything of one kind becomes one surface
	for s in h.surf:
		var nv := int(s[1])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		for q in [[Mesh.ARRAY_VERTEX, 3], [Mesh.ARRAY_NORMAL, 3], [Mesh.ARRAY_TANGENT, 4], [Mesh.ARRAY_COLOR, 4], [Mesh.ARRAY_TEX_UV, 2], [Mesh.ARRAY_TEX_UV2, 2], [Mesh.ARRAY_BONES, 4], [Mesh.ARRAY_WEIGHTS, 4]]:
			var raw := b.slice(at, at + nv * 4 * q[1])
			at += nv * 4 * q[1]
			if q[0] == Mesh.ARRAY_TEX_UV: continue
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
		tris += int(s[2]) / 3
		var g: Array = got[int(s[0])]
		if g.is_empty(): got[int(s[0])] = a
		else:
			var o0: int = g[Mesh.ARRAY_VERTEX].size()
			for x in a[Mesh.ARRAY_INDEX]: g[Mesh.ARRAY_INDEX].append(x + o0)
			for x in Mesh.ARRAY_MAX:
				if x != Mesh.ARRAY_INDEX and a[x] != null: g[x].append_array(a[x])
	assert(at == b.size())
	var mesh := ArrayMesh.new()
	for i in 2:
		if got[i].is_empty(): continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got[i])
		mesh.surface_set_name(mesh.get_surface_count() - 1, ["plate", "gem"][i])
	ResourceSaver.save(mesh, "res://assets/nano/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	print(n, " ", tris, " ", mesh.get_aabb())
