class_name World
extends Node3D
## The world as the rest of the game sees it. The rules are in CONTRACT.md; what is behind them may change.
signal map_ready(map_name: String)
signal roots_cleared # all seals of this dungeon are broken, the way to its lord is open
signal chest_opened(map_name: String, id: int, kind: int) # kind: 0 wood, 1 silver, 2 gold
signal warp_lit(map_name: String, id: int)

const Solids = preload("res://scripts/world/solids.gd")
const Gate = preload("res://scripts/world/gate.gd")
const Finds = preload("res://scripts/world/finds.gd")
const Sound = preload("res://scripts/world/sound.gd")
const Chart = preload("res://scripts/world/chart.gd")
const Inside = preload("res://scripts/world/map_inside.gd")
const MAPS := {"metro": preload("res://scripts/world/map_metro.gd"), "tale": preload("res://scripts/world/map_tale.gd"),
	"castle": preload("res://scripts/world/map_castle.gd"), "throne": preload("res://scripts/world/map_throne.gd"),
	"forest": preload("res://scripts/world/map_forest.gd"), "desert": preload("res://scripts/world/map_desert.gd"), "sea": preload("res://scripts/world/map_sea.gd"),
	"station": preload("res://scripts/world/map_station.gd"), "ice": preload("res://scripts/world/map_ice.gd"),
	"guild": Inside, "forge": Inside, "dojo": Inside, "vault": Inside}
const NAMES := {"metro": "เมืองหลัก", "tale": "เมืองในเทพนิยาย", "castle": "ปราสาทจอมมาร", "throne": "ห้องบัลลังก์", "forest": "ป่ายักษ์", "desert": "วิหารทะเลทราย", "sea": "นครใต้ทะเล", "station": "สถานีใต้ดินร้าง", "ice": "ดินแดนน้ำแข็ง",
	"guild": "ศูนย์ฮันเตอร์", "forge": "ร้านตีบวก", "dojo": "โรงฝึกดาบ", "vault": "ห้องสมบัติลับ"}
const DUNGEONS := ["station", "tale", "forest", "ice", "desert", "sea", "castle"] # where the gate of the city can lead, from easy to hard
## light of the day and of an open gate: sun, its strength, shade colour, its strength, haze, its thickness
const LIGHT := {"metro": [[Color(1.0, 0.68, 0.46), 1.55, Color(0.52, 0.50, 0.82), 0.62, Color(0.78, 0.46, 0.42), 0.0012], [Color(0.75, 0.60, 0.85), 0.8, Color(0.40, 0.32, 0.50), 0.8, Color(0.20, 0.06, 0.07), 0.0017]],
	"tale": [[Color(1.0, 0.90, 0.72), 1.70, Color(0.55, 0.58, 0.92), 0.46, Color(0.72, 0.72, 0.92), 0.0009], []],
	"castle": [[Color(0.86, 0.74, 0.96), 1.55, Color(0.50, 0.36, 0.78), 0.80, Color(0.24, 0.045, 0.10), 0.0013], [Color(0.86, 0.74, 0.96), 1.55, Color(0.50, 0.36, 0.78), 0.80, Color(0.24, 0.045, 0.10), 0.0013]],
	"throne": [[Color(1.0, 0.25, 0.16), 0.0, Color(0.55, 0.30, 0.46), 0.9, Color(0.26, 0.04, 0.06), 0.012], [Color(1.0, 0.25, 0.16), 0.0, Color(0.55, 0.30, 0.46), 0.9, Color(0.26, 0.04, 0.06), 0.012]],
	"forest": [[Color(1.0, 0.94, 0.72), 1.55, Color(0.44, 0.62, 0.66), 0.54, Color(0.50, 0.76, 0.76), 0.0015], []],
	"desert": [[Color(1.0, 0.80, 0.52), 1.62, Color(0.50, 0.52, 0.90), 0.46, Color(0.86, 0.62, 0.46), 0.0019], []],
	"sea": [[Color(1.0, 0.97, 0.86), 1.24, Color(0.36, 0.58, 0.92), 0.56, Color(0.020, 0.22, 0.44), 0.0050], []],
	"station": [[Color(0.60, 0.72, 1.0), 0.0, Color(0.27, 0.31, 0.50), 0.92, Color(0.030, 0.040, 0.105), 0.009], []],
	"ice": [[Color(0.86, 0.96, 1.0), 1.0, Color(0.20, 0.37, 0.60), 0.52, Color(0.13, 0.33, 0.50), 0.0032], []],
	"guild": [[Color(0.80, 0.90, 1.0), 0.5, Color(0.62, 0.70, 0.86), 0.62, Color(0.05, 0.07, 0.10), 0.0], []],
	"forge": [[Color(1.0, 0.75, 0.5), 0.35, Color(0.62, 0.52, 0.48), 0.52, Color(0.10, 0.05, 0.03), 0.004], []],
	"dojo": [[Color(1.0, 0.86, 0.66), 0.9, Color(0.72, 0.66, 0.60), 0.66, Color(0.10, 0.08, 0.06), 0.0], []],
	"vault": [[Color(0.75, 0.70, 1.0), 0.25, Color(0.46, 0.42, 0.66), 0.62, Color(0.05, 0.03, 0.09), 0.010], []]}
