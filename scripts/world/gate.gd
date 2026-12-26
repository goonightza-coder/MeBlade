extends Node3D
## The dungeon gate: a torn archway that stands on the ground, black shards round it, cracked ground and a storm above.
## Nobody has to fly to go in: its foot is on the floor and as wide as its middle.
const Kit = preload("res://scripts/world/kit.gd")
const W := 22.0
const H := 35.0
const FOOT := 0.6 # the picture reaches a little into the ground, so that no slope shows a gap
const T_OPEN := 2.4
## colours of the way to each dungeon: deep, fire, rim, cracks, storm, lamp, sky
const LOOK := {
	"tale": [Vector3(0.05, 0.01, 0.12), Vector3(1.0, 0.16, 0.62), Vector3(2.6, 0.9, 2.2), Vector3(1.1, 0.22, 1.0), Vector3(0.55, 0.08, 0.42), Color(1.0, 0.30, 0.85), Vector3(1.0, 0.8, 2.6)],
	"castle": [Vector3(0.10, 0.004, 0.02), Vector3(1.3, 0.13, 0.05), Vector3(3.0, 0.75, 0.22), Vector3(1.6, 0.28, 0.06), Vector3(0.75, 0.09, 0.04), Color(1.0, 0.24, 0.10), Vector3(1.0, 1.0, 1.0)],
	"forest": [Vector3(0.01, 0.06, 0.03), Vector3(0.12, 0.85, 0.25), Vector3(1.2, 2.7, 1.3), Vector3(0.15, 1.0, 0.35), Vector3(0.05, 0.42, 0.14), Color(0.40, 1.0, 0.50), Vector3(0.55, 1.9, 0.8)],
	"desert": [Vector3(0.10, 0.04, 0.005), Vector3(1.2, 0.55, 0.08), Vector3(3.0, 1.9, 0.6), Vector3(1.4, 0.65, 0.08), Vector3(0.62, 0.30, 0.05), Color(1.0, 0.72, 0.28), Vector3(1.1, 2.1, 0.7)],
	"sea": [Vector3(0.005, 0.04, 0.12), Vector3(0.08, 0.60, 1.1), Vector3(0.8, 2.3, 3.0), Vector3(0.08, 0.70, 1.2), Vector3(0.04, 0.24, 0.48), Color(0.30, 0.80, 1.0), Vector3(0.35, 1.9, 2.6)],
	"station": [Vector3(0.01, 0.02, 0.12), Vector3(0.16, 0.34, 1.3), Vector3(1.0, 1.7, 3.2), Vector3(0.16, 0.42, 1.4), Vector3(0.06, 0.14, 0.60), Color(0.36, 0.58, 1.0), Vector3(0.45, 1.3, 3.0)],
	"ice": [Vector3(0.02, 0.06, 0.12), Vector3(0.30, 0.75, 1.1), Vector3(1.9, 2.6, 3.0), Vector3(0.35, 0.90, 1.3), Vector3(0.16, 0.36, 0.52), Color(0.65, 0.90, 1.0), Vector3(0.7, 2.4, 3.0)],
	"metro": [Vector3(0.01, 0.03, 0.12), Vector3(0.10, 0.55, 1.2), Vector3(0.9, 2.0, 3.0), Vector3(0.12, 0.6, 1.3), Vector3(0.05, 0.2, 0.5), Color(0.35, 0.72, 1.0), Vector3(1.0, 1.0, 1.0)],
}
const VIEW := ["tale", "castle", "metro", "forest", "desert", "sea", "station", "ice"]
var to := ""
var open := false
var k := 0.0 # 0 closed .. 1 open
var rift := ShaderMaterial.new()
var hole := MeshInstance3D.new()
var crack := ShaderMaterial.new()
var storm := ShaderMaterial.new()
var shards: Array = []
var lamp := OmniLight3D.new()
var sky_node := MeshInstance3D.new()
var ground := MeshInstance3D.new()
var embers := GPUParticles3D.new()
var calm := false
var _t := 0.0
var _far := 1.0 # the storm keeps its size when the gate is smaller

func _ready() -> void:
	var n: Texture2D = load("res://assets/world/fx_noise.png")
	for q in [[rift, "rift"], [crack, "crack"], [storm, "vortex"]]:
		q[0].shader = load("res://shaders/world/%s.gdshader" % q[1])
		q[0].set_shader_parameter("noise", n)
	var qm := QuadMesh.new()
	qm.size = Vector2(W, H)
	hole.mesh = qm
	hole.material_override = rift
	hole.position.y = H * 0.5 - FOOT
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hole)
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * W * 2.6
	ground.mesh = pm
	ground.material_override = crack
	ground.position = Vector3(0, 0.06, 4)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var vm := PlaneMesh.new()
	vm.size = Vector2.ONE * 260
	sky_node.mesh = vm
	sky_node.material_override = storm
	sky_node.position.y = 175
	sky_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky_node)
	_shards()
	lamp.omni_range = 38.0
	lamp.position = Vector3(0, H * 0.35, 7)
	lamp.shadow_enabled = false
	add_child(lamp)
	_embers()
	visible = false

