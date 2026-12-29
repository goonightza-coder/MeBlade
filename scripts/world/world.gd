class_name World
extends Node3D
## The world as the rest of the game sees it. The rules are in CONTRACT.md; what is behind them may change.
signal map_ready(map_name: String)
signal crumbled(at: Vector3, stage: int) # a house of the city gets a hole (1) or its front comes down (2)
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
const LIGHT := {"metro": [[Color(1.0, 0.68, 0.42), 1.62, Color(0.46, 0.52, 0.76), 0.60, Color(0.74, 0.56, 0.56), 0.0014], []],
	"tale": [[Color(1.0, 0.84, 0.6), 1.95, Color(0.6, 0.6, 0.92), 0.58, Color(0.9, 0.76, 0.92), 0.0011], []],
	"castle": [[Color(1.0, 0.74, 0.6), 1.25, Color(0.44, 0.42, 0.8), 0.92, Color(0.5, 0.11, 0.14), 0.0016], [Color(1.0, 0.74, 0.6), 1.25, Color(0.44, 0.42, 0.8), 0.92, Color(0.5, 0.11, 0.14), 0.0016]],
	"throne": [[Color(1.0, 0.25, 0.16), 0.0, Color(0.55, 0.30, 0.46), 0.9, Color(0.26, 0.04, 0.06), 0.012], [Color(1.0, 0.25, 0.16), 0.0, Color(0.55, 0.30, 0.46), 0.9, Color(0.26, 0.04, 0.06), 0.012]],
	"forest": [[Color(1.0, 0.88, 0.6), 2.1, Color(0.36, 0.6, 0.64), 0.54, Color(0.6, 0.84, 0.58), 0.0024], []],
	"desert": [[Color(1.0, 0.76, 0.46), 2.0, Color(0.54, 0.5, 0.84), 0.56, Color(1.0, 0.7, 0.46), 0.0017], []],
	"sea": [[Color(0.92, 1.0, 0.92), 1.6, Color(0.46, 0.68, 0.88), 0.80, Color(0.03, 0.36, 0.6), 0.006], []],
	"station": [[Color(0.6, 0.72, 1.0), 0.0, Color(0.21, 0.3, 0.52), 0.8, Color(0.03, 0.055, 0.13), 0.01], []],
	"ice": [[Color(1.0, 0.86, 0.76), 1.70, Color(0.70, 0.75, 0.86), 1.18, Color(0.44, 0.6, 0.88), 0.0024], []],
	"guild": [[Color(0.80, 0.90, 1.0), 0.5, Color(0.62, 0.70, 0.86), 0.62, Color(0.05, 0.07, 0.10), 0.0], []],
	"forge": [[Color(1.0, 0.75, 0.5), 0.35, Color(0.62, 0.52, 0.48), 0.52, Color(0.10, 0.05, 0.03), 0.004], []],
	"dojo": [[Color(1.0, 0.86, 0.66), 0.9, Color(0.72, 0.66, 0.60), 0.66, Color(0.10, 0.08, 0.06), 0.0], []],
	"vault": [[Color(0.75, 0.70, 1.0), 0.25, Color(0.46, 0.42, 0.66), 0.62, Color(0.05, 0.03, 0.09), 0.010], []]}