## low, middle and high sky, clouds in and out of the light, glow of the sun
const SKY := {"metro": [Vector3(1.0, 0.60, 0.36), Vector3(0.62, 0.42, 0.58), Vector3(0.09, 0.17, 0.46), Vector3(1.0, 0.66, 0.50), Vector3(0.42, 0.30, 0.52), Vector3(1.1, 0.6, 0.25)],
	"tale": [Vector3(1.0, 0.80, 0.74), Vector3(0.44, 0.62, 0.94), Vector3(0.09, 0.26, 0.70), Vector3(1.0, 0.96, 0.92), Vector3(0.76, 0.66, 0.86), Vector3(1.1, 0.7, 0.45)],
	"castle": [Vector3(0.74, 0.13, 0.055), Vector3(0.20, 0.030, 0.13), Vector3(0.020, 0.014, 0.085), Vector3(0.70, 0.13, 0.085), Vector3(0.090, 0.022, 0.085), Vector3.ZERO],
	"throne": [Vector3(0.03, 0.008, 0.02), Vector3(0.03, 0.008, 0.02), Vector3(0.02, 0.006, 0.015), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO],
	"forest": [Vector3(0.80, 0.94, 0.86), Vector3(0.36, 0.70, 0.88), Vector3(0.08, 0.32, 0.64), Vector3(1.0, 0.99, 0.94), Vector3(0.62, 0.80, 0.84), Vector3(0.75, 0.8, 0.45)],
	"desert": [Vector3(1.0, 0.70, 0.44), Vector3(0.62, 0.62, 0.72), Vector3(0.12, 0.30, 0.62), Vector3(1.0, 0.88, 0.72), Vector3(0.70, 0.54, 0.58), Vector3(1.3, 0.8, 0.35)],
	"station": [Vector3(0.10, 0.13, 0.30), Vector3(0.05, 0.07, 0.20), Vector3(0.015, 0.02, 0.07), Vector3(0.16, 0.20, 0.42), Vector3(0.03, 0.04, 0.10), Vector3.ZERO],
	"ice": [Vector3(0.36, 0.70, 0.82), Vector3(0.075, 0.24, 0.45), Vector3(0.008, 0.028, 0.105), Vector3(0.40, 0.64, 0.79), Vector3(0.030, 0.085, 0.21), Vector3(0.75, 1.5, 1.6)],
	"sea": [Vector3(0.022, 0.24, 0.46), Vector3(0.025, 0.29, 0.56), Vector3(0.10, 0.56, 0.80), Vector3(0.04, 0.34, 0.62), Vector3(0.025, 0.28, 0.54), Vector3.ZERO]}
