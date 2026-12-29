extends Node3D
## A carpet of grass that follows the hero. Tufts sit on a fixed lattice; those left behind are planted again in front,
## so a whole meadow costs one draw. The map says where grass may grow: turf(x, z) -> 0..1.
const CELL := 1.05
var n := 0
var mm := MultiMesh.new()
var mat := ShaderMaterial.new()
var node := MultiMeshInstance3D.new()
var map: Node3D
var flowers := 0.14
var tall := 1.0
var lawn := false # short, thin and close, as it is in a park
var _at := Vector2i(99999, 99999)
var level := 2

func start(m: Node3D, noise: Texture2D, look: Dictionary) -> void:
	map = m
	mat.shader = load("res://shaders/world/grass.gdshader")
	mat.set_shader_parameter("noise", noise)
	for k in look:
		if k == "flowers":
			flowers = look[k]
		elif k == "tall":
			tall = look[k]
		elif k == "lawn":
			lawn = look[k]
			mat.shader = map.variant("grass", ["REAL"])
		else:
			mat.set_shader_parameter(k, look[k])
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _tuft(14, 0.017, 0.62) if lawn else _tuft()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 300, 800))
	add_child(node)
	set_level(level)

func set_level(l: int) -> void:
	level = l
	n = [0, 30, 42][l]
	node.visible = n > 0
	mm.instance_count = n * n
	mat.set_shader_parameter("reach", n * CELL * 0.5 - 0.6)
	_at = Vector2i(99999, 99999)

static func _tuft(blades := 9, wide := 0.048, r_max := 0.58) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in blades:
		var a := i * 2.4
		var o := Vector3(sin(a), 0, cos(a)) * (0.09 + (r_max - 0.09) * i / blades)
		var h := r.randf_range(0.34, 0.62)
		var b := r.randf() * PI
		var v := Vector3(cos(b), 0, sin(b)) * wide
		var lean := Vector3(sin(a), 0, cos(a)) * r.randf_range(0.05, 0.20)
		for q in [[o - v, 0.0], [o + lean + Vector3(0, h, 0), 1.0], [o + v, 0.0]]:
			st.set_uv(Vector2(0, q[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
	for f in [[Vector3(0.12, 0.56, 0.05), 0.105]]: # one flower with four petals
		for i in 4:
			var a := TAU * i / 4
			var u: Vector3 = Vector3(sin(a), 0.35, cos(a)) * f[1]
			var w: Vector3 = Vector3(sin(a + 1.05), 0.35, cos(a + 1.05)) * f[1]
			for q in [f[0], f[0] + u, f[0] + w]:
				st.set_uv(Vector2(1, 0.8))
				st.set_normal(Vector3.UP)
				st.add_vertex(q)
	return st.commit()

static func _h(x: int, z: int, k: int) -> float:
	return fposmod(sin(x * 127.1 + z * 311.7 + k * 74.7) * 43758.5453, 1.0)

func follow(p: Vector3) -> void:
	if n == 0 or map == null:
		return
	mat.set_shader_parameter("who", p)
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if c == _at:
		return
	var h := n / 2
	var all := absi(c.x - _at.x) >= n or absi(c.y - _at.y) >= n
	for j in range(c.y - h, c.y - h + n):
		var old_row := not all and j >= _at.y - h and j < _at.y - h + n
		for i in range(c.x - h, c.x - h + n):
			if old_row and i >= _at.x - h and i < _at.x - h + n:
				continue
			_plant(posmod(j, n) * n + posmod(i, n), i, j)
	_at = c

func _plant(id: int, i: int, j: int) -> void:
	var x := (i + _h(i, j, 1)) * CELL
	var z := (j + _h(i, j, 2)) * CELL
	var g: float = map.turf(x, z)
	if g <= 0.02 or map.solids.blocked(x, map.height(x, z), z, 0.12):
		mm.set_instance_transform(id, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(x, -900, z)))
		return
	var s := (0.75 + 0.55 * _h(i, j, 3)) * lerpf(0.45, 1.0, g)
	mm.set_instance_transform(id, Transform3D(Basis(Vector3.UP, _h(i, j, 4) * TAU).scaled(Vector3(s * 1.25, s * tall, s * 1.25)), Vector3(x, map.height(x, z) - 0.03, z)))
	var patch := 0.5 + 0.5 * sin(x * 0.17 + 2.0 * sin(z * 0.11)) # flowers stand in drifts
	mm.set_instance_custom_data(id, Color(_h(i, j, 5), 0.2 if sin(x * 0.09 - z * 0.07) > 0.0 else 0.8, 1.0 if _h(i, j, 6) < flowers * (0.3 + 1.9 * patch * patch) else 0.0, 0))
