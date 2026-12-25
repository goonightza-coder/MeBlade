extends "res://scripts/ui/pen.gd"
## The screen of the game: who one is, the stick, the keys on the right, the foes' life, and the page to choose a person.
const People = preload("res://scripts/body/people.gd")
const Sk = preload("res://scripts/play/skills.gd")
## where the keys lie, seen from the middle of the attack key, and how big they are (layout A)
const LAY := {"attack": [0, 0, 76], "dodge": [-158, -28, 52], "fly": [-57, -149, 52], "s0": [-291, 23, 44], "s1": [-271, -96, 44], "s2": [-208, -194, 44], "s3": [-120, -257, 44]}
const SKILL_C := {"fire": Color(1.0, 0.50, 0.20), "bolt": Color(0.50, 0.62, 1.0), "ice": Color(0.50, 0.90, 1.0), "meteor": Color(1.0, 0.38, 0.18), "heal": Color(0.50, 1.0, 0.60), "rage": Color(1.0, 0.30, 0.25), "vanish": Color(0.62, 0.42, 1.0)}
var main: Node
var page := ""
var keys := {} # name -> Vector3 (round: middle and size) or Rect2
var last := 0.0
var msg := ""
var msg_t := 0.0
var red := 0.0
var lag := 1.0
var map := Control.new() # the small map of the world, when there is a world
var pics := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == "WorldMinimap" and not main.place.flat:
			map = load(c.path).new()
			map.world = main.place.world
			map.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(map)

func say(s: String) -> void:
	msg = s
	msg_t = 1.8

func tick(dt: float) -> void:
	last += dt
	msg_t = maxf(msg_t - dt, 0.0)
	var s := safe()
	if map.has_method("show_at"):
		map.size = Vector2(150, 150)
		map.position = Vector2(s.end.x - 152, s.position.y + 2)
		map.visible = page == ""
		map.show_at(main.me.position, main.me.yaw, main.eye.yaw)
	queue_redraw()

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

func key_at(p: Vector2) -> String:
	var best := ""
	var bd := 1e9
	for k in keys:
		var q = keys[k]
		if q is Rect2:
			if q.grow(6).has_point(p):
				return k
		else:
			var d := p.distance_to(Vector2(q.x, q.y))
			if d < q.z * 1.22 and d - q.z < bd:
				bd = d - q.z
				best = k
	return best

func press(k: String) -> void:
	if k == "close":
		page = ""
	elif k.begins_with("w_"):
		main.become(k.substr(2), main.cls)
	elif k.begins_with("c_"):
		main.become(main.who, k.substr(2))

func pic(w: String) -> Texture2D:
	if not pics.has(w):
		var f := "res://assets/people/icon_%s.png" % w
		pics[w] = load(f) if ResourceLoader.exists(f) else null
	return pics[w]

func _draw() -> void:
	if main == null or main.place.world == null:
		return
	keys = {}
	if page == "who":
		_who()
	else:
		_play()
	if msg_t > 0.0:
		txt(Vector2(size.x * 0.5, size.y * 0.24), msg, 28, Color(PALE, minf(msg_t * 3.0, 1.0)), 1, ft, 8)

# ---------------------------------------------------------------- playing
func _play() -> void:
	var s := safe()
	var w = main.place.world
	var h = main.battle.me
	var col: Color = h.k.col
	var at := s.position
	var g := Color(INK, 0.62)
	var g0 := Color(INK, 0.0)
	draw_polygon(PackedVector2Array([at + Vector2(-60, -30), at + Vector2(300, -30), at + Vector2(480, -30), at + Vector2(420, 92), at + Vector2(280, 92), at + Vector2(-60, 92)]), PackedColorArray([g, g, g0, g0, g, g]))
	# portrait: tap it to become somebody else
	var pc := at + Vector2(40, 44)
	keys.who = Vector3(pc.x, pc.y, 42)
	face(main.who, pc, 40, col)
	txt(at + Vector2(92, 26), People.NAMES[main.who], 24, PALE, 0, ft)
	txt(at + Vector2(400, 26), h.k.name, 17, Color(PALE, 0.75), 2)
	var pk: float = h.hp / h.hp_max
	lag = pk if lag < pk else move_toward(lag, pk, 0.008)
	bar(Rect2(at + Vector2(92, 38), Vector2(308, 16)), pk, lag, Color(0.30, 0.86, 0.62) if pk > 0.3 else Color(0.95, 0.25, 0.25))
	txt(at + Vector2(396, 53), "%d / %d" % [ceili(h.hp), roundi(h.hp_max)], 15, PALE, 2, ft, 4)
	txt(at + Vector2(94, 80), "%s   %s" % [main.place.name_of(w.map_name), w.time_text()], 17, LIGHT)
	var i := 0
	for b in h.buff:
		if h.buff[b] > 0.0:
			var q := at + Vector2(112 + 46 * i, 112)
			hexa(q, 20, SKILL_C.get({"hide": "vanish"}.get(b, b), LIGHT), 1.2)
			ic({"hide": "vanish"}.get(b, b), q, 14, PALE)
			txt(q + Vector2(0, 38), str(ceili(h.buff[b])), 15, PALE, 1, ft, 4)
			i += 1
	_foes()
	_stick()
	_keys(h, col)
	if main.me.riding:
		txt(Vector2(size.x * 0.5, s.end.y - 8), "%d ม." % roundi(main.me.position.y - w.floor_at(main.me.position.x, main.me.position.y, main.me.position.z)), 22, PALE, 1, ft)
	if not h.alive():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.0, 0.02, 0.55))
		txt(size * 0.5, "ล้มลง", 60, Color(1.0, 0.45, 0.45), 1, ft, 10)
		txt(size * 0.5 + Vector2(0, 44), "ลุกอีกครั้งใน %d" % ceili(h.down), 24, PALE, 1)