## low, middle and high sky, clouds in and out of the light, glow of the sun
const SKY := {"metro": [Vector3(1.12, 0.60, 0.34), Vector3(0.44, 0.42, 0.62), Vector3(0.070, 0.16, 0.44), Vector3(1.12, 0.66, 0.48), Vector3(0.30, 0.27, 0.42), Vector3(1.7, 0.85, 0.36)],
	"tale": [Vector3(1.1, 0.8, 0.66), Vector3(0.52, 0.62, 0.98), Vector3(0.12, 0.26, 0.74), Vector3(1.12, 0.98, 0.9), Vector3(0.78, 0.64, 0.9), Vector3(1.7, 1.1, 0.6)],
	"castle": [Vector3(1.05, 0.24, 0.07), Vector3(0.32, 0.045, 0.12), Vector3(0.03, 0.014, 0.085), Vector3(0.95, 0.24, 0.11), Vector3(0.1, 0.022, 0.07), Vector3(1.3, 0.35, 0.1)],
	"throne": [Vector3(0.03, 0.008, 0.02), Vector3(0.03, 0.008, 0.02), Vector3(0.02, 0.006, 0.015), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO],
	"forest": [Vector3(1.0, 0.98, 0.74), Vector3(0.4, 0.76, 0.88), Vector3(0.08, 0.34, 0.66), Vector3(1.08, 1.04, 0.92), Vector3(0.6, 0.8, 0.82), Vector3(1.5, 1.25, 0.55)],
	"desert": [Vector3(1.25, 0.7, 0.36), Vector3(0.78, 0.56, 0.62), Vector3(0.16, 0.24, 0.6), Vector3(1.2, 0.86, 0.62), Vector3(0.7, 0.46, 0.56), Vector3(2.0, 1.0, 0.36)],
	"station": [Vector3(0.10, 0.13, 0.30), Vector3(0.05, 0.07, 0.20), Vector3(0.015, 0.02, 0.07), Vector3(0.16, 0.20, 0.42), Vector3(0.03, 0.04, 0.10), Vector3.ZERO],
	"ice": [Vector3(1.0, 0.62, 0.56), Vector3(0.3, 0.36, 0.66), Vector3(0.02, 0.05, 0.2), Vector3(0.95, 0.66, 0.72), Vector3(0.14, 0.18, 0.42), Vector3(1.4, 0.85, 0.6)],
	"sea": [Vector3(0.022, 0.24, 0.46), Vector3(0.025, 0.29, 0.56), Vector3(0.10, 0.56, 0.80), Vector3(0.04, 0.34, 0.62), Vector3(0.025, 0.28, 0.54), Vector3.ZERO]}
## The day of the home city: hour, light, sky, lit windows, stars, moon.
const DAY := [
	[0.0, [Color(0.58, 0.70, 1.0), 0.66, Color(0.40, 0.47, 0.66), 0.88, Color(0.055, 0.075, 0.14), 0.0030], [Vector3(0.10, 0.17, 0.36), Vector3(0.030, 0.065, 0.20), Vector3(0.008, 0.016, 0.075), Vector3(0.12, 0.17, 0.34), Vector3(0.035, 0.055, 0.15), Vector3.ZERO], 1.0, 1.0, 1.0],
	[4.8, [Color(0.58, 0.70, 1.0), 0.66, Color(0.40, 0.47, 0.66), 0.88, Color(0.055, 0.075, 0.14), 0.0030], [Vector3(0.12, 0.10, 0.22), Vector3(0.030, 0.045, 0.13), Vector3(0.006, 0.012, 0.040), Vector3(0.10, 0.10, 0.19), Vector3(0.018, 0.022, 0.055), Vector3.ZERO], 1.0, 1.0, 0.7],
	[6.3, [Color(1.0, 0.78, 0.62), 1.55, Color(0.46, 0.55, 0.78), 0.62, Color(0.72, 0.60, 0.70), 0.0024], [Vector3(0.95, 0.52, 0.38), Vector3(0.38, 0.36, 0.56), Vector3(0.06, 0.13, 0.34), Vector3(0.95, 0.58, 0.50), Vector3(0.22, 0.20, 0.32), Vector3(0.9, 0.5, 0.3)], 0.55, 0.0, 0.0],
	[8.5, [Color(1.0, 0.94, 0.84), 1.66, Color(0.58, 0.69, 0.90), 0.46, Color(0.44, 0.64, 0.90), 0.0012], [Vector3(0.48, 0.70, 0.94), Vector3(0.14, 0.40, 0.84), Vector3(0.030, 0.145, 0.52), Vector3(0.98, 0.98, 0.98), Vector3(0.50, 0.57, 0.68), Vector3(0.45, 0.40, 0.30)], 0.10, 0.0, 0.0],
	[15.5, [Color(1.0, 0.87, 0.68), 1.85, Color(0.61, 0.66, 0.80), 0.50, Color(0.60, 0.68, 0.84), 0.0015], [Vector3(0.62, 0.74, 0.88), Vector3(0.22, 0.43, 0.78), Vector3(0.050, 0.165, 0.48), Vector3(0.96, 0.94, 0.94), Vector3(0.55, 0.60, 0.70), Vector3(0.6, 0.45, 0.28)], 0.10, 0.0, 0.0],
	[17.8, [], [], 0.85, 0.0, 0.0], # the evening of LIGHT and SKY
	[18.6, [], [], 0.90, 0.15, 0.0],
	[20.0, [Color(0.58, 0.70, 1.0), 0.66, Color(0.40, 0.47, 0.66), 0.88, Color(0.055, 0.075, 0.14), 0.0030], [Vector3(0.16, 0.18, 0.38), Vector3(0.040, 0.070, 0.21), Vector3(0.009, 0.017, 0.080), Vector3(0.15, 0.17, 0.34), Vector3(0.040, 0.055, 0.15), Vector3.ZERO], 1.0, 0.9, 0.9],
	[24.0, [], [], 1.0, 1.0, 1.0]]
