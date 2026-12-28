extends Node3D
## Skill effects, brought over from MeBlade: every skill is put together from a few drawn pieces (arcs, waves, cracks, signs, columns, clouds, rocks, crystals).
const Figs = preload("res://scripts/body/people.gd")
const More = preload("res://scripts/fx/more.gd")
const Arms = preload("res://scripts/fx/arms.gd")
const Pets = preload("res://scripts/fx/pets.gd")
const NanoFx = preload("res://scripts/fx/nano.gd")
var nano := NanoFx.new()
const Fists = preload("res://scripts/fx/fists.gd")
var fists := Fists.new()
const Swarm = preload("res://scripts/fx/swarm.gd")
var swarm := Swarm.new()
var arms := Arms.new()
var pets := Pets.new()
var more := More.new()
const GOLD := [Color(1.0, 0.74, 0.26), Color(0.92, 0.36, 0.03)]
const BLUE := [Color(0.42, 0.72, 1.0), Color(0.04, 0.16, 0.95)]
const VIOLET := [Color(0.86, 0.46, 1.0), Color(0.34, 0.03, 0.85)]
const FIRE := [Color(1.0, 0.54, 0.10), Color(0.90, 0.10, 0.01)]
const RED := [Color(1.0, 0.36, 0.12), Color(0.72, 0.01, 0.02)]
const ICE := [Color(0.72, 0.94, 1.0), Color(0.05, 0.40, 0.95)]
const BOLT := [Color(0.62, 0.80, 1.0), Color(0.22, 0.10, 1.0)]
const LIFE := [Color(0.62, 1.0, 0.45), Color(0.02, 0.55, 0.20)]
const TOXIC := [Color(0.70, 1.0, 0.20), Color(0.08, 0.42, 0.02)]
const SMOKE := Color(0.115, 0.09, 0.09)
const STONE := Color(0.30, 0.235, 0.215)
var main: Node
var live := [] # {n, t, dur, wait, on, off, keep}
var todo := [] # [seconds left, Callable]
var mats := {}
var forms := {}
var flocks := {}
var dark := 0.0 # how far the world is dimmed so that light stands out
var dark_to := 0.0
var dark_t := 0.0
var lamp := OmniLight3D.new()
var lamp_v := 0.0
var screen := ColorRect.new()
var night := MeshInstance3D.new() # a dark sheet behind the arena, so that the bright sky does not swallow the light
var screen_k := 0.0
var bound := {} # name -> [entry]: effects that stay until they are let go
var lite := false # set by the player: fewer pieces, the world stays bright
var quiet := false # while a companion's or a foe's effect is being put together
const GHOST := [Color(0.45, 1.0, 0.62), Color(0.02, 0.45, 0.22)]
const LAVA := [Color(1.0, 0.46, 0.08), Color(0.85, 0.03, 0.01)]
const CLASS_C := {"tank": BLUE, "swift": VIOLET, "mage": ICE, "great": RED, "fist": Fists.AMBER}
const FOE_C := {"guard": FIRE, "frost": ICE, "stalker": RED, "brute": FIRE, "witch": GHOST, "king": LAVA, "queen": ICE}

static func of(kind: String) -> Array:
	return FOE_C.get(kind, FIRE)


func _ready() -> void:
	more.fx = self
	arms.fx = self
	pets.fx = self
	nano.fx = self
	swarm.fx = self
	fists.fx = self
	lamp.omni_range = 10.0
	lamp.light_energy = 0.0
	lamp.visible = false
	add_child(lamp)
	var q := QuadMesh.new()
	q.size = Vector2(70, 50)
	night.mesh = q
	var nm := StandardMaterial3D.new()
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nm.albedo_color = Color(0.02, 0.012, 0.05, 0.0)
	nm.render_priority = -20
	nm.disable_fog = true
	nm.disable_receive_shadows = true
	night.material_override = nm
	night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night.visible = false
	add_child(night)
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fx/screen.gdshader")
	screen.material = m
	screen.visible = false
	cl.add_child(screen)

# ---------------------------------------------------------------- shapes, each made once
func _mat(s: String) -> ShaderMaterial:
	if not mats.has(s):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fx/%s.gdshader" % s)
		m.set_shader_parameter("noise", load("res://assets/fx/noise.png"))
		if s == "crack":
			m.set_shader_parameter("crack", load("res://assets/fx/crack.png"))
		if s in ["crack", "sigil"]:
			m.render_priority = -2
		elif s == "shock":
			m.render_priority = -1
		mats[s] = m
	return mats[s]

func _form(k: String) -> Mesh:
	if forms.has(k):
		return forms[k]
	var m: Mesh
	match k:
		"floor":
			m = PlaneMesh.new()
			m.size = Vector2(2, 2)
		"card":
			m = QuadMesh.new()
			m.size = Vector2(2, 2)
		"strip": m = _grid(40, 6)
		"line": m = _grid(24, 1)
		"tube": m = _tube()
		"ball": m = _ball(3, false)
		"rock": m = _ball(1, true)
		"spike": m = _spike()
	forms[k] = m
	return m

func _grid(n: int, k: int) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in k + 1:
		for i in n + 1:
			s.set_uv(Vector2(float(i) / n, float(j) / k))
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(float(i) / n, float(j) / k, 0))
	for j in k:
		for i in n:
			var a := j * (n + 1) + i
			for q in [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]:
				s.add_index(q)
	return s.commit()

func _tube() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for j in 7:
		for i in n + 1:
			var a := TAU * i / n
			s.set_uv(Vector2(float(i) / n, 1.0 - j / 6.0))
			s.set_normal(Vector3(sin(a), 0, cos(a)))
			s.add_vertex(Vector3(sin(a), j / 6.0, cos(a)))
	for j in 6:
		for i in n:
			var a := j * (n + 1) + i
			for q in [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]:
				s.add_index(q)
	return s.commit()

func _ball(depth: int, rough: bool) -> ArrayMesh:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var v := []
	for q in [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]]:
		v.append(Vector3(q[0], q[1], q[2]).normalized())
	var f := []
	for q in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		f.append([v[q[0]], v[q[1]], v[q[2]]])
	for d in depth:
		var o := []
		for q in f:
			var a: Vector3 = (q[0] + q[1]).normalized()
			var b: Vector3 = (q[1] + q[2]).normalized()
			var c: Vector3 = (q[2] + q[0]).normalized()
			o.append_array([[q[0], a, c], [a, q[1], b], [c, b, q[2]], [a, b, c]])
		f = o
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var W := [Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)]
	for q in f:
		var p := []
		for w in q:
			p.append(w * (0.75 + 0.5 * fposmod(sin(w.x * 12.9 + w.y * 78.2 + w.z * 37.7) * 437.5, 1.0)) * Vector3(1.0, 0.8, 1.2) if rough else w)
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for i in 3:
			s.set_normal(n if rough else q[i])
			s.set_uv(W[i] if not rough else Vector2(p[i].x + p[i].y, p[i].z - p[i].y) * 0.5)
			s.set_uv2(Vector2(0, q[i].y * 0.5 + 0.5))
			s.add_vertex(p[i])
	return s.commit()

func _spike() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(r: float, y: float, o: float) -> Array:
		var a := []
		for i in 6:
			a.append(Vector3(cos(TAU * i / 6 + o) * r * (0.85 + 0.3 * ((i * 7) % 3) / 2.0), y + 0.03 * ((i * 5) % 3), sin(TAU * i / 6 + o) * r))
		return a
	var A: Array = ring.call(0.15, -0.05, 0.0)
	var B: Array = ring.call(0.125, 0.55, 0.1)
	var top := Vector3(0.02, 1.0, 0.01)
	for i in 6:
		var j := (i + 1) % 6
		for q in [[A[i], A[j], B[j]], [A[i], B[j], B[i]], [B[i], B[j], top]]:
			var n: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
			if n.dot(q[0] + q[1] + q[2] - Vector3(0, q[0].y + q[1].y + q[2].y, 0)) < 0.0:
				q = [q[0], q[2], q[1]]
				n = -n
			for w in [q[0], q[2], q[1]]:
				s.set_normal(n)
				s.set_uv(Vector2((w.x + w.z) * 1.6, w.y))
				s.add_vertex(w)
	return s.commit()

