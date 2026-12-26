extends "res://scripts/world/map_land.gd"
## What the storybook dungeons share: hills with even ways, crooked houses, slender towers, soft trees, rocks in the air.
const Form = preload("res://scripts/world/form.gd")
var fm := ShaderMaterial.new()
var stone := {} # part of the land -> lists
var green := {} # the same for leaves
var blossom := {}
var slim := {}
var homes: Array = [] # [x, z, room]
var falls: Array = []
var glows: Array = []
var petals := GPUParticles3D.new()
var hills := FastNoiseLite.new()
var white := Color(0.66, 0.63, 0.61)
var golden := Color(0.88, 0.62, 0.26)
var window := Color(1.0, 0.74, 0.42)
var plaster := [Color(0.62, 0.53, 0.40), Color(0.60, 0.46, 0.36), Color(0.62, 0.60, 0.55), Color(0.44, 0.52, 0.55), Color(0.62, 0.42, 0.38), Color(0.58, 0.52, 0.34)]
var tiles := [Color(0.58, 0.17, 0.10), Color(0.11, 0.33, 0.40), Color(0.60, 0.28, 0.09), Color(0.30, 0.15, 0.36), Color(0.52, 0.12, 0.17), Color(0.15, 0.27, 0.46)]
var tones := [[Color(0.07, 0.19, 0.05), Color(0.36, 0.52, 0.12)], [Color(0.52, 0.17, 0.27), Color(0.98, 0.60, 0.70)]] # leaves below and above

## Ways here are [from, to, half width, height at the start, height at the end]; flat places are [x, z, radius, height, how trodden].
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
			for q in level_ground:
				y = lerpf(y, q[3], 1.0 - smoothstep(q[2] + 1.0, q[2] + 13.0, Vector2(x - q[0], z - q[1]).length()))
			for p in paths: # ways climb evenly from one end to the other
				var a: Vector2 = p[0]
				var b: Vector2 = p[1]
				var u := clampf((Vector2(x, z) - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				var d := Vector2(x, z).distance_to(a.lerp(b, u))
				road = maxf(road, 1.0 - smoothstep(p[2] - 1.5, p[2] + 2.0, d))
				y = lerpf(y, lerpf(p[3], p[4], u), 1.0 - smoothstep(p[2] + 1.0, p[2] + 9.0, d))
			for q in level_ground:
				road = maxf(road, (1.0 - smoothstep(q[2] - 2.0, q[2] + 1.0, Vector2(x - q[0], z - q[1]).length())) * q[4])
			var o := _carve(x, z, y, road)
			_h[j * n + i] = o.x
			_road[j * n + i] = o.y

## The last word on the ground: rivers, lakes, cliffs. Gives [height, how trodden].
func _carve(_x: float, _z: float, y: float, road: float) -> Vector2:
	return Vector2(y, road)

## Places where no house may stand.
func _taken(x: float, z: float, _room: float) -> bool:
	return Vector2(x, z).length() > 106.0

func _at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)

func _of(d: Dictionary, p: Vector3) -> Array:
	var k := Vector2i(floori((p.x + 40.0) / 80.0), floori((p.z + 40.0) / 80.0))
	if not d.has(k):
		d[k] = Form.lists()
	return d[k]

func _leaf(p: Vector3, r: Vector3, n: int, size: float, tile := 0, tone := 0) -> void:
	Form.puff(_of(green, p), p, r, n, size, tile, tones[tone][0], tones[tone][1], 0.25)

## Paint for the shapes, and the ground.
func _begin(low := Vector3(1.0, 0.86, 0.80), high := Vector3(0.20, 0.42, 0.80)) -> Texture2D:
	_materials()
	var noise: Texture2D = load("res://assets/world/fx_noise.png")
	fm.shader = load("res://shaders/world/form.gdshader")
	fm.set_shader_parameter("noise", noise)
	fm.set_shader_parameter("sky_low", low)
	fm.set_shader_parameter("sky_high", high)
	_earth(noise)
	return noise

## Everything that was shaped while planning becomes visible.
func _raise_walls(leaf: Material, far := 0.0) -> void:
	for k in stone:
		_show(Form.mesh(stone[k], fm), true)
		await get_tree().process_frame
	stone.clear()
	for k in green:
		_show(Form.mesh(green[k], leaf), false).visibility_range_end = far
	green.clear()

func _lit(c: Color, size := 1.0) -> void:
	if glows.is_empty():
		return
	for i in glows.size():
		if glows[i] is Vector3:
			glows[i] = Transform3D(Basis.from_scale(Vector3.ONE * 4.5 * size), glows[i])
	_ranged(_many(QuadMesh.new(), glows, halo, c), 0.0, 220.0, false)

## A sheet of water.
func _sheet(p: Vector3, size: Vector2, near := Vector3(0.12, 0.50, 0.55), deep := Vector3(0.05, 0.26, 0.46), sky := Vector3(0.92, 0.80, 0.86), spark := Vector3(1.0, 0.86, 0.66)) -> void:
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/world/sea.gdshader")
	for q in [["noise", load("res://assets/world/fx_noise.png")], ["near", near], ["deep", deep], ["sky", sky], ["sun", get("SUN")], ["spark", spark]]:
		sea.set_shader_parameter(q[0], q[1])
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	w.mesh = pm
	w.material_override = sea
	w.position = p
	add_child(w)

func _rainbow(p: Vector3, yaw: float, size := 300.0) -> void:
	var bow := MeshInstance3D.new()
	bow.mesh = load(Decor).bow(size, size * 0.113)
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/world/rainbow.gdshader")
	bow.material_override = bm
	bow.position = p
	bow.rotation.y = yaw
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bow)

