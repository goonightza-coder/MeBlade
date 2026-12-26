extends "res://scripts/world/map_stone.gd"
## Dungeons under the open sky: hills on a grid, paths, three seals that hold a veil round the lord, chests and stones.
## A map of this kind only says how high the ground is, where the paths go and what grows there.
signal roots_cleared
const CELL := 4.0
const HALF := 40 # cells to each side
var GATE_SCALE := 0.34
const GATE_CALM := true
var roots_at: Array = [] # places of the seals
var paths: Array = [] # [from, to, half width]
var level_ground: Array = [] # [x, z, radius, height]: made flat for fights and houses
var lord := Vector3.ZERO
var ring := 13.0
var limit := 134.0
var sky_top := 70.0
var hue := Color(0.5, 1.0, 0.6)
var veil_hue := Vector3(0.35, 1.0, 0.55)
var veil := ShaderMaterial.new()
var veil_mesh: MeshInstance3D
var veil_k := 1.0
var veil_walls: Array = []
var seals: Array = [] # [node, solid, alive, material, light]
var foes: Array = []
var finds: Array = []
var stones: Array = []
var motes := GPUParticles3D.new()
var land := ShaderMaterial.new()
var land_look := "res://shaders/world/land.gdshader"
var _h := PackedFloat32Array()
var _road := PackedFloat32Array()

# ---------------------------------------------------------------- the ground
## The wild height before paths and squares are levelled. Every map has its own.
func _wild(_x: float, _z: float) -> float:
	return 0.0

func _raise() -> void:
	solids.flat = false
	var n := HALF * 2 + 1
	_h.resize(n * n)
	_road.resize(n * n)
	for j in n:
		for i in n:
			var x := (i - HALF) * CELL
			var z := (j - HALF) * CELL
			var y := _wild(x, z)
			var road := 0.0
			for p in paths:
				var d := _off(Vector2(x, z), p[0], p[1])
				road = maxf(road, 1.0 - smoothstep(p[2] - 1.5, p[2] + 2.5, d))
				y = lerpf(y, y * 0.45, 1.0 - smoothstep(p[2], p[2] + 9.0, d))
			for q in level_ground:
				var d := Vector2(x - q[0], z - q[1]).length()
				y = lerpf(y, q[3], 1.0 - smoothstep(q[2] + 1.0, q[2] + 12.0, d))
			_h[j * n + i] = y
			_road[j * n + i] = road

static func _off(p: Vector2, a: Vector2, b: Vector2) -> float:
	var u := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0)
	return p.distance_to(a.lerp(b, u))

## Exactly the surface of the mesh, so that feet touch what one sees.
func height(x: float, z: float) -> float:
	var n := HALF * 2 + 1
	var u := clampf(x / CELL + HALF, 0.0, n - 1.001)
	var v := clampf(z / CELL + HALF, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * n + i
	if u + v <= 1.0:
		return _h[k] + (_h[k + 1] - _h[k]) * u + (_h[k + n] - _h[k]) * v
	return _h[k + n + 1] + (_h[k + n] - _h[k + n + 1]) * (1.0 - u) + (_h[k + 1] - _h[k + n + 1]) * (1.0 - v)

## 0 = wild ground, 1 = trodden.
func _path(x: float, z: float) -> float:
	var n := HALF * 2 + 1
	return _road[clampi(roundi(z / CELL) + HALF, 0, n - 1) * n + clampi(roundi(x / CELL) + HALF, 0, n - 1)]

func on(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)

func _on_road(x: float, z: float, more := 0.0) -> bool:
	for p in paths:
		if _off(Vector2(x, z), p[0], p[1]) < p[2] + more:
			return true
	for q in level_ground:
		if Vector2(x - q[0], z - q[1]).length() < q[2] + more:
			return true
	return false

func _earth(noise: Texture2D) -> void:
	land.shader = load(land_look)
	land.set_shader_parameter("noise", noise)
	land.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	var n := HALF * 2 + 1
	for part in 4: # quarters, so that what lies behind is not drawn
		var i0 := 0 if part % 2 == 0 else HALF
		var j0 := 0 if part < 2 else HALF
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var c := PackedColorArray()
		var id := PackedInt32Array()
		var w := HALF + 1
		for j in w:
			for i in w:
				var a := i0 + i
				var b := j0 + j
				v.append(Vector3((a - HALF) * CELL, _h[b * n + a], (b - HALF) * CELL))
				var l := _h[b * n + maxi(a - 1, 0)]
				var r := _h[b * n + mini(a + 1, n - 1)]
				var u := _h[maxi(b - 1, 0) * n + a]
				var d := _h[mini(b + 1, n - 1) * n + a]
				nn.append(Vector3(l - r, CELL * 2.0, u - d).normalized())
				c.append(Color(_road[b * n + a], clampf(0.5 + (_h[b * n + a] - (l + r + u + d) * 0.25) * 0.8, 0, 1), 0))
		for j in HALF:
			for i in HALF:
				var k := j * w + i
				id.append_array(PackedInt32Array([k, k + 1, k + w, k + 1, k + w + 1, k + w]))
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = v
		ar[Mesh.ARRAY_NORMAL] = nn
		ar[Mesh.ARRAY_COLOR] = c
		ar[Mesh.ARRAY_INDEX] = id
		var me := ArrayMesh.new()
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		me.surface_set_material(0, land)
		var mi := MeshInstance3D.new()
		mi.mesh = me
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _part(p: Vector3) -> Array:
	var k := Vector2i(floori((p.x + 45.0) / 90.0), floori((p.z + 45.0) / 90.0))
	if not hard.has(k):
		hard[k] = _lists()
	return hard[k]

## Free random places: r0..r1 from the middle, at least "more" metres off the paths, "room" metres from walls.
func _scatter(n: int, r0: float, r1: float, more: float, room: float) -> Array:
	var o := []
	for i in n:
		for k in 8:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(r0 * r0, r1 * r1))
			var x := sin(a) * r
			var z := cos(a) * r
			if _on_road(x, z, more):
				continue
			var p := on(x, z)
			if solids.blocked(x, p.y, z, room):
				continue
			o.append(p)
			break
	return o

