extends RefCounted
## The first minutes: one thing after the other, each until it has been done once.
const Battle = preload("res://scripts/play/battle.gd")
const S = preload("res://scripts/play/skills.gd")
const STEPS := [
	["walk", "ลากจอยเพื่อเดิน", "ยิ่งลากไกลยิ่งวิ่งเร็ว", "stick"],
	["look", "ลากกลางจอเพื่อหมุนกล้อง", "", "look"],
	["cut", "กดปุ่มโจมตีค้างไว้", "ฟันต่อเนื่องจนครบชุด ท่าสุดท้ายแรงที่สุด", "attack"],
	["dodge", "ลากจอยแล้วกดหลบ", "หลบทันพอดีตอนโดนฟัน เวลาจะช้าลง", "dodge"],
	["skill", "กดปุ่มสกิล", "มาจากอาวุธหรือหนังสือสกิล", "s0"],
	["hold", "", "", "hold"],
	["super", "กดไม้ตาย", "ตีไปเรื่อยๆ เกจจะเต็ม แล้วกดปุ่มนี้", "super"],
	["arms", "กดสลับอาวุธ", "พกได้ 2 ชิ้น สลับกลางคอมโบแล้วอาวุธใหม่ฟาดต่อทันที", "arm"],
	["fly", "กดปุ่มบิน แล้วลองบินดู", "ของเกรดหายากขึ้นไปพาบินได้ กดอีกครั้งเพื่อลงพื้น", "fly"],
	["pet", "กดเรียกผู้รับใช้", "มันจะตามไปช่วยสู้เอง กดอีกครั้งเพื่อเก็บ", "pet"],
	["mount", "กดปุ่มขี่ แล้วลองควบดู", "ลากจอยเพื่อวิ่ง กดบินขึ้นเพื่อพาขึ้นฟ้า", "fly"],
	["end", "พร้อมแล้ว", "สกิลได้จากหนังสือสกิลและอาวุธดีๆ เริ่มจากปกป้องเมืองก่อน", ""]]
var main: Node
var i := -1 # which one, -1 when there is none
var n := 0.0
var t := 0.0
var _at := Vector3.ZERO
var _yaw := 0.0

func on() -> bool: return i >= 0

func begin() -> void:
	i = 0
	_enter()
	if not main.battle.happened.is_connected(_on):
		main.battle.happened.connect(_on)

func text() -> Array: # [big, small, key that shines]
	var q: Array = STEPS[i]
	if q[0] == "hold":
		var h: Array = S.hold_of(main.battle.me.cls, main.battle.me.shield)
		return ["ปุ่ม" + h[0], h[1], q[3]]
	return [q[1], q[2], q[3]]

func _enter() -> void:
	if not _has(STEPS[i][0]): # nothing to try yet; it is explained when it comes
		i += 1
		_enter()
		return
	n = 0.0
	t = 0.0
	_at = main.me.position
	_yaw = main.eye.yaw
	if STEPS[i][0] == "cut":
		_partner()
	elif STEPS[i][0] == "super":
		main.battle.me.super_m = 100.0
		_partner()

## In the beginning one can only strike and dodge.
func _has(what: String) -> bool:
	var h = main.battle.me
	match what:
		"skill": return h.hand().any(func(id): return id != "")
		"hold": return h.big
		"super": return h.last
		"fly": return not main.prof.flyer().is_empty()
	return true
## Has a key been shown to somebody who plays for the first time?
func met(what: String) -> bool:
	if not on() or main.prof.taught.has("start"): return true
	for k in STEPS.size(): if STEPS[k][0] == what: return i >= k
	return true

func _partner() -> void:
	if main.battle.foes.any(func(f): return f.alive()):
		return
	var b = main.battle
	b.calm = true
	b.add_foe("brute", main.place.world.push(main.me.position + Battle.fwd(main.eye.yaw) * 3.4, 0.6), 1).hp_max *= 6.0
	b.foes[-1].hp = b.foes[-1].hp_max

func tick(dt: float) -> void:
	if i < 0: return
	t += dt
	match STEPS[i][0]:
		"walk":
			n += main.me.position.distance_to(_at)
			_at = main.me.position
			if n > 6.0: next()
		"look":
			n += absf(angle_difference(_yaw, main.eye.yaw))
			_yaw = main.eye.yaw
			if n > 0.9: next()
		"fly":
			if main.me.riding: n += dt
			if n > 2.5 and not main.me.riding: next()
		"pet":
			if main.battle.pet and t > 1.5: next()
		"mount":
			if main.battle.pet == null and t > 1.0: main.call_servant(true)
			if main.battle.on_pet(): n += dt
			if n > 3.5: next()
		"end":
			if t > 5.0: finish(true)
		"cut", "skill", "hold", "super", "arms":
			if t > 1.0: _partner()

func _on(what: String, d: Dictionary) -> void:
	if i < 0 or d.get("by", null) != main.battle.me: return
	var want: String = {"cut": "hit", "skill": "skill", "dodge": "dodge", "super": "super", "arms": "arms"}.get(STEPS[i][0], "")
	if STEPS[i][0] == "hold":
		if what == "release" or (what == "hold" and not d.on and main.battle.me.hold_t > 0.4): next()
	elif what == want:
		n += 1.0
		if n >= (5.0 if want == "hit" else 1.0): next()

func next() -> void:
	main.show_.play("light", -8.0, 1.4)
	i += 1
	if i >= STEPS.size(): finish(true)
	else: _enter()

func finish(paid: bool) -> void:
	i = -1
	main.battle.calm = false
	for f in main.battle.foes.duplicate():
		if f.alive() and main.story.here == "metro": main.battle.foes.erase(f)
	if not main.prof.taught.has("start"):
		for k in ["start", "pet", "arms", "books", "shield"]: main.prof.taught[k] = true
		if paid: main.gain(0, 1500, 5, "เรียนจบ")
	main.keep()
