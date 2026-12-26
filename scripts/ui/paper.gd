extends "res://scripts/ui/pen.gd"
## The files of the hunters' guild: what the pages are drawn with. While "paper" is on, everything the older pages say in pale and glowing
## colours comes out as ink on paper, so that they need no second set of colours.
const NAVY := Color(0.09, 0.11, 0.24)
const PAPER := Color(0.965, 0.972, 0.990)
const DESK := Color(0.800, 0.836, 0.905)
const STAMP := Color(0.82, 0.16, 0.14)
const LEAF := Color(0.10, 0.58, 0.35)
const GRADE_INK := [Color(0.42, 0.47, 0.58), Color(0.16, 0.48, 0.84), Color(0.76, 0.50, 0.05), Color(0.58, 0.26, 0.84), Color(0.84, 0.22, 0.17)]
## the files: page, icon, word, colour
const FILES := [["gear", "sword", "อุปกรณ์", Color(0.88, 0.48, 0.06)], ["skill", "judge", "สกิล", Color(0.42, 0.30, 0.88)], ["pet", "paw", "ผู้รับใช้", Color(0.06, 0.50, 0.50)], ["quest", "banner", "ภารกิจ", Color(0.10, 0.58, 0.35)], ["map", "p_dash", "แผนที่", Color(0.08, 0.50, 0.78)], ["who", "clone", "ทีม", Color(0.84, 0.26, 0.36)], ["set", "p_cd", "ตั้งค่า", Color(0.36, 0.42, 0.56)], ["shop", "", "ร้านค้า", Color(0.72, 0.36, 0.10)]]
const KIND_INK := [Color(0.10, 0.58, 0.50), Color(0.90, 0.42, 0.20), Color(0.22, 0.48, 0.90), Color(0.46, 0.36, 0.78)] # of the four kinds of weapons, in the order of skills.gd
var paper := false
var accent := Color(0.88, 0.48, 0.06) # the colour of the open file

## A colour made for the dark, as ink: pale ones become navy, glowing ones deep.
static func ink_of(c: Color) -> Color:
	if c.get_luminance() < 0.16: return c
	if c.s < 0.24 or (c.s < 0.40 and c.v > 0.95 and c.h > 0.60 and c.h < 0.72): return Color(NAVY, minf(1.0, c.a * 1.05 + (0.12 if c.a > 0.2 else 0.0)))
	var v := 0.80
	if c.h > 0.08 and c.h < 0.20: v = 0.66
	elif c.h >= 0.20 and c.h < 0.52: v = 0.52
	elif c.h >= 0.52 and c.h < 0.60: v = 0.68
	return Color.from_hsv(c.h, clampf(c.s * 1.5, 0.62, 0.95), v, minf(1.0, c.a * 1.05 + 0.08))

func txt(p: Vector2, s: String, z: int, c := PALE, al := 0, f: Font = null, ol := 6) -> void:
	if paper: super.txt(p, s, z, ink_of(c), al, f, 0)
	else: super.txt(p, s, z, c, al, f, ol)
## Words in just this colour. bold: the slanted heavy letters.
func ink(p: Vector2, s: String, z: int, c := NAVY, al := 0, bold := false, w := 0.0) -> void:
	var f: Font = ft if bold else fb
	if w > 0.0:
		while z > 10 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
	super.txt(p, s, z, c, al, f, 0)
func ic(id: String, c: Vector2, r: float, col: Color) -> void: super.ic(id, c, r, ink_of(col) if paper else col)
func sign_(id: String, c: Vector2, r: float, col: Color) -> void: super.ic(id, c, r, col) # an icon in just this colour
func hexa(c: Vector2, r: float, col: Color, on := 1.0) -> void:
	if not paper: super.hexa(c, r, col, on)
	else: draw_colored_polygon(hx(c, r), PAPER.lerp(ink_of(col), 0.10 + 0.22 * minf(on, 1.0)))
func hexl(c: Vector2, r: float, col: Color, w := 2.0, k := 1.0) -> void: super.hexl(c, r, ink_of(col) if paper else col, w, k)
func bar(r: Rect2, k: float, lag: float, c: Color, flip := false) -> void:
	if not paper:
		super.bar(r, k, lag, c, flip)
		return
	draw_rect(r, Color(NAVY, 0.13))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), ink_of(c))

func poly(a: Array, c) -> void:
	if c is Color: draw_colored_polygon(PackedVector2Array(a), c)
	else: draw_polygon(PackedVector2Array(a), PackedColorArray(c))
## A field tinted with a colour, k: how much.
func fill(r: Rect2, c: Color, k: float, a := 0.92) -> void:
	draw_rect(r, PAPER.lerp(ink_of(c), k * 0.5) if paper else Color(INK.lerp(c, k), a))
func edge(r: Rect2, c: Color, w := 1.5) -> void: draw_rect(r, ink_of(c) if paper else c, false, w)
## A sheet lying on another one.
func sheet(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(NAVY, 0.14))
	draw_rect(r, PAPER)
	draw_rect(r, Color(NAVY, 0.20), false, 1.5)
func rule(a: Vector2, b: Vector2) -> void: draw_line(a, b, Color(NAVY, 0.16), 1.5)
func stamp(c: Vector2, r: float, s: String, z: int, a := -0.2, col := STAMP) -> void:
	draw_set_transform(c, a)
	draw_circle(Vector2.ZERO, r, Color(PAPER, 0.90), true, -1, true)
	draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(col, 0.92), 4.0, true)
	draw_arc(Vector2.ZERO, r - 7, 0, TAU, 40, Color(col, 0.92), 1.5, true)
	ink(Vector2(0, z * 0.36), s, z, col, 1, true)
	draw_set_transform(Vector2.ZERO, 0.0)
func desk() -> void: # what the files lie on
	draw_rect(Rect2(Vector2.ZERO, size), DESK)
	var n := int(size.x / 60.0) + 14
	for i in n: draw_line(Vector2(-60 + i * 60, 0), Vector2(-480 + i * 60, size.y), Color(1, 1, 1, 0.16), 14.0, true)
func cover(t: Texture2D, r: Rect2, col := Color.WHITE) -> void: # a picture that fills its frame
	var s := t.get_size()
	var k := maxf(r.size.x / s.x, r.size.y / s.y)
	draw_texture_rect_region(t, r, Rect2((s - r.size / k) * 0.5, r.size / k), col)