## Many copies with a way to fly each: up, ring, ball, cone (forward), in. Three throws of the dice are kept of every kind.
func _flock(form: String, way: String, n: int) -> MultiMesh:
	var k := "%s/%s/%d/%d" % [form, way, n, randi() % 3]
	if flocks.has(k):
		return flocks[k]
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = _form(form)
	m.instance_count = n
	for i in n:
		var a := TAU * (i + randf()) / n
		var u := randf()
		var v := Vector3.ZERO
		var xf := Transform3D()
		var rd := randf()
		match way:
			"ring": v = Vector3(cos(a), 0.05 + 0.20 * u, sin(a)) * randf_range(0.75, 1.0)
			"up": v = Vector3(cos(a) * 0.35, 0.5 + 0.7 * u, sin(a) * 0.35)
			"ball": v = Vector3(cos(a) * sqrt(1.0 - u * u), u * 1.0 + 0.1, sin(a) * sqrt(1.0 - u * u)) * randf_range(0.5, 1.0)
			"star": v = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
			"cone": v = Vector3(randf_range(-0.55, 0.55), randf_range(-0.1, 0.45), -randf_range(0.5, 1.0))
			"dirt": v = Vector3(cos(a) * randf_range(0.25, 0.7), randf_range(0.7, 1.15), sin(a) * randf_range(0.25, 0.7))
			"crown": # crystals leaning outwards, small ones round big ones
				var r := 0.18 + 0.82 * sqrt(float(i) / n)
				a = i * 2.39996
				var h := lerpf(1.25, 0.35, r) * randf_range(0.8, 1.25)
				var b := Basis(Vector3(sin(a), 0, -cos(a)).normalized(), -0.62 * r) * Basis(Vector3.UP, randf() * 6.0)
				xf = Transform3D(b * Basis.from_scale(Vector3(0.95 + h * 0.5, h, 0.95 + h * 0.5)), Vector3(cos(a) * r, 0, sin(a) * r))
				v = Vector3(r * 0.10, 0, 0)
			"row": # teeth in a line along -z
				var z := float(i) / (n - 1)
				var b := Basis(Vector3(1, 0, 0), -0.35) * Basis(Vector3(0, 0, 1), randf_range(-0.5, 0.5)) * Basis(Vector3.UP, randf() * 6.0)
				var h := lerpf(0.55, 1.35, z) * randf_range(0.7, 1.15)
				xf = Transform3D(b * Basis.from_scale(Vector3(1.1 + h * 0.4, h, 1.1 + h * 0.4)), Vector3(randf_range(-0.10, 0.10), 0, -z))
				v = Vector3(z * 0.16, 0, 0)
			"wall": # teeth in a ring
				var b := Basis(Vector3(sin(a), 0, -cos(a)).normalized(), -0.42) * Basis(Vector3.UP, randf() * 6.0)
				var h := randf_range(0.6, 1.2)
				xf = Transform3D(b * Basis.from_scale(Vector3(1.2, h, 1.2)), Vector3(cos(a), 0, sin(a)))
				v = Vector3(0.02 + 0.06 * u, 0, 0)
		m.set_instance_transform(i, xf)
		m.set_instance_custom_data(i, Color(v.x, v.y, v.z, rd))
	flocks[k] = m
	return m

# ---------------------------------------------------------------- putting pieces into the world
func _add(n: GeometryInstance3D, s: String, xf: Transform3D, c: Array, dur: float, p: Vector4, wait: float) -> Dictionary:
	n.material_override = _mat(s)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	n.transform = xf
	n.visible = false
	add_child(n)
	n.set_instance_shader_parameter("c1", c[0])
	n.set_instance_shader_parameter("c2", c[1])
	n.set_instance_shader_parameter("p", p)
	n.set_instance_shader_parameter("seed", randf())
	n.set_instance_shader_parameter("t", 0.0)
	var e := {"n": n, "t": 0.0, "dur": dur, "wait": wait, "on": null, "off": xf, "keep": false, "v": Vector3.ZERO, "grow": 0.0, "turn": 0.0, "cut": 0.0}
	live.append(e)
	return e

func put(form: String, s: String, xf: Transform3D, c: Array, dur: float, p := Vector4.ONE, wait := 0.0) -> Dictionary:
	var n := MeshInstance3D.new()
	n.mesh = _form(form)
	return _add(n, s, xf, c, dur, p, wait)

func many(form: String, s: String, way: String, n: int, xf: Transform3D, c: Array, dur: float, p: Vector4, wait := 0.0) -> Dictionary:
	var m := MultiMeshInstance3D.new()
	m.multimesh = _flock(form, way, maxi(3, int(n * (0.45 if lite else (0.6 if quiet else 1.0)))) if form != "spike" else n)
	return _add(m, s, xf, c, dur, p, wait)

static func T(at: Vector3, yaw := 0.0, s := 1.0, tilt := Vector3.ZERO) -> Transform3D:
	return Transform3D((Basis(Vector3.UP, yaw) * Basis.from_euler(tilt)) * Basis.from_scale(Vector3.ONE * s), at)

func shock(at: Vector3, r: float, c: Array, dur := 0.55, thick := 0.22, wait := 0.0) -> void:
	put("floor", "shock", T(at + Vector3(0, 0.05, 0), 0.0, r), c, dur, Vector4(thick, 1, 0, 0), wait)

func crack(at: Vector3, r: float, c: Array, dur := 2.2, wait := 0.0) -> void:
	put("floor", "crack", T(at + Vector3(0, 0.03, 0), 0.0, r), c, dur, Vector4(1, 0, 0, 0), wait)

func sigil(at: Vector3, r: float, c: Array, dur := 1.6, points := 5.0, wait := 0.0) -> Dictionary:
	return put("floor", "sigil", T(at + Vector3(0, 0.045, 0), 0.0, r), c, dur, Vector4(points, 0, 0, 0), wait)

func beam(at: Vector3, r: float, h: float, c: Array, dur := 0.8, fire := 0.0, wait := 0.0) -> void:
	put("tube", "beam", Transform3D(Basis().scaled(Vector3(r, h, r)), at), c, dur, Vector4(3, 1.6, fire, 0), wait)

func flash(at: Vector3, s: float, c: Array, dur := 0.3, rays := 7.0, wait := 0.0) -> void:
	put("card", "flash", T(at, 0.0, s), c, dur, Vector4(rays, 1.0, 0, 0), wait)

func arc(at: Vector3, yaw: float, r: float, c: Array, dur := 0.42, span := 4.2, tilt := Vector3.ZERO, thick := 0.42, wait := 0.0, flip := false) -> Dictionary:
	var xf := T(at, yaw, 1.0, tilt)
	if flip:
		xf.basis = xf.basis * Basis.from_scale(Vector3(-1, 1, 1))
	return put("strip", "arc", xf, c, dur, Vector4(r * (1.0 - thick), r, span, 0.0), wait)

func fire(at: Vector3, way: String, n: int, far: float, size: float, dur := 0.9, c := FIRE, lift := 0.8, wait := 0.0) -> void:
	many("card", "puff", way, n, T(at), [c[0], SMOKE], dur, Vector4(far, size, lift, 0), wait)

func smoke(at: Vector3, way: String, n: int, far: float, size: float, col := Color(0.55, 0.42, 0.38), dur := 1.0, wait := 0.0) -> void:
	many("card", "puff", way, n, T(at), [col, col], dur, Vector4(far, size, 0.35, 1), wait)

func sparks(at: Vector3, way: String, n: int, far: float, c: Array, dur := 0.7, len := 0.5, yaw := 0.0, wait := 0.0) -> void:
	many("line", "spark", way, n, T(at, yaw), c, dur, Vector4(far, len, 1.6, 0.075), wait)

func rocks(at: Vector3, n: int, speed: float, size: float, glow: Color, g := 1.0, dur := 1.5, wait := 0.0) -> void:
	many("rock", "rock", "dirt", n, T(at), [glow, STONE], dur, Vector4(speed, size, dur, g), wait)

func bolt(a: Vector3, b: Vector3, w: float, c: Array, dur := 0.4, wait := 0.0) -> void:
	put("line", "bolt", T(a), c, dur, Vector4(b.x - a.x, b.y - a.y, b.z - a.z, w), wait)

func streak(a: Vector3, b: Vector3, w: float, c: Array, dur := 0.4, wait := 0.0) -> void:
	var d := b - a
	if d.length() > 0.01:
		var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
		put("line", "streak", Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(1, 1, d.length())), a), c, dur, Vector4(0, w, 0, 0), wait)

