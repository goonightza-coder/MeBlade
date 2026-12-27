extends Node3D
## A flat test ground that answers to the same calls as the world of chat B (WORLD.md), so the game can be built and tested
## before the scenes are in. It has no class name on purpose: World belongs to scripts/world.
signal map_ready(map_name: String)
signal roots_cleared
signal chest_opened(map_name: String, i: int, kind: int)
const DUNGEONS := ["station", "tale", "forest", "ice", "desert", "sea", "castle"]
const NAMES := {"metro": "เมืองหลัก", "station": "สถานีร้าง", "tale": "เมืองเทพนิยาย", "forest": "ป่า", "ice": "ดินแดนน้ำแข็ง", "desert": "ทะเลทราย", "sea": "ใต้ทะเล", "castle": "ปราสาทจอมมาร", "throne": "บัลลังก์จอมมาร", "guild": "กิลด์", "forge": "โรงตีดาบ", "dojo": "สำนักดาบ", "vault": "ห้องลับ"}
const HALF := 60.0 # the ground goes this far from the middle
const GATE := Vector3(0, 0, -34)
const FLOOR_H := 60.0 # the floors of the castle lie this far apart

class Quiet: # there is nothing to hear here
	var music_level := 0.7
	var noise_level := 0.7
	func scene(_n: String) -> void: pass

var map_name := ""
var hour := 10.0
var clock_speed := 1.0
var sound := Quiet.new()
var walls: Array[AABB] = []
var _gate := false
var _to := ""
var _roots: Array[Vector3] = []
var _alive: Array[bool] = []
var _open := 1
var _chests := {}
var _warps := {}
var _broken: Array[Vector3] = []
var _stage: Node3D

func _ready() -> void:
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.22, 0.34, 0.72)
	sky.sky_horizon_color = Color(0.72, 0.76, 0.92)
	sky.ground_horizon_color = Color(0.60, 0.62, 0.78)
	sky.ground_bottom_color = Color(0.24, 0.24, 0.36)
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

func _process(dt: float) -> void:
	hour = fposmod(hour + dt * clock_speed / 60.0, 24.0)

# ---------------------------------------------------------------- building
func load_map(n: String) -> void:
	map_name = n
	if _stage:
		_stage.queue_free()
	_stage = Node3D.new()
	add_child(_stage)
	walls.clear()
	_gate = n != "metro" # a dungeon always has its way back
	_to = "" if n == "metro" else "metro"
	_open = 1
	_roots.assign([Vector3(-18, 0, 0), Vector3(18, 0, 4), Vector3(0, 0, 20)] if n in DUNGEONS and n != "castle" else [])
	_alive.resize(_roots.size())
	_alive.fill(true)
	var hue := fposmod(n.hash() * 0.000001, 1.0)
	for f in floor_count():
		var g := StandardMaterial3D.new()
		g.albedo_texture = _squares(Color.from_hsv(hue, 0.18, 0.62), Color.from_hsv(hue, 0.20, 0.54))
		g.uv1_scale = Vector3(HALF, HALF, 1) * 0.5
		var pm := PlaneMesh.new()
		pm.size = Vector2(HALF, HALF) * 2.0
		pm.material = g
		_mesh(pm, Vector3(0, f * FLOOR_H, 0))
	for q in [[Vector3(-9, 0, -8), Vector3(5, 3, 1)], [Vector3(10, 0, -4), Vector3(1, 4, 9)], [Vector3(-14, 0, 12), Vector3(3, 6, 3)], [Vector3(15, 0, 16), Vector3(4, 1.6, 4)]]:
		_block(q[0], q[1], Color.from_hsv(hue, 0.12, 0.82))
	for s in [-1.0, 1.0]:
		_block(GATE + Vector3(3.2 * s, 0, 0), Vector3(1.2, 6, 1.2), Color(0.34, 0.30, 0.86))
	map_ready.emit.call_deferred(n)

func _mesh(m: Mesh, at: Vector3) -> void:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	_stage.add_child(n)

func _block(at: Vector3, size: Vector3, c: Color) -> void:
	var m := BoxMesh.new()
	m.size = size
	m.material = StandardMaterial3D.new()
	m.material.albedo_color = c
	_mesh(m, at + Vector3(0, size.y * 0.5, 0))
	walls.append(AABB(at - Vector3(size.x, 0, size.z) * 0.5, size))

