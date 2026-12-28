extends Node3D
## What every map shares: plants, lamps, copies that hide when far away, and the small mesh helpers.
const Kit = preload("res://scripts/world/kit.gd")
const Solids = preload("res://scripts/world/solids.gd")
const GRID := 92.0 # copies are gathered in squares of this size
var solids: Solids
var rng := RandomNumberGenerator.new()
var trees := {} # square -> transforms
var lamps := {}
var prop := ShaderMaterial.new()
var halo := ShaderMaterial.new()
var wood: ShaderMaterial # what the trunks are made of; without it the plain paint of form.gdshader
const Decor = "res://scripts/world/decor.gd"
const Grass = preload("res://scripts/world/grass.gd")
const Shapes = preload("res://scripts/world/form.gd")
var grass: Grass # a carpet that follows the hero, where a map wants one
var rich: Array = [] # [tree with leaves, plain tree] of one square
## A slim tree, near and far: [height, radius, cards, half height, size of a card].
var slim_rows := [[[1.9, 0.95, 9, 1.2, 1.5], [3.4, 1.05, 10, 1.2, 1.5], [5.0, 0.92, 9, 1.2, 1.5], [6.6, 0.68, 8, 1.2, 1.5], [8.0, 0.40, 6, 1.2, 1.5]], [[2.6, 0.9, 4, 1.2, 2.5], [5.0, 0.8, 4, 1.2, 2.5], [7.3, 0.45, 3, 1.2, 2.5]]]
var ranged: Array = [] # things that show from afar only on good phones
var _t := 0.0
var called := "" # the name it was loaded by; one script may build several places
var back := "metro" # the map one came from
var doors: Array = [] # ways out through a wall

func _materials() -> void:
	prop.shader = load("res://shaders/world/prop.gdshader")
	halo.shader = load("res://shaders/world/halo.gdshader")
	halo.set_shader_parameter("glow", load("res://assets/world/glow.png"))

static var _made := {}
## The same shader with a switch thrown: REAL = light and gloss of real things, LITE = for weak phones.
static func variant(n: String, words: Array) -> Shader:
	var k := n + str(words)
	if not _made.has(k):
		var s := Shader.new()
		var t: String = load("res://shaders/world/%s.gdshader" % n).code
		var i := t.find("shader_type spatial;") + 20
		s.code = t.substr(0, i) + "\n" + "\n".join(words.map(func(w): return "#define " + w)) + t.substr(i)
		_made[k] = s
	return _made[k]

## The stuff of crowns, shrubs and ivy.
func _leaf_material(bloom: Vector3, shine := 0.06) -> ShaderMaterial:
	var l := ShaderMaterial.new()
	l.shader = load("res://shaders/world/foliage.gdshader")
	l.set_shader_parameter("leaves", load("res://assets/world/leaves.png"))
	l.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	l.set_shader_parameter("bloom", bloom)
	l.set_shader_parameter("shine", shine)
	return l

## Soft round trees near by, a handful of cards far away. d = square -> transforms.
func _groves(d: Dictionary, leaf: Material, tile: int, c1: Color, c2: Color, bark := Color(0.30, 0.21, 0.17), slim := false) -> void:
	var near_ := _soft_tree(leaf, tile, c1, c2, bark, true, slim)
	var far_ := _soft_tree(leaf, tile, c1, c2, bark, false, slim)
	var fine := {}
	for c in d:
		for x in d[c]:
			var k := Vector2i(floori(x.origin.x / 46.0), floori(x.origin.z / 46.0))
			if not fine.has(k):
				fine[k] = []
			fine[k].append(x)
	for c in fine:
		var a := _many(near_, fine[c])
		a.material_override = null
		var b := _many(far_, fine[c])
		b.material_override = null
		rich.append([_ranged(a, 0.0, 66.0, true), _ranged(b, 66.0, 420.0, false)])

