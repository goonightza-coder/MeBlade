extends Node3D
## Damage in the city: rubble, fire and smoke where a monster has struck, and builders who put it right again.
const Base = preload("res://scripts/world/map_base.gd")
const Solids = preload("res://scripts/world/solids.gd")
const MOST := 12
var solids: Solids
var all: Array = [] # {pos, size, node, solid, k, mend}
var rubble: Mesh
var fire := ShaderMaterial.new()
var prop := ShaderMaterial.new()
var burnt := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	prop.shader = load("res://shaders/world/prop.gdshader")
	fire.shader = load("res://shaders/world/fire.gdshader")
	fire.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	burnt.shader = load("res://shaders/world/burnt.gdshader")
	burnt.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	rng.seed = 5
	var st := Base._start()
	for i in 15:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.1, 2.3)
		var s := lerpf(1.3, 0.4, r / 2.3) * rng.randf_range(0.6, 1.1)
		var g := rng.randf_range(0.10, 0.30)
		Base._prim(st, BoxMesh.new(), Transform3D(Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 3, rng.randf() * 3)).scaled(Vector3(s, s * 0.6, s * 0.8)), Vector3(sin(a) * r, s * 0.25, cos(a) * r)), Color(g, g * 0.96, g * 0.95, 0.0))
	rubble = Base._end(st)

## size 1 = a shop front. facing = away from the wall that was hit, or zero in the open.
func strike(p: Vector3, size := 1.0, facing := Vector3.ZERO) -> int:
	for i in all.size(): # the same place burns higher, not twice
		if all[i].mend < 0.0 and all[i].pos.distance_to(p) < 3.0:
			all[i].size = minf(all[i].size + 0.25, 2.0)
			all[i].node.scale = Vector3.ONE * all[i].size
			return i
	var live := all.filter(func(q): return q.mend < 0.0)
	if live.size() >= MOST:
		mend(all.find(live[0]))
	var o := Node3D.new()
	add_child(o)
	o.position = p
	o.scale = Vector3.ONE * size
	if facing.length() > 0.1:
		o.rotation.y = atan2(facing.x, facing.z)
	var m := MeshInstance3D.new()
	m.mesh = rubble
	m.material_override = prop
	m.visibility_range_end = 160.0
	o.add_child(m)
	for q in [[Vector3(0, 1.5, 0.3), Vector2(2.6, 3.4)], [Vector3(1.5, 1.0, 0.7), Vector2(1.6, 2.2)], [Vector3(-1.6, 0.9, 0.5), Vector2(1.5, 2.0)]]:
		_card(o, q[0], q[1], fire, 0.0, 120.0)
	_card(o, Vector3(0, 9.0, 0), Vector2(7.0, 17.0), fire, 1.0, 260.0)
	var d := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(9, 9)
	d.mesh = pl
	d.material_override = burnt
	d.position.y = 0.05
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.visibility_range_end = 120.0
	o.add_child(d)
	if facing.length() > 0.1: # soot on the wall behind it
		var w := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(9, 10)
		w.mesh = qm
		w.material_override = burnt
		w.position = Vector3(0, 3.6, -1.45 / size)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.visibility_range_end = 140.0
		o.add_child(w)
	all.append({"pos": p, "size": size, "node": o, "solid": solids.post(p, 1.3 * size, 0.9 * size), "k": 0.0, "mend": -1.0})
	return all.size() - 1

func _card(o: Node3D, at: Vector3, s: Vector2, m: Material, smoke: float, far: float) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = s
	n.mesh = q
	n.material_override = m
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = far
	n.set_instance_shader_parameter("smoke", smoke)
	o.add_child(n)

func mend(i: int) -> void:
	if i >= 0 and i < all.size() and all[i].mend < 0.0:
		all[i].mend = 0.0
		solids.remove(all[i].solid)

func mend_all() -> void:
	for i in all.size():
		mend(i)

func left() -> Array:
	return all.filter(func(q): return q.mend < 0.0).map(func(q): return q.pos)

func tick(dt: float) -> void:
	for q in all:
		if q.mend >= 0.0 and q.node:
			q.mend += dt / 2.4
			q.node.scale = Vector3.ONE * q.size * maxf(0.01, 1.0 - q.mend)
			if q.mend >= 1.0:
				q.node.queue_free()
				q.node = null
