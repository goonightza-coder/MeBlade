class_name WorldMinimap
extends Control
## A round map for the corner of the screen, or the whole map when big is true.
## Give it the World and, every frame, the place and the yaw of the player (and of the camera).
const TINT := {"gate": Color(1.0, 0.25, 0.75), "portal": Color(0.62, 0.50, 1.0), "break": Color(1.0, 0.16, 0.12), "door": Color(0.40, 0.85, 1.0), "root": Color(1.0, 0.45, 0.65), "boss": Color(1.0, 0.18, 0.12), "guard": Color(1.0, 0.55, 0.16), "chest": Color(1.0, 0.80, 0.30), "warp": Color(0.35, 0.80, 1.0), "warp_off": Color(0.55, 0.55, 0.60), "fire": Color(1.0, 0.50, 0.10)}
var world: World
var at := Vector3.ZERO
var yaw := 0.0 # where the person looks
var view := 0.0 # where the camera looks: up on the small map
var big := false
var radius := 60.0 # metres on the small map
var font: Font = load("res://assets/world/chonburi.ttf")

func show_at(p: Vector3, person: float, camera: float) -> void:
	at = p
	yaw = person
	view = camera
	queue_redraw()

func _draw() -> void:
	if world == null or world.map == null:
		return
	var a: Rect2 = world.chart.area
	var mid := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	if big:
		var k := r * 2.0 / a.size.x
		draw_rect(Rect2(mid - Vector2.ONE * r, Vector2.ONE * r * 2.0), Color(0.04, 0.06, 0.10, 0.92))
		if world.chart.ready:
			draw_texture_rect(world.chart.texture, Rect2(mid - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color(1, 1, 1, 0.92))
		for m in world.marks():
			var q: Vector2 = mid + Vector2(m.pos.x, m.pos.z) * k
			_mark(q, m.kind, 9.0)
			if m.name != "": # beside the mark; those of breaks below and the one of the gate above, where no other name stands
				var w := font.get_string_size(m.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
				_words(q + {"break": Vector2(-w * 0.5, 30), "portal": Vector2(-w * 0.5, -32)}.get(m.kind, Vector2(13, 7)), m.name, 19)
		_me(mid + Vector2(at.x, at.z) * k, -yaw, 13.0)
		draw_rect(Rect2(mid - Vector2.ONE * r, Vector2.ONE * r * 2.0), Color(0.55, 0.80, 1.0, 0.8), false, 3.0)
		return
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 40:
		var u := Vector2.from_angle(TAU * i / 40)
		pts.append(mid + u * r)
		var g := Vector2(at.x, at.z) + u.rotated(-view) * radius
		uv.append((g - a.position) / a.size)
	draw_circle(mid, r, Color(0.04, 0.06, 0.10, 0.85))
	if world.chart.ready:
		draw_colored_polygon(pts, Color(1, 1, 1, 0.85), uv, world.chart.texture)
	for m in world.marks():
		var d := Vector2(m.pos.x - at.x, m.pos.z - at.z).rotated(view) / radius * r
		if d.length() > r - 9.0:
			if m.kind in ["chest", "warp_off", "warp", "door"]:
				continue
			d = d.normalized() * (r - 9.0) # far goals wait on the rim
		_mark(mid + d, m.kind, 6.5)
	_me(mid, view - yaw, 10.0)
	draw_arc(mid, r, 0, TAU, 56, Color(0.55, 0.80, 1.0, 0.85), 3.0, true)
	_words(mid + Vector2(0, -r).rotated(view) * 0.86 + Vector2(-5, 6), "N", 17)

func _mark(p: Vector2, kind: String, s: float) -> void:
	var c: Color = TINT.get(kind, Color.WHITE)
	match kind:
		"chest": draw_rect(Rect2(p - Vector2(s, s * 0.7), Vector2(s * 2, s * 1.4)), c)
		"break": # a jagged crack in a ring that beats
			var b := fposmod(Time.get_ticks_msec() * 0.0009, 1.0)
			draw_arc(p, s * (1.0 + b * 1.1), 0, TAU, 20, Color(c, 1.0 - b), 2.0, true)
			var l := PackedVector2Array([Vector2(0.15, -1.5), Vector2(0.75, -0.45), Vector2(0.35, -0.15), Vector2(0.65, 0.55), Vector2(-0.1, 1.5), Vector2(-0.6, 0.40), Vector2(-0.25, 0.05), Vector2(-0.7, -0.60)])
			for i in l.size(): l[i] = p + l[i] * s
			draw_colored_polygon(l, c)
			l.append(l[0])
			draw_polyline(l, Color(1.0, 0.86, 0.80, 0.9), 1.5, true)
		"portal": # an open ring
			draw_circle(p, s * 1.15, Color(0.05, 0.05, 0.14, 0.9))
			draw_arc(p, s * 1.05, 0, TAU, 28, c, s * 0.42, true)
			draw_circle(p, s * 0.38, Color(0.92, 0.88, 1.0))
		"boss", "guard", "root", "warp", "warp_off":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.3), p + Vector2(s, 0), p + Vector2(0, s * 1.3), p + Vector2(-s, 0)]), c)
		_: draw_circle(p, s, c)

func _me(p: Vector2, a: float, s: float) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s).rotated(a), p + Vector2(s * 0.72, s * 0.8).rotated(a), p + Vector2(0, s * 0.35).rotated(a), p + Vector2(-s * 0.72, s * 0.8).rotated(a)]), Color(1.0, 0.95, 0.55))

func _words(p: Vector2, t: String, s: int) -> void:
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 7, Color(0, 0, 0, 0.8))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s)
