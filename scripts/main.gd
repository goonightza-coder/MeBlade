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
const Lesson = preload("res://scripts/play/lesson.gd")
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
var lesson := Lesson.new()
var ready_to_walk := false
var save_path := "user://meblade_world.save"
var start_map := "metro"
var near := {} # what can be done right here: {kind, i, word}
var _gate_wait := 0.0 # after arriving, a gate does not take one straight back
var _keep_t := 0.0
var _want_arm := 0.0

## A house gives way: felt the nearer one stands, a fall (2) much more than a hole (1).
func _crumbled(at: Vector3, stage: int) -> void:
	var near := clampf(1.0 - (Vector2(at.x - me.position.x, at.z - me.position.z).length() - 10.0) / 60.0, 0.0, 1.0)
	show_.shake((1.2 if stage >= 2 else 0.55) * near)

func _ready() -> void:
	prof.read(save_path)
	add_child(place)
	place.world.load_found(prof.found)
	add_child(me)
	add_child(eye)
	battle.body = me
	battle.world = place.world
	place.world.crumbled.connect(_crumbled)
	show_.main = self
	show_.battle = battle
	add_child(show_)
	muster(true)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud.main = self
	ui.add_child(hud)
	touch.pressed.connect(press)
	touch.lifted.connect(_lift)
	lesson.main = self
	me.burnt.connect(func(): eye.behind(me))
	me.rode.connect(show_._ride)
	story.main = self
	story.setup()
	settings()
	place.arrived.connect(_arrived)
	place.go(start_map)

## How somebody of the crew looks with the things he wears.
func _arm_look(c: String, i: int) -> String:
	var a: Dictionary = prof.worn_in("weapon", c, i)
	if a.get("pic", "") in ["spear_z", "gungnir"]: return a.pic
	return a.pic.substr(2) if a.get("pic", "").begins_with("w_") else Profile.GRADE[a.get("g", 0)]
func look_of(i: int) -> Dictionary:
	var p: Dictionary = prof.crew[i]
	var o: String = prof.other(i)
	var s: Dictionary = prof.worn_in("shield", "", i)
	var c: Dictionary = prof.worn_in("armor", "", i)
	if prof.may_shield(i) and s.is_empty(): s = {"none": true}
	var board: String = "" if s.has("none") else s.pic.substr(2) if s.get("pic", "").begins_with("w_") else Profile.GRADE[s.get("g", 0)]
	return {"who": p.who, "cls": p.cls, "arm": _arm_look(p.cls, i), "other": [o, _arm_look(o, i)], "cut": p.cut, "coat": Profile.GRADE[c.get("g", 0)] if Profile.Sets.of(c) == "" else Profile.Sets.of(c), "shield": board if prof.may_shield(i) else "",
		"me": {"whole": prof.whole(i), "hc": p.hc, "iris": p.iris, "skin": p.skin, "tall": p.tall, "wide": p.wide, "m": p.m}}

## The other weapon into the hand, in the middle of the fight.
func turn_arms() -> bool:
	if prof.other() == prof.cls: return true # bare hands on both sides: nothing to change to
	if not battle.can_turn():
		if me.riding: hud.say("ลงพื้นก่อนถึงสลับอาวุธได้")
		return false
	prof.turn_arms()
	show_.dress(battle.me, look_of(prof.cur)) # first the hand, then the blow
	battle.turn_arms(prof.cls, prof.stats())
	return true
## Whoever fights learns his weapon by it.
func trained(n: int) -> void:
	var c: String = prof.cls
	if not battle.me.alive() or prof.mast_learn(c, n) <= 0: return
	hud.feed_.append({"s": "ชำนาญ%s ขั้น %d  ตีแรงขึ้น" % [S.CLASS[c].name, prof.mast_lv(c)], "c": S.CLASS[c].col.lerp(Color.WHITE, 0.45), "t": -2.0})
	show_.play("light", -8.0, 1.5)
	changed(false)

## The one who is played gets the numbers and the looks he has in the profile.
func muster(fresh := false) -> void:
	battle.rule = prof.cheat if Profile.trial else {}
	var h = battle.me
	var new: bool = h.k.is_empty()
	if h.cls != prof.cls or new: battle.be(prof.cls)
	battle.arm(prof.stats())
	if fresh or new: h.hp = h.hp_max
	show_.dress(h, look_of(prof.cur))
	servant()
	news()

## The servant that should be out is out, with the strength it has now.
func servant() -> void:
	var b := battle
	if not ready_to_walk: return
	if not prof.pet_out:
		b.send_pet()
	else:
		var ride: bool = b.on_pet()
		if b.pet == null or b.pet.beast != prof.pet:
			b.call_pet(prof.pet)
			if ride: me.mount(place.world, Profile.Pets.ride(prof.pet)) # from one back to the other
		b.arm_pet(prof.pet_lv())