# ---------------------------------------------------------------- things to build with
## A crooked house: stone foot, a fat upper floor, a roof that sweeps up to a bent point.
func _house(p: Vector3, yaw: float, w: float, d: float, h: float) -> void:
	var m := _of(stone, p)
	var xf := _at(p, yaw)
	var c: Color = plaster[rng.randi() % plaster.size()] * rng.randf_range(0.94, 1.08)
	var t: Color = tiles[rng.randi() % tiles.size()] * rng.randf_range(0.92, 1.12)
	var x := w * 0.5
	var z := d * 0.5
	var low := 3.2
	Form.loft(m, xf, [[-2.5, x + 0.25, z + 0.25, 5.0], [0.7, x + 0.12, z + 0.12, 5.0]], 16, Color(0.40, 0.36, 0.35), Form.MASON, false)
	Form.loft(m, xf, [[0.0, x, z, 6.0], [low, x, z, 6.0]], 16, c, Form.COTTAGE, false)
	Form.loft(m, xf, [[low - 0.25, x + 0.05, z + 0.05, 6.0], [low + 0.1, x + 0.55, z + 0.55, 6.0], [low + 0.45, x + 0.55, z + 0.55, 6.0]], 16, Color(0.26, 0.15, 0.10), Form.WOOD, false)
	var up := h - low
	Form.loft(m, xf.translated_local(Vector3(0, low, 0)), [[0.2, x + 0.42, z + 0.42, 6.0], [up, x + 0.62, z + 0.62, 6.0]], 16, c * 1.06, Form.COTTAGE, false)
	var g := w * rng.randf_range(0.95, 1.25)
	var lean := rng.randf_range(-0.7, 0.7)
	Form.loft(m, xf.translated_local(Vector3(0, h, 0)), [[-0.55, x + 1.5, z + 1.5, 5.0], [-0.25, x + 1.45, z + 1.45, 5.0], [g * 0.20, x * 0.86 + 0.4, z * 0.92 + 0.4, 4.0], [g * 0.52, x * 0.42, z * 0.66, 3.0, 0.0, lean * 0.2], [g * 0.86, x * 0.13, z * 0.42, 2.4, 0.0, lean * 0.6], [g, 0.03, z * 0.30, 2.0, 0.0, lean]], 16, t, Form.TILE, false)
	Form.loft(m, xf.translated_local(Vector3(0, h, 0)), [[-0.6, x + 0.5, z + 0.5, 5.0], [-0.56, x + 1.5, z + 1.5, 5.0]], 16, Color(0.24, 0.14, 0.09), Form.WOOD, false)
	# chimney, dormer, door
	Form.block(m, xf.translated_local(Vector3(x * 0.55, h, -z * 0.4)), Vector3(0.9, g * 0.72, 0.9), Color(0.42, 0.34, 0.32), Form.MASON)
	var o := xf.translated_local(Vector3(0, h + g * 0.09, z * 0.98))
	Form.block(m, o, Vector3(1.7, 1.5, 1.8), c, Form.PLAIN)
	Form.quad(m, o * Vector3(-0.5, 0.35, 0.93), o * Vector3(-0.5, 1.3, 0.93), o * Vector3(0.5, 1.3, 0.93), o * Vector3(0.5, 0.35, 0.93), Color(1.0, 0.72, 0.36), Form.LIGHT)
	Form.loft(m, o.translated_local(Vector3(0, 1.45, 0)), [[-0.15, 1.35, 1.4, 4.0], [0.55, 0.65, 1.0, 3.0], [1.35, 0.03, 0.6, 2.0]], 10, t, Form.TILE, false)
	var e := xf.translated_local(Vector3(w * 0.18, 0, z + 0.02))
	Form.block(m, e, Vector3(1.5, 2.3, 0.3), Color(0.30, 0.17, 0.10), Form.WOOD)
	Form.loft(m, Transform3D(e.basis * Basis(Vector3.RIGHT, PI / 2), e * Vector3(0, 2.3, -0.02)), [[0.0, 0.75, 0.75], [0.18, 0.75, 0.75]], 12, Color(0.30, 0.17, 0.10), Form.PLAIN)
	Form.block(m, e.translated_local(Vector3(0, 0, 0.6)), Vector3(2.2, 0.25, 1.2), Color(0.44, 0.40, 0.38), Form.MASON)
	for q in [-1.0, 1.0]: # flowers at the door and under the windows, ivy on a corner
		_leaf(e * Vector3(1.5 * q, 0.45, 0.5), Vector3(0.7, 0.4, 0.5), 5, 1.2, 2, 0 if q > 0 else 1)
	for q in 3:
		_leaf(xf * Vector3((q - 1) * w * 0.32, low + 1.05, z + 0.75), Vector3(0.6, 0.12, 0.15), 3, 0.75, 1 if q % 2 else 2, 1)
	if rng.randf() < 0.6:
		_leaf(xf * Vector3(-x - 0.4, h * 0.72, z * 0.5), Vector3(0.35, 0.5, 1.4), 5, 3.0, 3)
	solids.add(p + Vector3(0, h * 0.5 - 1.0, 0), Vector3(w + 0.9, h + 2.0, d + 0.9), yaw, g * 0.9)
	homes.append([p.x, p.z, maxf(w, d) * 0.72])

