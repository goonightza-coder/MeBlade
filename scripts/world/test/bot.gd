extends Node
## Walks and flies through a map without a screen and checks that walls, roofs and the gate behave.
## godot --headless --path . res://scripts/world/test/bot.tscn -- metro
var bad := 0

func check(what: String, ok: bool) -> void:
	print("%s: %s" % [what, "ok" if ok else "FAILED"])
	if not ok:
		bad += 1

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n: String = args[0] if not args.is_empty() else "metro"
	var w := World.new()
	add_child(w)
	var t0 := Time.get_ticks_msec()
	w.load_map(n)
	var planned := Time.get_ticks_msec() - t0
	await w.map_ready
	print("plan %d ms, whole map %d ms, %d boxes" % [planned, Time.get_ticks_msec() - t0, w.solids.count()])
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var s := w.spawn().origin
	check("spawn is free", not w.blocked(s.x, s.y, s.z, 0.4) and is_equal_approx(w.floor_at(s.x, s.y, s.z), s.y))
	var g := w.gate_pos()
	for e in w.exits():
		check("the way to %s is free" % e.to, not w.blocked(e.pos.x, e.pos.y, e.pos.z, 0.6))
	for f in w.floor_count():
		for q in w.camps(f):
			if w.blocked(q.x, q.y, q.z, 1.0) or absf(w.floor_at(q.x, q.y, q.z) - q.y) > 0.1:
				check("camp %s on floor %d is free" % [q, f], false)
	for q in w.targets():
		check("target can be reached %s" % q, not w.blocked(q.x, q.y, q.z, 0.5))
	# on foot
	var p := s
	var dir := Vector3(0, 0, 1)
	var stuck := 0
	var inside := 0
	var far := 0.0
	var t1 := Time.get_ticks_usec()
	for i in 60000:
		if i % 90 == 0:
			dir = Vector3(1, 0, 0).rotated(Vector3.UP, r.randf() * TAU)
		var was := p
		p = w.push(p + dir * 6.0 / 60.0, 0.4)
		p.y = move_toward(p.y, w.floor_at(p.x, p.y, p.z), 0.5)
		if w.blocked(p.x, p.y, p.z, 0.36):
			inside += 1
		if p.distance_to(was) < 0.001:
			stuck += 1
		far = maxf(far, p.distance_to(s))
	print("walk: %.4f ms a step, went %.0f m from home, stood still %d" % [(Time.get_ticks_usec() - t1) / 60000000.0, far, stuck])
	check("never inside a wall on foot", inside < 6)
	# in the air
	inside = 0
	var deep := 0
	var roofs := 0
	p = s + Vector3(0, 20, 0)
	var v := Vector3(0, 0, 1)
	for i in 60000:
		if i % 120 == 0:
			v = Vector3(r.randf_range(-1, 1), r.randf_range(-0.35, 0.35), r.randf_range(-1, 1)).normalized() * 24.0
		var q := p + v / 60.0
		var f := w.floor_at(q.x, p.y, q.z)
		q.y = clampf(q.y, f, w.ceiling())
		p = w.push(q, 0.5)
		if w.blocked(p.x, p.y, p.z, 0.45):
			inside += 1
			if w.solids.inside(p + Vector3(0, 0.9, 0)):
				deep += 1
		if f > 10.0 and p.y - f < 0.05:
			roofs += 1
	check("never inside a wall in flight (%d), squeezed in a gap now and then (%d)" % [deep, inside], deep == 0 and inside < 600)
	if n != "throne":
		check("lands on roofs now and then (%d)" % roofs, roofs > 0)
	if n == "metro":
		check("the top of the hunters' tower carries a person", is_equal_approx(w.floor_at(7, 130, -52), 124.0) and is_equal_approx(w.floor_at(23, 100, 23), 0.0))
	# lines of sight against the slow way
	var wrong := 0
	for i in 400:
		var a := Vector3(r.randf_range(-150, 150), r.randf_range(1, 60), r.randf_range(-150, 150))
		var c := a + Vector3(r.randf_range(-60, 60), r.randf_range(-20, 20), r.randf_range(-60, 60))
		if w.solids.inside(a, -0.05):
			continue
		var k := w.ray(a, c)
		for u in 200:
			var h := u / 200.0 * k * 0.995
			var m := a.lerp(c, h)
			if w.solids.inside(m):
				wrong += 1
	check("a line stops at the first wall (%d)" % wrong, wrong == 0)
	if n == "tale":
		var boss := w.boss_pos()
		check("the lord of the dungeon stands free", not w.blocked(boss.x, 0, boss.z, 1.2))
		check("the veil holds on foot and in the air", w.ray(Vector3(0, 1, -20), Vector3(0, 1, -30)) < 1.0 and w.ray(Vector3(0, 80, -10), Vector3(0, 80, -50)) < 1.0)
		var told := [0]
		w.roots_cleared.connect(func(): told[0] += 1)
		for i in 3:
			var q: Vector3 = w.roots()[i]
			check("root %d stands in the way" % i, w.root_alive(i) and w.blocked(q.x, 0, q.z, 0.4))
			w.break_root(i)
			w.break_root(i)
			check("root %d is gone" % i, not w.root_alive(i) and not w.blocked(q.x, 0, q.z, 0.4))
		check("the way is told once", told[0] == 1)
		var up := Vector3(0, 0, -20)
		for i in 300:
			up = w.push(up + Vector3(0, 0, -0.06), 0.4)
			up.y = w.floor_at(up.x, up.y, up.z)
		check("one can climb the steps of the hall (%.1f)" % up.y, up.y > 4.0)
	if n == "castle":
		await _climb(w)
	# the gate
	w.set_gate(true, "castle")
	for i in 200:
		w._process(1.0 / 60.0)
	check("the gate opens", w.gate.visible and w.gate.k == 1.0)
	w.set_gate(false)
	for i in 200:
		w._process(1.0 / 60.0)
	check("the gate closes", not w.gate.visible)
	for q in 3:
		w.set_quality(q)
	w.load_map(n)
	await w.map_ready
	check("the map can be loaded again", w.map_name == n and w.ready_now)
	print("WORLD %s" % ("GOOD" if bad == 0 else "BAD"))
	get_tree().quit(1 if bad else 0)