func face(w: String, c: Vector2, r: float, col: Color) -> void:
	hexa(c, r * 1.08, col, 1.2)
	var t := pic(w)
	if t:
		var p := hx(c, r)
		var uv := PackedVector2Array()
		for v in p:
			uv.append((v - c) / (r * 2.0) + Vector2(0.5, 0.5))
		draw_colored_polygon(p, Color.WHITE, uv, t)
	hexl(c, r * 1.08, col.lerp(PALE, 0.4), 2.5)

func _stick() -> void:
	var t = main.touch
	var j: Vector2 = t.stick_at if t.stick_on else stick_home()
	var a := 1.0 if t.stick_on else 0.6
	draw_circle(j, 96, Color(INK, 0.34 * a), true, -1, true)
	draw_arc(j, 96, 0, TAU, 64, Color(PALE, 0.30 * a), 1.5, true)
	for i in 4:
		draw_arc(j, 96, i * PI / 2 - 0.16, i * PI / 2 + 0.16, 10, Color(PALE, 0.9 * a), 4.0, true)
	var k: Vector2 = j + t.stick * 60.0
	hexa(k, 44, Color(0.70, 0.72, 1.0), 1.0)
	hexl(k, 44, Color(PALE, a), 2.5)
	draw_circle(k, 5, Color(PALE, a), true, -1, true)

func _round(k: String) -> Vector3:
	var s := safe()
	var q: Array = LAY[k]
	keys[k] = Vector3(s.end.x - 96 + q[0], s.end.y - 96 + q[1], q[2])
	return keys[k]

func _keys(h, col: Color) -> void:
	var t = main.touch
	var ride: bool = main.me.riding
	var p := _round("attack")
	var c := Vector2(p.x, p.y)
	hexa(c, p.z * 1.12, col, 2.0 if t.holds("attack") else 1.35)
	hexl(c, p.z * 1.12, PALE, 3.5)
	hexl(c, p.z * 0.96, Color(col.lerp(PALE, 0.3), 0.55), 1.5)
	hexl(c, p.z * 1.26, Color(col, 0.40), 1.5)
	ic("orb" if h.cls == "mage" else "sword", c, p.z * 0.66, PALE)
	p = _round("dodge")
	c = Vector2(p.x, p.y)
	var can: bool = h.dash_n > 0
	hexa(c, p.z * 1.08, Color(0.75, 0.80, 1.0), 0.6 if can else 0.1)
	hexl(c, p.z * 1.08, Color(PALE, 0.35), 2.0)
	hexl(c, p.z * 1.08, PALE, 3.0, 1.0 if h.dash_n >= h.k.dashes else 1.0 - h.dash_cd / h.k.dash_cd)
	ic("dodge", c, p.z * 0.62, Color(PALE, 1.0 if can else 0.45))
	if h.k.dashes > 1:
		for d in h.k.dashes:
			draw_colored_polygon(hx(c + Vector2((d - (h.k.dashes - 1) * 0.5) * 18, p.z * 1.08 + 12), 6), Color(PALE, 1.0 if d < h.dash_n else 0.25))
	p = _round("fly")
	c = Vector2(p.x, p.y)
	var sky := Color(0.45, 0.80, 1.0)
	hexa(c, p.z * 1.08, sky, 1.8 if ride else 0.8)
	hexl(c, p.z * 1.08, sky.lerp(PALE, 0.5), 3.0)
	ic("land" if ride else "fly", c, p.z * 0.68, PALE)
	txt(c + Vector2(0, p.z * 1.08 + 15), ("กำลังลง" if main.me.landing else "ลงพื้น") if ride else "ขี่ดาบ", 17, Color(PALE, 0.85), 1, fb, 4)
	if ride: # skills need the ground; up and down take their place
		for q in [["s1", "up", "ขึ้น"], ["s0", "down", "ลง"]]:
			p = _round(q[0])
			keys.erase(q[0])
			keys[q[1]] = p
			c = Vector2(p.x, p.y)
			hexa(c, p.z * 1.10, sky, 1.8 if t.holds(q[1]) else 0.8)
			hexl(c, p.z * 1.10, sky.lerp(PALE, 0.35), 2.5)
			ic(q[1], c, p.z * 0.72, PALE)
			txt(c + Vector2(0, p.z * 1.10 + 15), q[2], 17, Color(PALE, 0.85), 1, fb, 4)
		return
	for i in 4:
		var id: String = h.k.pick[i]
		p = _round("s%d" % i)
		c = Vector2(p.x, p.y)
		var left: float = h.cd[id]
		var ok := left <= 0.0
		var sc: Color = SKILL_C.get(id, col)
		hexa(c, p.z * 1.10, sc, 1.0 if ok else 0.15)
		ic(id, c, p.z * 0.78, Color(sc.lerp(PALE, 0.72), 1.0 if ok else 0.22))
		hexl(c, p.z * 1.10, Color(sc.lerp(PALE, 0.35), 0.95 if ok else 0.25), 2.5)
		if ok:
			hexl(c, p.z * 1.26, Color(sc, 0.35), 1.5)
		else:
			hexl(c, p.z * 1.10, sc.lerp(PALE, 0.4), 4.0, 1.0 - left / Sk.SKILL[id].cd)
			txt(c + Vector2(0, p.z * 0.28), str(ceili(left)), int(p.z * 0.80), PALE, 1, ft, 6)
		txt(c + Vector2(0, p.z * 1.10 + 15), Sk.SKILL[id].name, 17, Color(PALE, 0.85 if ok else 0.45), 1, fb, 4)

