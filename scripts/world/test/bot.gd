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
		var q: Vector3 = e.pos + (Vector3(0, 0, 0.65).rotated(Vector3.UP, e.yaw) if e.has("yaw") else Vector3.ZERO)
		check("the way to %s is free" % e.to, not w.blocked(q.x, q.y, q.z, 0.4))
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
	var buried := 0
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
			if w.solids.inside(p + Vector3(0, 0.9, 0), 0.1):
				buried += 1
		if p.distance_to(was) < 0.001:
			stuck += 1
		far = maxf(far, p.distance_to(s))
	print("walk: %.4f ms a step, went %.0f m from home, stood still %d" % [(Time.get_ticks_usec() - t1) / 60000000.0, far, stuck])
	check("never inside a wall on foot (%d), squeezed between two (%d)" % [buried, inside], buried == 0 and inside < 300)
	# in the air
	inside = 0
	var deep := 0
	var roofs := 0
	p = s + Vector3(0, 20, 0)
	var v := Vector3(0, 0, 1)
	for i in 60000:
		if i % 120 == 0:
			v = Vector3(r.randf_range(-1, 1), r.randf_range(-0.35, 0.35), r.randf_range(-1, 1)).normalized() * 24.0
		w.focus(p, v)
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
	if not n in ["throne", "guild", "forge", "dojo", "vault", "station"]:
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
	_finds(w)
	if n == "metro":
		await _city(w)
	if n in ["tale", "forest", "desert", "sea", "station", "ice"]:
		await _seals(w)
	if n == "castle":
		await _climb(w)
	if n in ["guild", "forge", "dojo", "vault"]:
		for q in w.spots():
			check("%s can be reached" % q.name, not w.blocked(q.pos.x, q.pos.y, q.pos.z, 0.5) and _reach(w, w.spawn().origin, q.pos))
	# the gate
	w.set_gate(true, "castle")
	for i in 200:
		w._process(1.0 / 60.0)
	check("the gate opens", w.gate.visible and w.gate.k == 1.0)
	for e in w.exits(): # whoever cannot fly walks in: the light starts at the floor, and the middle and both sides take one along
		if e.pos.distance_to(w.gate.position) < 1.0:
			var foot: float = w.gate.hole.global_position.y - w.Gate.H * 0.5 * w.gate.scale.y
			for x in [-0.35, 0.0, 0.35]:
				var to: Vector3 = e.pos + Vector3(e.size.x * x, 0, 0).rotated(Vector3.UP, e.get("yaw", 0.0))
				var from: Vector3 = w.spawn().origin
				if n == "metro": # through the hall, not through the houses
					from = w.map.step_out("tale").origin
					check("from the square one reaches the gate", _reach(w, w.spawn().origin, from))
				var at := _walk(w, from, to)
				check("one walks into the gate at %s" % x, w.exit_at(at) != "" and absf(at.y - w.floor_at(at.x, at.y, at.z)) < 0.1 and foot < at.y + 0.05)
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

## Chests, stones and doors: free, on the ground, and working.
func _finds(w: World) -> void:
	for i in w.chests().size():
		var c: Dictionary = w.chests()[i]
		var f := 0
		for k in 8:
			var q: Vector3 = c.pos + Vector3(sin(k * PI / 4), 0, cos(k * PI / 4)) * 1.7
			if not w.blocked(q.x, q.y, q.z, 0.4) and absf(w.floor_at(q.x, q.y + 0.4, q.z) - q.y) < 1.0:
				f += 1
		check("chest %d stands on the ground with room around it (%d) %s" % [i, f, c.pos.round()], f >= 3 and absf(w.floor_at(c.pos.x, c.pos.y + 0.8, c.pos.z) - c.pos.y - 0.9) < 0.35)
		check("chest %d opens once" % i, w.open_chest(i) == c.kind and w.open_chest(i) == -1)
	for i in w.warps().size():
		var o: Vector3 = w.warp_to(i).origin
		o.y = w.floor_at(o.x, o.y + 0.5, o.z)
		check("stone %d %s lets people out (%s)" % [i, w.warps()[i].name, o.round()], w.light_warp(i) and not w.light_warp(i) and not w.blocked(o.x, o.y, o.z, 0.45) and absf(o.y - w.warps()[i].pos.y) < 1.2)
		check("stone %d stands apart from the chests" % i, w.chests().all(func(c): return c.pos.distance_to(w.warps()[i].pos) > 2.2))
	for e in w.exits():
		if e.has("out"):
			var o: Vector3 = e.out.origin
			check("door to %s can be used both ways" % e.to, w.exit_at(e.pos + Vector3(0, 0.1, 0.65).rotated(Vector3.UP, e.yaw)) == e.to and w.exit_at(o) == "" and not w.blocked(o.x, o.y, o.z, 0.45) and absf(w.floor_at(o.x, o.y + 0.3, o.z) - o.y) < 0.6)

