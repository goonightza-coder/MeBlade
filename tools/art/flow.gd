extends SceneTree
## Marks the loose cloth and the long hair, so that the wind can take them (shaders/people/flow.gdshaderinc). Run it after bake.gd:
##   godot --headless --script res://tools/art/flow.gd
## Writes UV2 into the meshes: x how far down from where it hangs (0 .. 1), y on which side of the body (a turn = 1, 0 is the front),
## one more for the lining, which has to stay inside. x = 0 stays still.
func _init() -> void:
	for d in ["people", "gods", "sets"]:
		for f in DirAccess.get_files_at("res://assets/" + d):
			var hair := f.begins_with("h_")
			if f.ends_with(".res") and (hair or f.begins_with("o_") or f.begins_with("x_suit_")): _mark("res://assets/%s/%s" % [d, f], hair)
	quit()

func _mark(path: String, hair: bool) -> void:
	var m: ArrayMesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var out := ArrayMesh.new()
	var moved := 0
	var all := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var free := _hair(v) if hair else _cloth(v, a[Mesh.ARRAY_INDEX])
		var u := PackedVector2Array()
		u.resize(v.size())
		for i in v.size():
			if free[i] != 0.0: moved += 1
			u[i] = Vector2(absf(free[i]), fposmod(atan2(v[i].x, -v[i].z) / TAU, 1.0) * 0.999 + (1.0 if free[i] < 0.0 else 0.0))
		all += v.size()
		a[Mesh.ARRAY_TEX_UV2] = u
		var raw: Array = m.get("_surfaces")[s].get("lods", []) # size, indices, size, indices ...
		var lods := {}
		for l in range(0, raw.size(), 2):
			var b: PackedByteArray = raw[l + 1]
			var ix := PackedInt32Array()
			if v.size() <= 65536:
				ix.resize(b.size() / 2)
				for i in ix.size(): ix[i] = b.decode_u16(i * 2)
			else: ix = b.to_int32_array()
			lods[raw[l]] = ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d of %d" % [path.get_file(), moved, all])

## Hair that hangs below the chin line behind the face.
func _hair(v: PackedVector3Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(v.size())
	for i in v.size():
		var p := v[i]
		o[i] = clampf((1.60 - p.y) / 0.70, 0.0, 1.0) * smoothstep(-0.06, 0.05, p.z)
	return o

## A piece that is wider than both legs together and reaches out in front of or behind them is a coat, a skirt or its hem.
func _cloth(v: PackedVector3Array, ix: PackedInt32Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(v.size())
	var up := PackedInt32Array()
	up.resize(v.size())
	var at := {}
	for i in v.size():
		var k := Vector3i((v[i] * 100000.0).round())
		up[i] = at.get(k, i)
		if not at.has(k): at[k] = i
	for i in range(0, ix.size(), 3):
		var r := _root(up, ix[i])
		up[_root(up, ix[i + 1])] = r
		up[_root(up, ix[i + 2])] = _root(up, r)
	var lo := {}
	var hi := {}
	for i in v.size():
		var r := _root(up, i)
		lo[r] = v[i].min(lo.get(r, v[i]))
		hi[r] = v[i].max(hi.get(r, v[i]))
	var wide := 0.0 # of the outermost long piece
	for r in lo:
		if hi[r].y > 0.9 and lo[r].y < 0.75 and hi[r].x < 0.45 and hi[r].z > 0.16: wide = maxf(wide, hi[r].z)
	for i in v.size():
		var r := _root(up, i)
		var a: Vector3 = lo[r]
		var b: Vector3 = hi[r]
		if a.y < 0.75 and b.y < 1.30 and maxf(absf(a.x), absf(b.x)) < 0.45 and (b.z > 0.16 or a.z < -0.235):
			o[i] = clampf((1.0 - v[i].y) / 0.85, 0.004, 1.0) * (-1.0 if b.z > 0.16 and b.z < wide - 0.012 else 1.0)
	return o
func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i