## A small bar over every foe that is awake.
func _foes() -> void:
	var cam: Camera3D = main.eye
	for f in main.battle.foes:
		if not f.alive() or (f.st == 0 and f.hp >= f.hp_max):
			continue
		var at: Vector3 = f.pos + Vector3(0, 2.25, 0)
		if cam.is_position_behind(at) or cam.global_position.distance_to(at) > 32.0:
			continue
		var p := cam.unproject_position(at)
		if p.y < 40 or p.y > size.y - 40:
			continue
		var k: float = f.hp / f.hp_max
		txt(p - Vector2(0, 6), f.k.name, 16, Color(PALE, 0.9), 1, fb, 4)
		bar(Rect2(p.x - 48, p.y, 96, 6), k, k, Color(0.95, 0.22, 0.34))

# ---------------------------------------------------------------- the page to choose a person and a class
func _who() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.55))
	var s := safe()
	txt(s.position + Vector2(8, 40), "เลือกตัวละคร", 36, PALE, 0, ft)
	keys.close = Rect2(s.end.x - 150, s.position.y, 150, 52)
	_box("close", "กลับ", false)
	var n := 0
	for w in People.WHO:
		var c := Vector2(s.position.x + 60 + (n % 5) * 104, s.position.y + 150 + (n / 5) * 138)
		keys["w_" + w] = Vector3(c.x, c.y, 48)
		var on: bool = w == main.who
		if on:
			hexl(c, 57, PALE, 3.0)
		face(w, c, 44, main.battle.me.k.col if on else Color(0.45, 0.45, 0.70))
		txt(c + Vector2(0, 74), People.NAMES[w], 19, PALE if on else Color(PALE, 0.7), 1)
		n += 1
	var y := s.position.y + 392
	txt(Vector2(s.position.x + 8, y), "สายต่อสู้", 24, LIGHT, 0, ft)
	n = 0
	for k in Sk.ORDER:
		var r := Rect2(s.position.x + 6 + (n % 2) * 262, y + 18 + (n / 2) * 92, 250, 80)
		keys["c_" + k] = r
		var on: bool = k == main.cls
		var cc: Color = Sk.CLASS[k].col
		draw_rect(r, Color(INK.lerp(cc, 0.35 if on else 0.08), 0.88))
		draw_rect(r, Color(cc.lerp(PALE, 0.3), 1.0 if on else 0.35), false, 2.5 if on else 1.5)
		ic({"tank": "aegis", "swift": "riposte", "mage": "nova", "great": "cleave"}[k], r.position + Vector2(40, 40), 24, cc.lerp(PALE, 0.5))
		txt(r.position + Vector2(76, 34), Sk.CLASS[k].name, 24, PALE, 0, fb)
		for i in 4:
			ic(Sk.CLASS[k].pick[i], r.position + Vector2(90 + i * 40, 58), 13, Color(PALE, 0.8))
		n += 1

func _box(k: String, s: String, hot: bool) -> void:
	var r: Rect2 = keys[k]
	draw_rect(r, Color(0.32, 0.17, 0.86, 0.94) if hot else Color(INK, 0.80))
	draw_rect(r, Color(LIGHT, 0.9 if hot else 0.5), false, 2.0)
	txt(r.get_center() + Vector2(0, 9), s, 24, PALE, 1, fb, 0)