## Between the eye and the player: nothing tall may stand there.
func in_face(q: Vector3, o: Vector3) -> bool:
	var c: Vector3 = main.eye.global_position
	return Vector2(q.x - c.x, q.z - c.z).length() < Vector2(o.x - c.x, o.z - c.z).length() - 0.4

func dim(k: float, secs: float) -> void:
	if quiet or lite:
		return
	dark_to = maxf(dark_to, k)
	dark_t = maxf(dark_t, secs)

func light(at: Vector3, c: Color, e: float) -> void:
	lamp.position = at
	lamp.light_color = c
	lamp_v = maxf(lamp_v, minf(e, 5.0 + e * 0.25)) # a bright floor must not turn white

func rush(c: Color, k: float, at := Vector3.INF) -> void:
	if quiet or lite:
		return
	screen.material.set_shader_parameter("col", c)
	var z := screen.get_viewport_rect().size
	screen.material.set_shader_parameter("asp", z.x / z.y)
	screen.material.set_shader_parameter("at", main.eye.unproject_position(at) / z if at != Vector3.INF and not main.eye.is_position_behind(at) else Vector2(0.5, 0.5))
	screen_k = maxf(screen_k, k)

func later(s: float, f: Callable) -> void:
	todo.append([s, f, quiet])

## The body as it stands right now, made of light, fading.
var _age := 0.0 # seconds of the game, not of the clock
var _ghosts := [] # when each of the last ones is gone

## A figure that nobody sees, on the same bones, with a coarser mesh: what a ghost is taken from. A piece without coarser steps is taken as it is.
var _thin := {} # mesh -> the coarser one
func _shade(m: MeshInstance3D) -> MeshInstance3D:
	if not _thin.has(m.mesh):
		var o := ArrayMesh.new()
		var raw = m.mesh.get("_surfaces")
		var less := false
		for i in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(i)
			var wide: int = 4 if a[Mesh.ARRAY_VERTEX].size() > 65535 else 2
			var lods: Array = (raw[i].get("lods", []) if raw is Array else []).filter(func(d): return d is PackedByteArray)
			if not lods.is_empty():
				var ix := PackedInt32Array()
				ix.resize(lods[0].size() / wide)
				for k in ix.size(): ix[k] = lods[0].decode_u16(k * 2) if wide == 2 else lods[0].decode_u32(k * 4)
				a[Mesh.ARRAY_INDEX] = ix
				less = true
			o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_thin[m.mesh] = o if less else m.mesh
	if _thin[m.mesh] == m.mesh: return m
	var s = m.get_meta("shade") if m.has_meta("shade") else null
	if s == null or not is_instance_valid(s):
		s = MeshInstance3D.new()
		s.visible = false
		s.layers = 3
		m.add_sibling(s)
		s.skin = m.skin
		s.skeleton = m.skeleton
		m.set_meta("shade", s)
	s.mesh = _thin[m.mesh]
	return s

func ghost(r: Node3D, c: Array, dur := 0.45, k := 1.0) -> void:
	var now := int(_age * 1000.0)
	_ghosts = _ghosts.filter(func(t): return t > now)
	if _ghosts.size() >= (1 if quiet else 2 if r.has_meta("nano") else 3): # each one costs as much as a whole person
		return
	_ghosts.append(now + int(dur * 1000.0))
	for m in Figs.parts(r).slice(0, 2) if not r.has_meta("nano") else [r.get_meta("nano").mi]: # body and hair are enough, of a machine its plates
		var n := MeshInstance3D.new()
		var xf: Transform3D = m.global_transform
		if m.skin:
			n.mesh = _shade(m).bake_mesh_from_current_skeleton_pose()
		else:
			n.mesh = m.mesh
		_add(n, "soul", xf, c, dur, Vector4(k, 0, 0, 0), 0.0)

## An effect that follows someone until it is let go.
func hold(name: String, on: Node3D, make: Callable) -> void:
	if bound.has(name):
		return
	var o: Array = make.call()
	for e in o:
		e.keep = true
		e.on = on
	bound[name] = o

func drop(name: String) -> void:
	if bound.has(name):
		for e in bound[name]:
			e.keep = false
			e.t = maxf(e.t, e.dur * 0.72)
		bound.erase(name)

## Everything that follows this figure lets go: it is about to be taken away.
func lose(r: Node3D) -> void:
	for n in bound.keys():
		if not bound[n].is_empty() and bound[n][0].on == r:
			drop(n)

func clear() -> void:
	more.clear()
	swarm.clear()
	for e in live:
		e.n.queue_free()
	live.clear()
	todo.clear()
	bound.clear()
	dark = 0.0
	dark_to = 0.0
	dark_t = 0.0
	screen_k = 0.0
	lamp_v = 0.0

func tick(dt: float) -> void:
	_age += dt
	more.tick(dt)
	swarm.tick(dt)
	if dt > 0.0:
		for c in get_children():
			if c is MeshInstance3D and c.has_meta("spin"):
				c.rotate_y(c.get_meta("spin") * dt)
	for q in todo.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			todo.erase(q)
			quiet = q[2]
			q[1].call()
			quiet = false
	var i := live.size() - 1
	while i >= 0:
		var e: Dictionary = live[i]
		i -= 1
		if e.wait > 0.0:
			e.wait -= dt
			continue
		e.t += dt
		var n: GeometryInstance3D = e.n
		var u: float = e.t / e.dur
		if e.keep:
			u = minf(u, 0.5)
			e.t = minf(e.t, e.dur * 0.5)
		if u >= 1.0 or (e.cut > 0.0 and e.t > e.cut):
			n.queue_free()
			live.remove_at(i + 1)
			continue
		if e.on != null and is_instance_valid(e.on):
			if e.turn != 0.0:
				e.off.basis = e.off.basis * Basis(Vector3.UP, e.turn * dt)
			n.transform = Transform3D(e.off.basis, e.on.global_position + e.off.origin)
		elif e.v != Vector3.ZERO:
			n.position += e.v * dt
		if e.grow != 0.0:
			n.scale = e.off.basis.get_scale() * (1.0 + e.grow * e.t)
		if e.turn != 0.0:
			n.rotate_object_local(Vector3.UP, e.turn * dt)
		n.visible = true
		n.set_instance_shader_parameter("t", u if not e.get("still", false) else (-1.0 if u < 0.7 or e.keep else lerpf(0.45, 1.0, (u - 0.7) / 0.3)))
	# the world steps back for a moment
	dark_t -= dt
	if dark_t <= 0.0:
		dark_to = 0.0
	dark = lerpf(dark, dark_to, 1.0 - exp(-dt * (16.0 if dark_to > dark else 5.0)))
	night.visible = dark > 0.02
	night.material_override.albedo_color.a = 0.62 * dark
	var ct: Transform3D = main.eye.global_transform
	night.global_transform = Transform3D(ct.basis.orthonormalized(), ct.origin - ct.basis.z.normalized() * 14.5)
	lamp_v = maxf(0.0, lamp_v - dt * maxf(lamp_v * 4.5, 3.0))
	lamp.light_energy = lamp_v
	lamp.visible = lamp_v > 0.05
	screen_k = maxf(0.0, screen_k - dt * 2.6)
	screen.visible = screen_k > 0.01
	screen.material.set_shader_parameter("k", minf(screen_k, 1.0))