## Where the sun stands, so that light falls from the side and a little against the camera: long shadows, bright rims.
const SUNS := {"metro": Vector3(-0.8, 0.6, -0.34), "tale": Vector3(-0.62, 0.66, -0.52), "forest": Vector3(-0.62, 0.8, -0.42), "desert": Vector3(-0.88, 0.38, -0.36), "ice": Vector3(-0.7, 0.48, -0.5), "sea": Vector3(-0.34, 1.0, -0.3), "castle": Vector3(-0.72, 0.55, -0.5)}
## The mood in the picture: dark tones lean to the first colour, bright ones to the second. How strongly things are parted.
const TONE := {"metro": [Color(0.014, 0.016, 0.024), Color(1.0, 0.99, 0.965)], "tale": [Color(0.036, 0.021, 0.066), Color(1.0, 0.98, 0.95)], "forest": [Color(0.006, 0.030, 0.042), Color(1.0, 0.99, 0.91)],
	"desert": [Color(0.042, 0.018, 0.066), Color(1.0, 0.97, 0.89)], "sea": [Color(0.006, 0.027, 0.072), Color(0.96, 1.0, 0.99)], "ice": [Color(0.009, 0.021, 0.078), Color(1.0, 0.97, 0.95)], "castle": [Color(0.024, 0.007, 0.042), Color(1.0, 0.96, 0.90)],
	"station": [Color(0.006, 0.018, 0.048), Color(1.0, 0.98, 0.94)]}
