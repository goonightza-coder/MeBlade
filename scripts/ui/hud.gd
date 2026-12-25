extends Control
## What is drawn over the game. Only the stick, the name of the map and, on the test ground, the numbers for now.
const INK := Color(0.030, 0.026, 0.070)
const PALE := Color(0.95, 0.96, 1.0)
const LIGHT := Color(0.68, 0.66, 1.0)
var ft: Font = load("res://assets/fonts/Kanit-SemiBoldItalic.ttf")
var fb: Font = load("res://assets/fonts/Kanit-Medium.ttf")
var main: Node

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## The part of the screen without a notch or a rounded corner.
func safe() -> Rect2:
	var r := Rect2(Vector2.ZERO, size).grow(-22)
	if OS.has_feature("mobile"):
		var w := Vector2(DisplayServer.window_get_size())
		var s := Rect2(DisplayServer.get_display_safe_area())
		if w.x > 0 and s.size.x > 0:
			var k := size / w
			r = r.intersection(Rect2(s.position * k, s.size * k).grow(-10))
	return r

func stick_home() -> Vector2:
	var s := safe()
	return Vector2(s.position.x + 140, s.end.y - 140)

func txt(p: Vector2, s: String, z: int, c := PALE, al := 0, f: Font = null, ol := 5) -> void:
	if f == null:
		f = fb
	p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x * [0.0, 0.5, 1.0][al]
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, ol, Color(INK, 0.75 * c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)

func hexagon(c: Vector2, r: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 7:
		o.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 6.0) * r)
	return o

func _draw() -> void:
	if main == null or main.place.world == null:
		return
	var s := safe()
	var w = main.place.world
	txt(s.position + Vector2(4, 28), main.place.name_of(w.map_name), 28, PALE, 0, ft)
	txt(s.position + Vector2(4, 54), w.time_text(), 19, LIGHT)
	if main.place.flat:
		txt(Vector2(s.end.x - 4, s.position.y + 24), "พื้นทดสอบ %s" % ProjectSettings.get_setting("application/config/version"), 19, LIGHT, 2)
		txt(Vector2(s.end.x - 4, s.position.y + 48), "%d ภาพต่อวินาที   %s สามเหลี่ยม" % [Engine.get_frames_per_second(), String.num_uint64(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))], 17, PALE, 2)
		if not main.touch.stick_on:
			txt(Vector2(size.x * 0.5, s.end.y - 10), "ซ้าย: เดิน   ขวา: ปัดหมุนกล้อง", 19, Color(PALE, 0.8), 1)
	var t = main.touch
	var j: Vector2 = t.stick_at if t.stick_on else stick_home()
	var a := 1.0 if t.stick_on else 0.6
	draw_circle(j, 96, Color(INK, 0.34 * a), true, -1, true)
	draw_arc(j, 96, 0, TAU, 64, Color(PALE, 0.30 * a), 1.5, true)
	for i in 4:
		draw_arc(j, 96, i * PI / 2 - 0.16, i * PI / 2 + 0.16, 10, Color(PALE, 0.9 * a), 4.0, true)
	var k: Vector2 = j + t.stick * 60.0
	draw_colored_polygon(hexagon(k, 44).slice(0, 6), Color(INK.lerp(LIGHT, 0.35), 0.85 * a))
	draw_polyline(hexagon(k, 44), Color(PALE, a), 2.5, true)
	draw_circle(k, 5, Color(PALE, a), true, -1, true)