func _soft_tree(leaf: Material, tile: int, c1: Color, c2: Color, bark: Color, fine: bool, slim := false) -> ArrayMesh:
	var m := Shapes.lists()
	var w := func(l: Array, a: float, b: float): Shapes.sweep(m, l, [Vector2(a, a), Vector2((a + b) * 0.5, (a + b) * 0.5), Vector2(b, b)], Vector3(0, 0.1, 1), bark, Shapes.BARK if wood else Shapes.PLAIN, 6 if fine else 3, 2.0)
	w.call([Vector3(0, -0.2, 0), Vector3(0.12, 1.4, 0.05), Vector3(0.0, 2.9, 0.1)], 0.62, 0.34)
	if fine and not slim:
		w.call([Vector3(0, 2.2, 0.1), Vector3(-0.7, 3.2, 0.4), Vector3(-1.5, 4.2, 0.6)], 0.30, 0.12)
		w.call([Vector3(0, 2.4, 0.1), Vector3(0.8, 3.3, -0.2), Vector3(1.5, 4.3, -0.5)], 0.30, 0.12)
		w.call([Vector3(0, 2.8, 0.1), Vector3(0.1, 3.8, 0.0), Vector3(0.0, 5.0, 0.0)], 0.32, 0.12)
	var mt := wood
	if mt == null:
		mt = ShaderMaterial.new()
		mt.shader = load("res://shaders/world/form.gdshader")
		mt.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	var me := Shapes.mesh(m, mt)
	var g := Shapes.lists()
	if slim: # a tall flame of leaves
		for q in (slim_rows[0 if fine else 1]):
			Shapes.puff(g, Vector3(0, q[0], 0), Vector3(q[1], q[3], q[1]), q[2], q[4], tile, c1, c2, 0.3)
	elif fine:
		for q in [[Vector3(0, 5.5, 0), Vector3(1.9, 1.35, 1.8), 18], [Vector3(-1.7, 4.5, 0.6), Vector3(1.35, 0.95, 1.3), 12], [Vector3(1.7, 4.6, -0.5), Vector3(1.4, 1.0, 1.3), 12], [Vector3(0.3, 4.2, 1.5), Vector3(1.2, 0.85, 1.1), 10], [Vector3(-0.2, 4.3, -1.5), Vector3(1.2, 0.85, 1.1), 10]]:
			Shapes.puff(g, q[0], q[1], q[2], 1.95, tile, c1, c2, 0.6)
	else:
		Shapes.puff(g, Vector3(0, 4.9, 0), Vector3(2.5, 1.6, 2.3), 13, 3.2, tile, c1, c2, 0.4)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for q in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_COLOR, 2], [Mesh.ARRAY_TEX_UV, 3], [Mesh.ARRAY_TEX_UV2, 4], [Mesh.ARRAY_INDEX, 5]]:
		a[q[0]] = g[q[1]]
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	me.surface_set_material(1, leaf)
	return me

## The same things near by and, with fewer points, further off. d = square -> transforms.
func _near_far(a: Mesh, b: Mesh, d: Dictionary, to: float, at := 56.0, close: Material = null) -> void:
	var fine := {}
	for c in d:
		for x in d[c]:
			var o: Vector3 = x[0].origin if x is Array else x.origin
			var k := Vector2i(floori(o.x / 46.0), floori(o.z / 46.0))
			if not fine.has(k):
				fine[k] = []
			fine[k].append(x)
	for c in fine:
		var n := _ranged(_many(a, fine[c]), 0.0, at, false)
		if close:
			n.material_override = close
		ranged.erase(get_child(get_child_count() - 1)) # the border between the two stays where it is
		ranged.append(_ranged(_many(b, fine[c]), at, to, false))

func _light_lamps(lamp: Mesh, at: Vector3, size: float, c: Color, far: Mesh = null) -> void:
	var quad := QuadMesh.new()
	if far:
		_near_far(lamp, far, lamps, 170.0)
	for k in lamps:
		if far == null:
			_ranged(_many(lamp, lamps[k]), 0.0, 170.0, false)
		var l := []
		for x in lamps[k]:
			l.append(Transform3D(Basis.from_scale(Vector3.ONE * size), x * at))
		_ranged(_many(quad, l, halo, c), 0.0, 200.0, false)

func _tree(p: Vector3, s: float, wall := true) -> void:
	_put(trees, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	if wall:
		solids.add(p + Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.5))

