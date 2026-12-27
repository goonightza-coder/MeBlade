extends RefCounted
## The flying arms of one person at rest: they hang round him, each kind in a figure of its own, and drag a little behind when he moves.
## Also what every swarm is made of (herd, aim, put); the skills are in swarm.gd.
const People = preload("res://scripts/body/people.gd")
## how many hang round one, and how big they are
const REST := {"jade": [12, 0.44], "star": [7, 0.36], "qin": [1, 0.92], "ink": [13, 0.34], "sickle": [4, 0.66], "ice": [9, 0.42], "umb": [3, 0.62], "flame": [14, 0.74], "fan": [7, 0.84], "sun": [12, 0.40], "ring": [5, 0.46], "storm": [6, 0.56], "bell": [4, 0.30], "brush": [3, 0.46]}
const DIPPER := [Vector3(-0.98, 0.52, 0), Vector3(-0.62, 0.44, 0), Vector3(-0.32, 0.26, 0), Vector3(0.0, 0.18, 0), Vector3(0.30, -0.02, 0), Vector3(0.82, 0.06, 0), Vector3(0.76, 0.46, 0)]
static var _mats := {}

static func paint(k: String, power := 1.5) -> ShaderMaterial:
	var key := k + str(power)
	if not _mats.has(key): _mats[key] = People._mat("silk", {"c": load("res://assets/robes/w_%s_c.png" % k), "e": load("res://assets/robes/w_%s_e.png" % k), "power": power})
	return _mats[key]
static func form(k: String) -> Mesh: return load("res://assets/robes/k_%s.res" % k)
static func herd(k: String, n: int, power := 1.5) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = form(k)
	m.multimesh.instance_count = n
	m.material_override = paint(k, power)
	m.layers = 3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
	return m
## The light round the blades of a herd: what has no point has none. Tail: how many lengths of the blade it draws behind.
const SHINE := {"jade": [Color(0.70, 1.0, 0.82), Color(0.05, 0.85, 0.42)], "star": [Color(0.80, 0.88, 1.0), Color(0.12, 0.26, 1.0)], "ink": [Color(0.86, 0.66, 1.0), Color(0.42, 0.06, 1.0)], "sickle": [Color(1.0, 0.60, 0.50), Color(0.95, 0.04, 0.06)], "ice": [Color(0.88, 0.98, 1.0), Color(0.14, 0.56, 1.0)],
	"flame": [Color(1.0, 0.86, 0.46), Color(1.0, 0.24, 0.0)], "sun": [Color(1.0, 0.92, 0.60), Color(1.0, 0.46, 0.04)], "storm": [Color(1.0, 0.94, 0.62), Color(0.62, 0.24, 1.0)]}
static var _strips := {}
static func halo(k: String, m: MultiMeshInstance3D, power: float, tail: float) -> MultiMeshInstance3D:
	if not SHINE.has(k): return null
	var key := "%s %.2f %.2f" % [k, power, tail]
	if not _strips.has(key):
		var b := form(k).get_aabb()
		var y0 := b.end.y + 0.10 * b.size.y
		var y1 := b.position.y - b.size.y * tail
		var w := clampf(b.size.x * 0.75, 0.10, 0.26)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-w, y0, 0), Vector3(w, y0, 0), Vector3(w, y1, 0), Vector3(-w, y1, 0)])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		var q := ArrayMesh.new()
		q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/fx/halo.gdshader")
		for x in [["c1", SHINE[k][0]], ["c2", SHINE[k][1]], ["power", power], ["blade", (y0 - b.position.y) / (y0 - y1)]]: mt.set_shader_parameter(x[0], x[1])
		_strips[key] = [q, mt]
	var n := MultiMeshInstance3D.new()
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.mesh = _strips[key][0]
	n.multimesh.instance_count = m.multimesh.instance_count
	n.material_override = _strips[key][1]
	n.layers = 3
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = m.custom_aabb
	m.add_child(n)
	return n
## Turned so that the blade points along d and shows its flat side to f.
static func aim(d: Vector3, f: Vector3) -> Basis:
	var y := d.normalized()
	var z := -(f - y * f.dot(y))
	if z.length() < 0.01: z = y.cross(Vector3(0.3, 0.1, 0.9))
	z = z.normalized()
	return Basis(y.cross(z), y, z)