## What flies: a ball of fire or light, blades, a disc, a wave of the sword.
func shot(id: String, k: float, col := ICE) -> Node3D:
	var own := arms.shot(id) if not id.begins_with("sv_") else pets.shot(id)
	if own == null: own = swarm.shot(id)
	if own == null: own = nano.shot(id)
	if own: return own
	if id == "g_ghost":
		var o := Node3D.new()
		add_child(o)
		var m := MeshInstance3D.new()
		m.mesh = load("res://assets/gods/w_souling.res")
		m.material_override = _mat("soul")
		m.layers = 3
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.scale = Vector3.ONE * 1.3
		for q in [["c1", LIFE[0]], ["c2", LIFE[1]], ["p", Vector4(1.8, 0, 0, 0)], ["t", 0.0]]:
			m.set_instance_shader_parameter(q[0], q[1])
		o.add_child(m)
		return o
	var o := Node3D.new()
	add_child(o)
	var part := func(form: String, s: String, xf: Transform3D, c: Array, p: Vector4, t := 0.25) -> MeshInstance3D:
		var n := MeshInstance3D.new()
		n.mesh = _form(form)
		n.material_override = _mat(s)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
		n.transform = xf
		for q in [["c1", c[0]], ["c2", c[1]], ["p", p], ["seed", randf()], ["t", t]]:
			n.set_instance_shader_parameter(q[0], q[1])
		o.add_child(n)
		return n
	var tail := func(L: float, w: float, c: Array) -> void:
		part.call("line", "streak", Transform3D(Basis.from_scale(Vector3(1, 1, L)), Vector3(0, 0, L)), c, Vector4(1, w, 0, 0))
	match id:
		"fire":
			part.call("card", "orb", T(Vector3.ZERO, 0, 0.72), FIRE, Vector4(3, 1, 0, 0))
			tail.call(2.6, 1.2, FIRE)
		"nova":
			part.call("card", "orb", T(Vector3.ZERO, 0, 0.40 + 0.55 * k), BLUE, Vector4(3, 0, 0, 0))
			tail.call(1.2 + 2.2 * k, 0.5 + 0.7 * k, BLUE)
			part.call("ball", "dome", T(Vector3.ZERO, 0, 0.45 + 0.6 * k), ICE, Vector4(0.8, 0.8, 0, 0))
		"orb", "shard":
			var z := 0.34 if id == "orb" else 0.20
			part.call("card", "orb", T(Vector3.ZERO, 0, z), ICE, Vector4(2, 0, 0, 0))
			tail.call(1.3 if id == "orb" else 0.8, z * 1.1, ICE)
		"knives":
			for x in [-0.10, 0.10]:
				var m := MeshInstance3D.new()
				m.mesh = load("res://assets/arms/w_dagger_l.res")
				m.material_override = _mat("soul")
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3.ONE * 2.0), Vector3(x, x * 0.6, 0.5))
				for q in [["c1", VIOLET[0]], ["c2", VIOLET[1]], ["p", Vector4(2.4, 0, 0, 0)], ["t", 0.0]]:
					m.set_instance_shader_parameter(q[0], q[1])
				o.add_child(m)
			tail.call(3.2, 0.75, VIOLET)
		"foe":
			part.call("card", "orb", T(Vector3.ZERO, 0, 0.46), col, Vector4(3, 0, 0, 0))
			tail.call(1.9, 0.6, col)
		"disk":
			var a: MeshInstance3D = part.call("strip", "arc", Transform3D(), GOLD, Vector4(0.14, 1.20, 6.2, 0), -1.0)
			var b: MeshInstance3D = part.call("strip", "arc", Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.03, 0)), BLUE, Vector4(0.36, 0.92, 5.0, 0), -1.0)
			a.set_meta("spin", 24.0)
			b.set_meta("spin", -17.0)
			part.call("card", "orb", T(Vector3.ZERO, 0, 0.30), GOLD, Vector4(2, 0, 0, 0))
			tail.call(2.6, 1.1, GOLD)
		"wave", "sunwave":
			var c: Array = FIRE if id == "wave" else GOLD
			var z := 1.0 if id == "wave" else 0.7
			part.call("strip", "arc", Transform3D(Basis(Vector3(0, 0, 1), 0.35) * Basis.from_scale(Vector3(z, 1, z)), Vector3(0, 1.15, 1.1 * z)), c, Vector4(0.95, 2.1, 2.9, 0), -1.0)
			part.call("strip", "arc", Transform3D(Basis(Vector3(0, 0, 1), 1.25) * Basis.from_scale(Vector3(z, 1, z)), Vector3(0, 1.15, 1.2 * z)), c, Vector4(1.1, 1.9, 2.6, 0), -1.0)
			tail.call(2.8, 0.8, c)
	return o

## Leaves something behind on the way.
func trace(id: String, at: Vector3, was: Vector3) -> void:
	if id.begins_with("n_") or id.begins_with("ng_") or id.begins_with("nd_"):
		nano.trace(id, at, was)
		return
	if id.begins_with("sv_"):
		pets.trace(id, at, was)
		return
	if Swarm.FLY.has(id):
		if was.distance_to(at) < 3.0: streak(at, was, 0.34, Swarm.OF[id], 0.4)
		return
	if Arms.FLY.has(id):
		if was.distance_to(at) < 3.0: streak(at, was, 0.30, Arms.OF[id], 0.35)
		return
	var c: Array = {"fire": FIRE, "wave": FIRE, "sunwave": GOLD, "disk": GOLD, "knives": VIOLET, "nova": BLUE}.get(id, ICE)
	var w: float = {"fire": 1.0, "wave": 0.5, "sunwave": 0.5, "disk": 1.0, "knives": 0.65, "nova": 0.8, "shard": 0.14}.get(id, 0.28)
	var hi := Vector3(0, 1.15 if id in ["wave", "sunwave"] else 0.0, 0)
	if was.distance_to(at) < 3.0:
		streak(at + hi, was + (was - at) * 0.4 + hi, w, c, 0.42)
	match id:
		"fire":
			fire(at, "star", 4, 0.35, 0.65, 0.5, FIRE, 0.5)
		"wave":
			crack(Vector3(at.x, at.y, at.z), 0.95, FIRE, 1.3)
			fire(Vector3(at.x, at.y + 0.2, at.z), "up", 4, 1.0, 0.6, 0.6, FIRE, 0.6)
		"nova":
			sparks(at, "star", 5, 0.9, BLUE, 0.4, 0.2)

## Every ordinary cut: a coloured arc along the swipe.
func cut(r: Node3D, yaw: float, v: Vector2, cls: String, big: bool) -> void:
	var c: Array = CLASS_C[cls]
	var flip := v.x < 0.0
	var roll := atan2(-v.y, -v.x) if flip else atan2(v.y, v.x)
	var R: float = {"tank": 2.0, "swift": 1.8, "great": 2.7}.get(cls, 1.8)
	arc(r.global_position + Vector3(0, 1.2, 0), yaw, R * (1.1 if big else 1.0), c, 0.34 if cls == "great" else 0.26, 2.9, Vector3(0, 0, roll), 0.34, 0.0, flip)

## A blow by a foe: its colour, red-hot when it cannot be parried.
func foe_cut(r: Node3D, yaw: float, name_: String, v: Vector2, c: Array, reach: float) -> void:
	var z: float = r.scale.x
	var o := r.global_position + Vector3(0, 1.15 * z, 0)
	if v == Vector2.ZERO:
		if name_ == "slam":
			return
		var f := -r.global_basis.z.normalized()
		streak(o - f * 0.4, o + f * (reach + 0.4), 1.1 * z, RED, 0.42)
		flash(o + f * reach * 0.6, 1.1 * z, RED, 0.25)
		sparks(o + f * 0.6, "cone", 14, 2.6, RED, 0.45, 0.5, yaw)
		return
	var flip := v.x < 0.0
	arc(o, yaw, reach * 0.86, c, 0.32, 2.7, Vector3(0, 0, atan2(-v.y, -v.x) if flip else atan2(v.y, v.x)), 0.34, 0.0, flip)

## Shows that something heavy is coming.
func warn(r: Node3D, a: Dictionary, c: Array, secs: float) -> void:
	var z: float = r.scale.x
	if a.has("around"):
		sigil(r.global_position, 1.7 * z, RED, secs + 0.2, 3.0)
	elif a.has("shot"):
		sigil(r.global_position, 1.15 * z, c, secs + 0.2, 6.0)
		later(secs * 0.35, func():
			if is_instance_valid(r) and r.visible:
				flash(r.tip, 0.9 * z, c, secs * 0.6, 5.0))
	else:
		later(secs * 0.4, func():
			if is_instance_valid(r) and r.visible:
				flash(r.tip, 0.8 * z, RED, 0.35, 4.0))

func slam(at: Vector3, rad: float, c: Array, big: bool) -> void:
	crack(at, rad, c, 2.4)
	shock(at, rad * 1.15, c, 0.6, 0.25)
	flash(at + Vector3(0, 0.7, 0), rad * 0.7, c, 0.35, 8.0)
	rocks(at, 26 if big else 14, 6.0 if big else 4.6, 0.19 if big else 0.13, c[0], 1.3, 1.5)
	smoke(at, "ring", 14, rad * 0.8, 1.5, Color(0.36, 0.28, 0.26) if c != ICE else Color(0.55, 0.68, 0.80), 1.2)
	if big and c == ICE:
		many("spike", "spike", "wall", 18, Transform3D(Basis.from_scale(Vector3(rad * 0.72, 1.0, rad * 0.72)), at), c, 1.5, Vector4(1.2, 0, 0, 0))
	elif big:
		fire(at, "ring", 18, rad * 0.95, 1.3, 1.0, c, 1.3)
		for i in 7:
			var a := TAU * i / 7.0 + 0.3
			var q := at + Vector3(sin(a), 0, cos(a)) * rad * 0.7
			if not in_face(q, main.me.global_position):
				beam(q, 0.45, 2.8, c, 0.8, 1.0, 0.04 * i)
	light(at + Vector3(0, 1.6, 0), c[0], 13.0)

