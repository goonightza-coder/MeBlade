extends WorldMinimap
## The small map of the world with what the game adds itself: the gate that has burst, the hunters, the door to the dungeons.
var main: Node
const RED := Color(1.0, 0.30, 0.18)
const BLUE := Color(0.55, 0.85, 1.0)

func _draw() -> void:
	super()
	if world == null or world.map == null or world.map_name != "metro": return
	var a: Rect2 = world.chart.area
	var mid := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var s = main.story
	var L := [] # [place, colour, size, name, waits on the rim]
	for h in main.battle.folk: L.append([h.body.position, BLUE, 4.0, "", false])
	L.append([s.door_pos(), Color(1.0, 0.82, 0.35), 6.0, "ประตูดันเจี้ยน", s.wanted != ""])
	if s.breach.busy(): L.append([s.breach.at, RED, 7.0 + 1.5 * sin(Time.get_ticks_msec() * 0.006), "เกจใหญ่แตก" if s.breach.big else "เกจแตก", true])
	for q in L:
		var p: Vector2
		if big:
			p = mid + Vector2(q[0].x, q[0].z) * r * 2.0 / a.size.x
			if q[3] == "ประตูดันเจี้ยน": continue # the guild has its name there already
		else:
			var d := Vector2(q[0].x - at.x, q[0].z - at.z).rotated(view) / radius * r
			if d.length() > r - 9.0:
				if not q[4]: continue
				d = d.normalized() * (r - 9.0)
			p = mid + d
		draw_circle(p, q[2] * (1.5 if big else 1.0) + 2.0, Color(0, 0, 0, 0.5))
		draw_circle(p, q[2] * (1.5 if big else 1.0), q[1])
		if big and q[3] != "": _words(p + Vector2(16, 7), q[3], 19)
