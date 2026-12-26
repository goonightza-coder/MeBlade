extends Node
## Travels with the real game (main.tscn): every dungeon there and back, every room, the hidden door and the throne.
## godot --headless --fixed-fps 30 res://scripts/world/test/tour.tscn [-- --shots=/tmp/x]
var g: Node
var w: World
var bad := 0
var shots := ""

func check(what: String, ok: bool) -> void:
	print(what, ": ", "ok" if ok else "FAILED")
	if not ok:
		bad += 1

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(n: String) -> void:
	if shots != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [shots, n])

## Steps into the exit that leads to a map and waits until the game stands there.
func through(to: String) -> void:
	for i in 200: # a gate needs a moment to open
		if w.exits().any(func(e): return w.exit_at(_in(e)) == to):
			break
		await wait(1)
	g._gate_wait = 0.0
	for e in w.exits():
		if w.exit_at(_in(e)) == to:
			w.focus(_in(e), Vector3.ZERO)
			g.me.put(_in(e), 0.0)
			break
	for i in 400:
		await wait(1)
		if w.map_name == to and g.ready_to_walk:
			break
	check("to %s" % to, w.map_name == to and g.ready_to_walk)
	await wait(20)
	var p: Vector3 = g.me.position
	check("  stands free on the ground at %s" % p.round(), not w.blocked(p.x, p.y, p.z, 0.3) and absf(p.y - w.floor_at(p.x, p.y + 0.5, p.z)) < 0.1)

func _in(e: Dictionary) -> Vector3:
	return e.pos + (Vector3(0, 0.1, 0.65).rotated(Vector3.UP, e.yaw) if e.has("yaw") else Vector3(0, 0.1, 0))

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	g = load("res://main.tscn").instantiate()
	add_child(g)
	check("the game uses the real world", not g.place.flat)
	w = g.place.world
	for i in 600:
		if g.ready_to_walk:
			break
		await wait(1)
	await wait(30)
	await snap("metro")
	for r in w.map.rooms: # the shops of the city are rooms one walks into
		var z: Vector3 = r.transform.basis.z
		g.me.put(r.door_at() + z * 1.6, atan2(z.x, z.z))
		g.eye.behind(g.me)
		await wait(5)
		g.me.put(r.door_at() - z * 3.0, atan2(z.x, z.z))
		await wait(10)
		check("in the %s the city goes on" % r.called, w.map_name == "metro" and g.ready_to_walk and r.holds(g.me.position))
		await snap(r.called)
		for q in w.spots():
			if r.holds(q.pos):
				g.me.put(q.pos, 0.0)
				await wait(4)
				check("  one can use: %s" % q.name, g.near.get("word", "") == q.name)
	g.me.put(w.spawn().origin, 0.0)
	await wait(5)
	for d in World.DUNGEONS:
		w.set_gate(true, d)
		await through(d)
		await snap(d)
		if d == "castle":
			for i in 5:
				w.open_floor(i + 1)
			await through("throne")
			await snap("throne")
			await through("castle")
		elif w.exits().any(func(e): return e.to == "vault"):
			for i in w.roots().size():
				w.break_root(i)
			await through("vault")
			await through(d)
		await through("metro")
		w.set_gate(false)
	print("TOUR %s" % ("GOOD" if bad == 0 else "BAD"))
	get_tree().quit(1 if bad else 0)
