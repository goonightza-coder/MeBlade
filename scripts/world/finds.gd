extends Node3D
## Things to find: chests that open once and stones that carry people home. What has been found is kept per map.
signal chest_opened(map_name: String, id: int, kind: int)
signal warp_lit(map_name: String, id: int)
const Base = preload("res://scripts/world/map_base.gd")
const Solids = preload("res://scripts/world/solids.gd")
## wood, silver, gold: body, trim, light
const LOOK := [[Color(0.20, 0.10, 0.05), Color(0.42, 0.30, 0.16), Color(1.0, 0.72, 0.36)], [Color(0.12, 0.17, 0.28), Color(0.62, 0.68, 0.76), Color(0.40, 0.75, 1.0)], [Color(0.32, 0.05, 0.09), Color(0.95, 0.62, 0.18), Color(1.0, 0.80, 0.30)]]
var got := {} # "map/c3" -> true
var map_name := ""
var chests: Array = [] # {pos, yaw, kind, open, lid, glow, k}
var warps: Array = [] # {pos, yaw, name, on, stone, glow}
var prop := ShaderMaterial.new()
var glow_tex: Texture2D
var _t := 0.0

func plan(map: Node3D, n: String, solids: Solids) -> void:
	clear()
	map_name = n
	for q in map.chests():
		var at: Vector3 = q[0]
		chests.append({"pos": at, "yaw": q[1], "kind": q[2], "open": got.has("%s/c%d" % [n, chests.size()]), "k": 0.0})
		solids.add(at + Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.9), q[1])
	for q in map.warps():
		warps.append({"pos": q[0], "yaw": q[1], "name": q[2], "on": got.has("%s/w%d" % [n, warps.size()])})
		solids.post(q[0], 1.0, 0.9)

func clear() -> void:
	for c in get_children():
		c.queue_free()
	chests.clear()
	warps.clear()

func build() -> void:
	prop.shader = load("res://shaders/world/prop.gdshader")
	glow_tex = load("res://assets/world/glow.png")
	var body := []
	var lid := []
	for l in LOOK:
		body.append(_chest(l))
		lid.append(_lid(l))
	for c in chests:
		var o := Node3D.new()
		o.transform = Transform3D(Basis(Vector3.UP, c.yaw), c.pos)
		add_child(o)
		_piece(o, body[c.kind], 110.0)
		c.lid = _piece(o, lid[c.kind], 110.0)
		c.lid.position = Vector3(0, 0.56, -0.40)
		c.glow = _light(o, LOOK[c.kind][2], 3.2 if c.kind < 2 else 4.6, Vector3(0, 0.9, 0), 150.0)
		c.k = 1.0 if c.open else 0.0
		c.lid.rotation.x = -1.9 * c.k
		c.glow.visible = not c.open
	var stone := _stone()
	var gem := _gem()
	for w in warps:
		var o := Node3D.new()
		o.transform = Transform3D(Basis(Vector3.UP, w.yaw), w.pos)
		add_child(o)
		_piece(o, stone, 200.0)
		w.stone = _piece(o, gem, 260.0)
		w.stone.material_override = StandardMaterial3D.new()
		w.glow = _light(o, Color.WHITE, 7.0, Vector3(0, 2.6, 0), 320.0)
		_paint(w)

func _paint(w: Dictionary) -> void:
	var c := Color(0.25, 0.75, 1.0) if w.on else Color(0.75, 0.22, 0.10)
	var m: StandardMaterial3D = w.stone.material_override
	m.albedo_color = c * 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.8 if w.on else 0.6
	w.glow.material_override.set_shader_parameter("shine", 1.0 if w.on else 0.45)
	w.glow.material_override.set_shader_parameter("hue", Vector3(c.r, c.g, c.b))

