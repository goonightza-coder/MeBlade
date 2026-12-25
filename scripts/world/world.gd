class_name World
extends Node3D
## The world as the rest of the game sees it. The rules are in CONTRACT.md; what is behind them may change.
signal map_ready(map_name: String)
signal roots_cleared # the way to the queen of the fairy-tale city is open

const Solids = preload("res://scripts/world/solids.gd")
const Gate = preload("res://scripts/world/gate.gd")
const MAPS := {"metro": preload("res://scripts/world/map_metro.gd"), "tale": preload("res://scripts/world/map_tale.gd")}
## light of the day and of an open gate: sun, its strength, shade colour, its strength, haze, its thickness
const LIGHT := {"metro": [[Color(1.0, 0.70, 0.48), 1.35, Color(0.36, 0.46, 0.74), 0.75, Color(0.30, 0.20, 0.24), 0.0017], [Color(0.75, 0.60, 0.85), 0.8, Color(0.40, 0.32, 0.50), 0.8, Color(0.20, 0.06, 0.07), 0.0017]],
	"tale": [[Color(1.0, 0.72, 0.62), 1.7, Color(0.60, 0.48, 0.84), 0.72, Color(0.42, 0.22, 0.40), 0.0011], [Color(1.0, 0.72, 0.62), 1.7, Color(0.60, 0.48, 0.84), 0.72, Color(0.42, 0.22, 0.40), 0.0011]]}
## low, middle and high sky, clouds in and out of the light, glow of the sun
const SKY := {"metro": [Vector3(0.85, 0.36, 0.16), Vector3(0.20, 0.17, 0.36), Vector3(0.018, 0.035, 0.13), Vector3(0.80, 0.33, 0.22), Vector3(0.07, 0.07, 0.15), Vector3(1.0, 0.45, 0.15)],
	"tale": [Vector3(0.80, 0.32, 0.40), Vector3(0.40, 0.17, 0.46), Vector3(0.060, 0.055, 0.26), Vector3(0.95, 0.52, 0.52), Vector3(0.30, 0.16, 0.42), Vector3(1.0, 0.5, 0.45)]}

var map_name := ""
var map: Node3D
var solids := Solids.new()
var gate: Gate
var env := Environment.new()
var sky := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var fill := DirectionalLight3D.new() # follows the camera and lights only people (layer 2)
var level := 1
var ready_now := false

func _ready() -> void:
	sky.shader = load("res://shaders/world/sky.gdshader")
	sky.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.glow_intensity = 0.6
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	sun.look_at_from_position(Vector3(-0.85, 0.75, 0.42), Vector3.ZERO)
	fill.light_cull_mask = 2
	fill.light_color = Color(0.72, 0.80, 1.0)
	fill.light_energy = 1.5
	fill.shadow_enabled = false
	add_child(fill)
	gate = Gate.new()
	add_child(gate)
	set_quality(level)

## Walls and floors answer at once; the picture is complete when map_ready comes.
func load_map(n: String) -> void:
	if not MAPS.has(n):
		push_warning("World: map '%s' is not made yet, metro is shown" % n)
		n = "metro"
	if map:
		map.queue_free()
	ready_now = false
	map_name = n
	solids.clear()
	gate.open = false
	gate.k = 0.0
	gate.visible = false
	map = MAPS[n].new()
	add_child(map)
	map.plan(solids)
	gate.place(map.GATE, map.GATE_SCALE, map.GATE_CALM)
	if map.has_signal("roots_cleared"):
		map.roots_cleared.connect(func(): roots_cleared.emit())
	for i in 6:
		sky.set_shader_parameter(["low", "mid", "high", "cloud_lit", "cloud_dark", "sun"][i], SKY[n][i])
	_mood(0.0)
	var mine := map
	await map.build()
	if map != mine or not is_instance_valid(mine):
		return
	set_quality(level)
	ready_now = true
	map_ready.emit(n)

## Called every frame with the place and speed of the player.
func focus(pos: Vector3, vel: Vector3) -> void:
	if map:
		map.focus(pos, vel)

func _process(dt: float) -> void:
	if map == null:
		return
	map.tick(dt)
	var cam := get_viewport().get_camera_3d()
	if cam:
		fill.global_basis = cam.global_basis * Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, 0.35)
	if gate.tick(dt):
		_mood(gate.k)

func _mood(k: float) -> void:
	var a: Array = LIGHT[map_name][0]
	var b: Array = LIGHT[map_name][1]
	sun.light_color = a[0].lerp(b[0], k)
	sun.light_energy = lerpf(a[1], b[1], k)
	env.ambient_light_color = a[2].lerp(b[2], k)
	env.ambient_light_energy = lerpf(a[3], b[3], k)
	env.fog_light_color = a[4].lerp(b[4], k)
	env.fog_density = lerpf(a[5], b[5], k)
	sky.set_shader_parameter("wound", 0.0 if map.GATE_CALM else k)
	sky.set_shader_parameter("wound_tint", gate.sky_tint())
	map.danger(gate.open, k)

# ---------------------------------------------------------------- ground and walls
func height(x: float, z: float) -> float:
	return map.height(x, z) if map else 0.0

func floor_at(x: float, y: float, z: float) -> float:
	return solids.floor_at(x, y, z, height(x, z))

func blocked(x: float, y: float, z: float, r: float) -> bool:
	return outside(x, z) or solids.blocked(x, y, z, r)

func outside(x: float, z: float) -> bool:
	var p := Vector3(x, 0, z)
	return map != null and map.bound(p).distance_squared_to(p) > 0.0001

func push(pos: Vector3, r: float) -> Vector3:
	if map:
		pos = map.bound(pos)
	return solids.push(pos, r)

func ray(from: Vector3, to: Vector3) -> float:
	return solids.ray(from, to)

func ceiling() -> float:
	return map.TOP if map else 100.0

func spawn() -> Transform3D:
	return map.spawn() if map else Transform3D.IDENTITY

# ---------------------------------------------------------------- gate and dungeons
func set_gate(open: bool, to := "tale") -> void:
	gate.set_open(open, to)
	if map:
		_mood(gate.k)

func gate_pos() -> Vector3:
	return gate.position

## Where the monsters want to go.
func targets() -> Array:
	return map.targets() if map else []

## Thorn roots of the fairy-tale city; empty elsewhere.
func roots() -> Array:
	return map.roots() if map and map.has_method("roots") else []

## Call it when the players have cut root i. After the last one the veil before the hall falls.
func break_root(i: int) -> void:
	if map and map.has_method("break_root"):
		map.break_root(i)

func root_alive(i: int) -> bool:
	return map != null and map.has_method("root_alive") and map.root_alive(i)

## Where the lord of the dungeon waits.
func boss_pos() -> Vector3:
	return map.boss_pos() if map and map.has_method("boss_pos") else Vector3.ZERO

## Lifts the barrier below floor n of the castle.
func open_floor(n: int) -> void:
	if map and map.has_method("open_floor"):
		map.open_floor(n)

## 0 light, 1 medium, 2 beautiful
func set_quality(q: int) -> void:
	level = clampi(q, 0, 2)
	sun.shadow_enabled = level > 0
	sun.directional_shadow_max_distance = [0.0, 45.0, 90.0][level]
	env.glow_enabled = level > 0
	gate.set_quality(level)
	if map:
		map.set_quality(level)