func _free(x: float, z: float, room: float) -> bool:
	if _on_road(x, z, room * 0.72) or _taken(x, z, room):
		return false
	for h in homes:
		if Vector2(h[0] - x, h[1] - z).length() < h[2] + room:
			return false
	return true

func _try_house(x: float, z: float, yaw: float) -> void:
	var w := rng.randf_range(5.4, 7.0)
	var d := rng.randf_range(5.6, 7.4)
	if _free(x, z, maxf(w, d) * 0.72):
		_house(on(x, z), yaw + rng.randf_range(-0.12, 0.12), w, d, 3.2 + 3.2 * (2 if rng.randf() < 0.28 else 1))

## Rows of houses along the ways.
func _rows(chance := 0.80, from := 4.0) -> void:
	for p in paths:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var t := (b - a).normalized()
		var n := Vector2(-t.y, t.x)
		var l := a.distance_to(b)
		var u := from
		while u < l:
			for q in [-1.0, 1.0]:
				var c: Vector2 = a + t * u + n * q * (p[2] + rng.randf_range(4.6, 6.4))
				var f: Vector2 = -n * q
				if rng.randf() < chance:
					_try_house(c.x, c.y, atan2(f.x, f.y))
			u += rng.randf_range(8.0, 10.5)

## A round arch with leaves on its shoulders. w = clear width.
func _arch(p: Vector3, yaw: float, w: float, h: float, c: Color, kind := Form.PLAIN, thick := 1.3, tone := 0) -> void:
	var m := _of(stone, p)
	var pts := []
	for i in 17:
		var a := PI * i / 16.0
		pts.append(_at(p, yaw) * Vector3(-cos(a) * (w * 0.5 + thick * 0.5), -1.5 + sin(a) * h + 1.5 * minf(1.0, sin(a) * 4.0), 0))
	Form.sweep(m, pts, [Vector2(thick * 1.2, thick)], _at(p, yaw).basis * Vector3(0, 0, 1), c, kind, 9, 3.0)
	for q in [-1.0, 1.0]:
		var o: Vector3 = _at(p, yaw) * Vector3(q * (w * 0.5 + thick * 0.5), 0, 0)
		solids.post(o - Vector3(0, 2, 0), thick * 0.7, h * 0.72 + 2.0)
		homes.append([o.x, o.z, 2.6])
		if tone >= 0:
			_leaf(_at(p, yaw) * Vector3(q * w * 0.40, h * 0.86, 0), Vector3(1.4, 0.5, 0.9), 6, 2.0, 2, tone)
			_leaf(o + Vector3(0, 0.4, 0), Vector3(1.3, 0.6, 1.3), 6, 1.6, 0, 0)