## The day of the home city: hour, light, sky, lit windows, stars, moon.
const DAY := [
	[0.0, [Color(0.45, 0.56, 0.95), 0.95, Color(0.34, 0.42, 0.72), 1.15, Color(0.040, 0.050, 0.105), 0.0020], [Vector3(0.10, 0.17, 0.36), Vector3(0.030, 0.065, 0.20), Vector3(0.008, 0.016, 0.075), Vector3(0.12, 0.17, 0.34), Vector3(0.035, 0.055, 0.15), Vector3.ZERO], 1.0, 1.0, 1.0],
	[4.8, [Color(0.45, 0.56, 0.95), 0.95, Color(0.34, 0.42, 0.72), 1.15, Color(0.040, 0.050, 0.105), 0.0020], [Vector3(0.12, 0.10, 0.22), Vector3(0.030, 0.045, 0.13), Vector3(0.006, 0.012, 0.040), Vector3(0.10, 0.10, 0.19), Vector3(0.018, 0.022, 0.055), Vector3.ZERO], 1.0, 1.0, 0.7],
	[6.3, [Color(1.0, 0.72, 0.62), 1.15, Color(0.46, 0.50, 0.74), 0.78, Color(0.42, 0.33, 0.40), 0.0021], [Vector3(0.95, 0.52, 0.38), Vector3(0.38, 0.36, 0.56), Vector3(0.06, 0.13, 0.34), Vector3(0.95, 0.58, 0.50), Vector3(0.22, 0.20, 0.32), Vector3(0.9, 0.5, 0.3)], 0.55, 0.0, 0.0],
	[8.5, [Color(1.0, 0.94, 0.82), 1.62, Color(0.46, 0.60, 0.90), 0.46, Color(0.46, 0.66, 0.90), 0.00085], [Vector3(0.56, 0.78, 0.94), Vector3(0.19, 0.47, 0.88), Vector3(0.045, 0.20, 0.64), Vector3(0.98, 0.97, 0.96), Vector3(0.58, 0.70, 0.88), Vector3(0.45, 0.40, 0.30)], 0.10, 0.0, 0.0],
	[15.5, [Color(1.0, 0.91, 0.74), 1.65, Color(0.47, 0.60, 0.88), 0.46, Color(0.52, 0.66, 0.84), 0.00085], [Vector3(0.66, 0.73, 0.82), Vector3(0.25, 0.45, 0.76), Vector3(0.065, 0.19, 0.52), Vector3(0.96, 0.94, 0.94), Vector3(0.55, 0.60, 0.70), Vector3(0.6, 0.45, 0.28)], 0.10, 0.0, 0.0],
	[17.8, [], [], 0.85, 0.0, 0.0], # the evening of LIGHT and SKY
	[18.6, [], [], 0.90, 0.15, 0.0],
	[20.0, [Color(0.45, 0.56, 0.95), 0.95, Color(0.34, 0.42, 0.72), 1.15, Color(0.040, 0.050, 0.105), 0.0020], [Vector3(0.16, 0.18, 0.38), Vector3(0.040, 0.070, 0.21), Vector3(0.009, 0.017, 0.080), Vector3(0.15, 0.17, 0.34), Vector3(0.040, 0.055, 0.15), Vector3.ZERO], 1.0, 0.9, 0.9],
	[24.0, [], [], 1.0, 1.0, 1.0]]
## How soft the shade is, and how high clouds pile up on the horizon.
const SOFT := {"metro": 1.20, "tale": 1.12, "forest": 1.05, "desert": 1.05, "sea": 1.05, "ice": 1.0, "castle": 0.90}
const HEAP := {"metro": 0.30, "tale": 0.46, "forest": 0.34, "desert": 0.26, "castle": 0.36, "ice": 0.26}
## Worlds painted in clear colours: no heavy grading over them.
const CLEAR := ["metro", "tale", "forest", "ice", "desert", "sea", "castle", "station", "throne", "guild", "forge", "dojo", "vault"]
const MOON := {"castle": Vector4(0.16, 0.42, -1.0, 0.17)}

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
var finds := Finds.new()
var sound := Sound.new()
var guards: Array = [] # where guardians still stand: set by the game, shown on the small map
var chart := Chart.new()
var came_from := "metro"
var hour := 17.8 # time of day in the city, 0..24
var clock_speed := 1.0 / 60.0 # hours per second: a day lasts 24 minutes. 0 stops the clock.
var _light: Array = []
var _grade: GradientTexture1D
var _night := 0.85
var _shown := -1.0
var _who := Vector3.ZERO

