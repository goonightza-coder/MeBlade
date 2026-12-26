extends SceneTree
## The painted servants: <file.bin> <name> -> assets/beasts/<name>.res and a line in beasts.bin. Skin with levels of detail, cards of fur, eyes.
func _init() -> void:
	var path: String = OS.get_cmdline_user_args()[0]
	var name_: String = OS.get_cmdline_user_args()[1]
	var b := FileAccess.get_file_as_bytes(path)
	var k := b.decode_u32(0)
	var h: Dictionary = JSON.parse_string(b.slice(4, 4 + k).get_string_from_utf8())
	var at := [4 + k]
	var f := func(n: int) -> PackedFloat32Array:
		var o := b.slice(at[0], at[0] + n * 4).to_float32_array()
		at[0] += n * 4
		return o
	var ints := func(n: int) -> PackedInt32Array:
		var o := b.slice(at[0], at[0] + n * 4).to_int32_array()
		at[0] += n * 4
		return o
	var mesh := ArrayMesh.new()
	var sp := PackedVector3Array(); var sn := PackedVector3Array(); var si := PackedInt32Array() # the ghost: one plain shape, few triangles
	for s in h.surf:
		var n := int(s[1])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var p: PackedFloat32Array = f.call(n * 3)
		var q: PackedFloat32Array = f.call(n * 3)
		var u: PackedFloat32Array = f.call(n * 2)
		var c: PackedFloat32Array = f.call(n * 4)
		var g: PackedFloat32Array = f.call(n)
		var w: PackedFloat32Array = f.call(n * 4)
		var i: PackedInt32Array = ints.call(n * 4)
		var t: PackedInt32Array = ints.call(int(s[2]))
		var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var C := PackedColorArray()
		for j in n:
			P.append(Vector3(p[j * 3], p[j * 3 + 1], p[j * 3 + 2]))
			N.append(Vector3(q[j * 3], q[j * 3 + 1], q[j * 3 + 2]))
			U.append(Vector2(u[j * 2], u[j * 2 + 1]))
			U2.append(Vector2(g[j], 0))
			C.append(Color(sqrt(c[j * 4]), sqrt(c[j * 4 + 1]), sqrt(c[j * 4 + 2]), c[j * 4 + 3] * 0.5)) # the square root keeps dark tones apart
		var inside := 0.0 # the engine wants the other way round
		for j in range(0, t.size(), 3): inside += (P[t[j + 1]] - P[t[j]]).cross(P[t[j + 2]] - P[t[j]]).dot(N[t[j]])
		var flip := func(x: PackedInt32Array) -> PackedInt32Array:
			for j in range(0, x.size(), 3):
				var y := x[j]; x[j] = x[j + 1]; x[j + 1] = y
			return x
		if inside > 0.0: t = flip.call(t)
		a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_BONES] = i; a[Mesh.ARRAY_WEIGHTS] = w; a[Mesh.ARRAY_INDEX] = t
		var lods := {}
		if s[0] == "body":
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
			im.generate_lods(60.0, 25.0, [])
			for j in im.get_surface_lod_count(0): lods[im.get_surface_lod_size(0, j)] = im.get_surface_lod_indices(0, j)
		else:
			var far := [0.03, 0.09]
			for j in s[3].size():
				var x: PackedInt32Array = ints.call(int(s[3][j]))
				lods[far[j]] = flip.call(x) if inside > 0.0 else x
		var thin_: PackedInt32Array = t
		if s[0] != "solid":
			for z in lods: if thin_.size() > (1700 if s[0] == "body" else 2000) * 3 and lods[z].size() >= 1500: thin_ = lods[z]
		var G := P.duplicate()
		if s[0] == "cards": # without the picture a strip needs its own point
			for j in range(0, n, 2):
				var v := U[j].y
				var k_ := clampf(1.0 - v / 0.5, 0.0, 1.0) if v < 0.5 else clampf(2.0 - v / 0.5, 0.0, 1.0)
				var wd := 0.62 * (1.0 - k_ * k_) if v < 0.5 else (0.85 if k_ < 0.8 else 0.85 * (1.0 - k_) / 0.2)
				var mid := (P[j] + P[j + 1]) * 0.5
				G[j] = mid + (P[j] - mid) * wd
				G[j + 1] = mid + (P[j + 1] - mid) * wd
		var base_ := sp.size()
		sp.append_array(G); sn.append_array(N)
		for j in thin_: si.append(j + base_)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
		mesh.surface_set_name(mesh.get_surface_count() - 1, s[0])
		print(s[0], " ", t.size() / 3, " lods ", lods.values().map(func(x): return x.size() / 3))
	ResourceSaver.save(mesh, "res://assets/beasts/%s.res" % name_, ResourceSaver.FLAG_COMPRESS)
	var st := SurfaceTool.new() # only the corners in use
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in si:
		st.set_normal(sn[j])
		st.add_vertex(sp[j])
	st.index()
	print("ghost ", si.size() / 3)
	ResourceSaver.save(st.commit(), "res://assets/beasts/%s_soul.res" % name_, ResourceSaver.FLAG_COMPRESS)
	var bp := "res://assets/beasts/beasts.bin"
	var info: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(bp)) if FileAccess.file_exists(bp) else {}
	info[name_] = {"bones": h.bones, "beast": h.beast.merged({"parent": h.parent})}
	FileAccess.open(bp, FileAccess.WRITE).store_buffer(var_to_bytes(info))
	quit()
