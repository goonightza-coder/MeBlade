extends Node3D
## Puts the parts together: the world, whoever walks in it, the fight, the story, the camera and the screen.
const Place = preload("res://scripts/core/place.gd")
const Touch = preload("res://scripts/core/touch.gd")
const Walker = preload("res://scripts/core/walker.gd")
const Eye = preload("res://scripts/core/eye.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Battle = preload("res://scripts/play/battle.gd")
const Show = preload("res://scripts/play/show.gd")
const Story = preload("res://scripts/play/story.gd")
const Profile = preload("res://scripts/play/profile.gd")
const People = preload("res://scripts/body/people.gd")
const S = preload("res://scripts/play/skills.gd")

var place := Place.new()
var touch := Touch.new()
var me := Walker.new()
var eye := Eye.new()
var hud := Hud.new()
var battle := Battle.new()
var show_ := Show.new()
var story := Story.new()
var prof := Profile.new()
var ready_to_walk := false
var save_path := "user://meblade_world.save"
var start_map := "metro"
var near := {} # what can be done right here: {kind, i, word}
var _gate_wait := 0.0 # after arriving, a gate does not take one straight back
var _keep_t := 0.0

func _ready() -> void:
	prof.read(save_path)
	add_child(place)
	place.world.load_found(prof.found)
	add_child(me)
	add_child(eye)
	battle.body = me
	battle.world = place.world
	battle.be(prof.cls)
	battle.arm(prof.stats(prof.cls))
	battle.me.hp = battle.me.hp_max
	show_.main = self
	show_.battle = battle
	add_child(show_)
	dress()
	var ui := CanvasLayer.new()
	add_child(ui)
	hud.main = self
	ui.add_child(hud)
	touch.pressed.connect(press)
	me.burnt.connect(func(): eye.behind(me))
	me.rode.connect(show_._ride)
	story.main = self
	story.setup()
	settings()
	place.arrived.connect(_arrived)
	place.go(start_map)

func dress() -> void:
	var a: Dictionary = prof.worn_in("weapon")
	var c: Dictionary = prof.worn_in("armor")
	show_.dress(prof.who, prof.cls, Profile.GRADE[a.get("g", 0)], Profile.GRADE[c.get("g", 0)])

func settings() -> void:
	var q: Dictionary = prof.set_
	place.world.set_quality(int(q.quality))
	place.world.sound.music_level = q.music
	place.world.sound.noise_level = q.sound
	show_.loud = q.sound
	eye.feel = q.look
	eye.tremble = q.shake

func _arrived(at: Transform3D) -> void:
	me.put(at.origin, at.basis.get_euler().y)
	me.dismount()
	eye.behind(me)
	_gate_wait = 1.5
	ready_to_walk = true
	story.arrive(place.world.map_name)
	hud.arrived(place.world.map_name)
	keep()

func travel(map: String) -> void:
	ready_to_walk = false
	hud.page = ""
	touch.clear()
	battle.clear()
	place.go(map)

func back_on_feet() -> void:
	var w = place.world
	var t: Transform3D = Place.as_place(w.spawn_at(w.floor_of(me.position.y)) if w.map_name != "metro" else w.spawn())
	w.focus(t.origin, Vector3.ZERO)
	me.put(t.origin, t.basis.get_euler().y)
	eye.behind(me)

func _process(real: float) -> void:
	real = minf(real, 0.05)
	var dt := real
	if battle.stop > 0.0: # the weight of a blow
		battle.stop -= real
		dt = real * 0.06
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
		if hud.page == "": # the game waits while one looks into the bag
			battle.tick(dt)
			story.tick(dt)
		eye.want = Eye.FAR
		for f in battle.foes:
			if f.boss and f.alive() and not f.st in [Battle.IDLE, Battle.HOME] and f.pos.distance_to(me.position) < 26.0:
				eye.want = 6.4 + 0.45 * f.k.tall
		eye.turn(touch.take_look())
		eye.follow(me, real, place.world)
		show_.tick(dt)
		_look_round()
		if _gate_wait <= 0.0 and up:
			var to: String = place.world.exit_at(me.position)
			if to != "":
				if story.may_enter(to):
					travel(to)
				else:
					_gate_wait = 1.5
					hud.say("ปราบมอนสเตอร์ในเมืองให้หมดก่อน")
	_keep_t += real
	if _keep_t > 45.0:
		keep()
	hud.tick(real)

## Is there something here one can use?
func _look_round() -> void:
	near = {}
	var w = place.world
	var p := me.position
	var i: int = w.near_chest(p)
	if i >= 0:
		near = {"kind": "chest", "i": i, "word": "เปิดหีบ"}
		return
	i = w.near_warp(p)
	if i >= 0:
		near = {"kind": "warp", "i": i, "word": "หินวาร์ป" if w.warps()[i].on else "จุดหินวาร์ป"}
		return
	for s in w.spots():
		if s.pos.distance_to(p) < 2.8:
			near = {"kind": "spot", "i": 0, "word": s.name}
			return

func use() -> void:
	var w = place.world
	match near.get("kind", ""):
		"chest": w.open_chest(near.i)
		"warp":
			if w.warps()[near.i].on:
				hud.open("warp")
			else:
				w.light_warp(near.i)
				hud.say("จุดหินวาร์ปแล้ว")
				keep()
		"spot":
			var n: String = near.word
			if n.contains("ตีบวก"): hud.open("gear", "forge")
			elif n.contains("ซื้อขาย"): hud.open("shop")
			elif n.contains("จัดทีม"): hud.open("who")
			elif n.contains("ท่าดาบ"): hud.open("skill")
			elif n.contains("ลานซ้อม"): practice()
			else: hud.open("quest")

func practice() -> void:
	battle.clear()
	for i in 3:
		battle.add_foe(["frost", "stalker", "brute"][i], me.position + Battle.fwd(me.yaw) * 4.0 + Vector3(-2.5 + 2.5 * i, 0.3, 0), prof.lv)
	hud.say("คู่ซ้อมมาแล้ว ไม่ได้ประสบการณ์แต่ลองท่าได้เต็มที่")

func press(key: String) -> void:
	if hud.page != "":
		return # pages take their touches themselves
	if not key in ["attack", "dodge", "up", "down"]:
		show_.play("tap", -14.0)
	match key:
		"attack": battle.attack()
		"dodge": battle.dodge()
		"use": use()
		"drink":
			if prof.potions <= 0:
				hud.say("ยาหมดแล้ว ซื้อได้ที่ร้านตีบวก")
			elif battle.drink():
				prof.potions -= 1
		"fly":
			if me.riding:
				me.landing = not me.landing
			elif battle.me.alive() and not me.mount(place.world):
				hud.say("ที่นี่เพดานต่ำ ขี่ดาบไม่ได้")
		"who": hud.open("who")
		"menu": hud.open("gear")
		"map": hud.open("map")
		_:
			if key.begins_with("s") and key.length() == 2:
				var id: String = battle.me.k.pick[int(key[1])]
				if not battle.skill(id) and battle.ready_skill(id):
					hud.say("ไม่มีศัตรูอยู่ใกล้")

# ---------------------------------------------------------------- growing
func gain(exp: int, gold: int, stones: int, why := "") -> void:
	prof.gold += gold
	prof.stones += stones
	var n: int = prof.learn(exp)
	hud.gained(exp, gold, stones, why)
	if n > 0:
		battle.arm(prof.stats(prof.cls))
		battle.me.hp = battle.me.hp_max
		show_.level_up()
		hud.banner("เลเวล %d" % prof.lv, "พลังโจมตีและเลือดเพิ่มขึ้น", Color(1.0, 0.82, 0.40))

func found_thing(t: Dictionary) -> void:
	if prof.items.size() >= Profile.BAG:
		prof.gold += prof.price(t) / 2
		hud.say("กระเป๋าเต็ม แปลงเป็นทองให้แล้ว")
		return
	prof.add(t)
	hud.drop(t)

func result(f, exp: int, gold: int, stones: int, loot: Array) -> void:
	for t in loot: # what a lord leaves is never lost, even if the bag is full
		prof.add(t)
	gain(exp, gold, stones, "")
	hud.result(f, exp, gold, stones, loot)
	keep()

## Anything about the player has changed: new numbers, new looks.
func changed(looks := true) -> void:
	var c: String = battle.me.cls
	if c != prof.cls:
		battle.be(prof.cls)
	battle.arm(prof.stats(prof.cls))
	if looks:
		dress()
	keep()

func become(w: String, c: String) -> void:
	prof.who = w
	prof.cls = c
	changed()

func keep() -> void:
	_keep_t = 0.0
	prof.found = place.world.found()
	prof.save(save_path)

func _input(e: InputEvent) -> void:
	if hud.page != "":
		hud.feed(e)
	else:
		touch.feed(e, hud.size, hud.stick_home(), hud.key_at)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.page != "":
			hud.page = ""
		else:
			keep()
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		touch.clear()
		if ready_to_walk:
			keep()
