extends WorldMinimap
## The small map of the world, and on it the hunters of the city.
var main: Node
func _draw() -> void:
	super()
	if world == null or world.map == null or world.map_name != "metro": return
	var mid := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	for h in main.battle.folk:
		var q: Vector3 = h.body.position
		var p := Vector2(q.x, q.z) * r * 2.0 / world.chart.area.size.x if big else Vector2(q.x - at.x, q.z - at.z).rotated(view) / radius * r
		if not big and p.length() > r - 7.0: continue
		draw_circle(mid + p, 6.0, Color(0, 0, 0, 0.5))
		draw_circle(mid + p, 4.2, Color(0.55, 0.85, 1.0))