func call_servant(on: bool) -> void:
	var sky: bool = me.riding and me.beast.is_empty()
	prof.pet_out = on
	muster()
	if on and sky: me.mount(place.world, Profile.Pets.ride(prof.pet)) # comes flying and takes one up
	keep()

## The arms of the nano machine come out or fold away.
func call_nano(on: bool) -> void:
	prof.nano_out = on
	if not prof.taught.has("nano"):
		prof.taught.nano = true
		hud.feed_.append({"s": "ปืนกับโดรนยิงเอง โล่กันให้เอง กดปุ่มเดิมอีกครั้งเพื่อสวมหุ่น", "c": Profile.Nano.NANO[prof.nano].col[0], "t": -4.0})
	muster()
	keep()
## What carries one through the air right now: a machine that is worn needs nothing else.
func flyer() -> Dictionary:
	var h = battle.me
	if h.suit: return {"kind": "wing", "wing": "", "key": "nano", "nano": h.nano, "item": {"id": 0, "pic": "nano_" + h.nano}}
	return prof.flyer()

func dress() -> void:
	show_.dress(battle.me, look_of(prof.cur))

## What one has for the first time is explained once: the skill keys, the big key, the finishing move, flying.
func news() -> void:
	if not ready_to_walk or lesson.on(): return
	var st: Dictionary = prof.stats()
	for q in [["skill", st.kit.any(func(id): return id != ""), "ได้สกิลแล้ว กดปุ่มโค้งรอบปุ่มโจมตีเพื่อใช้"], ["hold", st.big, "อาวุธนี้มีปุ่มใหญ่ \"%s\"  %s" % S.hold_of(prof.cls, st.shield)],
			["super", st.last, "อาวุธนี้มีไม้ตาย ตีจนเกจเต็มแล้วกด"], ["fly", not prof.flyer().is_empty(), "ของที่ใส่พาบินได้แล้ว กดปุ่มบิน"]]:
		if q[1] and not prof.taught.has(q[0]):
			prof.taught[q[0]] = true
			hud.feed_.append({"s": "ใหม่! " + q[2], "c": Color(1.0, 0.86, 0.5), "t": -4.0})

func settings() -> void:
	get_viewport().mesh_lod_threshold = maxf(1.0, DisplayServer.window_get_size().x / 1280.0) # finer screens have smaller dots, not more triangles
	var q: Dictionary = prof.set_
	place.world.set_quality(int(q.quality))
	place.world.sound.music_level = q.music
	place.world.sound.noise_level = q.sound
	show_.loud = q.sound
	eye.feel = q.look
	eye.tremble = q.shake
	Engine.max_fps = int(q.fps)
	touch.left = q.left

func _arrived(at: Transform3D) -> void:
	me.put(at.origin, at.basis.get_euler().y)
	if me.beast.is_empty(): me.dismount()
	else: me.gallop = true # one rides on where one arrives
	eye.behind(me)
	_gate_wait = 1.5
	ready_to_walk = true
	servant()
	if battle.pet: battle.pet.body.put(me.position + Vector3(-1.2, 0, 1.2).rotated(Vector3.UP, me.yaw), me.yaw)
	story.arrive(place.world.map_name)
	if place.world.map_name == "metro" and not prof.taught.has("start"):
		lesson.begin()
	elif prof.taught.has("start") and not prof.taught.has("pet"): # who has played before hears of it once
		prof.taught.pet = true
		hud.feed_.append({"s": "ใหม่! กดรูปหมาป่าเพื่อเรียกผู้รับใช้มาช่วยสู้และขี่ได้", "c": Color(0.62, 0.90, 1.0), "t": -4.0})
	if prof.taught.has("start") and not prof.taught.has("nano_new"):
		prof.taught.nano_new = true
		hud.feed_.append({"s": "ใหม่! ปุ่มหุ่นนาโน กดเรียกปืน โล่ โดรน แล้วกดอีกครั้งเพื่อสวม", "c": Color(0.55, 0.85, 1.0), "t": -5.0})
	if prof.taught.has("start") and not prof.taught.has("arms"): # the same for the two weapons
		prof.taught.arms = true
		if not prof.taught.has("books"): hud.feed_.append({"s": "ใหม่! สกิลได้จากหนังสือสกิลหรืออาวุธเท่านั้น ดูที่เก็บหนังสือได้ในหน้าสกิล", "c": Color(0.80, 0.70, 1.0), "t": -6.0})
		prof.taught.books = true
		hud.feed_.append({"s": "ใหม่! ไม่มีคลาสแล้ว พกอาวุธได้ 2 ชิ้น กดปุ่มสลับกลางคอมโบได้เลย", "c": Color(1.0, 0.86, 0.5), "t": -5.0})
	if prof.taught.has("start") and not prof.taught.has("shield"):
		prof.taught.shield = true
		hud.feed_.append({"s": "ใหม่! โล่ใส่หรือถอดก็ได้ ไม้เท้าก็ถือโล่ได้ มือว่างตีแรงขึ้นแทน", "c": Color(1.0, 0.86, 0.5), "t": -6.0})
	if prof.taught.has("start") and not prof.taught.has("fist"):
		prof.taught.fist = true
		hud.feed_.append({"s": "ใหม่! ถอดอาวุธที่หน้าอุปกรณ์แล้วสู้มือเปล่าได้ แรงตามเลเวลและกำไล", "c": Color(1.0, 0.80, 0.42), "t": -6.0})
	hud.arrived(place.world.map_name)
	keep()