## A pile of six-sided crystals.
func _crystals(p: Vector3, s: float, c: Color, n := 6, wall := true) -> void:
	var m := _of(stone, p)
	for i in n:
		var a := i * 2.4 + p.x
		var h := s * (2.6 if i == 0 else rng.randf_range(0.9, 1.7))
		var r := h * 0.17
		var tilt := 0.0 if i == 0 else rng.randf_range(0.25, 0.55)
		var xf := Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), tilt) * Basis(Vector3.UP, a), p + Vector3(sin(a), 0, cos(a)) * (0.0 if i == 0 else s * 0.42) - Vector3(0, 0.3, 0))
		_shard(m, xf, r, h, c * rng.randf_range(0.85, 1.15))
	if wall:
		solids.post(p - Vector3(0, 1, 0), s * 0.55, s * 1.6 + 1.0)

## One crystal with flat faces.
func _shard(m: Array, xf: Transform3D, r: float, h: float, c: Color, kind := Form.ICE, seg := 6) -> void:
	var rows := [[0.0, r * 0.75], [h * 0.72, r], [h, 0.02]]
	for i in 2:
		for j in seg:
			var a := TAU * j / seg
			var b := TAU * (j + 1) / seg
			Form.quad(m, xf * Vector3(sin(a) * rows[i][1], rows[i][0], cos(a) * rows[i][1]), xf * Vector3(sin(a) * rows[i + 1][1], rows[i + 1][0], cos(a) * rows[i + 1][1]), xf * Vector3(sin(b) * rows[i + 1][1], rows[i + 1][0], cos(b) * rows[i + 1][1]), xf * Vector3(sin(b) * rows[i][1], rows[i][0], cos(b) * rows[i][1]), c, kind)

## A small round shrine whose door is the hidden way. Looks along +Z when yaw is 0.
func _shrine(p: Vector3, c: Color, roof: Color, hue_: Color, kind := Form.MASON) -> void:
	var m := _of(stone, p)
	Form.loft(m, _at(p), [[-3.0, 5.4, 5.4], [0.0, 5.2, 5.2]], 20, c * 0.8, kind)
	Form.loft(m, _at(p), [[0.0, 4.4, 4.0, 4.0], [6.0, 4.2, 3.8, 4.0]], 20, c, kind, false)
	Form.loft(m, _at(p), [[5.6, 4.3, 3.9, 4.0], [6.0, 5.1, 4.7, 4.0], [6.6, 5.1, 4.7, 4.0]], 20, c * 1.1, Form.PLAIN)
	Form.loft(m, _at(p + Vector3(0, 6.6, 0)), [[0.0, 4.3, 3.9], [1.6, 3.9, 3.5], [3.0, 2.6, 2.4], [4.0, 0.9, 0.9], [4.6, 0.3, 0.3], [6.4, 0.03, 0.03]], 20, roof, Form.TILE, false)
	solids.add(p + Vector3(0, 3.8, 0), Vector3(8.6, 7.8, 7.8))
	_door(on(p.x, p.z + 4.12), 0.0, "vault", hue_)

## What holds a seal: a ring of leaning stones or shards.
func _circle(c: Color, kind: float, h := 4.4, foot := Color(0.5, 0.48, 0.46)) -> Node3D:
	var o := Node3D.new()
	var m := Form.lists()
	Form.loft(m, Transform3D.IDENTITY, [[-1.0, 2.9, 2.9], [0.35, 2.7, 2.7], [0.5, 2.3, 2.3], [0.9, 2.1, 2.1]], 18, foot, Form.PLAIN)
	for i in 6:
		var a := TAU * i / 6
		var xf := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.20), Vector3(sin(a) * 1.7, 0.5, cos(a) * 1.7))
		if kind == Form.ICE:
			_shard(m, xf, 0.55, h * (1.0 if i % 2 else 0.72), c)
		else:
			Form.loft(m, xf, [[0.0, 0.55, 0.32, 4.0], [h * (1.0 if i % 2 else 0.75), 0.30, 0.2, 3.0]], 10, c, kind)
	Form.loft(m, Transform3D.IDENTITY, [[0.95, 1.5, 1.5], [1.05, 1.5, 1.5]], 18, hue, Form.LIGHT)
	_show(Form.mesh(m, fm), true, o)
	return o