## How soft the shade is, and how high clouds pile up on the horizon.
const SOFT := {"metro": 1.20, "tale": 1.12, "forest": 1.05, "desert": 1.05, "sea": 1.05, "ice": 1.0, "castle": 0.90}
const HEAP := {"tale": 0.46, "forest": 0.34, "desert": 0.26, "castle": 0.36, "ice": 0.26}
## Worlds of real surfaces: natural colours, soft high clouds.
const REAL := ["metro"]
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
var fine := 1.0 # how finely the land is drawn, 1 = every dot of the screen. Words and buttons are always sharp.
var adapt := OS.has_feature("mobile") # draws a little coarser while the phone cannot keep up
var ready_now := false
var finds := Finds.new()
var sound := Sound.new()
var guards: Array = [] # where guardians still stand: set by the game, shown on the small map
var chart := Chart.new()
var came_from := "metro"
var hour := 17.8 # time of day in the city, 0..24
var clock_speed := 1.0 / 60.0 # hours per second: a day lasts 24 minutes. 0 stops the clock.
var _light: Array = []
var _drop := 0.0 # what was taken off "fine" to stay smooth
var _roof := 0.0 # the least that has to stay off, learnt from this phone
var _slow := 0.0
var _good := 0.0
var _rest := 4.0
var _good_try := false
var _grade: GradientTexture1D
var _night := 0.85
var _shown := -1.0
var _who := Vector3.ZERO
var _since := 0.0 # seconds since the map is ready
var _close := false # an open break is near: only the music knows
var _look := 0.0
var _raid := -1 # the break that stands for the old gate of the city, see set_gate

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
	env.glow_intensity = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.28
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
	sun.light_cull_mask = 0xFFFFF & ~4 # not into the rooms of the city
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
	env.adjustment_contrast = 1.07 if pure else 1.12
	env.adjustment_saturation = 1.24 if n in REAL else 1.16
	sky.set_shader_parameter("real", 1.0 if n in REAL else 0.0)
	env.fog_sun_scatter = 0.08 if n in REAL else 0.28
	if n in REAL:
		env.adjustment_contrast = 1.14
		env.tonemap_white = 3.4
	sky.set_shader_parameter("tidy", 1.0 if pure else 0.0)
	env.adjustment_color_correction = _tone(n) if TONE.has(n) else (null if pure else _grade)
	solids.clear()
	guards.clear()
	gate.open = false
	gate.k = 0.0
	gate.visible = false
	map = MAPS[n].new()
	map.called = n
	map.back = came_from
	if "drill" in map:
		map.drill = drill
	add_child(map)
	map.plan(solids)
	finds.plan(map, n if n != "vault" else "vault." + came_from, solids) # every dungeon has its own hidden room
	if map.has_method("portal_at"): # the gate of the city stands in a frame in the hunters' centre
		gate.place(map.portal_at().origin, 0.205, true, map.portal_at().basis.get_euler().y, 1.14, true)
	else:
		gate.place(map.GATE, map.GATE_SCALE, map.GATE_CALM)
	_raid = -1
	_since = 0.0
	if "havoc" in map:
		map.havoc.fell.connect(func(at: Vector3, stage: int):
			sound.play("crash", at, 9.0 if stage == 2 else 3.0)
			crumbled.emit(at, stage))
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
	_rest = 4.0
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
	if adapt and ready_now:
		_keep_up(dt)
	if map_name == "metro" and clock_speed != 0.0:
		hour = fposmod(hour + dt * clock_speed, 24.0)
		if absf(hour - _shown) > 0.012:
			_paint_day()
			_mood(gate.k)
			_tune()
	_since += dt
	_hum(dt)
	var cam := get_viewport().get_camera_3d()
	if cam:
		fill.global_basis = cam.global_basis * Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, 0.35)
		gate.clear_view(cam.global_position, _who)
	if gate.tick(dt):
		_mood(gate.k)

## Holds the pace: a hot or weak phone gets fewer dots of land instead of a jerky picture. It changes seldom and in small steps.
func _keep_up(dt: float) -> void:
	_rest -= dt
	if _rest > 0.0 or dt > 0.25 or Engine.max_fps <= 0 or get_viewport().disable_3d:
		return
	var due := 1.0 / Engine.max_fps
	_slow = maxf(0.0, _slow + (dt if dt > due * 1.22 else -dt * 0.7))
	_good = _good + dt if dt < due * 1.10 else maxf(0.0, _good - dt * 4.0)
	if _slow > 1.2 and _drop < 0.15:
		if _good_try:
			_roof = _drop + 0.08 # it was better before the last try
			_good_try = false
		_drop = minf(_drop + 0.08, 0.16)
	elif _good > 25.0 and _drop > _roof + 0.01:
		_drop = maxf(_drop - 0.08, _roof)
		_good_try = true
	else:
		return
	_slow = 0.0
	_good = 0.0
	_rest = 3.0
	_sharp()

## How many dots of the land are drawn for this quality. Screens finer than 1080 lines gain nothing one could see.
func _sharp() -> void:
	var v := get_viewport()
	if v == null: return
	var lines := float(mini(DisplayServer.window_get_size().x, DisplayServer.window_get_size().y))
	fine = ([0.70, 0.80, 1.0][level] - _drop) * minf(1.0, 1080.0 / maxf(lines, 1.0))
	if absf(v.scaling_3d_scale - fine) > 0.005:
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		v.scaling_3d_scale = fine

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
	sky.set_shader_parameter("wound", 0.0 if gate.calm else k)
	sky.set_shader_parameter("wound_tint", gate.sky_tint())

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
		# From late in the day until dawn the light comes down the long street in the south: no house stands
		# in its way, so nine tenths of the square lie in it. In the west the roofs would shade most of it.
		var late := smoothstep(15.0, 17.6, hour) + 1.0 - smoothstep(5.0, 8.0, hour)
		var way := deg_to_rad(lerpf(251.0, 338.0, late))
		sun.look_at_from_position(Vector3(sin(way) * 0.91, lerpf(high * 0.72, 0.68, late), cos(way) * 0.91), Vector3.ZERO)
	else:
		sun.look_at_from_position(SUNS[map_name] if SUNS.has(map_name) else map.SUN if "SUN" in map else Vector3(-0.85, 0.75, 0.42), Vector3.ZERO)
	_light = l
	sky.set_shader_parameter("sun_at", sun.global_basis.z)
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
	elif _close:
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
	if map and map.has_method("step_out"):
		return map.step_out(came_from)
	return spawn()