## The second half of a lord's life begins.
func rage(r: Node3D, c: Array) -> void:
	var o := r.global_position
	dim(0.75, 1.5)
	sigil(o, 4.6, c, 2.2, 7.0)
	for i in 4:
		shock(o, 5.5, c, 0.9, 0.2, 0.22 * i)
	beam(o, 1.7, 8.0, c, 1.5, 1.0 if c != ICE else 0.0, 0.1)
	crack(o, 4.2, c, 3.0)
	rocks(o, 34, 7.0, 0.2, c[0], 1.4, 1.9)
	sparks(o + Vector3(0, 1.6, 0), "ball", 40, 5.0, c, 1.1, 0.8, 0.0, 0.1)
	rush(c[0], 1.0, o + Vector3(0, 1.6, 0))
	light(o + Vector3(0, 2.4, 0.6), c[0], 18.0)

## What is left when one falls: the light goes out of it.
func fall(r: Node3D, c: Array, last := false) -> void:
	var z: float = r.scale.x
	var o := r.global_position
	var m := o + Vector3(0, 1.2 * z, 0)
	ghost(r, c, 0.9, 1.3)
	flash(m, 3.0 * z, c, 0.4, 8.0)
	shock(o, 3.0 * z, c, 0.7)
	sparks(m, "ball", 30, 3.4 * z, c, 1.0, 0.6)
	sparks(o, "up", 24, 4.0, c, 1.5, 0.5, 0.0, 0.25)
	if last:
		beam(o, 1.0 * z, 8.0, GOLD, 1.3, 0.0, 0.15)
		sigil(o, 2.6 * z, GOLD, 2.0, 8.0, 0.1)

## Puts one of every piece in front of the camera for a moment, so nothing has to be prepared in the middle of a fight.
func warm() -> void:
	var t: Transform3D = main.eye.global_transform
	var at := t.origin - t.basis.z * 3.0
	for q in [["floor", "shock"], ["floor", "crack"], ["floor", "sigil"], ["tube", "beam"], ["tube", "aura"], ["card", "flash"], ["card", "orb"], ["strip", "arc"], ["line", "bolt"], ["line", "streak"], ["ball", "dome"], ["ball", "soul"]]:
		put(q[0], q[1], T(at, 0.0, 0.02), GOLD, 0.6, Vector4.ONE * 0.5)
	for q in [["card", "puff", "ring"], ["line", "spark", "ball"], ["rock", "rock", "dirt"], ["spike", "spike", "crown"]]:
		many(q[0], q[1], q[2], 6, T(at, 0.0, 0.02), GOLD, 0.6, Vector4.ONE * 0.05)

## Steel on steel, a blow on the shield.
func clash(at: Vector3, c: Array, s: float) -> void:
	flash(at, 1.5 * s, c, 0.26, 6.0)
	sparks(at, "star", 18, 2.0 * s, c, 0.45, 0.45)

## What lasts as long as the spell does.
func keep(h, r: Node3D) -> void:
	more.auras(h, r)
	arms.aura(h, r)
	swarm.keep(h, r)
	var up := Vector3(0, 1.05, 0)
	var k := str(h.id)
	var want := {"aegis": h.has("aegis"), "rage": h.has("rage"), "poison": h.has("poison")}
	for n in want:
		if not want[n]:
			drop(n + k)
			continue
		hold(n + k, r, func():
			match n:
				"aegis":
					var c: Array = GOLD if h.cls == "tank" else ICE
					if h.nano != "": c = NanoFx.Nano.NANO[h.nano].col
					return [put("ball", "dome", Transform3D(Basis.from_scale(Vector3.ONE * 1.32), up), c, 1.6, Vector4(0.85, 0.75, 0, 0)), put("floor", "sigil", T(Vector3(0, 0.05, 0), 0, 1.45), c, 1.6, Vector4(6, 1, 0, 0))]
				"rage":
					return [put("tube", "aura", Transform3D(Basis.from_scale(Vector3(0.74, 2.7, 0.74)), Vector3.ZERO), RED, 1.0, Vector4(0.85, 0, 0, 0)), put("floor", "sigil", T(Vector3(0, 0.05, 0), 0, 1.2), RED, 1.0, Vector4(3, 1, 0, 0))]
			return [put("tube", "aura", Transform3D(Basis.from_scale(Vector3(0.62, 1.7, 0.62)), Vector3.ZERO), TOXIC, 1.0, Vector4(0.6, 0, 0, 0))])

# ---------------------------------------------------------------- the skills
static func ahead(r: Node3D, d: float, y := 0.0) -> Vector3:
	return r.global_position - r.global_basis.z.normalized() * d + Vector3(0, y, 0)

