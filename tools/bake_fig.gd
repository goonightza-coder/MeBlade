extends SceneTree
## Turns the art tool's meshes (first argument: folder) into engine meshes with levels of detail.
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var info := {"body": {}, "surf": {}, "box": {}, "pal": JSON.parse_string(FileAccess.get_file_as_string(dir + "/pal.json"))}
	var sum := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".bin") or FileAccess.get_file_as_bytes(dir + "/" + f).size() < 100: continue
		var n := f.get_basename()
		var b := FileAccess.get_file_as_bytes(dir + "/" + f)
		var hn := b.decode_u32(0)
		var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8())
		var at := 4 + hn
		var mesh := ArrayMesh.new()
		var names := []
		var raw := []
		var rig := h.has("bones")
		for s in h.surf:
			var nv := int(s[1]); var ni := int(s[2])
			var a := []; a.resize(Mesh.ARRAY_MAX)
			var v3 := func(q: PackedFloat32Array) -> PackedVector3Array:
				var o := PackedVector3Array(); o.resize(nv)
				for i in nv: o[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
				return o
			a[Mesh.ARRAY_VERTEX] = v3.call(b.slice(at, at + nv * 12).to_float32_array()); at += nv * 12
			a[Mesh.ARRAY_NORMAL] = v3.call(b.slice(at, at + nv * 12).to_float32_array()); at += nv * 12
			a[Mesh.ARRAY_TANGENT] = b.slice(at, at + nv * 16).to_float32_array(); at += nv * 16
			var u := b.slice(at, at + nv * 8).to_float32_array(); at += nv * 8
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
			if n.begins_with("p_"): raw.append([s[0], a, lods])
			else: mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, 0 if rig else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			names.append(s[0])
		assert(at == b.size())
		info.surf[n] = names
		if n.begins_with("p_"): # a person: kept as plain arrays, so the sliders can move the face when it is made
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + n + ".json"))
			var del := {}
			for k in d:
				del[k] = d[k].map(func(q): var v := PackedVector3Array(); (func(): for i in q[1].size(): v.append(Vector3(q[2][i * 3], q[2][i * 3 + 1], q[2][i * 3 + 2]))).call(); return [int(q[0]), PackedInt32Array(q[1]), v])
			var pb := []
			for x in h.bones:
				var m: Array = h.bind[x]
				pb.append(Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10])), Vector3(m[12], m[13], m[14])).affine_inverse())
			var pf := FileAccess.open_compressed("res://assets/fig/%s.bin" % n, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); pf.store_var({"surf": raw, "bind": pb, "move": del}); pf.close()
			var ps := FileAccess.get_file_as_bytes("res://assets/fig/%s.bin" % n).size(); sum += ps; print(n, " ", ps >> 10, " KB")
			continue
		if rig:
			var bind := []
			for x in h.bones:
				var m: Array = h.bind[x]
				bind.append(Transform3D(Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10])), Vector3(m[12], m[13], m[14])).affine_inverse())
			info.body[n] = {"bones": h.bones, "bind": bind, "flags": h.flags, "wr": [h.wr[0], Vector3(h.wr[1][0], h.wr[1][1], h.wr[1][2]), Vector3(h.wr[2][0], h.wr[2][1], h.wr[2][2])], "sh": h.sh, "fa": h.fa, "blade": h.blade, "scale": h.scale, "two": h.two}
		else:
			info.box[n] = [Vector3(h.lo[0], h.lo[1], h.lo[2]), Vector3(h.hi[0], h.hi[1], h.hi[2])]
		var out := "res://assets/fig/%s.res" % n
		ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)
		var sz := FileAccess.get_file_as_bytes(out).size(); sum += sz
		print(n, " ", sz >> 10, " KB")
	var size := {"guard": 1.32, "frost": 1.12, "stalker": 1.04, "brute": 1.16, "witch": 1.06, "king": 1.62, "queen": 1.52}
	for k in size: info.body[k].scale = size[k]
	var w := FileAccess.open("res://assets/fig/figs.bin", FileAccess.WRITE); w.store_buffer(var_to_bytes(info)); w.close()
	print("total KB ", sum >> 10)
	quit()