## Every shop of the city: one walks in from the square, reaches all it offers, and walks out again. No other map is loaded.
func _shops(w: World) -> void:
	w.drill = true
	check("three shops are open", w.map.rooms.size() == 3)
	for r in w.map.rooms:
		var d: Vector3 = r.door_at()
		var out: Vector3 = d + r.transform.basis.z * 2.6
		out.y = w.floor_at(out.x, out.y + 0.3, out.z)
		var mid: Vector3 = d - r.transform.basis.z * 3.4
		var p := _walk(w, out, mid)
		check("%s: one walks in" % r.called, p.distance_to(mid) < 0.5 and r.holds(p) and absf(p.y - r.position.y) < 0.1)
		w.focus(p, Vector3.ZERO)
		check("%s: the roof is low inside" % r.called, w.ceiling() < d.y + 10.0)
		check("%s: a look out of the door is free, through the wall it is not" % r.called, w.ray(mid + Vector3(0, 1.5, 0), out + Vector3(0, 1.5, 0)) >= 1.0 and w.ray(mid + Vector3(0, 1.5, 0), mid + Vector3(0, 1.5, 0) + r.transform.basis.x * 20.0) < 1.0)
		for q in r.places:
			var at: Vector3 = r.transform * q[0]
			check("%s: %s can be reached and is offered" % [r.called, q[1]], not w.blocked(at.x, at.y, at.z, 0.45) and _reach(w, out, at) and w.spots().any(func(s): return s.name == q[1] and s.pos.distance_to(at) < 0.01))
		check("%s: and out again" % r.called, _reach(w, mid, out))
		check("%s: it leads nowhere else" % r.called, w.exit_at(d) == "" and w.exit_at(p) == "")
		w.focus(out, Vector3.ZERO)
		check("%s: outside the sky is high" % r.called, w.ceiling() > 100.0)
	w.focus(w.spawn().origin, Vector3.ZERO)

## Seals first, then the way to the lord, on foot along the paths.
func _seals(w: World) -> void:
	var boss := w.boss_pos()
	check("the lord of the dungeon stands free", not w.blocked(boss.x, boss.y, boss.z, 1.2))
	for i in w.roots().size():
		var q: Vector3 = w.roots()[i]
		check("seal %d can be walked to" % i, _reach(w, w.spawn().origin, q + Vector3(0, 0, 3.6)) or _reach(w, w.spawn().origin, q + Vector3(3.6, 0, 0)))
	for q in w.camps():
		check("camp %s can be walked to" % q.round(), _reach(w, w.spawn().origin, q))
	check("the veil holds", not _reach(w, w.spawn().origin, boss) and w.ray(boss + Vector3(0, w.ceiling() - boss.y, 40), boss + Vector3(0, w.ceiling() - boss.y, 0)) < 1.0)
	for i in w.roots().size():
		w.break_root(i)
	check("the way to the lord is open", _reach(w, w.spawn().origin, boss))
	if w.map_name == "forest":
		var c: Vector3 = w.warps()[2].pos
		check("one can walk up the mushrooms to the nest", _reach(w, w.spawn().origin, c + Vector3(-2.0, 0, 0)))
	if w.map_name == "desert":
		var c: Vector3 = w.warps()[2].pos
		check("one can walk up the pyramid (%.0f)" % c.y, _reach(w, w.spawn().origin, c + Vector3(2.8, 0, 0)))
	if w.map_name == "sea":
		check("one can walk up to the palace", _reach(w, w.spawn().origin, w.exits()[1].out.origin))