func _put(d: Dictionary, p: Vector3, what) -> void:
	var c := Vector2i(floori((p.x + GRID * 0.25) / GRID), floori((p.z + GRID * 0.25) / GRID))
	if not d.has(c):
		d[c] = []
	d[c].append(what)

func _many(me: Mesh, l: Array, mat: Material = null, tint := Color.WHITE) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = mat != null
	mm.mesh = me
	mm.instance_count = l.size()
	for i in l.size():
		var pair: bool = l[i] is Array
		mm.set_instance_transform(i, l[i][0] if pair else l[i])
		mm.set_instance_custom_data(i, l[i][1] if pair else Color.WHITE)
		if mat:
			mm.set_instance_color(i, tint)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat if mat else prop
	return mi

func _ranged(n: GeometryInstance3D, from: float, to: float, shade: bool) -> GeometryInstance3D:
	n.visibility_range_begin = from
	n.visibility_range_end = to
	if not shade:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("to", to)
	if n.get_parent() == null:
		add_child(n)
	if from == 0.0 and to != 105.0 and to != 66.0:
		ranged.append(n)
	return n

static func _prim(st: SurfaceTool, me: PrimitiveMesh, xf: Transform3D, c: Color, paint := 0.0) -> void:
	var a := me.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_color(c)
		st.set_uv(Vector2(paint, 0))
		st.set_normal((xf.basis.inverse().transposed() * a[Mesh.ARRAY_NORMAL][i]).normalized())
		st.add_vertex(xf * a[Mesh.ARRAY_VERTEX][i])

static func _cube(st: SurfaceTool, at: Vector3, s: Vector3, c: Color, paint := 0.0) -> void:
	_prim(st, BoxMesh.new(), Transform3D(Basis.from_scale(s), at), c, paint)

static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _end(st: SurfaceTool) -> Mesh:
	st.index()
	return st.commit()

static func _lamp_mesh() -> Mesh:
	var st := _start()
	_cube(st, Vector3(0, 3.6, 0), Vector3(0.2, 7.2, 0.2), Color(0.10, 0.11, 0.13, 0.0))
	_cube(st, Vector3(1.0, 7.3, 0), Vector3(2.0, 0.12, 0.14), Color(0.10, 0.11, 0.13, 0.0))
	_cube(st, Vector3(1.9, 7.2, 0), Vector3(0.9, 0.12, 0.36), Color(1.0, 0.78, 0.50, 1.0))
	return _end(st)


# ---------------------------------------------------------------- answers a map may change
func height(_x: float, _z: float) -> float:
	return 0.0

## Keeps a place inside the map.
func bound(p: Vector3) -> Vector3:
	return p

func targets() -> Array:
	return []

func focus(_p: Vector3, _v: Vector3) -> void:
	pass

func tick(dt: float) -> void:
	_t += dt

func set_quality(level: int) -> void:
	if grass:
		grass.set_level(level)
	for q in rich: # weak phones see the plain trees only
		q[0].visible = level > 0
		q[1].visibility_range_begin = 66.0 if level > 0 else 0.0
	for n in ranged:
		n.visibility_range_end = n.get_meta("to") * [0.65, 0.85, 1.0][level]

## How high one may fly right now.
func top() -> float:
	return 100.0

## Ways to other maps: [{pos, size, to}]. "gate" means wherever the open gate leads.
func exits() -> Array:
	return doors

## [place, yaw, 0 wood 1 silver 2 gold]
func chests() -> Array:
	return []

## Stones that carry people: [place, yaw, name]
func warps() -> Array:
	return []

## The nearest free place, for things that are put down after the houses. r = room it needs.
func _spot(x: float, z: float, r := 1.2, from := 300.0) -> Vector3:
	for i in 260:
		var a := i * 2.4
		var d := 0.34 * sqrt(i) * 1.5
		var p := Vector3(x + sin(a) * d, 0, z + cos(a) * d)
		p.y = solids.floor_at(p.x, from, p.z, height(p.x, p.z))
		if not solids.blocked(p.x, p.y, p.z, r) and absf(solids.floor_at(p.x + r, p.y + 0.3, p.z, height(p.x + r, p.z)) - p.y) < 0.5 and absf(solids.floor_at(p.x - r, p.y + 0.3, p.z, height(p.x - r, p.z)) - p.y) < 0.5 and absf(solids.floor_at(p.x, p.y + 0.3, p.z + r, height(p.x, p.z + r)) - p.y) < 0.5:
			return p
	return Vector3(x, height(x, z), z)

