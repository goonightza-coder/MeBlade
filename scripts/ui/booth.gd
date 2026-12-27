extends SubViewport
## A little stage of its own for the pages: shows one person live, or takes the picture of a face.
const People = preload("res://scripts/body/people.gd")
const Flyer = preload("res://scripts/body/flyer.gd")
const Actor = preload("res://scripts/body/actor.gd")
const Pet = preload("res://scripts/body/pet.gd")
const Flock = preload("res://scripts/fx/flock.gd")
var flock: Flock # the arms that fly round him
const ROOM := {"wolf": [5.6, 0.95], "tiger": [5.8, 0.95], "horse": [6.6, 1.25], "qilin": [6.3, 1.2], "pega": [6.6, 1.35], "sphinx": [7.0, 1.35], "bird": [7.6, 1.2], "drag": [9.6, 1.0], "lava": [8.8, 1.5]} # how far the camera stands, how high it looks
var turn := 0.35
var act: Actor
var cam := Camera3D.new()
var near := false # only the face
var wide := false # wings need room
var _sign := ""
var _seen := 0 # frames since somebody looked
var faces := {} # how somebody looks -> picture
var _wait: Array = [] # [sign, look] still to be taken
var _shot := 0
var _was := {}

func _ready() -> void:
	size = Vector2i(440, 620)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.84)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 5.0
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.55, 0.6, 0)
	sun.light_energy = 1.8
	add_child(sun)
	cam.fov = 26.0
	add_child(cam)
	cam.current = true

func _place(face: bool, tall: float) -> void:
	if face: cam.look_at_from_position(Vector3(0.0, 1.66 * tall, 1.55), Vector3(0, 1.615 * tall, 0))
	elif not mount.is_empty(): cam.look_at_from_position(Vector3(0, 1.9, 6.0), Vector3(0, 0.98, 0))
	else: cam.look_at_from_position(Vector3(0, 1.25, 5.4 if not wide else 8.2), Vector3(0, 1.10 if not wide else 1.35, 0))

## q: {who, cls, arm, coat, shield, me}; god: the parts of a shape. Call it every frame the figure is wanted.
func stand(q: Dictionary, god := {}, armed := true, face := false, fly := {}) -> Texture2D:
	_seen = 0
	near = face
	wide = god.has("back") or not fly.is_empty()
	var s := str(q) + str(god) + str(armed) + (str(fly.key) + str(fly.item.id) if not fly.is_empty() else "")
	if s != _sign and _wait.is_empty():
		_sign = s
		_build(q, god, armed)
		if not fly.is_empty():
			var base := Node3D.new()
			add_child(base)
			mount = Flyer.put(fly, act.rig, base) + [base]
			act.ride(true, Flyer.KIND[fly.kind])
			act.stance.w = 1.0
			act.air = Vector3(0.7, 0, 0)
	_was = q
	return get_texture()

## A servant, standing, running or in the air, with somebody on its back when q is given.
var animal: Node3D
var _pose := ""
var _far := 0.0
func beast(k: String, pose: String, q := {}) -> Texture2D:
	_seen = 0
	var s := "beast" + k + str(q)
	if s != _sign and _wait.is_empty():
		_sign = s
		size = Vector2i(760, 600)
		_clear()
		if act: act.rig.queue_free()
		act = null
		animal = Pet.make(k)
		add_child(animal)
		_far = 0.0
		if not q.is_empty():
			_build(q, {}, true, false)
			act.ride(true, {"pose": "mount"})
			act.arm(true, true)
			act.stance.w = 1.0
	_pose = pose
	return get_texture()
## A nano machine: its arms round somebody ("arms"), worn ("worn") or in the air ("fly").
const Suit = preload("res://scripts/body/suit.gd")
const Kit = preload("res://scripts/fx/nano_kit.gd")
const Nano = preload("res://scripts/play/nano.gd")
var suit := "" # which one is shown
var kit: Kit
func machine(k: String, pose: String, q: Dictionary) -> Texture2D:
	_seen = 0
	var s := "nano" + k + str(q)
	if s != _sign and _wait.is_empty():
		_clear()
		_sign = s
		_build(q, {}, true, false)
		size = Vector2i(760, 600)
		if flock: flock.free_()
		flock = null
		suit = k
		kit = Kit.new(k, self)
		if pose != "arms": Suit.put(act.rig, k, true)
		_far = 0.0
	_pose = pose
	return get_texture()
func _show_nano(dt: float) -> void:
	var r = act.rig
	var fly := _pose == "fly"
	if _pose == "arms": Suit.off(r)
	else: Suit.put(r, suit)
	Suit.blade(r, suit, act.kind, _pose != "arms")
	Suit.step(r, dt, 0.8 if fly else 0.0)
	if act.riding != fly:
		act.ride(fly, Nano.ride(suit))
		act.arm(true, true)
	act.air = Vector3(0.35, 0, 0)
	act.lock = maxf(act.lock, 0.0)
	act.tick(dt, Vector2.ZERO, PI - turn)
	var up := 0.35 if fly else 0.0
	r.position.y = lerpf(r.position.y, up, 1.0 - exp(-dt * 4.0))
	r.rotation.x = 0.0
	kit.tick(dt, r.position, r.rotation.y, 1.0, true, _pose != "arms" and r.get_meta("nano", {}).get("k", 0.0) > 0.25)
	var far := 5.9 if _pose == "arms" else (5.9 if not fly else 6.6)
	_far = far if _far == 0.0 else lerpf(_far, far, 1.0 - exp(-dt * 4.0))
	cam.look_at_from_position(Vector3(0, 1.55, _far), Vector3(0, 1.22 if _pose == "arms" else 1.26, 0))