## Up all the stairs of the castle, floor by floor, with the gates closed first and open after.
func _climb(w: World) -> void:
	var m = w.map
	var p := w.spawn().origin
	p = _walk(w, p, Vector3(0, 14, 96))
	check("over the bridge to floor 1 (%.1f)" % p.y, absf(p.y - 14.0) < 0.1)
	for i in range(1, 6):
		var b := w.boss_pos(i - 1)
		check("lord %d stands free" % i, not w.blocked(b.x, b.y, b.z, 2.0))
		p = b
		var g: float = m.gate_a(i)
		var mid: float = m.T[i][0] + (6.9 if i >= 4 else 7.8)
		var n := ceili((m.T[i][1] - m.T[i - 1][1]) / 0.5)
		var way := []
		for j in range(-3, n + 1, 3): # along the stairs, a point every third step
			var a: float = g + m.SIDE[i] * ((n - j) * 0.74 + 4.5) / mid
			way.append(Vector3(sin(a) * mid, 0, cos(a) * mid + m.T[i][2]))
		way.append(Vector3(sin(g) * mid, 0, cos(g) * mid + m.T[i][2]))
		p = Vector3(way[0].x, m.T[i - 1][1], way[0].z)
		check("the foot of stairs %d is free" % i, not w.blocked(p.x, p.y, p.z, 0.5))
		for q in way:
			p = _walk(w, p, q)
		check("stairs %d lead up (%.1f)" % [i, p.y], absf(p.y - m.T[i][1]) < 0.1)
		var inside := m.at(i, g, m.T[i][0] - 5.0) as Vector3
		check("gate %d is shut" % i, _walk(w, p, inside).distance_to(inside) > 2.0)
		check("nobody flies over wall %d" % i, w.ceiling() < m.T[i][1] + 4.0 and w.blocked(sin(2.6) * (m.T[i][0] - 1.6), w.ceiling(), cos(2.6) * (m.T[i][0] - 1.6) + m.T[i][2], 0.4))
		w.open_floor(i)
		p = _walk(w, p, inside)
		check("gate %d opens" % i, p.distance_to(inside) < 0.6)
		check("one can start again on floor %d" % i, w.spawn_at(i).origin.distance_to(inside) < 0.1)
	var d: Vector3 = w.exits()[1].pos
	p = _walk(w, _walk(w, p, d + Vector3(0, 0, 5)), d)
	check("the door of the throne room is reached (%s)" % w.exit_at(p), w.exit_at(p) == "throne")
	for q in w.isles():
		check("one can land on the rock %s" % q, absf(w.floor_at(q.x, q.y + 2.0, q.z) - q.y) < 0.2 and not w.blocked(q.x, q.y, q.z, 0.5))
	check("lava burns, stone does not", w.hurts(Vector3(150, w.floor_at(150, 0, 0), 0)) and not w.hurts(w.spawn().origin))

func _walk(w: World, p: Vector3, to: Vector3) -> Vector3:
	for i in 1500:
		var d := Vector3(to.x - p.x, 0, to.z - p.z)
		if d.length() < 0.15:
			break
		p = w.push(p + d.normalized() * minf(0.1, d.length()), 0.4)
		p.y = move_toward(p.y, w.floor_at(p.x, p.y, p.z), 0.6)
	return p