## When the key is pressed.
func cast(id: String, r: Node3D, yaw: float, at: Vector3) -> void:
	if id.begins_with("sv_"):
		pets.cast(id, r, yaw, at)
		return
	if nano.cast(id, r, yaw, at) or fists.cast(id, r, yaw, at): return
	if swarm.cast(id, r, yaw, at) or arms.cast(id, r, yaw, at) or more.cast(id, r, yaw, at):
		return
	var o := r.global_position
	var up := Vector3(0, 1.1, 0)
	match id:
		"bash":
			flash(ahead(r, 0.6, 1.2), 1.0, GOLD, 0.22)
			sigil(ahead(r, 0.2), 1.3, GOLD, 0.6, 4.0)
		"charge":
			dim(0.45, 0.5)
			smoke(o, "ring", 12, 1.6, 0.9)
			shock(o, 1.8, BLUE, 0.4)
			hold("charge", r, func():
				return [put("tube", "beam", Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.95, 2.6, 0.95)), Vector3(0, 1.05, 0) + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.0), BLUE, 0.7, Vector4(4, 2.2, 0, 0)),
					put("floor", "shock", T(Vector3(0, 0.06, 0), 0, 1.5), GOLD, 0.7, Vector4(0.3, 1, 0, 0))])
			for i in 5:
				later(0.05 + i * 0.05, func(): ghost(r, BLUE, 0.40, 0.8))
		"disk":
			dim(0.5, 0.8)
			sigil(o, 1.6, GOLD, 0.8, 4.0)
			arc(o + up, yaw, 2.3, GOLD, 0.45, 4.6, Vector3(0.1, 0, 0.25))
			sparks(o + up, "star", 12, 1.6, GOLD, 0.4, 0.4)
		"quake":
			dim(0.55, 0.75)
			sigil(o, 2.6, GOLD, 0.8, 4.0)
			beam(o, 0.7, 3.4, GOLD, 0.5)
			sparks(o, "up", 16, 3.0, GOLD, 0.6, 0.5)
		"wall":
			dim(0.45, 0.8)
			sigil(o, 4.2, GOLD, 2.6, 6.0)
			shock(o, 4.6, GOLD, 0.7)
			beam(o, 1.3, 4.0, GOLD, 0.9)
			for i in 8:
				var a := TAU * i / 8
				beam(o + Vector3(sin(a), 0, cos(a)) * 3.6, 0.16, 3.2, GOLD, 1.1, 0.0, 0.05 * i)
			light(o + Vector3(0, 2, 0), GOLD[0], 9.0)
		"heal":
			dim(0.45, 0.9)
			sigil(o, 3.6, LIFE, 2.2, 6.0)
			shock(o, 4.0, LIFE, 0.8, 0.3)
			beam(o, 1.0, 4.6, LIFE, 1.3)
			for i in 3:
				var e := arc(o + Vector3(0, 0.4 + 0.75 * i, 0), i * 2.0, 1.25 - 0.18 * i, LIFE, 1.0, 5.2, Vector3(0.18, 0, 0.12), 0.22, 0.10 * i)
				e.v = Vector3(0, 0.7, 0)
			sparks(o, "up", 26, 3.6, LIFE, 1.3, 0.22)
			light(o + Vector3(0, 1.8, 0.4), LIFE[0], 9.0)
		"pierce":
			dim(0.6, 0.5)
			shock(o, 1.6, VIOLET, 0.35)
			for i in 6:
				later(0.015 + i * 0.035, func(): ghost(r, VIOLET, 0.42, 0.9))
			var d := (at - o)
			streak(o + up, at + up + d.normalized() * 1.8, 1.1, VIOLET, 0.55)
			streak(o + up * 0.6, at + up * 0.7 + d.normalized() * 1.4, 0.35, VIOLET, 0.65, 0.04)
		"storm":
			dim(0.55, 0.95)
			for i in 9:
				arc(o + Vector3(0, 0.55 + 0.13 * i, 0), yaw + i * 1.9, 2.0 + 0.95 * fmod(i * 0.618, 1.0), VIOLET, 0.52, 5.2, Vector3(0.38 * sin(i * 2.1), 0, 0.42 * cos(i * 1.7)), 0.40, i * 0.07, i % 2 == 1)
			put("tube", "beam", Transform3D(Basis.from_scale(Vector3(1.7, 3.2, 1.7)), o), VIOLET, 0.95, Vector4(5, 2.4, 0, 0))
			smoke(o, "ring", 14, 2.6, 0.9, Color(0.42, 0.30, 0.52), 0.9)
			light(o + Vector3(0, 1.6, 0), VIOLET[0], 7.0)
		"knives":
			dim(0.5, 0.6)
			sigil(o, 1.5, VIOLET, 0.7, 3.0)
			arc(o + up, yaw, 2.1, VIOLET, 0.3, 3.0, Vector3(0, 0, 0.2))
			flash(ahead(r, 0.7, 1.3), 1.1, VIOLET, 0.25)
		"clone", "vanish":
			dim(0.5, 0.5)
			smoke(o + Vector3(0, 0.9, 0), "star", 20, 1.1, 1.35, Color(0.20, 0.07, 0.34), 0.95)
			many("card", "puff", "ball", 10, T(o + Vector3(0, 0.5, 0)), VIOLET, 0.6, Vector4(1.0, 0.8, 0.6, 0))
			flash(o + up, 2.2, VIOLET, 0.35, 9.0)
			shock(o, 2.4, VIOLET, 0.5)
			sigil(o, 1.7, VIOLET, 1.2, 3.0)
			ghost(r, VIOLET, 0.9, 1.0)
		"poison":
			dim(0.35, 0.6)
			sigil(o, 1.6, TOXIC, 1.2, 3.0)
			smoke(o + Vector3(0, 0.2, 0), "ring", 14, 1.3, 0.9, Color(0.16, 0.36, 0.05), 1.0)
			flash(r.tip, 1.5, TOXIC, 0.4, 5.0)
			sparks(o + Vector3(0, 0.4, 0), "up", 18, 2.2, TOXIC, 0.8, 0.15)
		"fire":
			sigil(ahead(r, 0.3), 1.4, FIRE, 0.7, 3.0)
			put("floor", "sigil", Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2)) * Basis.from_scale(Vector3.ONE * 0.95), ahead(r, 0.95, 1.35)), FIRE, 0.45, Vector4(3, 0, 0, 0))
			flash(ahead(r, 0.8, 1.35), 1.3, FIRE, 0.25)
		"bolt":
			dim(0.75, 0.9)
			sigil(at, 1.9, BOLT, 0.9, 4.0)
			sigil(at + Vector3(0, 6.2, 0), 2.4, BOLT, 0.9, 6.0)
		"ice":
			dim(0.45, 0.8)
			sigil(at, 2.9, ICE, 1.0, 6.0)
			smoke(at, "ring", 12, 2.0, 1.1, Color(0.62, 0.78, 0.92), 1.1)
		"meteor":
			dim(0.75, 1.9)
			sigil(at, 3.5, FIRE, 1.35, 7.0)
			sigil(at + Vector3(2.6, 8.0, -3.2), 3.4, FIRE, 1.2, 6.0)
			var from := at + Vector3(3.4, 11.5, -4.4)
			var v := (at - from) / 0.95
			var b := Basis.looking_at(v)
			var stone := put("rock", "spike", Transform3D(b * Basis.from_scale(Vector3.ONE * 0.95), from), FIRE, 1.9, Vector4(1.6, 1, 0, 0))
			stone.v = v
			stone.cut = 0.95
			for q in [["card", "orb", Basis.from_scale(Vector3.ONE * 1.75), Vector4(3, 1, 0, 0)], ["line", "streak", b * Basis(Vector3.UP, 0.0) * Basis.from_scale(Vector3(1, 1, 6.0)), Vector4(1, 3.0, 0, 0)]]:
				var e := put(q[0], q[1], Transform3D(q[2], from - (v.normalized() * 6.0 if q[1] == "streak" else Vector3.ZERO)), FIRE, 2.4, q[3])
				e.v = v
				e.cut = 0.95
			for i in 14:
				later(0.05 + i * 0.062, func(): fire(from + v * (0.05 + i * 0.062), "star", 6, 0.8, 1.7, 0.8, FIRE, 0.6))
			sigil(o, 1.5, FIRE, 1.0, 5.0)
		"barrier":
			dim(0.35, 0.5)
			sigil(o, 1.9, ICE, 1.8, 6.0)
			shock(o, 2.2, ICE, 0.5)
			flash(o + up, 2.0, ICE, 0.3)
			light(o + Vector3(0, 1.5, 0), ICE[0], 7.0)
		"sweep":
			dim(0.5, 0.5)
			later(0.08, func():
				arc(o + Vector3(0, 0.95, 0), yaw + 2.6, 3.7, FIRE, 0.55, 6.1, Vector3(0.06, 0, 0.05), 0.55)
				arc(o + Vector3(0, 1.15, 0), yaw + 2.2, 2.9, FIRE, 0.45, 5.6, Vector3(-0.08, 0, 0.10), 0.4, 0.04))
		"split":
			dim(0.6, 0.9)
			flash(r.tip, 1.8, FIRE, 0.4)
			sigil(o, 1.3, FIRE, 0.6, 3.0)
		"leap":
			dim(0.45, 0.8)
			smoke(o, "ring", 14, 1.9, 1.0)
			shock(o, 2.0, FIRE, 0.4)
			for i in 4:
				later(0.08 + i * 0.09, func(): ghost(r, FIRE, 0.35, 0.8))
		"wave":
			dim(0.5, 0.6)
			arc(o + up, yaw, 2.4, FIRE, 0.4, 3.6, Vector3(0, 0, 0.5), 0.5)
			flash(ahead(r, 0.9, 1.2), 1.7, FIRE, 0.3)
		"rage":
			dim(0.65, 0.8)
			shock(o, 3.6, RED, 0.6, 0.3)
			beam(o, 1.1, 4.2, RED, 0.9, 1.0)
			crack(o, 1.9, RED, 1.8)
			rocks(o, 14, 4.2, 0.11, RED[0], 1.0, 1.2)
			sparks(o, "ball", 22, 3.0, RED, 0.8, 0.5)
			rush(RED[1], 0.9, o + up)
			light(o + Vector3(0, 1.6, 0), RED[0], 10.0)
		"shout":
			dim(0.4, 0.7)
			flash(o + Vector3(0, 1.65, 0), 1.6, RED, 0.35, 11.0)