func _squares(a: Color, b: Color) -> ImageTexture:
	var i := Image.create(64, 64, true, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var line := x % 32 == 0 or y % 32 == 0
			i.set_pixel(x, y, a.darkened(0.25) if line else (a if (x / 32 + y / 32) % 2 == 0 else b))
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

# ---------------------------------------------------------------- walking
func focus(_pos: Vector3, _vel: Vector3) -> void: pass

func push(p: Vector3, r: float) -> Vector3:
	for w in walls:
		if p.y > w.end.y - 0.05 or p.y + 1.7 < w.position.y:
			continue
		var c := Vector2(clampf(p.x, w.position.x, w.end.x), clampf(p.z, w.position.z, w.end.z))
		var d := Vector2(p.x, p.z) - c
		if d.length() > 0.0001:
			if d.length() < r:
				var o := c + d.normalized() * r
				p = Vector3(o.x, p.y, o.y)
		else: # right inside: out through the nearest side
			var q := [p.x - w.position.x, w.end.x - p.x, p.z - w.position.z, w.end.z - p.z]
			match q.find(q.min()):
				0: p.x = w.position.x - r
				1: p.x = w.end.x + r
				2: p.z = w.position.z - r
				3: p.z = w.end.z + r
	return Vector3(clampf(p.x, -HALF + 1, HALF - 1), p.y, clampf(p.z, -HALF + 1, HALF - 1))

func floor_at(x: float, y: float, z: float) -> float:
	var o := floor_of(y) * FLOOR_H
	for w in walls:
		if x > w.position.x and x < w.end.x and z > w.position.z and z < w.end.z and w.end.y <= y:
			o = maxf(o, w.end.y)
	return o

func spawn() -> Transform3D: return Transform3D(Basis(), Vector3(0, 0, 8))
func ceiling() -> float: return 45.0

func ray(from: Vector3, to: Vector3) -> float:
	var k := 1.0
	for w in walls:
		var hit = w.intersects_segment(from, to)
		if hit != null and not w.has_point(from):
			k = minf(k, from.distance_to(hit) / maxf(from.distance_to(to), 0.001))
	return k

func blocked(x: float, y: float, z: float, r: float) -> bool:
	return push(Vector3(x, y, z), r).distance_to(Vector3(x, y, z)) > 0.001

func hurts(_pos: Vector3) -> bool: return false

func exit_at(p: Vector3) -> String:
	return _to if _gate and _to != "" and absf(p.x - GATE.x) < 2.4 and absf(p.z - GATE.z) < 1.0 and p.y < 6.0 else ""

func arrival() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0, 8)) if map_name == "metro" else Transform3D(Basis(Vector3.UP, PI), GATE + Vector3(0, 0, 5))

# ---------------------------------------------------------------- gate and town
func set_gate(on: bool, to := "") -> void:
	_gate = on
	_to = to if on else ""
func gate_pos() -> Vector3: return GATE
func targets() -> Array: return [Vector3(-14, 0, 12), Vector3(15, 0, 16), Vector3(0, 0, 24)]
func strike(pos: Vector3, _size := 1.0) -> void: _broken.append(pos)
func damage() -> Array: return _broken
func mend(i := -1) -> void:
	if i < 0: _broken.clear()
	elif i < _broken.size(): _broken.remove_at(i)
func set_time(h: float) -> void: hour = fposmod(h, 24.0)
func time_text() -> String: return "%02d:%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)]

# ---------------------------------------------------------------- dungeons
func camps(n := 0) -> Array: return [Vector3(-10, n * FLOOR_H, 4), Vector3(12, n * FLOOR_H, 10), Vector3(0, n * FLOOR_H, 26)] if map_name in DUNGEONS else []
func boss_pos(n := 0) -> Vector3: return Vector3(0, n * FLOOR_H, 42)
func roots() -> Array: return _roots
func root_alive(i: int) -> bool: return _alive[i]
func break_root(i: int) -> void:
	if _alive[i]:
		_alive[i] = false
		if not true in _alive: roots_cleared.emit()
func floor_count() -> int: return 6 if map_name == "castle" else 1
func floor_of(y: float) -> int: return clampi(int(floor((y + 1.0) / FLOOR_H)), 0, floor_count() - 1)
func open_floor(n: int) -> void: _open = maxi(_open, n)
func spawn_at(n: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI), Vector3(0, n * FLOOR_H, -28))
func isles() -> Array: return []

# ---------------------------------------------------------------- things to find
func near_chest(p: Vector3) -> int: return 0 if p.distance_to(Vector3(-6, 0, 20)) < 2.0 else -1
func open_chest(i: int) -> int:
	var k := "%s:%d" % [map_name, i]
	if _chests.has(k): return -1
	_chests[k] = true
	chest_opened.emit(map_name, i, 0)
	return 0
func warps() -> Array: return [{"pos": Vector3(6, 0, 20), "on": _warps.has(map_name)}]
func near_warp(p: Vector3) -> int: return 0 if p.distance_to(Vector3(6, 0, 20)) < 2.0 else -1
func light_warp(_i: int) -> void: _warps[map_name] = true
func warp_to(_i: int) -> Transform3D: return Transform3D(Basis(), Vector3(6, 0, 21))
func found() -> Dictionary: return {"chests": _chests, "warps": _warps}
func load_found(d: Dictionary) -> void:
	_chests = d.get("chests", {})
	_warps = d.get("warps", {})
func spots() -> Array: return []
func marks() -> Array: return []
func set_quality(_q: int) -> void: pass
func breaks() -> Array: return [] # nothing bursts on the test ground
func open_break(_i: int) -> void: pass
func close_break(_i: int) -> void: pass
func break_targets(_i: int) -> Array: return []
func set_portal(_to: String) -> void: pass
func portal_pos() -> Vector3: return Vector3(0, -999, 0)