## Is this a gentle, dry, free place for a tree?
func _soil(x: float, z: float, room: float, more := 2.4, wet := 1.6) -> bool:
	var p := on(x, z)
	return p.y > wet and not _on_road(x, z, more) and not solids.blocked(x, p.y, z, room) and absf(height(x + 2, z) - height(x - 2, z)) + absf(height(x, z + 2) - height(x, z - 2)) < 3.4

## A slender tower: flared foot, gold belts, a crown that leans out, a roof that runs up to a needle.
func _spire(p: Vector3, r: float, h: float, roof: float, tint := Color(0.50, 0.085, 0.17), lit := true, wall_ := Form.MASON) -> void:
	var m := _of(stone, p)
	var xf := _at(p)
	var seg := 16 if r > 3.0 else 12
	Form.loft(m, xf, [[-6.0, r * 1.35, r * 1.35], [h * 0.05, r * 1.18, r * 1.18], [h * 0.16, r, r], [h * 0.80, r * 0.90, r * 0.90], [h * 0.90, r * 1.24, r * 1.24], [h, r * 1.28, r * 1.28]], seg, white, wall_)
	for y in [0.17, 0.79, 0.985]:
		var w: float = r * (1.02 if y < 0.5 else (0.94 if y < 0.9 else 1.32))
		Form.loft(m, xf, [[h * y, w, w], [h * y + 0.55, w, w]], seg, golden, Form.GOLD)
	var top := roof
	Form.loft(m, xf.translated_local(Vector3(0, h, 0)), [[0.2, r * 1.55, r * 1.55], [top * 0.10, r * 1.22, r * 1.22], [top * 0.26, r * 0.88, r * 0.88], [top * 0.50, r * 0.46, r * 0.46], [top * 0.76, r * 0.17, r * 0.17], [top, 0.04, 0.04]], seg, tint, Form.TILE, false)
	Form.loft(m, xf.translated_local(Vector3(0, h + top * 0.93, 0)), [[0.0, 0.05, 0.05], [0.35 + r * 0.10, 0.22 + r * 0.06, 0.22 + r * 0.06], [0.7 + r * 0.2, 0.05, 0.05], [3.0 + r * 0.4, 0.02, 0.02]], 8, golden, Form.GOLD, false)
	if lit:
		for i in 6:
			var a := TAU * i / 6 + 0.26
			for y in ([0.36, 0.60, 0.93] if h > 22.0 else [0.5, 0.93]):
				var k := r * (0.965 if y < 0.8 else 1.27)
				var o := _at(p + Vector3(sin(a) * k, h * y, cos(a) * k), a)
				var ww: float = clampf(r * 0.16, 0.28, 0.8)
				Form.quad(m, o * Vector3(-ww, -ww * 1.6, 0.06), o * Vector3(-ww, ww * 1.6, 0.06), o * Vector3(ww, ww * 1.6, 0.06), o * Vector3(ww, -ww * 1.6, 0.06), window, Form.LIGHT)
				Form.quad(m, o * Vector3(-ww, ww * 1.6, 0.06), o * Vector3(0, ww * 2.7, 0.06), o * Vector3(0, ww * 2.7, 0.06), o * Vector3(ww, ww * 1.6, 0.06), window, Form.LIGHT)
	solids.post(p - Vector3(0, 6, 0), r * 1.2, h + 6.0)