## Copies of a mesh in squares that hide when far away.
func _sow(me: Mesh, l: Array, mt: Material, far: float, shade := false) -> void:
	var by := {}
	for q in l:
		_put(by, (q[0] as Transform3D).origin, q)
	for k in by:
		_ranged(_many(me, by[k], mt), 0.0, far, shade)

# ---------------------------------------------------------------- the veil and its seals
## Tall thin walls in a ring; nobody gets in on foot or in the air until the seals are broken.
func _fence() -> void:
	for i in 16:
		var a := TAU * i / 16
		var r := ring + 3.0
		veil_walls.append(solids.add(Vector3(lord.x + sin(a) * r, 60, lord.z + cos(a) * r), Vector3(TAU * r / 16 + 0.6, 160, 1.0), a))

func _curtain(noise: Texture2D) -> void:
	veil.shader = load("res://shaders/world/veil.gdshader")
	veil.set_shader_parameter("noise", noise)
	veil.set_shader_parameter("hue", veil_hue)
	veil.set_shader_parameter("base", lord.y - 1.0)
	veil.set_shader_parameter("tall", 46.0)
	var m := _lists()
	_turn(m, lord + Vector3(0, -2, 0), [Vector2(ring + 3.0, 0), Vector2(ring + 3.0, 48)], 28, Color.WHITE)
	veil_mesh = _commit(m, veil, false)
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * ring * 2.0
	var am := ShaderMaterial.new()
	am.shader = load("res://shaders/world/arena.gdshader")
	am.set_shader_parameter("stone", load("res://assets/world/stone_a.png"))
	am.set_shader_parameter("hue", Vector3(hue.r, hue.g, hue.b))
	am.set_shader_parameter("size", ring)
	pm.material = am
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = lord + Vector3(0, 0.07, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _plan_seals(r: float, h: float) -> void:
	for p in roots_at:
		seals.append([null, solids.post(p, r, h), true, null, null])

## One seal: the map gives the body, this adds the burning heart at height y.
func _seal(i: int, body: Node3D, y: float, size: float) -> void:
	add_child(body)
	body.position = roots_at[i]
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 14
	ball.rings = 7
	var m := StandardMaterial3D.new()
	m.albedo_color = hue * 0.3
	m.emission_enabled = true
	m.emission = hue
	var b := MeshInstance3D.new()
	b.mesh = ball
	b.material_override = m
	b.position.y = y
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(b)
	var l := OmniLight3D.new()
	l.light_color = hue
	l.omni_range = 15.0
	l.position.y = y + 1.2
	body.add_child(l)
	seals[i][0] = body
	seals[i][3] = m
	seals[i][4] = l
	body.visible = seals[i][2]
	_ranged(_many(QuadMesh.new(), [Transform3D(Basis.from_scale(Vector3.ONE * size * 7.0), roots_at[i] + Vector3(0, y, 0))], halo, Color(hue, 0.35)), 0.0, 170.0, false)
	seals[i].append(get_child(get_child_count() - 1))

func roots() -> Array:
	return roots_at.duplicate()

func root_alive(i: int) -> bool:
	return i >= 0 and i < seals.size() and seals[i][2]

func roots_left() -> int:
	return seals.filter(func(q): return q[2]).size()

func break_root(i: int) -> void:
	if not root_alive(i):
		return
	seals[i][2] = false
	solids.remove(seals[i][1])
	if seals[i].size() > 5:
		seals[i][5].visible = false
	if roots_left() == 0:
		for w in veil_walls:
			solids.remove(w)
		roots_cleared.emit()

func tick(dt: float) -> void:
	_t += dt
	var beat := pow(maxf(0.0, sin(_t * 2.2)), 4.0)
	for s in seals:
		if s[0] == null or not s[0].visible:
			continue
		s[3].emission_energy_multiplier = 1.4 + 1.8 * beat
		s[4].light_energy = 2.2 + 2.2 * beat
		if not s[2]:
			s[0].position.y -= dt * 2.6
			s[0].scale *= 1.0 - dt * 0.55
			if s[0].scale.x < 0.12:
				s[0].visible = false
	if roots_left() == 0 and veil_k > 0.0:
		veil_k = maxf(0.0, veil_k - dt / 2.6)
		veil.set_shader_parameter("k", veil_k)
		if veil_k <= 0.0 and veil_mesh:
			veil_mesh.visible = false

# ---------------------------------------------------------------- things in the air
func _air(n: int, c: Color, size: float, drift: Vector3, wild: float, life: float) -> void:
	motes.amount = n
	motes.lifetime = life
	motes.preprocess = life
	motes.visibility_aabb = AABB(Vector3(-32, -14, -32), Vector3(64, 34, 64))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, 7, 26)
	pm.gravity = drift
	pm.initial_velocity_min = wild * 0.3
	pm.initial_velocity_max = wild
	pm.spread = 180.0
	pm.scale_min = 0.35
	motes.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_texture = load("res://assets/world/glow.png")
	sm.albedo_color = c
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = sm
	motes.draw_pass_1 = q
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