func _ready() -> void:
	sky.shader = load("res://shaders/world/sky.gdshader")
	sky.set_shader_parameter("noise", load("res://assets/world/fx_noise.png"))
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_64
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL # reflections follow the time of day a little per frame
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.glow_intensity = 0.85
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.16
	var g := Gradient.new() # shade leans to blue and violet, light stays clean
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.35, 0.70, 1.0])
	g.colors = PackedColorArray([Color(0.010, 0.010, 0.026), Color(0.104, 0.110, 0.172), Color(0.325, 0.335, 0.395), Color(0.705, 0.700, 0.715), Color(1, 1, 1)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	_grade = gt
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	sun.look_at_from_position(Vector3(-0.85, 0.75, 0.42), Vector3.ZERO)
	fill.light_cull_mask = 2
	fill.light_color = Color(0.72, 0.80, 1.0)
	fill.light_energy = 1.6
	fill.shadow_enabled = false
	add_child(fill)
	gate = Gate.new()
	add_child(gate)
	add_child(finds)
	add_child(sound)
	finds.chest_opened.connect(func(m, i, k): chest_opened.emit(m, i, k))
	finds.warp_lit.connect(func(m, i): warp_lit.emit(m, i))
	set_quality(level)

## Walls and floors answer at once; the picture is complete when map_ready comes.
func load_map(n: String) -> void:
	if not MAPS.has(n):
		push_warning("World: map '%s' is not made yet, metro is shown" % n)
		n = "metro"
	if map:
		map.queue_free()
	ready_now = false
	if map_name != "" and map_name != n:
		came_from = map_name
	map_name = n
	var pure := n in CLEAR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if pure else Environment.TONE_MAPPER_ACES
	env.tonemap_white = 2.6 if pure else 5.0
	env.adjustment_contrast = 1.03 if pure else 1.12
	env.adjustment_saturation = 1.14 if pure else 1.16
	sky.set_shader_parameter("tidy", 1.0 if pure else 0.0)
	env.adjustment_color_correction = null if pure else _grade
	solids.clear()
	guards.clear()
	gate.open = false
	gate.k = 0.0
	gate.visible = false
	map = MAPS[n].new()
	map.called = n
	map.back = came_from
	add_child(map)
	map.plan(solids)
	finds.plan(map, n if n != "vault" else "vault." + came_from, solids) # every dungeon has its own hidden room
	gate.place(map.GATE, map.GATE_SCALE, map.GATE_CALM)
	if map.has_signal("roots_cleared"):
		map.roots_cleared.connect(func(): roots_cleared.emit())
	_shown = -1.0
	_paint_day()
	_mood(0.0)
	_tune()
	var mine := map
	await map.build()
	if map != mine or not is_instance_valid(mine):
		return
	finds.build()
	map.daylight(_night)
	set_quality(level)
	ready_now = true
	if DUNGEONS.has(n) or n == "throne": # the way back always stands open
		set_gate(true, "castle" if n == "throne" else "metro")
	chart.draw(self)
	map_ready.emit(n)

## Called every frame with the place and speed of the player.
func focus(pos: Vector3, vel: Vector3) -> void:
	_who = pos
	if map:
		map.focus(pos, vel)
		if map.grass and ready_now:
			map.grass.follow(pos)

func _process(dt: float) -> void:
	if map == null:
		return
	map.tick(dt)
	finds.tick(dt)
	if map_name == "metro" and clock_speed != 0.0:
		hour = fposmod(hour + dt * clock_speed, 24.0)
		if absf(hour - _shown) > 0.012:
			_paint_day()
			_mood(gate.k)
			_tune()
	sound.gate(gate.position, gate.k)
	var cam := get_viewport().get_camera_3d()
	if cam:
		fill.global_basis = cam.global_basis * Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, 0.35)
		gate.clear_view(cam.global_position, _who)
	if gate.tick(dt):
		_mood(gate.k)

func _mood(k: float) -> void:
	var a := _light
	var b: Array = LIGHT[map_name][1]
	if b.is_empty():
		b = a
	sun.light_color = a[0].lerp(b[0], k)
	sun.light_energy = lerpf(a[1], b[1], k) * 1.12
	env.ambient_light_color = a[2].lerp(b[2], k)
	env.ambient_light_energy = lerpf(a[3], b[3], k) * SOFT.get(map_name, 0.80) # deep shade, crisp light
	env.fog_light_color = a[4].lerp(b[4], k)
	env.fog_density = lerpf(a[5], b[5], k)
	sky.set_shader_parameter("wound", 0.0 if map.GATE_CALM else k)
	sky.set_shader_parameter("wound_tint", gate.sky_tint())
	map.danger(gate.open, k)

## Colours of this map, or of this hour in the home city.
func _paint_day() -> void:
	_shown = hour
	var l: Array = LIGHT[map_name][0]
	var s: Array = SKY.get(map_name, SKY.throne)
	var moon: Vector4 = MOON.get(map_name, Vector4(0, 0.4, -1, 0))
	var stars := 0.0
	_night = 0.85
	if map_name == "metro":
		var i := 0
		while DAY[i + 1][0] <= hour:
			i += 1
		var u := smoothstep(0.0, 1.0, inverse_lerp(DAY[i][0], DAY[i + 1][0], hour))
		l = _blend(_day(i, 1), _day(i + 1, 1), u)
		s = _blend(_day(i, 2), _day(i + 1, 2), u)
		_night = lerpf(DAY[i][3], DAY[i + 1][3], u)
		stars = lerpf(DAY[i][4], DAY[i + 1][4], u)
		var m := lerpf(DAY[i][5], DAY[i + 1][5], u)
		var a := (hour if hour < 12.0 else hour - 24.0) * 0.13
		moon = Vector4(0.35 + a, 0.55 - absf(a) * 0.3, -1.0, 0.045 * m)
		var high := 0.75 + 0.5 * maxf(0.0, cos((hour - 12.0) / 12.0 * PI))
		sun.look_at_from_position(Vector3(-0.85, high, 0.42), Vector3.ZERO)
	else:
		sun.look_at_from_position(map.SUN if "SUN" in map else Vector3(-0.85, 0.75, 0.42), Vector3.ZERO)
	_light = l
	for i in 6:
		sky.set_shader_parameter(["low", "mid", "high", "cloud_lit", "cloud_dark", "sun"][i], s[i])
	sky.set_shader_parameter("moon", moon)
	sky.set_shader_parameter("moon_tint", Vector3(0.85, 0.90, 1.0) if map_name == "metro" else Vector3(1.0, 0.22, 0.10))
	sky.set_shader_parameter("stars", stars)
	sky.set_shader_parameter("heap", HEAP.get(map_name, 0.0))
	fill.light_energy = lerpf(1.6, 2.7, smoothstep(0.55, 1.0, _night)) if map_name == "metro" else (2.2 if map_name in ["castle", "throne", "station"] else 1.7)
	map.daylight(_night)

static func _day(i: int, part: int) -> Array:
	if not DAY[i][part].is_empty():
		return DAY[i][part]
	return DAY[0][part] if i == DAY.size() - 1 else (LIGHT.metro[0] if part == 1 else SKY.metro)

static func _blend(a: Array, b: Array, u: float) -> Array:
	var o := []
	for i in a.size():
		o.append(lerp(a[i], b[i], u))
	return o

func _tune() -> void:
	if map_name != "metro":
		sound.scene(map_name)
	elif gate.open:
		sound.scene("danger")
	else:
		sound.scene("night" if hour < 6.0 or hour > 19.2 else "metro")

## 0..24. The city changes at once.
func set_time(h: float) -> void:
	hour = fposmod(h, 24.0)
	if map:
		_paint_day()
		_mood(gate.k)
		_tune()

func time_text() -> String:
	return "%02d:%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)]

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
		pos = map.push(map.bound(pos), r)
	return solids.push(pos, r)

func ray(from: Vector3, to: Vector3) -> float:
	var k := solids.ray(from, to)
	if map and not solids.flat: # hills: walk along the line
		var n := clampi(int(from.distance_to(to) * k / 0.8), 4, 40)
		for i in range(1, n + 1):
			var u := k * i / n
			var p := from.lerp(to, u)
			if p.y < map.height(p.x, p.z) + 0.15:
				return k * (i - 1) / n
	return k

func ceiling() -> float:
	return map.top() if map else 100.0

func spawn() -> Transform3D:
	return map.spawn() if map else Transform3D.IDENTITY

## Where to appear when one comes from another map: at the door that leads back there, or at the start.
func arrival() -> Transform3D:
	for e in exits():
		if e.to == came_from and e.has("out"):
			map.focus(e.out.origin, Vector3.ZERO) # the ceiling there may differ
			return e.out
	return spawn()

# ---------------------------------------------------------------- gate and dungeons
func set_gate(open: bool, to := "tale") -> void:
	if open != gate.open and not gate.calm:
		sound.play("gate_open" if open else "gate_close", gate.position + Vector3(0, 8, 0), 4.0)
	gate.set_open(open, to)
	if map:
		_mood(gate.k)
		_tune()

func gate_pos() -> Vector3:
	return gate.position

## Where the monsters want to go.
func targets() -> Array:
	return map.targets() if map else []

## Seals that keep the lord of the dungeon safe: thorn roots, spirit stones, sun obelisks, pearls. Empty elsewhere.
func roots() -> Array:
	return map.roots() if map and map.has_method("roots") else []

## Call it when the players have cut root i. After the last one the veil before the hall falls.
func break_root(i: int) -> void:
	if root_alive(i):
		sound.play("seal", roots()[i], 3.0)
		map.break_root(i)

func root_alive(i: int) -> bool:
	return map != null and map.has_method("root_alive") and map.root_alive(i)

## Where the lord of the dungeon waits.
## In the castle every floor n has its own; without n it is the highest open floor.
func boss_pos(n := -1) -> Vector3:
	return map.boss_pos(n) if map and map.has_method("boss_pos") else Vector3.ZERO

## Free places where groups of foes can wait.
func camps(n := 0) -> Array:
	return map.camps(n) if map else []

## Ways to other maps: [{pos, size, to}]; to "gate" = where the open gate leads.
func exits() -> Array:
	return map.exits() if map else []

## The map behind the exit at this place, or "". A gate counts only when it stands wide open.
func exit_at(p: Vector3) -> String:
	for e in exits():
		var d: Vector3 = (p - e.pos).rotated(Vector3.UP, -e.get("yaw", 0.0))
		if absf(d.x) < e.size.x * 0.5 and absf(d.z) < e.size.z and d.y > -1.0 and d.y < e.size.y:
			if e.pos.distance_to(gate.position) < 1.0 and gate.k < 1.0:
				continue
			return gate.to if e.to == "gate" else e.to
	return ""

## True on lava.
func hurts(p: Vector3) -> bool:
	return map != null and map.hurts(p)

func floor_count() -> int:
	return map.floor_count() if map and map.has_method("floor_count") else 1

func floor_of(y: float) -> int:
	return map.floor_of(y) if map and map.has_method("floor_of") else 0

## Where to start again on floor n of the castle.
func spawn_at(n: int) -> Transform3D:
	return map.spawn_at(n) if map and map.has_method("spawn_at") else spawn()

## Floating rocks round the castle, good for chests.
func isles() -> Array:
	return map.isles() if map and map.has_method("isles") else []

## Places inside a building where the game can offer something: [{pos, name}].
func spots() -> Array:
	return map.spots() if map and map.has_method("spots") else []

## Lifts the barrier below floor n of the castle.
func open_floor(n: int) -> void:
	if map and map.has_method("open_floor"):
		if n > map.opened:
			sound.play("seal", Vector3.INF, 3.0)
		map.open_floor(n)

# ---------------------------------------------------------------- things to find
## [{pos, yaw, kind, open}]
func chests() -> Array:
	return finds.chests

func near_chest(p: Vector3) -> int:
	return finds.near_chest(p)

## Returns 0 wood, 1 silver, 2 gold, or -1 when it is empty.
func open_chest(i: int) -> int:
	var k := finds.open_chest(i)
	if k >= 0:
		sound.play("chest", finds.chests[i].pos)
	return k

## [{pos, yaw, name, on}]
func warps() -> Array:
	return finds.warps

func near_warp(p: Vector3) -> int:
	return finds.near_warp(p)

func light_warp(i: int) -> bool:
	var ok := finds.light_warp(i)
	if ok:
		sound.play("warp", finds.warps[i].pos, 2.0)
	return ok

## The place beside stone i. Only stones that have been lit can be used.
func warp_to(i: int) -> Transform3D:
	sound.play("warp", finds.warps[i].pos)
	map.focus(finds.out_of(i).origin, Vector3.ZERO)
	return finds.out_of(i)

## Everything found so far, for the save file. Call load_found before load_map.
func found() -> Dictionary:
	return finds.got.duplicate()

func load_found(d: Dictionary) -> void:
	finds.got = d.duplicate()

# ---------------------------------------------------------------- damage in the city
## A monster has struck here. Fire and rubble stay until mended. Returns the number of the damage.
func strike(p: Vector3, size := 1.0) -> int:
	if map == null or not map.has_method("strike"):
		return -1
	sound.play("crash", p, 4.0)
	return map.strike(p, size)

func damage() -> Array:
	return map.wreck.left() if map and "wreck" in map else []

func mend(i := -1) -> void:
	if map and "wreck" in map and not damage().is_empty():
		sound.play("repair")
		if i < 0:
			map.wreck.mend_all()
		else:
			map.wreck.mend(i)

# ---------------------------------------------------------------- the small map
## [{pos, kind, name}]; kind: gate, door, root, boss, guard, chest, warp, fire
func marks() -> Array:
	var o := []
	if map == null:
		return o
	if gate.open:
		o.append({"pos": gate.position, "kind": "gate", "name": NAMES.get(gate.to, "")})
	for e in exits():
		if e.has("w"):
			o.append({"pos": e.pos, "kind": "door", "name": NAMES.get(e.to, "")})
	for i in roots().size():
		if root_alive(i):
			o.append({"pos": roots()[i], "kind": "root", "name": ""})
	if map.has_method("boss_pos"):
		o.append({"pos": boss_pos(), "kind": "boss", "name": ""})
	for q in guards:
		o.append({"pos": q, "kind": "guard", "name": ""})
	for c in finds.chests:
		if not c.open:
			o.append({"pos": c.pos, "kind": "chest", "name": ""})
	for w in finds.warps:
		o.append({"pos": w.pos, "kind": "warp" if w.on else "warp_off", "name": w.name})
	for p in damage():
		o.append({"pos": p, "kind": "fire", "name": ""})
	return o
## 0 light, 1 medium, 2 beautiful
func set_quality(q: int) -> void:
	level = clampi(q, 0, 2)
	sun.shadow_enabled = level > 0
	sun.directional_shadow_max_distance = [0.0, 45.0, 90.0][level]
	env.glow_enabled = level > 0
	gate.set_quality(level)
	if map:
		map.set_quality(level)