## Rocks that hang in the evening air with a house, trees and a fall of water.
func _isles(leaf: Material, n_ := 7, rock := Color(0.46, 0.38, 0.40), turf_ := Color(0.25, 0.40, 0.09), wet := true) -> void:
	for i in n_:
		var a := -2.3 + i * 5.46 / n_
		var d := 170.0 + 55.0 * fposmod(i * 0.618, 1.0)
		var r := 11.0 + 9.0 * fposmod(i * 0.41, 1.0)
		var m := Form.lists()
		var g := Form.lists()
		var rows := []
		for k in 8:
			var u := k / 7.0
			var w := r * (0.06 + 0.98 * pow(u, 0.75)) * (1.0 + 0.10 * sin(k * 2.4 + i))
			rows.append([-r * 1.35 * (1.0 - u), w, w * (0.86 + 0.1 * sin(i * 2.0)), 2.6 + 0.5 * sin(k + i), k * 0.35])
		Form.loft(m, Transform3D.IDENTITY, rows, 16, rock, Form.ROCK, false)
		var last: Array = rows[7]
		Form.loft(m, Transform3D.IDENTITY, [[-0.7, last[1] * 1.02, last[2] * 1.02, last[3], last[4]], [0.0, last[1] * 1.04, last[2] * 1.04, last[3], last[4]], [r * 0.08, last[1] * 0.72, last[2] * 0.72, 2.0, last[4]], [r * 0.12, last[1] * 0.3, last[2] * 0.3, 2.0, last[4]]], 16, turf_, Form.PLAIN)
		var o := Transform3D(Basis(Vector3.UP, a + PI), Vector3(0, r * 0.08, 0))
		Form.loft(m, o, [[0.0, r * 0.14, r * 0.14], [r * 0.50, r * 0.115, r * 0.115]], 12, white, Form.COTTAGE)
		Form.loft(m, o.translated_local(Vector3(0, r * 0.5, 0)), [[-0.2, r * 0.20, r * 0.20], [r * 0.10, r * 0.12, r * 0.12], [r * 0.5, 0.03, 0.03]], 12, tiles[i % tiles.size()], Form.TILE, false)
		for k in 7:
			var b := TAU * k / 7 + i
			var e := r * (0.50 + 0.22 * (k % 2))
			Form.puff(g, Vector3(sin(b) * e, r * 0.24, cos(b) * e * 0.9), Vector3(r * 0.17, r * 0.13, r * 0.17), 11, r * 0.24, k % 2, tones[k % 2][0], tones[k % 2][1], 0.2)
			Form.puff(g, Vector3(sin(b) * last[1] * 0.95, -r * 0.09, cos(b) * last[2] * 0.95), Vector3(r * 0.1, r * 0.03, r * 0.1), 3, r * 0.26, 3, tones[0][0], tones[0][1], 0.3)
		var n := Node3D.new()
		var p := Vector3(sin(a) * d, 46.0 + 44.0 * fposmod(i * 0.73, 1.0), -cos(a) * d)
		n.position = p
		add_child(n)
		_show(Form.mesh(m, fm), false, n)
		_show(Form.mesh(g, leaf), false, n)
		var yaw := atan2(-p.x, -p.z)
		if wet:
			falls.append([p + Vector3(sin(yaw), 0, cos(yaw)) * last[1] * 1.03, r * 0.40, p.y + 2.0, yaw])

func _petals(tint := Color(1.0, 0.62, 0.74), size := Vector2(0.18, 0.12), fall := Vector3(0.25, -0.35, 0.1), n_ := 80) -> void:
	petals.amount = n_
	petals.lifetime = 9.0
	petals.preprocess = 8.0
	petals.visibility_aabb = AABB(Vector3(-30, -16, -30), Vector3(60, 34, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 5, 24)
	pm.gravity = fall
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.spread = 180.0
	pm.angle_max = 360.0
	pm.angular_velocity_max = 90.0
	pm.scale_min = 0.5
	petals.process_material = pm
	var q := QuadMesh.new()
	q.size = size
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = tint
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = sm
	petals.draw_pass_1 = q
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)

func turf(x: float, z: float) -> float:
	var y := height(x, z)
	if y < 1.7 or absf(height(x + 1.5, z) - y) + absf(height(x, z + 1.5) - y) > 1.7 or Vector2(x - lord.x, z - lord.z).length() < ring + 4.0:
		return 0.0
	return clampf(1.15 - _path(x, z) * 2.6, 0.0, 1.0)

func focus(p: Vector3, _v: Vector3) -> void:
	petals.global_position = p + Vector3(0, 7, 0)

func set_quality(level: int) -> void:
	super.set_quality(level)
	petals.emitting = level > 0
	petals.visible = level > 0