static func put(p: Vector3, d: Vector3, f: Vector3, s: float) -> Transform3D:
	return Transform3D(aim(d, f) * Basis.from_scale(Vector3.ONE * maxf(s, 0.0001)), p)

# ---------------------------------------------------------------- at rest
## Where the i-th of n hangs round its owner: to the right, up, behind.
static func rest(k: String, i: int, n: int, t: float) -> Transform3D:
	var s: float = REST[k][1]
	var u := (i + 0.5) / n
	match k:
		"jade": # a stream that climbs round him
			var q := fposmod(float(i) / n + t * 0.085, 1.0)
			var a := q * TAU * 1.7 + t * 0.25
			var R := 0.72 + 0.34 * sin(q * PI)
			return put(Vector3(sin(a) * R, 0.35 + 1.75 * q, cos(a) * R + 0.08), Vector3(cos(a), 0.30, -sin(a)), Vector3(sin(a), 0, cos(a)), s * minf(1.0, sin(q * PI) * 3.0))
		"star": # the dipper over his shoulders
			var p: Vector3 = DIPPER[i] * 1.05 + Vector3(0, 2.18 + 0.035 * sin(t * 1.4 + i), 0.52)
			return put(p, Vector3(0.04 * sin(t + i * 2.0), -1, 0), Vector3(0, 0, 1), s)
		"qin":
			return put(Vector3(-0.72, 1.02 + 0.04 * sin(t * 1.3), 0.10), Vector3(0.12, 0.03 * sin(t), -1), Vector3(0.25, 1, 0), s)
		"ink": # a dragon asleep in the air behind him
			var p := func(v: float) -> Vector3: return Vector3(sin(v * 5.2 + t * 0.7) * (0.62 + 0.22 * v), 0.45 + 1.75 * v + 0.06 * sin(v * 9.0 + t * 2.0), 0.46 + 0.16 * cos(v * 5.2 + t * 0.7))
			var a: Vector3 = p.call(u)
			return put(a, a - p.call(u + 0.06), Vector3(0, 0.3, 1), s * (0.65 + 0.6 * u))
		"sickle":
			var sg := 1.0 if i % 2 == 0 else -1.0
			var hi := 1.0 if i < 2 else 0.0
			return Transform3D(aim(Vector3(sg * 0.55, 0.62 + 0.5 * hi, 0.16 + 0.1 * sin(t * 1.6 + i)), Vector3(0, 0, 1)) * Basis.from_scale(Vector3(-sg, 1, 1) * s), Vector3(sg * (0.42 + 0.16 * hi), 0.92 + 0.55 * hi + 0.05 * sin(t * 1.9 + i * 1.7), 0.36))
		"ice":
			var a := lerpf(-1.95, 1.95, u)
			var d := Vector3(sin(a), cos(a), 0.10)
			return put(Vector3(0, 1.16, 0.36) + d * (0.40 + 0.03 * sin(t * 1.5 + i * 0.7)), d, Vector3(0, 0, 1), s * (1.0 + 0.22 * cos(a)))
		"umb":
			var a := TAU * u + 0.35 * sin(t * 0.5)
			var b := aim(Vector3(sin(a) * 0.25, 0.22 + cos(a) * 0.15, 1), Vector3.UP) * Basis(Vector3.UP, t * 0.9 + i)
			return Transform3D(b * Basis.from_scale(Vector3.ONE * s), Vector3(sin(a) * 0.52, 1.26 + cos(a) * 0.42, 0.40 + 0.05 * i))
		"flame": # wings
			var sg := 1.0 if i % 2 == 0 else -1.0
			var j := (i / 2) / 6.0
			var b := 0.42 + 1.75 * j + (0.16 - 0.06 * j) * sin(t * 2.1 - j * 1.2)
			var d := Vector3(sg * sin(b), cos(b), 0.22 + 0.10 * sin(t * 2.1 - j))
			return put(Vector3(sg * (0.13 + 0.12 * sin(j * PI)), 1.38 - 0.16 * j, 0.24 + 0.012 * i) + d * 0.12, d, Vector3(0, 0, 1), s * (1.0 - 0.32 * j))
		"fan":
			var a := lerpf(-1.35, 1.35, u)
			var d := Vector3(sin(a), cos(a), 0.12)
			return put(Vector3(0, 1.05, 0.36 + 0.014 * (i % 2)) + d * (0.36 + 0.02 * sin(t * 1.2 + i)), d, Vector3(0, 0, 1), s)
		"sun":
			var a := TAU * i / n + t * 0.55
			var d := Vector3(sin(a), cos(a), 0)
			return put(Vector3(0, 1.34, 0.42) + d * 0.40, d, Vector3(0, 0, 1), s * (1.22 if i % 3 == 0 else 1.0))
		"ring":
			var a := TAU * i / n + t * 1.1
			var p := Vector3(sin(a) * 0.98, 1.05 + 0.34 * sin(a + 0.8), cos(a) * 0.86 + 0.08)
			var b := aim(Vector3(0, 1, 0), Vector3(sin(a), 0.5, cos(a))) * Basis(Vector3.BACK, t * 5.0)
			return Transform3D(b * Basis.from_scale(Vector3.ONE * s) * Transform3D(Basis(), Vector3(0, -0.27, 0)).basis, p - b * Vector3(0, 0.27, 0) * s)
		"storm":
			var a := lerpf(-0.80, 0.80, u)
			var d := Vector3(sin(a), cos(a), 0.10)
			return put(Vector3(0, 0.98, 0.38 + 0.01 * i) + d * (0.62 + 0.03 * sin(t * 1.7 + i * 1.3)), d, Vector3(0, 0, 1), s)
		"bell":
			var a := TAU * i / n + t * 0.7
			return put(Vector3(sin(a) * 0.88, 1.42 + 0.05 * sin(t * 2.0 + i), cos(a) * 0.80 + 0.06), Vector3(0.16 * sin(t * 2.6 + i), -1, 0.16 * cos(t * 2.2 + i)), Vector3(sin(a), 0, cos(a)), s)
	var a := TAU * i / n + t * 0.8
	return put(Vector3(sin(a) * 0.86, 1.10 + 0.08 * sin(t * 1.5 + i * 2.0), cos(a) * 0.78 + 0.08), Vector3(cos(a) * 0.35, -1, -sin(a) * 0.35), Vector3(sin(a), 0, cos(a)), s)

