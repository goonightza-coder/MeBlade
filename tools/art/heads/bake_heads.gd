extends SceneTree
## The heads made by vroid.py -> assets/people, and their places in people.bin; everybody else in there stays as he is.
##   godot --headless --script res://tools/art/heads/bake_heads.gd -- <folder>
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var book := "res://assets/people/people.bin"
	var info: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(book))
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".bin"): continue
		var n := f.get_basename()
		var b := FileAccess.get_file_as_bytes(dir + "/" + f)
		var hn := b.decode_u32(0)
		var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8())
		var at := 4 + hn
		var mesh := ArrayMesh.new()
		for s in h.surf:
			var nv := int(s[1])
			var ni := int(s[2])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var v3 := func(q: PackedFloat32Array) -> PackedVector3Array:
				var o := PackedVector3Array()
				o.resize(nv)
				for i in nv: o[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
				return o
			a[Mesh.ARRAY_VERTEX] = v3.call(b.slice(at, at + nv * 12).to_float32_array()); at += nv * 12
			a[Mesh.ARRAY_NORMAL] = v3.call(b.slice(at, at + nv * 12).to_float32_array()); at += nv * 12
			if s[5]: a[Mesh.ARRAY_TANGENT] = b.slice(at, at + nv * 16).to_float32_array()
			at += nv * 16
			var u := b.slice(at, at + nv * 8).to_float32_array(); at += nv * 8
			var uv := PackedVector2Array()
			uv.resize(nv)
			for i in nv: uv[i] = Vector2(u[i * 2], u[i * 2 + 1])
			a[Mesh.ARRAY_TEX_UV] = uv
			var c := b.slice(at, at + nv * 16).to_float32_array(); at += nv * 16
			var col := PackedColorArray()
			col.resize(nv)
			for i in nv: col[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = col
			a[Mesh.ARRAY_BONES] = b.slice(at, at + nv * 16).to_int32_array(); at += nv * 16
			a[Mesh.ARRAY_WEIGHTS] = b.slice(at, at + nv * 16).to_float32_array(); at += nv * 16
			a[Mesh.ARRAY_INDEX] = b.slice(at, at + ni * 4).to_int32_array(); at += ni * 4
			var lods := {}
			var had := ni
			for q in s[3]:
				var k := int(q[1])
				var ix := b.slice(at, at + k * 4).to_int32_array(); at += k * 4
				if k > 2 and k < had:
					lods[float(q[0])] = ix
					had = k
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
		assert(at == b.size())
		var bind := []
		for x in h.bones:
			var m: Array = h.bind[x]
			bind.append(Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10])), Vector3(m[12], m[13], m[14])).affine_inverse())
		info.body[n] = {"bones": h.bones, "bind": bind}
		var out := "res://assets/people/%s.res" % n
		ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)
		print(n, " KB ", FileAccess.get_file_as_bytes(out).size() >> 10)
	for n in ["ava", "a2", "a3", "a4", "b2", "b3", "b4"]: # the faces before these
		info.body.erase("h_" + n)
		info.body.erase("e_" + n)
	var w := FileAccess.open(book, FileAccess.WRITE)
	w.store_buffer(var_to_bytes(info))
	w.close()
	quit()
