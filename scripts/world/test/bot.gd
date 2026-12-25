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
	check("the way into the gate is free", not w.blocked(g.x, 0, g.z - 1 if n == "tale" else g.z + 2, 0.6))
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