func _clear() -> void:
	suit = ""
	if kit: kit.free_()
	kit = null
	for m in mount:
		if is_instance_valid(m): m.queue_free()
	mount = []
	if animal: animal.queue_free()
	animal = null
func _show_beast(dt: float) -> void:
	var sky := _pose == "sky"
	animal.fly = move_toward(animal.fly, 1.0 if sky else 0.0, dt * 2.5)
	animal.tick(dt, Vector2(0, 0.0 if _pose == "stand" else (11.0 if not sky else 13.0)), PI - turn - (0.75 if animal.kind != "snake" else 0.12))
	var q: Array = ROOM[animal.name_]
	var far: float = q[0] * (1.0 if not sky or animal.kind in ["quad", "horse", "snake"] and not animal.q.has("wings") else 1.25)
	_far = far if _far == 0.0 else lerpf(_far, far, 1.0 - exp(-dt * 4.0))
	var mid := 0.15 if animal.kind == "snake" else 0.0 # long: it looks more this way
	cam.look_at_from_position(Vector3(mid, q[1] + 0.9, _far), Vector3(mid, q[1] + (0.12 if act else 0.0), 0))
	if act:
		act.air = Vector3(0.0 if _pose == "stand" else 0.8, 0, 0)
		act.tick(dt, Vector2.ZERO, 0.0)
		var s: Transform3D = animal.transform * animal.seat()
		act.rig.transform = Transform3D(s.basis.orthonormalized() * Basis.from_scale(act.rig.get_meta("size", Vector3.ONE)), s.origin)
		act.stance.trot = sin(animal.phase * TAU + 0.9) * float(_pose == "run")

var mount: Array = []
func _build(q: Dictionary, god: Dictionary, armed: bool, alone := true) -> void:
	if alone:
		_clear()
		size = Vector2i(440, 620)
	if act: act.rig.queue_free()
	var r := People.make(q.who, q.cls, q.arm, q.coat, People.more_of(q), god)
	add_child(r)
	r.set_meta("size", r.scale)
	act = Actor.new(r, q.cls)
	act.arm(armed, true)
	if flock: flock.free_()
	flock = Flock.new(r.get_meta("swarm"), self) if armed and alone and r.get_meta("swarm", "") != "" and god.is_empty() else null
func _float(dt: float) -> void:
	if flock and act and is_instance_valid(flock.n): flock.tick(dt, act.rig.position, act.rig.rotation.y, 1.0, not near and mount.is_empty())

## The picture of somebody down to the waist in what is worn, null until it is taken.
func bust_of(q: Dictionary) -> Texture2D:
	var s := "bust" + str(q)
	if not faces.has(s) and not _wait.any(func(w): return w[0] == s) and DisplayServer.get_name() != "headless":
		if _busts.size() > 11: faces.erase(_busts.pop_front())
		_busts.append(s)
		_wait.append([s, q])
	return faces.get(s)
var _busts: Array = []

## The picture of a face, null until it is taken.
func face_of(q: Dictionary) -> Texture2D:
	var s: String = q.who + str(q.me) + q.get("cut", q.cls)
	if not faces.has(s) and not _wait.any(func(w): return w[0] == s) and DisplayServer.get_name() != "headless":
		_wait.append([s, q])
	return faces.get(s)

func tick(dt: float) -> void:
	_seen += 1
	if not _wait.is_empty():
		var w: Array = _wait[0]
		_shot += 1
		if _shot == 1:
			_sign = ""
			var bust: bool = w[0].begins_with("bust")
			_build(w[1], {}, false)
			act.rig.play_clip("Idle_Loop", true)
			for i in 6: act.tick(0.05, Vector2.ZERO, PI - 0.28)
			size = Vector2i(200, 200) if not bust else Vector2i(400, 400)
			var tall: float = act.rig.scale.y / (1.03 if People.WHO[w[1].who][0] == "m" else 0.98)
			_place(true, tall)
			if bust: cam.look_at_from_position(Vector3(0.0, 1.56 * tall, 2.3), Vector3(0, 1.45 * tall, 0))
			render_target_update_mode = SubViewport.UPDATE_ALWAYS
		elif _shot == 4:
			var im := get_texture().get_image()
			if im: faces[w[0]] = ImageTexture.create_from_image(im)
			_wait.pop_front()
			_shot = 0
			size = Vector2i(440, 620)
			if _wait.is_empty(): render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var on := _seen < 3
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on and suit != "" and act:
		_show_nano(dt)
	elif not on and suit != "":
		_clear()
		if act: act.rig.queue_free()
		act = null
		_sign = ""
	elif on and animal:
		_show_beast(dt)
	elif not on and animal:
		_clear()
		if act: act.rig.queue_free()
		act = null
		_sign = ""
	elif on and act:
		_place(near, act.rig.scale.y)
		if near: cam.position += Vector3(-0.07, 0, 0.30)
		act.lock = maxf(act.lock, 0.0)
		act.tick(dt, Vector2.ZERO, PI - turn)
		_float(dt)
		if not mount.is_empty():
			mount[-1].rotation.y = PI - turn
			Flyer.follow(mount, act.stance)
			for m in mount: if m is MeshInstance3D: Flyer.beat(m, Time.get_ticks_msec() * 0.001, 0.6)
	elif not on and act: # nobody looks any more
		for m in mount:
			if is_instance_valid(m): m.queue_free()
		mount = []
		act.rig.queue_free()
		act = null
		_sign = ""
