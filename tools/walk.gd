extends Node
## Plays the real game through touch events and checks the calls of WORLD.md on whichever world is in the project.
## godot --headless --fixed-fps 30 res://tools/walk.tscn [-- --shots=/tmp/x]
const CALLS := ["load_map", "focus", "push", "floor_at", "ceiling", "ray", "blocked", "hurts", "exit_at", "arrival", "set_gate", "gate_pos", "targets", "strike", "damage", "mend", "set_time", "time_text", "camps", "boss_pos", "roots", "root_alive", "break_root", "open_floor", "spawn_at", "floor_of", "floor_count", "isles", "near_chest", "open_chest", "near_warp", "light_warp", "warps", "warp_to", "found", "load_found", "spots", "marks", "set_quality", "breaks", "open_break", "close_break", "break_targets", "set_portal", "portal_pos"]
const SIGNALS := ["map_ready", "roots_cleared", "chest_opened"]
var g: Node
var bad := 0
var shots := ""

func check(what: String, ok: bool) -> void:
	print(what, ": ", ok)
	if not ok: bad += 1
func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func press(p: Vector2, on: bool, i: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = p; e.pressed = on
	g._input(e)
func drag(p: Vector2, by: Vector2, i: int) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = p; e.relative = by
	g._input(e)
func snap(n: String) -> void:
	if shots == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [shots, n])

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.trim_prefix("--shots=")
	g = load("res://main.tscn").instantiate()
	add_child(g)
	var w = g.place.world
	print("world: ", "flat" if g.place.flat else "real")
	for c in CALLS:
		if not w.has_method(c): check("call " + c, false)
	for s in SIGNALS:
		if not w.has_signal(s): check("signal " + s, false)
	for i in 600:
		if g.ready_to_walk: break
		await frames(1)
	check("map is ready", g.ready_to_walk and w.map_name == "metro")
	await frames(20); await snap("start")
	var at: Vector3 = g.me.position
	check("stands on the floor", absf(at.y - w.floor_at(at.x, at.y + 0.5, at.z)) < 0.05)
	check("all parts on layers 3", g.me.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.layers == 3))
	# the stick walks forward, a second finger turns the camera at the same time
	var home: Vector2 = g.hud.stick_home()
	press(home, true, 0); drag(home + Vector2(0, -80), Vector2(0, -80), 0)
	await frames(30)
	var went: Vector3 = g.me.position - at
	check("walks where the camera looks", went.length() > 2.0 and went.normalized().dot(-Basis(Vector3.UP, g.eye.yaw).z) > 0.9)
	var yaw: float = g.eye.yaw
	press(Vector2(900, 300), true, 1)
	for i in 10:
		drag(Vector2(900 + i * 12, 300), Vector2(12, 0), 1)
		await frames(1)
	check("a swipe turns the camera", absf(angle_difference(yaw, g.eye.yaw)) > 0.3)
	check("and the stick still holds", g.touch.stick.length() > 0.9)
	await snap("turn")
	press(Vector2(1010, 300), false, 1); press(home, false, 0)
	await frames(20)
	check("lets go and stands", g.me.vel.length() < 0.1)
	if g.place.flat:
		await _flat(w)
	print("WALK bad=", bad)
	get_tree().quit(1 if bad else 0)

func _flat(w) -> void:
	# straight at a wall
	g.me.put(Vector3(-9, 0, -4), 0.0); g.eye.behind(g.me)
	var home: Vector2 = g.hud.stick_home()
	press(home, true, 0); drag(home + Vector2(0, -80), Vector2(0, -80), 0)
	await frames(60)
	check("a wall stops it", g.me.position.z > -7.5 + 0.3)
	press(home, false, 0)
	# with its back to a wall the camera stays on this side
	g.me.put(Vector3(-9, 0, -7.0), PI); g.eye.behind(g.me)
	await frames(30)
	check("the camera stays out of the wall", not w.walls[0].has_point(g.eye.position))
	# closed gate, open gate, and back
	g.me.put(w.gate_pos() + Vector3(0, 0, 5), 0.0); g.eye.behind(g.me)
	press(home, true, 0); drag(home + Vector2(0, -80), Vector2(0, -80), 0)
	await frames(50)
	check("a closed gate leads nowhere", w.map_name == "metro")
	press(home, false, 0)
	for m in w.DUNGEONS + ["throne", "guild", "forge", "dojo", "vault"]:
		w.set_gate(true, m)
		g.me.put(w.gate_pos(), 0.0)
		g._gate_wait = 0.0
		await frames(6)
		check("gate to " + m, w.map_name == m and g.ready_to_walk)
		g._gate_wait = 0.0
		g.me.put(w.gate_pos(), 0.0)
		await frames(6)
		check("back from " + m, w.map_name == "metro" and g.ready_to_walk)
	await snap("end")