func _shards() -> void:
	var b := StandardMaterial3D.new()
	b.albedo_color = Color(0.035, 0.025, 0.040)
	b.roughness = 0.35
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 20: # over the arch and down both sides
		var a := lerpf(-0.72, PI + 0.72, i / 19.0) + r.randf_range(-0.05, 0.05)
		var s := r.randf_range(0.6, 1.5) * H * 0.10
		var kit := Kit.new()
		kit.lathe(b, Transform3D.IDENTITY, [Vector2(0.02, -s), Vector2(s * 0.36, -s * 0.2), Vector2(s * 0.30, s * 0.3), Vector2(0.02, s * 1.7)], 5)
		var at := Vector3((cos(a) if a > 0.0 and a < PI else signf(cos(a))) * W * 0.53, H * 0.44 + sin(a) * H * 0.55, r.randf_range(-1.0, 1.0))
		if at.y < 5.0: # nothing may hang where people walk in
			continue
		var m := kit.commit(self, false)
		m.basis = Basis(Vector3(0, 0, 1), a - PI / 2 + r.randf_range(-0.5, 0.5))
		m.position = at
		shards.append([m, at, r.randf() * TAU])

func _embers() -> void:
	embers.amount = 40
	embers.lifetime = 4.0
	embers.visibility_aabb = AABB(Vector3(-25, -2, -12), Vector3(50, 55, 30))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(W * 0.7, 1.0, 6.0)
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 7.0
	pm.gravity = Vector3(0, 0.6, 0)
	pm.scale_min = 0.4
	embers.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.35
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_texture = load("res://assets/world/glow.png")
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = sm
	embers.draw_pass_1 = q
	embers.position.y = 1.0
	add_child(embers)

func place(p: Vector3, size: float, quiet: bool) -> void:
	position = p
	scale = Vector3.ONE * size
	calm = quiet
	lamp.omni_range = 38.0 * size
	sky_node.visible = not calm
	_far = 1.0 / size
	sky_node.position.y = 175.0 * _far

func set_open(on: bool, where: String) -> void:
	if on and where != to:
		to = where
		var l: Array = LOOK.get(where, LOOK.castle)
		rift.set_shader_parameter("deep", l[0])
		rift.set_shader_parameter("fire", l[1])
		rift.set_shader_parameter("rim", l[2])
		rift.set_shader_parameter("view", load("res://assets/world/view_%s.jpg" % (where if VIEW.has(where) else "castle")))
		crack.set_shader_parameter("hot", l[3])
		storm.set_shader_parameter("hot", l[4])
		lamp.light_color = l[5]
		(embers.draw_pass_1 as QuadMesh).material.albedo_color = l[5].lightened(0.3)
	open = on
	if on:
		visible = true

func sky_tint() -> Vector3:
	return LOOK.get(to, LOOK.castle)[6]

func set_quality(level: int) -> void:
	sky_node.visible = level > 0 and not calm
	embers.emitting = level > 0

## True while the look of the world has to follow.
## The gate never stands between the camera and the one who is played: just arrived, or fighting with the back to it.
func clear_view(eye: Vector3, who: Vector3) -> void:
	var a := eye.z - position.z
	var b := who.z - position.z
	var hide := a * b < 0.0 and absf(a) < 9.0 and absf(b) < 9.0 and absf(eye.x - position.x) < W * scale.x
	hole.visible = not hide
	embers.visible = not hide
	for s in shards:
		s[0].visible = not hide

func tick(dt: float) -> bool:
	var was := k
	k = move_toward(k, 1.0 if open else 0.0, dt / T_OPEN)
	if not visible:
		return false
	_t += dt
	var e := 1.0 - pow(1.0 - k, 3.0)
	rift.set_shader_parameter("grow", e)
	ground.scale = Vector3.ONE * maxf(e, 0.01)
	sky_node.scale = Vector3.ONE * maxf(e, 0.01) * _far
	lamp.light_energy = 7.0 * e * (0.9 + 0.1 * sin(_t * 7.0))
	for s in shards:
		var out: Vector3 = s[1]
		s[0].position = Vector3(0, H * 0.46, 0).lerp(out, e) + Vector3(0, sin(_t * 0.9 + s[2]) * 0.35, 0)
		s[0].scale = Vector3.ONE * maxf(e, 0.01)
	if k <= 0.0:
		visible = false
	return k != was
