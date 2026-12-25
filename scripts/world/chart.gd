extends RefCounted
## Draws a map from above out of the walls themselves, a little per frame, so every map has one without extra work.
const PX := 384
var texture := ImageTexture.new()
var area := Rect2(-100, -100, 200, 200) # metres that the picture covers: x, z
var ready := false
var _job := 0

func draw(w) -> void:
	_job += 1
	var job := _job
	ready = false
	var s = w.solids
	var map = w.map
	var r: float = w.map.reach() if w.map.has_method("reach") else 120.0
	area = Rect2(-r, -r, r * 2.0, r * 2.0)
	var im := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.07, 0.10, 0.16, 1.0))
	var k := PX / (r * 2.0)
	var tree: SceneTree = w.get_tree()
	if map.has_method("chart_ground"): # rivers, roads, squares
		for y in PX / 2:
			for x in PX / 2:
				var c: Color = map.chart_ground(Vector3((x * 2 + 1) / k - r, 0, (y * 2 + 1) / k - r))
				im.fill_rect(Rect2i(x * 2, y * 2, 2, 2), c)
			if y % 12 == 0:
				await tree.process_frame
				if job != _job or not is_instance_valid(w) or w.map != map:
					return
	var order := []
	for i in range(0, s.b.size(), s.W):
		if s.b[i + 7] > -900.0 and s.b[i + 7] - s.b[i + 6] < 90.0 or s.b[i + 6] < 5.0:
			order.append(i)
	order.sort_custom(func(a, c): return s.b[a + 7] < s.b[c + 7])
	var hi := 1.0
	for i in order:
		hi = maxf(hi, s.b[i + 7])
	var n := 0
	for i in order:
		n += 1
		if n % 160 == 0:
			await tree.process_frame
			if job != _job or not is_instance_valid(w) or w.map != map:
				return
		var t: float = clampf(s.b[i + 7] / minf(hi, 150.0), 0.0, 1.0)
		var c := Color(0.20, 0.28, 0.40).lerp(Color(0.62, 0.74, 0.92), pow(t, 0.7))
		var x: float = (s.b[i] + r) * k
		var y: float = (s.b[i + 1] + r) * k
		var hx: float = maxf(s.b[i + 2] + s.b[i + 8], 0.3) * k
		var hz: float = maxf(s.b[i + 3] + s.b[i + 8], 0.3) * k
		var co: float = s.b[i + 4]
		var si: float = s.b[i + 5]
		if hx * hz < 0.5 and t < 0.1: # lamps and such
			continue
		if absf(si) < 0.02 and s.b[i + 8] == 0.0:
			im.fill_rect(Rect2i(roundi(x - hx), roundi(y - hz), maxi(1, roundi(hx * 2)), maxi(1, roundi(hz * 2))), c)
			continue
		var e := ceili(sqrt(hx * hx + hz * hz)) if s.b[i + 8] == 0.0 else ceili(hx)
		for q in range(-e, e + 1):
			for v in range(-e, e + 1):
				var ok: bool = q * q + v * v <= hx * hx if s.b[i + 8] > 0.0 else (absf(q * co - v * si) <= hx and absf(q * si + v * co) <= hz)
				var px := roundi(x) + q
				var py := roundi(y) + v
				if ok and px >= 0 and py >= 0 and px < PX and py < PX:
					im.set_pixel(px, py, c)
	texture = ImageTexture.create_from_image(im)
	ready = true