## Things that move and still push people aside.
func push(p: Vector3, _r: float) -> Vector3:
	return p

## 0 = full day, 1 = night
func daylight(_night: float) -> void:
	pass

## The city speaks in pictures, not in words: cells of signs.png.
enum Sym { HUNTERS, ANVIL, PURSE, SWORDS, CUP, FLOWER, BOWL, BOOK, DANGER, GATE_OPEN, SCROLL, PARTY, PRESENT, CITY, WANTED, BLADE }

func _symbol(p: Vector3, yaw: float, sym: int, size: float, c: Color, far := 190.0) -> Sprite3D:
	var o := Sprite3D.new()
	o.texture = load("res://assets/world/signs.png")
	o.hframes = 4
	o.vframes = 4
	o.frame = sym
	o.pixel_size = size / 256.0
	o.shaded = false
	o.double_sided = false
	o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	o.modulate = c
	o.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	o.visibility_range_end = far
	add_child(o)
	return o

## A shining doorway that stands before a wall. Its front looks along +Z when yaw is 0.
func _door(p: Vector3, yaw: float, to: String, hue: Color, w := 3.0, h := 4.2) -> void:
	var b := Basis(Vector3.UP, yaw)
	doors.append({"pos": p, "yaw": yaw, "size": Vector3(w - 0.4, h + 1.0, 0.9), "to": to, "hue": hue, "w": w, "h": h, "out": Transform3D(b.rotated(Vector3.UP, PI), p + b * Vector3(0, 0, 2.4))})
	for q in [-1.0, 1.0]:
		solids.add(p + b * Vector3(q * (w * 0.5 + 0.2), h * 0.5, 0.1), Vector3(0.4, h, 0.7), yaw)

func _hang_doors(frame := Color(0.10, 0.11, 0.14, 0.0)) -> void:
	for d in doors:
		if not d.has("w"):
			continue
		var st := _start()
		for q in [-1.0, 1.0]:
			_cube(st, Vector3(q * (d.w * 0.5 + 0.2), d.h * 0.5, 0.1), Vector3(0.4, d.h, 0.7), frame)
			_cube(st, Vector3(q * (d.w * 0.5 - 0.03), d.h * 0.5, 0.42), Vector3(0.07, d.h, 0.07), Color(d.hue, 1.0))
		_cube(st, Vector3(0, d.h + 0.2, 0.1), Vector3(d.w + 0.8, 0.4, 0.7), frame)
		_cube(st, Vector3(0, d.h - 0.03, 0.42), Vector3(d.w, 0.07, 0.07), Color(d.hue, 1.0))
		var o := Node3D.new()
		o.transform = Transform3D(Basis(Vector3.UP, d.yaw), d.pos)
		add_child(o)
		var m := MeshInstance3D.new()
		m.mesh = _end(st)
		m.material_override = prop
		m.visibility_range_end = 180.0
		o.add_child(m)
		var q := QuadMesh.new()
		q.size = Vector2(d.w, d.h)
		var v := MeshInstance3D.new()
		v.mesh = q
		var vm := ShaderMaterial.new()
		vm.shader = load("res://shaders/world/portal.gdshader")
		vm.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
		vm.set_shader_parameter("hue", Vector3(d.hue.r, d.hue.g, d.hue.b))
		v.material_override = vm
		v.position = Vector3(0, d.h * 0.5, 0.05)
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.visibility_range_end = 180.0
		o.add_child(v)

func camps(_floor := 0) -> Array:
	return []