# ---------------------------------------------------------------- one flock
var kind := ""
var n: MultiMeshInstance3D
var at := Vector3.ZERO
var yaw := 0.0
var t := 0.0
var k := 0.0 # how much of it is there
var away := 0.0 # seconds the arms are out for a skill
var fresh := true
var seen := 2
var glow: MultiMeshInstance3D
func _init(kind_: String, on: Node, count := -1) -> void:
	kind = kind_
	n = herd("umbo" if kind == "umb" else kind, REST[kind][0] if count < 0 else count, 1.15)
	n.top_level = true
	on.add_child(n)
	glow = halo(kind, n, 0.42, 0.25)
func tick(dt: float, to: Vector3, face: float, size: float, show: bool) -> void:
	t += dt
	away = maxf(0.0, away - dt)
	k = move_toward(k, 1.0 if show and away <= 0.0 else 0.0, dt * (4.0 if away <= 0.0 else 9.0))
	if fresh or at.distance_to(to) > 6.0:
		at = to
		yaw = face
		fresh = false
	at = at.lerp(to, 1.0 - exp(-dt * 11.0))
	yaw = lerp_angle(yaw, face, 1.0 - exp(-dt * 8.0))
	n.visible = k > 0.01
	if not n.visible: return
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * size), at)
	var m := n.multimesh
	var c := m.instance_count
	for i in c:
		var x: Transform3D = rest(kind, i, c, t)
		if k < 0.99: x = Transform3D(x.basis * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), Vector3(0, 1.1, 0).lerp(x.origin, 0.4 + 0.6 * k))
		m.set_instance_transform(i, x)
		if glow: glow.multimesh.set_instance_transform(i, x)
func free_() -> void:
	if is_instance_valid(n): n.queue_free()