## When it strikes.
func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d := {}) -> void:
	if id.begins_with("sv_"):
		pets.hit(id, r, yaw, at, rad, d)
		return
	if nano.hit(id, r, yaw, at, rad, d) or fists.hit(id, r, yaw, at, rad, d): return
	if swarm.hit(id, r, yaw, at, rad, d) or arms.hit(id, r, yaw, at, rad, d) or more.hit(id, r, yaw, at, rad, d):
		return
	var o := r.global_position
	var up := Vector3(0, 1.1, 0)
	match id:
		"bash":
			var f := ahead(r, 1.1, 1.15)
			dim(0.4, 0.3)
			flash(f, 2.6, GOLD, 0.34, 9.0)
			put("ball", "dome", T(ahead(r, 0.4, 1.1), yaw, 1.35), GOLD, 0.45, Vector4(1.0, 0.8, 0, 0)).v = -r.global_basis.z.normalized() * 3.4
			many("line", "spark", "cone", 24, T(f, yaw), GOLD, 0.55, Vector4(3.6, 0.6, 0.8, 0.09))
			shock(ahead(r, 1.2), 2.8, GOLD, 0.5, 0.25)
			smoke(ahead(r, 1.3), "ring", 10, 1.7, 0.9)
			light(f, GOLD[0], 9.0)
		"charge":
			drop("charge")
			dim(0.5, 0.35)
			flash(at + up, 3.0, BLUE, 0.4, 8.0)
			shock(at, 3.4, GOLD, 0.6, 0.25)
			crack(at, 1.7, BLUE, 1.8)
			rocks(at, 14, 4.0, 0.12, BLUE[0], 0.4, 1.2)
			sparks(at + up, "ball", 26, 3.4, GOLD, 0.6, 0.6)
			smoke(at, "ring", 12, 2.2, 1.1)
			light(at + up, BLUE[0], 10.0)
		"quake":
			dim(0.7, 0.8)
			crack(o, 4.3, GOLD, 2.8)
			shock(o, 4.8, GOLD, 0.7, 0.28)
			shock(o, 3.4, FIRE, 0.6, 0.2, 0.10)
			beam(o, 1.0, 5.0, GOLD, 0.7)
			for i in 9:
				var a := TAU * i / 9 + 0.4
				if in_face(o + Vector3(sin(a), 0, cos(a)) * 2.9, o):
					continue
				beam(o + Vector3(sin(a), 0, cos(a)) * 2.9, 0.42, 2.6, GOLD, 0.75, 1.0, 0.05 + 0.02 * i)
			rocks(o, 40, 6.2, 0.19, GOLD[0], 1.3, 1.7)
			smoke(o, "ring", 20, 4.0, 1.5)
			sparks(o + Vector3(0, 0.3, 0), "ball", 30, 4.4, GOLD, 0.9, 0.7)
			rush(GOLD[0], 0.8, o)
			light(o + Vector3(0, 1.6, 0), GOLD[0], 13.0)
		"pierce", "riposte":
			dim(0.6, 0.35)
			var m := at + Vector3(0, 1.25, 0)
			for s in [-1.0, 1.0]:
				var v: Vector3 = (main.eye.global_basis.x * s + Vector3(0, 0.75, 0)).normalized() * 1.9
				streak(m - v, m + v, 0.7, VIOLET, 0.5, 0.03 if s > 0 else 0.0)
			flash(m, 2.8, VIOLET, 0.42, 8.0)
			sparks(m, "star", 30, 3.0, VIOLET, 0.6, 0.6)
			shock(at, 2.4, VIOLET, 0.5)
			rush(VIOLET[1], 0.7, m)
			light(m, VIOLET[0], 10.0)
		"storm":
			sparks(o + up, "star", 12, 2.6, VIOLET, 0.4, 0.5)
		"split":
			dim(0.75, 0.9)
			var go := at - o
			var L := maxf(go.length() + 1.6, 3.2)
			var b := Basis(Vector3.UP, atan2(-go.x, -go.z))
			var e := many("spike", "spike", "row", 20, Transform3D(b * Basis.from_scale(Vector3(1.25, 1.35, L)), o + go.normalized() * 0.7), FIRE, 2.2, Vector4(1.5, 1, 0, 0))
			e.dur = 2.2
			for i in 5:
				var q := o + go.normalized() * (0.8 + L * i / 4.6)
				crack(q, 1.15 + 0.16 * i, FIRE, 2.4, 0.03 * i)
				beam(q, 0.45 + 0.05 * i, 2.2 + 0.4 * i, FIRE, 0.8, 1.0, 0.03 * i)
			rocks(at, 30, 5.4, 0.17, FIRE[0], 1.6, 1.6, 0.08)
			fire(at, "ball", 12, 1.7, 1.1, 0.9, FIRE, 1.2, 0.08)
			smoke(at, "ring", 14, 2.6, 1.3, Color(0.30, 0.22, 0.20), 1.2, 0.08)
			shock(at, 3.4, FIRE, 0.6, 0.25, 0.08)
			sparks(at, "up", 24, 4.0, FIRE, 0.9, 0.6, 0.0, 0.08)
			rush(FIRE[1], 0.9, at + up)
			light(at + up, FIRE[0], 13.0)
		"leap":
			dim(0.7, 0.8)
			crack(at, 3.0, FIRE, 2.6)
			shock(at, 4.0, FIRE, 0.65, 0.28)
			arc(o + Vector3(0, 1.3, 0), yaw, 2.8, FIRE, 0.45, 3.2, Vector3(0, 0, PI / 2 - 0.25), 0.5)
			many("spike", "spike", "wall", 14, T(at, 0.0, 1.5), FIRE, 1.9, Vector4(1.3, 1, 0, 0))
			rocks(at, 30, 5.6, 0.17, FIRE[0], 1.4, 1.6)
			fire(at, "ball", 12, 1.9, 1.0)
			smoke(at, "ring", 16, 3.0, 1.3, Color(0.42, 0.32, 0.28))
			rush(FIRE[1], 0.8, at + up)
			light(at + up, FIRE[0], 13.0)
		"sweep":
			shock(o, 4.2, FIRE, 0.55, 0.22)
			fire(o + Vector3(0, 0.5, 0), "ring", 14, 3.6, 0.75, 0.6, FIRE, 0.5)
			sparks(o + Vector3(0, 0.9, 0), "ring", 30, 4.0, FIRE, 0.6, 0.7)
			light(o + up, FIRE[0], 10.0)
		"cleave":
			dim(0.45, 0.35)
			arc(o + Vector3(0, 1.05, 0), yaw, 3.4, FIRE, 0.45, 3.9, Vector3(0.05, 0, 0.35), 0.55)
			sparks(ahead(r, 1.6, 1.0), "cone", 24, 3.0, FIRE, 0.5, 0.6, yaw)
			shock(ahead(r, 1.5), 2.6, FIRE, 0.45)
			light(ahead(r, 1.4, 1.1), FIRE[0], 9.0)
		"shout":
			dim(0.55, 0.7)
			for i in 4:
				shock(o, 5.4 - 0.5 * i, RED, 0.75, 0.16, 0.10 * i)
				put("ball", "dome", T(o + Vector3(0, 1.4, 0), 0.0, 1.0), RED, 0.55, Vector4(0.75, 0.0, 0, 0), 0.10 * i).grow = 8.0
			crack(o, 2.2, RED, 1.6)
			rocks(o, 18, 4.6, 0.12, RED[0], 0.8, 1.2)
			smoke(o, "ring", 18, 4.4, 1.2, Color(0.40, 0.26, 0.24))
			rush(RED[1], 1.0, o + Vector3(0, 1.5, 0))
			light(o + Vector3(0, 1.6, 0), RED[0], 10.0)
		"fire":
			_blast(at, 1.0, FIRE)
			dim(0.5, 0.4)
		"meteor":
			dim(0.85, 1.0)
			_blast(at, 1.9, FIRE)
			crack(at, 4.2, FIRE, 3.2)
			shock(at, 6.2, FIRE, 0.9, 0.25)
			beam(at, 1.7, 7.5, FIRE, 0.9, 1.0)
			rocks(at, 44, 7.4, 0.24, FIRE[0], 1.8, 1.9)
			smoke(at, "ring", 22, 5.2, 1.9, Color(0.26, 0.19, 0.18), 1.5)
			rush(FIRE[0], 1.4, at + up)
			light(at + Vector3(0, 2, 0), FIRE[0], 18.0)
		"nova":
			dim(0.45, 0.35)
			put("ball", "dome", T(at + up, 0.0, rad), BLUE, 0.5, Vector4(1.0, 0.7, 0, 0))
			flash(at + up, 2.8, BLUE, 0.4, 8.0)
			shock(at, 2.9, BLUE, 0.5)
			sparks(at + up, "star", 28, 3.0, BLUE, 0.6, 0.5)
			light(at + up, BLUE[0], 10.0)
		"bolt":
			dim(0.85, 0.7)
			var top := at + Vector3(0, 9.5, 0)
			bolt(top, at, 1.5, BOLT, 0.55)
			bolt(top + Vector3(0.6, 0, 0.3), at + Vector3(0.1, 0, 0), 0.8, BOLT, 0.5, 0.04)
			for i in 7:
				var a := TAU * i / 7 + randf()
				bolt(at + Vector3(0, 0.4, 0), at + Vector3(sin(a) * randf_range(1.6, 2.6), randf_range(0.05, 1.2), cos(a) * randf_range(1.6, 2.6)), 0.34, BOLT, randf_range(0.35, 0.6), 0.03 * i)
			beam(at, 0.75, 6.5, BOLT, 0.5)
			flash(at + Vector3(0, 0.9, 0), 4.0, BOLT, 0.45, 9.0)
			crack(at, 2.3, BOLT, 2.2)
			shock(at, 3.6, BOLT, 0.55)
			rocks(at, 20, 5.6, 0.13, BOLT[0], 1.2, 1.4)
			sparks(at + Vector3(0, 0.3, 0), "ball", 34, 4.0, BOLT, 0.7, 0.6)
			rush(BOLT[0], 1.1, at + up)
			light(at + Vector3(0, 1.8, 0.4), BOLT[0], 18.0)
		"ice":
			dim(0.6, 0.7)
			many("spike", "spike", "crown", 26, T(at, randf() * 6.0, 2.2), ICE, 2.6, Vector4(1.0, 0, 0, 0))
			crack(at, 3.0, ICE, 2.6)
			shock(at, 3.6, ICE, 0.7, 0.3)
			smoke(at, "ring", 18, 2.9, 1.25, Color(0.66, 0.82, 0.96), 1.4)
			sparks(at + Vector3(0, 0.6, 0), "ball", 34, 3.4, ICE, 1.0, 0.18)
			flash(at + up, 3.0, ICE, 0.4, 6.0)
			rush(ICE[1], 0.7, at + up)
			light(at + Vector3(0, 1.4, 0.6), ICE[0], 11.0)