# ---------------------------------------------------------------- gate and dungeons
## In the city this is the old way: one call for the break nearest to the square and the gate in the hunters' centre
## together, for a game that does not know breaks() yet. Such a break closes with mend() or set_gate(false).
func set_gate(open: bool, to := "tale") -> void:
	if map_name == "metro":
		set_portal(to if open else "")
		if open and _since > 0.1: # coming home while the gate stands open is no raid
			open_break(0)
			_raid = 0
		elif not open:
			_end_raid()
		return
	if open != gate.open and not gate.calm:
		sound.play("gate_open" if open else "gate_close", gate.position + Vector3(0, 8, 0), 4.0)
	gate.set_open(open, to)
	if map:
		_mood(gate.k)
		_tune()

func gate_pos() -> Vector3:
	return breaks()[_raid].pos if _raid >= 0 else gate.position

## Where the monsters want to go.
func targets() -> Array:
	if _raid >= 0:
		return break_targets(_raid)
	return map.targets() if map else []

func _end_raid() -> void:
	if _raid >= 0:
		close_break(_raid)
	_raid = -1

# ---------------------------------------------------------------- breaks: monsters come out into the city, nobody goes in
## Where the city can break: [{pos, yaw, out, open}]. out = the way the monsters come out. Empty in all other maps.
func breaks() -> Array:
	return map.breaks() if map and map.has_method("breaks") else []

func open_break(i: int) -> void:
	if map and map.has_method("open_break") and map.open_break(i, true):
		sound.play("gate_open", breaks()[i].pos + Vector3(0, 4, 0), 4.0)
		sound.play("crash", breaks()[i].pos + Vector3(0, 1, 0), 2.0)
		_look = 0.0

func close_break(i: int) -> void:
	if map and map.has_method("open_break") and map.open_break(i, false):
		sound.play("gate_close", breaks()[i].pos + Vector3(0, 4, 0), 4.0)
		_look = 0.0

## Fronts of houses that the monsters of break i go for, each in a straight line from it.
func break_targets(i: int) -> Array:
	return map.break_targets(i) if map and map.has_method("break_targets") else []

## The gate in the hunters' centre leads to this dungeon; "" closes it. exit_at answers when it stands wide open.
func set_portal(to: String) -> void:
	if map_name != "metro":
		return
	var on := to != ""
	if on != gate.open or (on and to != gate.to):
		sound.play("gate_open" if on else "gate_close", gate.position + Vector3(0, 3, 0), 0.0)
		if on and gate.open:
			gate.k = 0.0 # it opens anew on another land
	gate.set_open(on, to if on else gate.to)

func portal_pos() -> Vector3:
	return gate.position

## The nearest open break or gate hums, and close to a break the music turns.
func _hum(dt: float) -> void:
	var at := gate.position
	var k := gate.k
	if map_name == "metro":
		var d := _who.distance_to(at) if k > 0.0 else INF
		var near := INF
		for i in map.wounds.size():
			var q = map.wounds[i]
			if q.k > 0.0:
				var e := _who.distance_to(q.position)
				if q.open:
					near = minf(near, e)
				if e < d:
					d = e
					at = q.position
					k = q.k
		_look -= dt
		if _look <= 0.0:
			_look = 0.5
			var was := _close
			_close = near < (90.0 if was else 70.0)
			if was != _close:
				_tune()
	sound.gate(at, k)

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

## Set it to true when the game knows the training ground in the city (see WORLD.md).
var drill := false:
	set(v):
		drill = v
		if map and "drill" in map:
			map.drill = v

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