## Floods the map with steps of half a metre. Slow but never fooled.
func _reach(w: World, a: Vector3, b: Vector3) -> bool:
	const S := 0.7
	var seen := {}
	var open: Array = [[a.distance_to(b), a]]
	seen[Vector3i(roundi(a.x / S), roundi(a.y / 1.5), roundi(a.z / S))] = true
	var n := 0
	while not open.is_empty() and n < 60000:
		n += 1
		var k := 0 # a small heap would be nicer; look at the last few only
		for i in range(maxi(0, open.size() - 24), open.size()):
			if open[i][0] < open[maxi(k, open.size() - 24)][0] or k == 0:
				k = i
		var p: Vector3 = open[k][1]
		open.remove_at(k)
		if Vector2(p.x - b.x, p.z - b.z).length() < 1.0 and absf(p.y - b.y) < 1.3:
			return true
		for d in [Vector3(S, 0, 0), Vector3(-S, 0, 0), Vector3(0, 0, S), Vector3(0, 0, -S)]:
			var q: Vector3 = p
			for i in 3:
				q = q + d / 3.0
				q.y = w.floor_at(q.x, q.y, q.z)
				if w.blocked(q.x, q.y, q.z, 0.4):
					q = Vector3.INF
					break
			if q == Vector3.INF:
				continue
			var id := Vector3i(roundi(q.x / S), roundi(q.y / 1.5), roundi(q.z / S))
			if seen.has(id):
				continue
			seen[id] = true
			open.append([q.distance_to(b), q])
	return false

func _city(w: World) -> void:
	_shops(w)
	var c = w.map.crowd
	w.focus(Vector3(0, 0, 25), Vector3.ZERO)
	var t := Time.get_ticks_usec()
	var bump := 0
	var inwall := 0
	for i in 3600:
		w.map.tick(1.0 / 30.0)
		if i % 30 == 0:
			for l in c.lanes:
				for a in 5:
					var gap := fposmod(l[3][(a + 1) % 5][0] - l[3][a][0], c.HALF * 2.0)
					if gap < 4.4:
						bump += 1
			for q in c.people:
				if not q[9] and w.solids.inside(q[0] + Vector3(0, 0.9, 0), 0.0):
					inwall += 1
	print("people and cars: %.3f ms a frame" % [(Time.get_ticks_usec() - t) / 3600000.0])
	check("cars keep their distance (%d)" % bump, bump == 0)
	check("people keep out of walls (%d of 6720)" % inwall, inwall < 70)
	_breaks(w)
	_havoc(w)
	for i in 15:
		w.strike(w.targets()[i % 7] + Vector3(0, 0, i * 0.1 * (i / 7) * 40.0))
	check("damage burns (%d)" % w.damage().size(), w.damage().size() > 5 and w.damage().size() <= 12)
	w.mend()
	for i in 120:
		w.map.tick(1.0 / 30.0)
	check("and is mended", w.damage().is_empty())
	for h in 24:
		w.set_time(h + 0.5)
	check("the clock goes round (%s)" % w.time_text(), w.time_text() == "23:30")
	for i in 200:
		await get_tree().process_frame
		if w.chart.ready: break
	check("the small map is drawn", w.chart.ready and w.marks().size() > 5)

