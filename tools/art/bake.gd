extends SceneTree
## Turns the slim meshes (tools/art/slim.py, first argument: folder) into engine meshes with levels of detail.
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var into: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "" # a folder of its own, for figures that bring their colours
	var info := {"body": {}, "box": {}, "pal": JSON.parse_string(FileAccess.get_file_as_string(dir + "/pal.json")) if FileAccess.file_exists(dir + "/pal.json") else []}
	var foes: bool = info.pal.is_empty() # monsters: every figure brings its own colours
	var sum := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".bin"): continue
		var n := f.get_basename()
		var b := FileAccess.get_file_as_bytes(dir + "/" + f)
		var hn := b.decode_u32(0)
		var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8())
		var at := 4 + hn
		var rig := h.has("bones")
		var mesh := ArrayMesh.new()
		for s in h.surf:
			var nv := int(s[1]); var ni := int(s[2])
			var a := []; a.resize(Mesh.ARRAY_MAX)
			var v3 := func(q: PackedFloat32Array) -> PackedVector3Array:
				var o := PackedVector3Array(); o.resize(nv)
				for i in nv: o[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
				return o
			a[Mesh.ARRAY_VERTEX] = v3.call(b.slice(at, at + nv * 12).to_float32_array()); at += nv * 12
			a[Mesh.ARRAY_NORMAL] = v3.call(b.slice(at, at + nv * 12).to_float32_array()); at += nv * 12
			if s[5]: a[Mesh.ARRAY_TANGENT] = b.slice(at, at + nv * 16).to_float32_array()
			at += nv * 16
			var u := b.slice(at, at + nv * 8).to_float32_array(); at += nv * 8
			if s[4]:
				var uv := PackedVector2Array(); uv.resize(nv)
				for i in nv: uv[i] = Vector2(u[i * 2], u[i * 2 + 1])
				a[Mesh.ARRAY_TEX_UV] = uv
			var c := b.slice(at, at + nv * 16).to_float32_array(); at += nv * 16
			var col := PackedColorArray(); col.resize(nv)
			for i in nv: col[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = col
			if rig: a[Mesh.ARRAY_BONES] = b.slice(at, at + nv * 16).to_int32_array()
			at += nv * 16
			if rig: a[Mesh.ARRAY_WEIGHTS] = b.slice(at, at + nv * 16).to_float32_array()
			at += nv * 16
			a[Mesh.ARRAY_INDEX] = b.slice(at, at + ni * 4).to_int32_array(); at += ni * 4
			var lods := {}
			var had := ni
			for q in s[3]:
				var k := int(q[1])
				var ix := b.slice(at, at + k * 4).to_int32_array(); at += k * 4
				if k > 2 and k < had: lods[float(q[0])] = ix; had = k
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
		assert(at == b.size())
		if rig:
			var bind := []
			for x in h.bones:
				var m: Array = h.bind[x]
				bind.append(Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10])), Vector3(m[12], m[13], m[14])).affine_inverse())
			info.body[n] = {"bones": h.bones, "bind": bind}
			if h.has("pal"): info.body[n].pal = h.pal
			if h.has("beast"): info.body[n].beast = h.beast
			if h.has("scale"): info.body[n].scale = h.scale
			if h.has("wr"): info.body[n].merge({"wr": [h.wr[0], Vector3(h.wr[1][0], h.wr[1][1], h.wr[1][2]), Vector3(h.wr[2][0], h.wr[2][1], h.wr[2][2])], "sh": h.sh, "fa": h.fa, "scale": h.scale, "two": h.two}, true)
		else:
			info.box[n] = [Vector3(h.lo[0], h.lo[1], h.lo[2]), Vector3(h.hi[0], h.hi[1], h.hi[2])]
			if h.has("pal"): info.box[n].append(h.pal)
		var out := "res://assets/%s/%s.res" % [into if into != "" else ("arms" if n.begins_with("w_") else ("foes" if foes else "people")), n]
		ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)
		sum += FileAccess.get_file_as_bytes(out).size()
	var w := FileAccess.open("res://assets/%s/%s.bin" % [into, into] if into != "" else "res://assets/foes/foes.bin" if foes else "res://assets/people/people.bin", FileAccess.WRITE); w.store_buffer(var_to_bytes(info)); w.close()
	print("total KB ", sum >> 10)
	quit()
