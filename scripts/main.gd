extends Node3D
## Puts the parts together: the world, whoever walks in it, the fight, the camera and the screen.
const Place = preload("res://scripts/core/place.gd")
const Touch = preload("res://scripts/core/touch.gd")
const Walker = preload("res://scripts/core/walker.gd")
const Eye = preload("res://scripts/core/eye.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Battle = preload("res://scripts/play/battle.gd")
const Show = preload("res://scripts/play/show.gd")
const People = preload("res://scripts/body/people.gd")
const S = preload("res://scripts/play/skills.gd")

var place := Place.new()
var touch := Touch.new()
var me := Walker.new()
var eye := Eye.new()
var hud := Hud.new()
var battle := Battle.new()
var show_ := Show.new()
var ready_to_walk := false
var save_path := "user://meworld.cfg"
var who := "kael"
var cls := "tank"
var tier := "l"
var _gate_wait := 0.0 # after arriving, a gate does not take one straight back

func _ready() -> void:
	load_save()
	add_child(place)
	add_child(me)
	add_child(eye)
	battle.body = me
	battle.world = place.world
	battle.be(cls)
	battle.me.hp = battle.me.hp_max
	show_.main = self
	show_.battle = battle
	add_child(show_)
	show_.dress(who, cls, tier)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud.main = self
	ui.add_child(hud)
	touch.pressed.connect(press)
	me.burnt.connect(func(): eye.behind(me))
	me.rode.connect(show_._ride)
	place.arrived.connect(_arrived)
	place.go("metro")

func _arrived(at: Transform3D) -> void:
	me.put(at.origin, at.basis.get_euler().y)
	me.dismount()
	eye.behind(me)
	_gate_wait = 1.5
	ready_to_walk = true
	_people_the_map()

## Sparring partners: in the sword school, and in the camps of the dungeons until their own foes come (step 4).
func _people_the_map() -> void:
	battle.clear()
	var w = place.world
	if w.map_name == "dojo":
		var c := Vector3.ZERO
		for i in 3:
			battle.add_foe(["frost", "stalker", "brute"][i], c + Vector3(-3.0 + 3.0 * i, 0.3, -3.5))
		return
	for n in w.floor_count():
		var k := 0
		for p in w.camps(n):
			for i in 3:
				var a := TAU * i / 3.0 + k
				var q: Vector3 = w.push(p + Vector3(cos(a), 0, sin(a)) * 1.7, 0.6)
				battle.add_foe(["frost", "stalker", "brute"][(i + k) % 3], q)
			k += 1

func back_on_feet() -> void:
	var w = place.world
	var t: Transform3D = Place.as_place(w.spawn_at(w.floor_of(me.position.y)))
	w.focus(t.origin, Vector3.ZERO)
	me.put(t.origin, t.basis.get_euler().y)
	eye.behind(me)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if ready_to_walk:
		_gate_wait = maxf(_gate_wait - dt, 0.0)
		var up: bool = battle.me.alive()
		var stick: Vector2 = touch.stick if up and hud.page == "" else Vector2.ZERO
		battle.aim = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, eye.yaw)
		if up and touch.holds("attack"):
			battle.attack()
		me.held = 0.0 if battle.me.busy > 0.0 else (0.22 if battle.me.slow_t > 0.0 else 1.0)
		me.climb = float(touch.holds("up")) - float(touch.holds("down"))
		me.move(stick, Vector2(eye.yaw, eye.tilt), dt, place.world)
		place.world.focus(me.position, me.vel)
		battle.tick(dt)
		eye.turn(touch.take_look())
		eye.follow(me, dt, place.world)
		show_.tick(dt)
		if _gate_wait <= 0.0:
			var to: String = place.world.exit_at(me.position)
			if to != "":
				ready_to_walk = false
				touch.clear()
				battle.clear()
				place.go(to)
	hud.tick(dt)

func press(key: String) -> void:
	show_.play("tap", -14.0) if not key in ["attack", "dodge", "up", "down"] else null
	if hud.page != "":
		hud.press(key)
		return
	match key:
		"attack": battle.attack()
		"dodge": battle.dodge()
		"fly":
			if me.riding:
				me.landing = not me.landing
			elif battle.me.alive() and not me.mount(place.world):
				hud.say("ที่นี่เพดานต่ำ ขี่ดาบไม่ได้")
		"who": hud.page = "who"
		_:
			if key.begins_with("s") and key.length() == 2:
				var id: String = battle.me.k.pick[int(key[1])]
				if not battle.skill(id) and battle.ready_skill(id):
					hud.say("ไม่มีศัตรูอยู่ใกล้")

## Becomes somebody else or takes up another way of fighting.
func become(w: String, c: String) -> void:
	who = w
	cls = c
	battle.be(c)
	show_.dress(w, c, tier)
	store()

func store() -> void:
	var f := ConfigFile.new()
	f.set_value("me", "who", who)
	f.set_value("me", "cls", cls)
	f.save(save_path)

func load_save() -> void:
	var f := ConfigFile.new()
	if f.load(save_path) == OK:
		var w: String = str(f.get_value("me", "who", who))
		var c: String = str(f.get_value("me", "cls", cls))
		who = w if People.WHO.has(w) else who
		cls = c if S.CLASS.has(c) else cls

func _input(e: InputEvent) -> void:
	touch.feed(e, hud.size, hud.stick_home(), hud.key_at)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.page != "":
			hud.page = ""
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		touch.clear()