## Houses that fall: they do, one can walk among what is left, and afterwards all is as it was.
func _havoc(w: World) -> void:
	var hv = w.map.havoc
	var run := func(sec: float) -> void:
		for k in int(sec * 30.0):
			w.map.tick(1.0 / 30.0)
			if k % 10 == 0:
				OS.delay_msec(4) # the ruins are worked out in a thread
	var pick := []
	for i in w.breaks().size():
		for t in w.break_targets(i):
			var h = hv._beside(t)
			if h != null and not pick.any(func(q): return q[0] == h):
				pick.append([h, t, i])
	check("monsters find houses that can fall (%d)" % pick.size(), pick.size() >= 12)
	var bodies := func(h) -> Array:
		return h.own.map(func(q): return hv.meshes[[q[0], q[1]]].surface_get_arrays(0)[Mesh.ARRAY_VERTEX].slice(q[2], q[3]) if hv.meshes.has([q[0], q[1]]) else PackedVector3Array())
	var heard := []
	w.crumbled.connect(func(_p, s): heard.append(s))
	for g in [0, 5, 10]:
		var some: Array = pick.slice(g, g + 5)
		var was := some.map(func(q): return [bodies.call(q[0]), w.solids.b.slice(q[0].solid, q[0].solid + 10)])
		for q in some:
			w.strike(q[1])
		run.call(1.6)
		check("a blow opens them", some.all(func(q): return q[0].stage == 1 and is_instance_valid(q[0].node)))
		for q in some:
			w.smash(q[1], 0.5)
		run.call(1.0)
		check("half a blow more does not fell them", some.all(func(q): return q[0].stage == 1))
		for q in some:
			w.smash(q[1], 0.5)
		run.call(4.0)
		check("then they fall (%d ruins)" % w.ruins().size(), some.all(func(q): return q[0].stage == 2) and w.ruins().size() == some.size())
		for q in some:
			var b: Dictionary = w.breaks()[q[2]]
			var side := Vector3(b.out.z, 0, -b.out.x)
			var tight := 0
			for x in range(-7, 8):
				for z in range(2, 23):
					var o: Vector3 = b.pos + side * x + b.out * z
					if w.blocked(o.x, 0.05, o.z, 0.4):
						tight += 1
			check("there is still room to fight (%d)" % tight, tight <= 40)
			var at: Vector3 = hv._front(q[0], 0.0) + hv._way(q[0]) * 6.0
			check("one is not caught in the heap", _walk(w, w.push(hv._front(q[0], 0.0) + Vector3(0, 0.1, 0), 0.35), at).distance_to(at) < 3.0)
		w.mend()
		run.call(2.0)
		check("and stand again as before", some.all(func(q): return q[0].stage == 0) and w.ruins().is_empty())
		check("point for point", range(some.size()).all(func(i): return bodies.call(some[i][0]) == was[i][0] and w.solids.b.slice(some[i][0].solid, some[i][0].solid + 10) == was[i][1]))
	check("the game hears of it (%d)" % heard.size(), heard.count(1) == 15 and heard.count(2) == 15)
	for q in pick:
		w.smash(q[1], 2.0)
	run.call(5.0)
	check("not the whole town at once (%d)" % w.ruins().size(), w.ruins().size() <= 6)
	for i in 40:
		w.scar(Vector3(i, 0, 40), 5.0, i % 3, i)
	w.mend()
	run.call(2.0)