func travel(map: String) -> void:
	ready_to_walk = false
	hud.page = ""
	touch.clear()
	story.leave()
	battle.clear()
	place.go(map)

func back_on_feet() -> void:
	var w = place.world
	var t: Transform3D = Place.as_place(w.spawn_at(w.floor_of(me.position.y)) if w.map_name != "metro" else w.spawn())
	w.focus(t.origin, Vector3.ZERO)
	me.put(t.origin, t.basis.get_euler().y)
	eye.behind(me)

func _process(real: float) -> void:
	var shut: bool = hud.page in Hud.SHUT # nobody sees the land behind these pages
	if get_viewport().disable_3d != shut: get_viewport().disable_3d = shut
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
		me.held = (0.0 if battle.me.busy > 0.0 else (0.22 if battle.me.slow_t > 0.0 else (0.45 if battle.me.hold else 1.0))) * battle.me.walk * (1.3 if battle.me.has("wings") else 1.0)
		me.climb = float(touch.holds("up")) - float(touch.holds("down"))
		me.move(stick, Vector2(eye.yaw, eye.tilt), dt, place.world)
		place.world.focus(me.position, me.vel)
		if hud.page == "": # the game waits while one looks into the bag
			battle.tick(dt)
			if _want_arm > 0.0:
				_want_arm -= dt
				if battle.can_turn():
					_want_arm = 0.0
					turn_arms()
			lesson.tick(dt)
			if not lesson.on(): story.tick(dt)
		eye.want = (Eye.FAR if not me.riding else 4.5) if me.beast.is_empty() else (6.7 if me.gallop else 7.9) # one races ahead of it anyway
		if battle.me.suit and me.beast.is_empty(): eye.want = 6.7 if not me.riding else 6.6 # wings and drones need room
		eye.lift = 0.0 if me.beast.is_empty() else 0.9
		for f in battle.foes:
			if f.boss and f.alive() and not f.st in [Battle.IDLE, Battle.HOME] and f.pos.distance_to(me.position) < 26.0:
				eye.want = maxf(eye.want, 6.4 + 0.45 * f.k.tall)
		eye.turn(touch.take_look())
		eye.follow(me, real, place.world)
		show_.tick(dt)
		_look_round()
		if _gate_wait <= 0.0 and up:
			var to: String = place.world.exit_at(me.position)
			if to != "":
				travel(story.through(to))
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
	if story.at_door():
		near = {"kind": "door", "i": 0, "word": "เลือกดันเจี้ยน"}
		return
	for s in w.spots():
		if s.pos.distance_to(p) < 2.8:
			near = {"kind": "spot", "i": 0, "word": s.name}
			return

func use() -> void:
	var w = place.world
	match near.get("kind", ""):
		"chest": w.open_chest(near.i)
		"door": hud.open("quest", "door")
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
			elif n.contains("เปลี่ยนตัวละคร"): hud.open("who")
			elif n.contains("ท่าดาบ"): hud.open("skill")
			elif n.contains("ลานซ้อม"): practice()
			else: hud.open("quest")

## The big key is let go.
func _lift(key: String) -> void:
	if key == "hold": battle.hold(false)

func practice() -> void:
	if story.breach.real:
		hud.say("เกจแตกอยู่ใกล้ๆ ปิดเกจก่อนแล้วค่อยมาซ้อม")
		return
	battle.clear()
	for i in 3:
		var side := Battle.fwd(me.yaw + PI / 2)
		var at: Vector3 = place.world.push(me.position + Battle.fwd(me.yaw) * 4.0 + side * (-2.5 + 2.5 * i), 0.8)
		battle.add_foe(["frost", "stalker", "brute"][i], at + Vector3(0, 0.3, 0), prof.lv).tag = Story.DRILL
	hud.say("คู่ซ้อมมาแล้ว ไม่ได้ประสบการณ์แต่ลองท่าได้เต็มที่")