func _piece(o: Node3D, me: Mesh, far: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = me
	m.material_override = prop
	m.visibility_range_end = far
	o.add_child(m)
	return m

func _light(o: Node3D, c: Color, size: float, at: Vector3, far: float) -> MeshInstance3D:
	var m := _piece(o, QuadMesh.new(), far)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var h := ShaderMaterial.new()
	h.shader = load("res://shaders/world/halo.gdshader")
	h.set_shader_parameter("glow", glow_tex)
	h.set_shader_parameter("hue", Vector3(c.r, c.g, c.b))
	m.material_override = h
	m.scale = Vector3.ONE * size
	m.position = at
	return m

static func _chest(l: Array) -> Mesh:
	var st := Base._start()
	var a := Color(l[0], 0.0)
	var b := Color(l[1], 0.0)
	Base._cube(st, Vector3(0, 0.32, 0), Vector3(1.24, 0.50, 0.78), a)
	Base._cube(st, Vector3(0, 0.05, 0), Vector3(1.34, 0.10, 0.88), b)
	Base._cube(st, Vector3(0, 0.53, 0), Vector3(1.32, 0.09, 0.86), b)
	Base._cube(st, Vector3(0, 0.58, 0), Vector3(1.10, 0.02, 0.64), Color(l[2], 1.0))
	for x in [-0.60, 0.60]:
		for z in [-0.38, 0.38]:
			Base._cube(st, Vector3(x, 0.30, z), Vector3(0.12, 0.56, 0.12), b)
	return Base._end(st)

static func _lid(l: Array) -> Mesh:
	var st := Base._start()
	for q in 5:
		var a := PI * (q + 0.5) / 5
		var xf := Transform3D(Basis(Vector3.RIGHT, -a + PI / 2), Vector3(0, sin(a) * 0.34, 0.40 + cos(a) * 0.36))
		Base._prim(st, BoxMesh.new(), xf.scaled_local(Vector3(1.24, 0.07, 0.27)), Color(l[0], 0.0))
		for x in [-0.56, 0.0, 0.56]:
			Base._prim(st, BoxMesh.new(), xf.translated_local(Vector3(x, 0.03, 0)).scaled_local(Vector3(0.12, 0.07, 0.29)), Color(l[1], 0.0))
	for x in [-0.61, 0.61]:
		Base._cube(st, Vector3(x, 0.14, 0.40), Vector3(0.05, 0.28, 0.62), Color(l[0] * 0.8, 0.0))
	Base._cube(st, Vector3(0, 0.02, 0.82), Vector3(0.24, 0.26, 0.08), Color(l[1] * 1.2, 0.0))
	Base._cube(st, Vector3(0, 0.02, 0.87), Vector3(0.09, 0.12, 0.03), Color(l[2], 1.0))
	return Base._end(st)

static func _stone() -> Mesh:
	var st := Base._start()
	var c := CylinderMesh.new()
	c.radial_segments = 8
	c.rings = 0
	c.top_radius = 0.42
	c.bottom_radius = 0.5
	c.height = 1.0
	for q in [[0.12, 2.3, 0.24, 0.22], [0.36, 1.7, 0.24, 0.30], [0.70, 1.1, 0.44, 0.24]]:
		Base._prim(st, c, Transform3D(Basis.from_scale(Vector3(q[1], q[2], q[1])), Vector3(0, q[0], 0)), Color(q[3], q[3] * 0.98, q[3] * 1.15, 0.0))
	for i in 4:
		var a := TAU * i / 4 + PI / 4
		var xf := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.32), Vector3(sin(a) * 0.95, 1.5, cos(a) * 0.95))
		Base._prim(st, BoxMesh.new(), xf.scaled_local(Vector3(0.24, 2.6, 0.18)), Color(0.20, 0.20, 0.26, 0.0))
	return Base._end(st)

static func _gem() -> Mesh:
	var st := Base._start()
	var c := SphereMesh.new()
	c.radial_segments = 4
	c.rings = 1
	st.set_smooth_group(-1)
	Base._prim(st, c, Transform3D(Basis.from_scale(Vector3(0.72, 1.5, 0.72)), Vector3.ZERO), Color.WHITE)
	return Base._end(st)

func near_chest(p: Vector3, r := 2.6) -> int:
	for i in chests.size():
		if not chests[i].open and p.distance_to(chests[i].pos) < r:
			return i
	return -1

func near_warp(p: Vector3, r := 3.2) -> int:
	for i in warps.size():
		if p.distance_to(warps[i].pos) < r:
			return i
	return -1

## Returns the kind of chest (0 wood, 1 silver, 2 gold), or -1 when it was open already.
func open_chest(i: int) -> int:
	if i < 0 or i >= chests.size() or chests[i].open:
		return -1
	chests[i].open = true
	got["%s/c%d" % [map_name, i]] = true
	chest_opened.emit(map_name, i, chests[i].kind)
	return chests[i].kind

func light_warp(i: int) -> bool:
	if i < 0 or i >= warps.size() or warps[i].on:
		return false
	warps[i].on = true
	got["%s/w%d" % [map_name, i]] = true
	if warps[i].has("stone"):
		_paint(warps[i])
	warp_lit.emit(map_name, i)
	return true

## Where a person stands who comes out of stone i.
func out_of(i: int) -> Transform3D:
	var w: Dictionary = warps[i]
	var b := Basis(Vector3.UP, w.yaw)
	return Transform3D(b.rotated(Vector3.UP, PI), w.pos + b * Vector3(0, 0, 2.2))

func tick(dt: float) -> void:
	_t += dt
	for c in chests:
		if c.open and c.k < 1.0 and c.has("lid"):
			c.k = minf(1.0, c.k + dt * 1.6)
			c.lid.rotation.x = -1.9 * (1.0 - pow(1.0 - c.k, 3.0))
			c.glow.scale = Vector3.ONE * (3.2 + 5.0 * sin(c.k * PI))
			c.glow.visible = c.k < 1.0
	for w in warps:
		if w.has("stone"):
			w.stone.position.y = 2.6 + sin(_t * 1.4) * 0.16
			w.stone.rotation.y = _t * 0.7