## A blow of a hero or a spell. Adds up on the house beside it: at 1 a hole, at 2 its front comes down. No fire of its own.
## Returns what that house has come to: 0 nothing there, 1 a hole, 2 fallen.
func smash(p: Vector3, power := 0.35, reach := 6.0) -> int:
	return map.havoc.hit(p, power, reach) if map and "havoc" in map else 0

## Is there a house that can fall, no further than reach from p?
func house_by(p: Vector3, reach := 6.0) -> bool:
	return map != null and "havoc" in map and map.havoc._beside(p, reach) != null

## Where people stand: no house is put back on top of them.
func people_at(l: Array) -> void:
	if map and "havoc" in map:
		map.havoc.people = l

## Only the houses and the road; fires and breaks stay as they are.
func mend_houses() -> void:
	if map and "havoc" in map:
		if not ruins().is_empty():
			sound.play("repair")
		map.havoc.mend_all()

## A mark on the road of the city. kind: 0 cracks, 1 burnt, 2 a long cut along yaw.
func scar(p: Vector3, size := 5.0, kind := 0, yaw := 0.0) -> void:
	if map and "havoc" in map and p.y < 0.6:
		map.havoc.scar(Vector3(p.x, 0.0, p.z), size, kind, yaw)

## Houses that are open or have fallen: [{pos, stage}]
func ruins() -> Array:
	return map.havoc.ruins() if map and "havoc" in map else []

func damage() -> Array:
	return map.wreck.left() if map and "wreck" in map else []

func mend(i := -1, houses := true) -> void:
	if i < 0:
		_end_raid()
	if houses and map and "havoc" in map:
		if i < 0:
			map.havoc.mend_all()
		elif i < map.wreck.all.size():
			map.havoc.mend_near(map.wreck.all[i].pos)
	if map and "wreck" in map and not damage().is_empty():
		sound.play("repair")
		if i < 0:
			map.wreck.mend_all()
		else:
			map.wreck.mend(i)

# ---------------------------------------------------------------- the small map
## [{pos, kind, name}]; kind: gate, portal, break, door, root, boss, guard, chest, warp, fire
func marks() -> Array:
	var o := []
	if map == null:
		return o
	if gate.open:
		o.append({"pos": gate.position, "kind": "portal" if map_name == "metro" else "gate", "name": NAMES.get(gate.to, "")})
	for q in breaks():
		if q.open:
			o.append({"pos": q.pos, "kind": "break", "name": "เกจแตก"})
	for e in exits():
		if e.has("w"):
			o.append({"pos": e.pos, "kind": "door", "name": NAMES.get(e.to, "")})
	if map.has_method("shops"):
		for q in map.shops():
			o.append({"pos": q.pos, "kind": "door", "name": q.name})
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
	_sharp()
	sun.shadow_enabled = level > 0
	sun.directional_shadow_max_distance = [0.0, 45.0, 90.0][level]
	env.glow_enabled = level > 0
	# One ring of blur and a shadow picture of half the width do for a small screen; "beautiful" keeps all.
	env.set_glow_level(2, 1.0 if level > 1 else 1.7)
	env.set_glow_level(4, 1.0 if level > 1 else 0.0)
	RenderingServer.directional_shadow_atlas_set_size(2048 if level > 1 else 1024, true)
	gate.set_quality(level)
	if map:
		map.set_quality(level)

## A curve of tones for one world. It costs nothing: the picture passes through a table anyway.
static func _tone(n: String) -> GradientTexture1D:
	var a: Color = TONE[n][0]
	var b: Color = TONE[n][1]
	var g := Gradient.new()
	var at := PackedFloat32Array()
	var cs := PackedColorArray()
	for i in 17:
		var x := i / 16.0
		var y := x + 0.036 * sin((x - 0.5) * TAU) * (1.0 if x > 0.5 else 0.8) # a gentle S
		var d := (1.0 - x) * (1.0 - x) * (1.0 - x) * smoothstep(0.0, 0.10, x + 0.03)
		at.append(x)
		cs.append(Color(y * b.r + a.r * d, y * b.g + a.g * d, y * b.b + a.b * d))
	g.offsets = at
	g.colors = cs
	var t := GradientTexture1D.new()
	t.gradient = g
	return t