func press(key: String) -> void:
	if hud.page != "":
		return # pages take their touches themselves
	if not key in ["attack", "dodge", "up", "down", "hold"]:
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
			if battle.on_pet() and me.gallop: me.dismount()
			elif me.riding:
				me.landing = not me.landing
			elif battle.pet:
				if battle.me.alive() and not battle.me.hold and not me.leaping() and not me.mount(place.world, Profile.Pets.ride(prof.pet)): hud.say("ที่นี่แคบเกินไป ขี่ไม่ได้")
			elif flyer().is_empty():
				hud.say("ยังไม่มีของที่บินได้ สวมอาวุธหรือโล่เกรดหายากขึ้นไป หรือของเทพที่มีปีก")
			elif battle.me.alive() and not me.mount(place.world):
				hud.say("ที่นี่เพดานต่ำ บินไม่ได้")
		"hold": battle.hold(true)
		"super":
			if not battle.finisher(): hud.say("เกจไม้ตายยังไม่เต็ม" if battle.me.super_m < 100.0 else "ยังใช้ไม่ได้")
		"god":
			battle.ascend()
		"arm": if not turn_arms() and not me.riding: _want_arm = 0.45 # in the middle of a blow: as soon as it is over
		"pet": call_servant(not prof.pet_out)
		"nano":
			if not prof.nano_out: call_nano(true)
			else: battle.transform()
		"nano_off": call_nano(false)
		"pet0", "pet1":
			if battle.pet and not battle.skill(battle.pet.kit[int(key[3])], battle.pet) and battle.ready_skill(battle.pet.kit[int(key[3])], battle.pet): hud.say("ไม่มีศัตรูอยู่ใกล้")
		"skip": lesson.finish(false)
		"who": hud.open("who")
		"menu": hud.open("gear")
		"map": hud.open("map")
		_:
			if key.begins_with("s") and key.length() == 2:
				var id: String = battle.me.hand()[int(key[1])]
				if id == "": hud.say("ช่องว่าง หาหนังสือสกิล หรืออาวุธเกรดหายากขึ้นไป")
				elif not battle.skill(id) and battle.ready_skill(id):
					hud.say("ไม่มีศัตรูอยู่ใกล้")

# ---------------------------------------------------------------- growing
func gain(exp: int, gold: int, stones: int, why := "") -> void:
	gold = int(gold * (1.0 + prof.stats().gold / 100.0)) if gold > 0 else gold
	prof.gold += gold
	prof.stones += stones
	var n: int = prof.learn(exp)
	hud.gained(exp, gold, stones, why)
	if n > 0:
		muster(true)
		show_.level_up()
		hud.banner("เลเวล %d" % prof.lv, "ได้แต้มค่าสถานะ %d แต้ม" % (n * Profile.PTS), Color(1.0, 0.82, 0.40))

func found_thing(t: Dictionary) -> void:
	if prof.items.size() >= Profile.BAG:
		prof.gold += prof.price(t) / 2
		hud.say("กระเป๋าเต็ม แปลงเป็นทองให้แล้ว")
		return
	prof.add(t)
	hud.drop(t)

## A skill book. One that is new is shown on a card as soon as it is quiet.
func found_book(id: String, told := true) -> void:
	if id == "": return
	var new: bool = prof.find_book(id)
	if new: hud.unread.append(id)
	if told:
		hud.feed_.append({"s": ("พบหนังสือสกิล " if new else "ได้หนังสือซ้ำ ") + S.SKILL[id].name, "c": Color(0.80, 0.70, 1.0), "t": -1.5})
		show_.play("light", -6.0, 1.2)

func result(f, exp: int, gold: int, stones: int, loot: Array, read := []) -> void:
	for t in loot: # what a lord leaves is never lost, even if the bag is full
		prof.add(t)
	read = read.filter(func(id): return id != "")
	for id in read: found_book(id, false)
	gain(exp, gold, stones, "")
	hud.result(f, exp, gold, stones, loot, read)
	keep()

## Anything about the player has changed: new numbers, new looks.
func changed(looks := true) -> void:
	muster()
	keep()

func become(w: String, c: String) -> void:
	if prof.who != w:
		if prof.crew[prof.cur].name == People.NAMES[prof.who]: prof.crew[prof.cur].name = People.NAMES[w]
		prof.who = w
	if prof.cls != c:
		prof.carry(c, prof.arms().find(prof.cls))
		prof.cls = c
		prof.whole_dress()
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