## Breaks: room to fight, nobody goes in, only the streets near them take notice, and the sky does not.
func _breaks(w: World) -> void:
	var c = w.map.crowd
	var all := w.breaks()
	check("there are 8 to 10 places for breaks (%d)" % all.size(), all.size() >= 8 and all.size() <= 10)
	var look := [w.env.ambient_light_color, w.env.ambient_light_energy, w.env.fog_light_color, w.env.fog_density, w.sun.light_color, w.sun.light_energy, w.sun.global_basis]
	var hour := w.hour
	for i in all.size():
		var b: Dictionary = all[i]
		var side := Vector3(b.out.z, 0, -b.out.x)
		check("break %d is shut and the street is free" % i, not b.open and not w.blocked(b.pos.x, 0, b.pos.z, 0.5))
		var tight := 0
		for x in range(-7, 8):
			for z in range(2, 23):
				var q: Vector3 = b.pos + side * x + b.out * z
				if w.blocked(q.x, 0.05, q.z, 0.4):
					tight += 1
		check("break %d has room to fight, 14 by 20 m (%d)" % [i, tight], tight == 0)
		check("break %d stands apart from the others and from the square" % i, all.all(func(o): return o.pos == b.pos or o.pos.distance_to(b.pos) > 60.0) and maxf(absf(b.pos.x), absf(b.pos.z)) > 38.0)
		check("break %d can be walked to" % i, _reach(w, b.pos + b.out * 22.0, b.pos + b.out * 3.0))
		w.open_break(i)
		w.open_break(i) # twice does no harm
		check("break %d is open" % i, w.breaks()[i].open and w.map.wounds[i].visible)
		check("break %d: one cannot go through" % i, _walk(w, b.pos + b.out * 5.0, b.pos - b.out * 5.0).distance_to(b.pos - b.out * 5.0) > 4.0)
		var out := true
		for x in [-1.5, 0.0, 1.5]:
			for z in [-1.0, -0.4, 0.0, 0.4, 1.0, 2.0]:
				out = out and w.exit_at(b.pos + side * x + b.out * z + Vector3(0, 0.1, 0)) == ""
		check("break %d leads nowhere" % i, out)
		var goals := w.break_targets(i)
		check("break %d: its monsters have goals (%d)" % [i, goals.size()], goals.size() >= 4)
		for g in goals:
			var at := _walk(w, b.pos + b.out * 3.0, g)
			if at.distance_to(g) > 1.0 or w.blocked(g.x, g.y, g.z, 0.5):
				check("break %d: goal %s is reached" % [i, g.round()], false)
		check("break %d is on the small map" % i, w.marks().any(func(m): return m.kind == "break" and m.pos == b.pos))
		w.focus(b.pos + b.out * 14.0, Vector3.ZERO)
		for k in 1000:
			w.map.tick(1.0 / 30.0)
		check("break %d: the people near it have fled, elsewhere life goes on" % i, c.people.all(func(q): return q[9] or q[0].distance_to(b.pos) > 50.0) and c.people.filter(func(q): return not q[9]).size() > 10)
		var near := 0
		for l in c.lanes:
			for a in l[3]:
				var p := Vector3(l[1], 0, a[0] * l[2]) if l[0] else Vector3(a[0] * l[2], 0, l[1])
				if p.distance_to(b.pos) < c.CLOSED - 5.0:
					near += 1
		check("break %d: no car drives into it (%d)" % [i, near], near == 0)
		w.close_break(i)
		for k in 200:
			w.map.tick(1.0 / 30.0)
		check("break %d closes" % i, not w.breaks()[i].open and not w.map.wounds[i].visible and _walk(w, b.pos + b.out * 5.0, b.pos - b.out * 5.0).distance_to(b.pos - b.out * 5.0) < 0.6)
	w._process(0.0)
	check("sky, light and hour have not changed", look == [w.env.ambient_light_color, w.env.ambient_light_energy, w.env.fog_light_color, w.env.fog_density, w.sun.light_color, w.sun.light_energy, w.sun.global_basis] and w.hour == hour)
	w.focus(Vector3(0, 0, 25), Vector3.ZERO)
	for i in 1200:
		w.map.tick(1.0 / 30.0)
	check("and all come back", c.people.filter(func(q): return not q[9]).size() > 20)
	check("the square is open: no gate, nothing in the middle", w.exits().all(func(e): return Vector2(e.pos.x, e.pos.z).length() > 30.0) and not w.blocked(0, 0, -6, 3.0))
	# the gate in the hunters' centre
	w.set_portal("ice")
	for i in 200:
		w._process(1.0 / 60.0)
	var g := w.portal_pos()
	check("the gate of the centre leads to the ice", w.exit_at(g + Vector3(0, 0.1, 0)) == "ice" and w.map.rooms.any(func(r): return r.called == "guild" and r.holds(g)))
	check("it is on the small map and no break is", w.marks().any(func(m): return m.kind == "portal" and m.name != "") and not w.marks().any(func(m): return m.kind == "break"))
	check("and no alarm goes off", c.alarms.is_empty() and w.targets().size() == 7)
	w.set_portal("")
	for i in 200:
		w._process(1.0 / 60.0)
	check("shut it leads nowhere", w.exit_at(g + Vector3(0, 0.1, 0)) == "")
	var o: Transform3D = w.map.step_out("tale")
	check("from a dungeon one comes out before it", o.origin.distance_to(g) < 5.0 and not w.blocked(o.origin.x, o.origin.y, o.origin.z, 0.5) and w.exit_at(o.origin) == "" and w.map.rooms.any(func(r): return r.holds(o.origin)))
	w.focus(w.spawn().origin, Vector3.ZERO)
	# a game that knows only the old call
	w.set_gate(true, "tale")
	check("the old call opens the first break and the gate", w.breaks()[0].open and w.gate_pos() == all[0].pos and w.gate.open and w.targets() == w.break_targets(0))
	w.mend()
	check("once the city is safe the way leads to the centre", not w.breaks()[0].open and w.gate_pos() == g and w.gate.open)
	w.set_gate(false)
	check("and the gate shuts", not w.gate.open)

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