func _shafts(l: Array, c: Color) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/world/shaft.gdshader")
	sm.set_shader_parameter("hue", Vector3(c.r, c.g, c.b))
	for q in l: # [foot, length, width]
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.material_override = sm
		var b := Basis(Vector3(0, 0, 1), 0.28) * Basis(Vector3(1, 0, 0), -0.16)
		m.transform = Transform3D(b * Basis.from_scale(Vector3(q[2], q[1], 1)), q[0] + b.y * q[1] * 0.5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
		m.visibility_range_end = 190.0
		add_child(m)

func focus(p: Vector3, _v: Vector3) -> void:
	motes.global_position = p + Vector3(0, 5, 0)

func set_quality(level: int) -> void:
	super.set_quality(level)
	motes.emitting = level > 0
	motes.visible = level > 0

# ---------------------------------------------------------------- answers
func boss_pos(_floor := -1) -> Vector3:
	return lord

func camps(_floor := 0) -> Array:
	return foes

func chests() -> Array:
	return finds

func warps() -> Array:
	return stones

func top() -> float:
	return sky_top

func reach() -> float:
	return limit + 6.0

func bound(p: Vector3) -> Vector3:
	var v := Vector2(p.x, p.z).limit_length(limit)
	return Vector3(v.x, p.y, v.y)

func exits() -> Array:
	return [{"pos": get("GATE"), "size": Vector3(5.0, 9.0, 1.6), "to": "metro"}] + doors

func spawn() -> Transform3D:
	var g: Vector3 = get("GATE")
	return Transform3D(Basis.IDENTITY, on(g.x, g.z - 9.0))

func chart_ground(p: Vector3) -> Color:
	if Vector2(p.x, p.z).length() > limit:
		return Color(0.05, 0.07, 0.11)
	var n := HALF * 2 + 1
	var k := clampi(roundi(p.z / CELL) + HALF, 0, n - 1) * n + clampi(roundi(p.x / CELL) + HALF, 0, n - 1)
	return (Color(0.15, 0.21, 0.24) * (1.0 + _h[k] * 0.03)).lerp(Color(0.50, 0.46, 0.38), _road[k] * 0.8)