func _show(me: Mesh, shade: bool, where: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me
	if not shade:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.add_child(mi)
	return mi

## Three rings of mountains, bluer the further away.
func _ridges(mt: Material, foot := -8.0, low_ := [Color(0.13, 0.30, 0.20), Color(0.22, 0.40, 0.48), Color(0.36, 0.52, 0.68)], high_ := [Color(0.28, 0.46, 0.22), Color(0.34, 0.52, 0.58), Color(0.62, 0.74, 0.86)]) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = 8
	fn.frequency = 0.0032
	fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	fn.fractal_octaves = 4
	for row in 3: # one ring of hills per row, bluer the further away
		var h := Shapes.lists()
		var r: float = [610.0, 790.0, 980.0][row]
		var tall: float = [54.0, 130.0, 230.0][row]
		var low: Color = low_[row]
		var hi: Color = high_[row]
		var seg := 120
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var y := maxf(0.0, fn.get_noise_2d(sin(a) * r + row * 900.0, cos(a) * r) * 0.62 + 0.40) * tall
			for k in 3:
				var u := k / 2.0
				var d := r - 46.0 * (1.0 - u)
				h[0].append(Vector3(sin(a) * d, foot + y * pow(u, 0.8), cos(a) * d))
				h[1].append(Vector3(-sin(a) * 0.75 + fn.get_noise_2d(i * 60.0, row * 50.0 + k * 40.0) * 0.9, 0.7, -cos(a) * 0.75 + fn.get_noise_2d(i * 71.0, row * 50.0 + 9.0) * 0.9).normalized())
				h[2].append(Shapes.ink(low.lerp(hi, u), Shapes.PLAIN))
				h[3].append(Vector2.ZERO)
				h[4].append(Vector2.ZERO)
		for i in seg:
			for k in 2:
				var b := i * 3 + k
				h[5].append_array(PackedInt32Array([b, b + 3, b + 1, b + 1, b + 3, b + 4]))
		_show(Shapes.mesh(h, mt), false)

## How well grass grows here, 0..1.
func turf(_x: float, _z: float) -> float:
	return 0.0

## Things that only stand there and are seen from afar. l = [transform, tint] or transforms.
func _scenery_of(me: Mesh, l: Array, far := 900.0, shade := false) -> MultiMeshInstance3D:
	var n := _many(me, l)
	n.visibility_range_end = far
	if not shade:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

## Birds that circle round a place.
func _flock(c: Color, n: int, mid: Vector3, r: float, size: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/swim.gdshader")
	m.set_shader_parameter("speed", 5.0)
	var l := []
	for i in n:
		l.append([Transform3D(Basis.from_scale(Vector3.ONE * size), mid + Vector3(0, i % 3 * 3.0, 0)), Color(i * 0.071 + 0.3 * (i % 2), (r + (i % 4) * 5.0) / size, 2.0 / size, 0.0)])
	var b := _many(load(Decor).bird(c), l, m, Color.WHITE)
	b.custom_aabb = AABB(mid - Vector3(r + 30, 20, r + 30), Vector3(r * 2 + 60, 50, r * 2 + 60))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)

## Long falls of water: [top, width, length, yaw]
func _cascades(l: Array, hue := Vector3(0.80, 0.92, 1.0)) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/world/cascade.gdshader")
	m.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	m.set_shader_parameter("hue", hue)
	for q in l:
		var c := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(q[1], q[2])
		c.mesh = qm
		c.material_override = m
		c.position = q[0] - Vector3(0, q[2] * 0.5, 0)
		c.rotation.y = q[3]
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)

func _water(p: Vector3, s: Vector2, deep: Vector3, sky: Vector3, glint := 0.5) -> MeshInstance3D:
	var w := ShaderMaterial.new()
	w.shader = load("res://shaders/world/water.gdshader")
	w.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	w.set_shader_parameter("deep", deep)
	w.set_shader_parameter("sky", sky)
	w.set_shader_parameter("glint", glint)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = s
	m.mesh = pm
	m.material_override = w
	m.position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _meadow(look: Dictionary) -> void:
	grass = Grass.new()
	add_child(grass)
	grass.start(self, load("res://assets/world/fx_noise.png"), look)

## Lava and other ground that burns.
func hurts(_p: Vector3) -> bool:
	return false