func _blast(at: Vector3, s: float, c: Array) -> void:
	var m := at + Vector3(0, 0.7 * s, 0)
	flash(m, 3.4 * s, c, 0.4, 7.0)
	fire(m, "star", 16, 1.5 * s, 1.35 * s, 0.95, c, 1.0)
	fire(at, "ball", 14, 2.1 * s, 1.0 * s, 0.8, c, 0.6)
	smoke(m, "ball", 8, 1.7 * s, 1.7 * s, SMOKE, 1.4, 0.16)
	shock(at, 3.0 * s, c, 0.55)
	crack(at, 1.7 * s, c, 2.0)
	sparks(m, "ball", 30, 3.6 * s, c, 0.8, 0.6)
	light(m + Vector3(0, 0.6, 0), c[0], 13.0)

## The four finishing moves.
func finale(cls: String, r: Node3D, yaw: float, foes: Array) -> void:
	var o := r.global_position
	var up := Vector3(0, 1.1, 0)
	match cls:
		"tank": # a sword of sunlight falls into the ground ahead
			var at := ahead(r, 1.9)
			dim(0.92, 2.0)
			sigil(at, 4.6, GOLD, 2.2, 8.0)
			sigil(at + Vector3(0, 6.6, 0), 3.0, GOLD, 1.2, 6.0)
			beam(o, 0.9, 4.0, GOLD, 0.6)
			var n := MeshInstance3D.new()
			n.mesh = load("res://assets/arms/w_sword_l.res")
			var e := _add(n, "soul", Transform3D(Basis(Vector3.UP, yaw + 0.5) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(4.6, 3.9, 4.6)), at + Vector3(0, 11.6, 0)), [Color(1.0, 0.90, 0.55), GOLD[0]], 1.9, Vector4(2.2, 0, 0, 0), 0.0)
			n.sorting_offset = 6.0
			e.v = Vector3(0, -30.0, 0)
			later(0.27, func():
				e.v = Vector3.ZERO
				n.position = at + Vector3(0, 3.55, 0)
				_impact(at, GOLD, 5.6)
				beam(at, 2.6, 9.0, GOLD, 1.0)
				for i in 10:
					var a := TAU * i / 10
					if in_face(at + Vector3(sin(a), 0, cos(a)) * 3.9, o):
						continue
					beam(at + Vector3(sin(a), 0, cos(a)) * 3.9, 0.35, 3.4, GOLD, 1.0, 0.0, 0.03 * i))
		"swift": # the light goes out and a hundred cuts cross the dark
			dim(1.0, 1.9)
			sigil(o, 4.2, VIOLET, 1.8, 3.0)
			smoke(o, "ring", 20, 4.0, 1.5, Color(0.16, 0.06, 0.28), 1.6)
			for i in 5:
				later(i * 0.05, func(): ghost(r, VIOLET, 0.5, 0.9))
			var c := ahead(r, 1.2, 1.2)
			for i in 20:
				var a := i * 2.4
				var v := Vector3(cos(a), 0.55 * sin(i * 1.7), sin(a)).normalized() * randf_range(2.6, 4.2)
				var m := c + Vector3(randf_range(-0.9, 0.9), randf_range(-0.5, 0.9), randf_range(-0.9, 0.9))
				streak(m - v, m + v, randf_range(0.30, 0.65), VIOLET, 0.55, 0.08 + i * 0.030)
			later(0.72, func():
				for s in [-1.0, 1.0]:
					var v: Vector3 = (main.eye.global_basis.x * s + Vector3(0, 0.6, 0)).normalized() * 4.4
					streak(c - v, c + v, 1.5, VIOLET, 0.7)
				flash(c, 5.4, VIOLET, 0.6, 10.0)
				_impact(o + (c - o) * Vector3(1, 0, 1), VIOLET, 4.6, false))
		"mage": # stars fall
			dim(0.95, 2.2)
			sigil(o, 5.2, BLUE, 2.4, 8.0)
			sigil(o + Vector3(0, 7.5, 0), 4.6, BLUE, 2.0, 6.0)
			beam(o, 1.5, 7.5, BLUE, 1.4)
			var spots := []
			for f in foes:
				spots.append(f)
			while spots.size() < 7:
				var a := randf() * TAU
				spots.append(o + Vector3(sin(a), 0, cos(a)) * randf_range(2.2, 4.8))
			for i in spots.size():
				var at: Vector3 = spots[i]
				var w := 0.20 + 0.11 * i
				streak(at + Vector3(1.6, 9.0, -2.4), at, 1.3, BLUE, 0.6, w)
				later(w + 0.16, func():
					flash(at + Vector3(0, 0.6, 0), 3.4, BLUE, 0.45, 8.0)
					shock(at, 2.8, BLUE, 0.6)
					crack(at, 1.9, BLUE, 2.2)
					many("spike", "spike", "crown", 12, T(at, randf() * 6.0, 1.15), ICE, 1.7, Vector4(1.1, 0, 0, 0))
					rocks(at, 14, 5.0, 0.12, BLUE[0], 1.0, 1.3)
					sparks(at, "ball", 20, 3.2, BLUE, 0.8, 0.5)
					light(at + Vector3(0, 1.5, 0), BLUE[0], 13.0))
			rush(BLUE[1], 1.2, o + up)
		"great": # the mountain opens
			dim(0.92, 2.0)
			flash(r.tip, 2.8, RED, 0.5)
			later(0.18, func():
				_impact(o, FIRE, 6.2)
				for i in 9:
					var a := TAU * i / 9 + 0.2
					var q := o + Vector3(sin(a), 0, cos(a)) * 3.3
					if in_face(q, o):
						continue
					beam(q, 0.75, 5.0, FIRE, 1.1, 1.0, 0.10 + 0.045 * i)
					fire(q, "up", 6, 2.6, 1.0, 1.0, FIRE, 1.5, 0.10 + 0.045 * i)
				many("spike", "spike", "wall", 24, Transform3D(Basis.from_scale(Vector3(3.0, 1.0, 3.0)), o), FIRE, 2.2, Vector4(1.5, 1, 0, 0)))

func _impact(at: Vector3, c: Array, s: float, stone := true) -> void:
	crack(at, s * 0.95, c, 3.2)
	shock(at, s * 1.25, c, 0.95, 0.25)
	shock(at, s * 0.8, c, 0.8, 0.2, 0.12)
	flash(at + Vector3(0, 1.2, 0), s * 0.72, c, 0.42, 9.0)
	if stone:
		rocks(at, 46, 7.2, 0.23, c[0], 1.6, 1.9)
		smoke(at, "ring", 22, s, 1.8, Color(0.36, 0.28, 0.26), 1.5)
	sparks(at + Vector3(0, 0.5, 0), "ball", 44, s, c, 1.0, 0.8)
	rush(c[0], 1.5, at + Vector3(0, 1, 0))
	light(at + Vector3(0, 2.2, 0.5), c[0], 20.0)
