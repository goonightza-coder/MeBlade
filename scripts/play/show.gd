extends Node3D
## Shows the fight: figures, blades of light, sounds and the shaking of the camera. Decides nothing.
const Battle = preload("res://scripts/play/battle.gd")
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
const Stray = preload("res://scripts/body/stray.gd")
const Beast = preload("res://scripts/body/beast.gd")
const Pet = preload("res://scripts/body/pet.gd")
const S = preload("res://scripts/play/skills.gd")
const Fx = preload("res://scripts/fx/fx.gd")
const Hunter = preload("res://scripts/play/hunter.gd")
var main: Node
var battle: Battle
var fx := Fx.new()
var crew := {} # hero -> Actor
var hero: Actor: # the one the player steers
	get: return crew.get(battle.me.id)
var foes := {} # id -> Actor or Stray
var dead_men := {} # the raised dead -> Actor
var shade: Node3D # the shadow that fools the foes
var _dressed := {} # hero -> what he wears, so nothing is made twice
var _glint: MeshInstance3D # light that gathers on the weapon
var warn_ := {} # shots and falling things of the foes -> Node3D
var flying := {} # shot -> Node3D
const Flyer = preload("res://scripts/body/flyer.gd")
const Suit = preload("res://scripts/body/suit.gd")
const Kit = preload("res://scripts/fx/nano_kit.gd")
const Nano = preload("res://scripts/play/nano.gd")
var mount: Array = [] # what one flies with while one flies
var wings: Array = [] # those of a god, they beat too
var loud := 0.8
var step_t := 0.0
var trail_t := 0.0
var _was := Vector3.ZERO
var _glow := {} # rig -> [colour, strength]
var _voices := {}
var _ears: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	fx.main = main
	add_child(fx)
	battle.happened.connect(_on)
	for i in 10:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_ears.append(a)

var soft := 0.0 # companions are heard less
func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not _voices.has(n):
		_voices[n] = load("res://assets/sfx/%s.wav" % n)
	var a := _ears[_next]
	_next = (_next + 1) % _ears.size()
	a.stream = _voices[n]
	a.volume_db = db + soft - 4.0 + linear_to_db(maxf(loud, 0.0001) / 0.8)
	a.pitch_scale = pitch * randf_range(0.96, 1.04)
	a.play()

## A hero takes on another look, another class or the shape of a god. q: {who, cls, arm, coat, shield, me}
func dress(h, q: Dictionary) -> void:
	var god: Dictionary = h.god.parts if h.god_t > 0.0 and not h.god.is_empty() else {}
	var same := q.duplicate() # which of the two he holds makes no other figure of him
	same.cls = ""
	same.arm = {q.cls: q.arm, q.other[0]: q.other[1]}.keys().map(func(c): return [c, q.arm if c == q.cls else q.other[1]])
	same.arm.sort_custom(func(a, b): return a[0] < b[0])
	same.other = []
	var sign := str(same) + str(god)
	if _dressed.get(h.id, "") == sign and crew.has(h.id):
		h.set_meta("look", q)
		if crew[h.id].kind != q.cls: crew[h.id].take(q.cls)
		return
	_dressed[h.id] = sign
	h.set_meta("look", q)
	var r := People.make(q.who, q.cls, q.arm, q.coat, People.more_of(q), god)
	var was: Actor = crew.get(h.id)
	if h == battle.me: main.me.lean.add_child(r)
	else: add_child(r)
	r.transform.origin = Vector3.ZERO if h == battle.me else h.body.position
	r.set_meta("god", h.god.get("of", "zeus"))
	r.set_meta("size", r.scale)
	crew[h.id] = Actor.new(r, q.cls)
	if "fist" in [q.cls, q.other[0]]: # the closed hands are made now, not in the first blow
		People.fists(r, true)
		People.fists(r, false)
	crew[h.id].arm(was != null and was.armed, true)
	if was:
		if h.suit and Suit.worn(was.rig): Suit.put(r, h.nano, true) # other clothes under the plates
		r.rotation = was.rig.rotation
		fx.lose(was.rig)
		was.rig.queue_free()
	if h != battle.me:
		return
	if main.me.riding:
		if was: crew[h.id].stance = was.stance # goes on as it was
		_ride(true, false)

func forget(h) -> void: # somebody stays at home
	if crew.has(h.id):
		fx.lose(crew[h.id].rig)
		crew[h.id].rig.queue_free()
		crew.erase(h.id)
		_dressed.erase(h.id)

func cc(h) -> Array: return Nano.NANO[h.nano].col if h.suit else Fx.CLASS_C[h.cls] if h.cls != "pet" else Battle.Pets.PET[h.beast].col

# ------------------------------------------------ the servant
var _sent: Array = [] # those who are leaving: [node, seconds left]
func _called(h) -> void:
	var r = Pet.make(h.beast)
	add_child(r)
	r.position = h.body.position
	r.rotation.y = h.body.yaw
	r.set_meta("come", 0.0)
	crew[h.id] = r
	fx.pets.come(h.beast, r.position, h.body.yaw)
	r.roar(0.9)
	play("roar", -5.0, {"wolf": 1.5, "tiger": 1.2, "horse": 1.7, "qilin": 1.35, "pega": 1.8, "sphinx": 1.3, "bird": 2.0, "drag": 0.9, "lava": 0.65}[h.beast])
	play("light", -6.0, 0.9)
func _gone(h) -> void:
	var r = crew.get(h.id)
	if r == null: return
	crew.erase(h.id)
	fx.lose(r)
	var p: Transform3D = r.global_transform
	if r.get_parent() != self: r.reparent(self, false)
	r.global_transform = p
	_sent.append([r, 0.45])
	fx.pets.leave(h.beast, p.origin, p.basis.get_euler().y)
	play("warp", -5.0, 1.4)
func pet_grown() -> void:
	var p = battle.pet
	if p == null or not crew.has(p.id): return
	var o: Vector3 = crew[p.id].global_position
	fx.beam(o, 1.0, 6.0, cc(p), 1.2)
	fx.sigil(o, 2.2, cc(p), 1.6, 8.0)
	fx.shock(o, 3.4, cc(p), 0.7)
	play("heal", 0.0, 1.5)
	main.hud.pop("สายใยกับ%sเลเวล %d" % [Battle.Pets.PET[p.beast].short, p.lv], cc(p)[0])

func _beast(dt: float) -> void:
	for q in _sent.duplicate():
		q[1] -= dt
		q[0].scale = Vector3.ONE * maxf(0.02, q[1] / 0.45)
		q[0].position.y += dt * 1.6
		if q[1] <= 0.0:
			q[0].queue_free()
			_sent.erase(q)
	var p = battle.pet
	if p == null or not crew.has(p.id): return
	var r = crew[p.id]
	var me: Node3D = main.me
	var come: float = minf(1.0, r.get_meta("come", 1.0) + dt * 2.6)
	r.set_meta("come", come)
	var z := 1.0 - pow(1.0 - come, 3.0) * 0.92
	var t: float = dt * (0.6 if battle.slow > 0.0 else 1.0)
	if battle.on_pet():
		if r.get_parent() != me.lean:
			r.reparent(me.lean, false)
			r.position = Vector3.ZERO
		var v: Vector3 = me.vel.rotated(Vector3.UP, -me.yaw)
		r.fly = move_toward(r.fly, 0.0 if me.gallop else 1.0, dt * 3.0)
		r.up = lerpf(r.up, clampf(me.vel.y / 9.0, -1.0, 1.0), 1.0 - exp(-dt * 5.0))
		r.bank = lerpf(r.bank, me.curve, 1.0 - exp(-dt * 5.0))
		r.visible = true
		r.scale = Vector3.ONE
		People.plain(r, false)
		_fine(r, true)
		r.tick(dt, Vector2(v.x, -v.z), me.yaw)
		_sit(r)
		return
	if r.get_parent() != self:
		r.reparent(self, false)
		r.position = me.position
	var to: Vector3 = p.body.position
	var y: float = r.position.y
	r.position = to
	if y - to.y > 0.3: r.position.y = maxf(to.y, y - dt * 13.0) # comes down after its master got off in the air
	r.fly = move_toward(r.fly, clampf((r.position.y - to.y) * 0.6, 0.0, 1.0), dt * 3.0)
	r.up = lerpf(r.up, 0.0, 1.0 - exp(-dt * 5.0))
	r.bank = lerpf(r.bank, 0.0, 1.0 - exp(-dt * 5.0))
	r.visible = Vector2(to.x - main.eye.position.x, to.z - main.eye.position.z).length() > 2.2 # never in front of the lens
	r.scale = Vector3.ONE * z
	People.plain(r, r.position.distance_to(main.eye.position) > 14.0)
	_fine(r, false)
	var v: Vector3 = p.body.vel.rotated(Vector3.UP, -p.body.yaw)
	r.tick(t, Vector2(v.x, -v.z) if not p.body.dashing() else Vector2.ZERO, p.body.yaw)

## With four people, a lord and a beast every triangle counts: the fine fur is for the one who rides.
func _fine(r, on: bool) -> void:
	if r.get_meta("fine", true) == on: return
	r.set_meta("fine", on)
	var x: MeshInstance3D = r.get_meta("parts")[0]
	x.mesh = load("res://assets/beasts/%s.res" % r.name_) if on else r.light(r.name_)

## The rider goes where the back of the beast goes.
func _sit(r) -> void:
	var s: Transform3D = r.transform * r.seat()
	var k: Vector3 = hero.rig.get_meta("size", Vector3.ONE)
	hero.rig.transform = Transform3D(s.basis.orthonormalized() * Basis.from_scale(k), s.origin)
	hero.stance.trot = sin(r.phase * TAU + 0.9) * clampf(r.speed.length() / 9.0, 0.0, 1.0) * (1.0 - r.fly)

## The nano machine of the player: its blade in his hand, its other arms in the air, or all of it round his body.
var kit: Kit
var _prey: Battle.Foe
var _prey_t := 0.0
func _nano(dt: float) -> void:
	var h = battle.me
	var r = hero.rig
	var out: bool = h.nano != "" and h.god_t <= 0.0
	if h.suit:
		var q: Dictionary = r.get_meta("nano", {})
		if q.is_empty() or q.kind != h.nano or q.to < 0.5: Suit.put(r, h.nano)
	elif Suit.worn(r): Suit.off(r)
	Suit.blade(r, h.nano if out else "", h.cls, h.suit)
	var fast: float = main.me.vel.length()
	Suit.step(r, dt, (0.55 + 0.45 * clampf(fast / 18.0, 0.0, 1.0)) if main.me.riding and main.me.beast.is_empty() else (1.0 if main.me.leaping() or main.me.dashing() else 0.0))
	if kit and (kit.kind != h.nano or not is_instance_valid(kit.n)):
		kit.free_()
		kit = null
	if h.nano == "": return
	if kit == null:
		kit = Kit.new(h.nano, self)
		if out and not h.suit: fx.nano.arms_out(h.nano, r)
	_prey_t -= dt
	if _prey_t <= 0.0:
		_prey_t = 0.15
		_prey = battle.prey()
	var away: bool = not h.alive() or h.has("hide") or not out or main.eye.close > 0.4
	kit.tick(dt, main.me.global_position, main.me.yaw, 1.0, not away, h.suit and r.get_meta("nano", {}).get("k", 0.0) > 0.25, _prey.pos + Vector3(0, 1.05 + _prey.air, 0) if _prey and _prey.alive() else Vector3.INF)

func _ride(on: bool, new := true) -> void:
	var beast: Dictionary = main.me.beast
	if on and not beast.is_empty():
		for m in mount:
			if is_instance_valid(m): m.queue_free()
		mount = []
		wings = []
		hero.ride(true, beast)
		hero.arm(true, true)
		if not new: return
		fx.shock(main.me.global_position, 2.8, cc(battle.pet), 0.5)
		fx.sparks(main.me.global_position, "up", 16, 2.4, cc(battle.pet), 0.7, 0.3)
		play("step", 1.0, 0.8)
		return
	hero.rig.transform = Transform3D(Basis(Vector3.UP, main.me.yaw).scaled(hero.rig.get_meta("size", Vector3.ONE)), Vector3.ZERO)
	for m in mount:
		if is_instance_valid(m): m.queue_free()
	mount = []
	wings = []
	var f: Dictionary = main.flyer()
	var how: Dictionary = Nano.ride(f.nano if f.has("nano") else "aegis") if f.is_empty() or f.has("nano") else Flyer.KIND[f.kind]
	if on and f.has("nano"): main.me.fly = how
	elif on and not f.is_empty():
		for x in hero.rig.get_meta("parts", []):
			if x.has_meta("bind"): wings.append(x)
		if f.kind != "wing" or wings.is_empty(): mount = Flyer.put(f, hero.rig, main.me.lean) # a god has wings of his own
		main.me.fly = Flyer.KIND[f.kind]
	hero.ride(on, how)
	if not new: return
	var o: Vector3 = main.me.global_position
	if on:
		fx.sigil(o, 1.8, Fx.BLUE, 0.9, 6.0)
		fx.shock(o, 2.6, Fx.BLUE, 0.6)
		fx.sparks(o, "up", 18, 2.6, Fx.ICE, 0.8, 0.3)
		play("warp", -4.0, 1.25)
	else:
		fx.shock(o, 2.2, Fx.ICE, 0.45)
		play("step", 2.0, 0.7)

func tick(dt: float) -> void:
	for id in _wrecked: _wrecked[id] -= dt
	var b := battle
	var me: Node3D = main.me
	var armed: bool = b.me.calm < 6.0 or b.me.suit
	if hero.lock <= 0.0:
		hero.arm(armed)
	var v: Vector3 = me.vel
	var loc := v.rotated(Vector3.UP, -me.yaw)
	if me.riding: hero.air = Vector3(Vector2(v.x, v.z).length() / me.fly.speed, me.curve, v.y / 9.0)
	hero.stance.nose = main.me.lean.rotation.x
	hero.tick(dt, Vector2(loc.x, -loc.z) if me.on_floor and not me.dashing() else Vector2.ZERO, me.yaw)
	_nano(dt)
	_beast(dt)
	_folk(dt)
	_bones(dt)
	_gather()
	_steps(dt, v.length())
	_wake(dt)
	# foes
	var seen := {}
	var made := 0
	var lines := 0
	var most := 1 if b.foes.any(func(f): return f.boss and f.alive() and f.pos.distance_to(main.eye.position) < 45.0) else 2 # a lord costs as much as two others
	for f in b.foes:
		seen[f.id] = true
		if f.still:
			continue
		var near_: float = f.pos.distance_to(main.eye.position)
		if near_ > (80.0 if not f.boss else 140.0): # built when one comes near, taken down when one leaves
			seen.erase(f.id)
			continue
		if not foes.has(f.id):
			if near_ > (68.0 if not f.boss else 125.0) or made > 1:
				continue
			made += 1 # not all in one frame
			var r := People.foe(f.kind)
			add_child(r)
			foes[f.id] = Stray.new(r, f.kind) if r is Beast else Actor.new(r, f.kind)
			r.position = f.pos
		var a = foes[f.id]
		var w: Vector3 = f.vel.rotated(Vector3.UP, -f.yaw) / a.rig.scale.x
		a.rig.position = f.pos + Vector3(0, f.air, 0)
		var far: float = a.rig.position.distance_to(main.eye.position)
		a.rig.visible = far < (70.0 if not f.boss else 130.0) and f.gone < 0.9
		if f.has_meta("gate"): # it steps out of the break: what is still inside is not there
			var g: Array = f.get_meta("gate")
			if f.locked: People.cut(a.rig, g[0], g[1])
			elif (f.pos - g[0]).dot(g[1]) > 1.4 * f.k.rad + 0.6:
				People.cut(a.rig)
				f.remove_meta("gate")
		var fine: bool = far < (13.0 if not f.boss else 24.0)
		if fine and not f.boss and not b.folk.is_empty(): # many are about: only two of them, next to a lord one, with all their lines and shadows
			fine = far < 9.0 and lines < most
			lines += int(fine)
		People.plain(a.rig, not fine)
		if f.st == Battle.DEAD: # sinks into the ground
			a.rig.position.y -= maxf(f.gone, 0.0) * 1.6 * a.rig.scale.x
		if a.rig.visible and (far < 26.0 or Engine.get_process_frames() % 3 == f.id % 3): # those far away move in larger steps
			a.tick(dt * (1.0 if far < 26.0 else 3.0) * (Battle.SLOW if b.slow > 0.0 else 1.0), Vector2(w.x, -w.z), f.yaw)
	for id in foes.keys():
		if not seen.has(id):
			foes[id].rig.queue_free()
			foes.erase(id)
	# light over whoever was hit
	for r in _glow.keys():
		if not is_instance_valid(r):
			_glow.erase(r)
			continue
		var g: Array = _glow[r]
		g[1] = maxf(0.0, g[1] - dt * 5.5)
		People.flash(r, g[0], g[1])
		if g[1] <= 0.0:
			_glow.erase(r)
	_fly(dt)
	_threats()
	fx.keep(b.me, hero.rig)
	People.fade(hero.rig, maxf(main.eye.close, 0.62 if b.me.has("hide") else 0.0))
	fx.tick(dt)
	_was = me.position

## The hunters of the city. Their figures are lighter than that of the player and throw no shadow.
var _town := {} # id -> hunter
func _folk(dt: float) -> void:
	for id in _town.keys():
		if not _town[id] in battle.folk:
			forget(_town[id])
			_town.erase(id)
	battle.lens = main.eye.position
	var made := false
	for h in battle.folk:
		var o: Vector3 = h.body.position
		var far: float = o.distance_to(main.eye.position)
		if far > 78.0:
			if crew.has(h.id): forget(h)
			continue
		if not crew.has(h.id):
			if made or far > 70.0: continue
			made = true
			var q: Dictionary = Hunter.look(h.body.who)
			var r := People.make(q.who, q.cls, q.arm, q.coat, q.me)
			add_child(r)
			r.position = o
			r.set_meta("size", r.scale)
			h.set_meta("look", q)
			crew[h.id] = Actor.new(r, q.cls)
			crew[h.id].arm(h.calm < 6.0, true)
			_town[h.id] = h
		var a: Actor = crew[h.id]
		a.rig.visible = far > 1.6 and not h.has("hide")
		a.rig.position = o
		People.plain(a.rig, true)
		if not a.rig.visible or (far > 30.0 and Engine.get_process_frames() % 2 != h.id % 2): continue
		if a.lock <= 0.0:
			a.arm(h.calm < 6.0)
			if h.has_meta("cheer") and h.alive():
				h.remove_meta("cheer")
				a.arm(true)
				a.act("Chest_Open", 1.1, 1.3, 0.0, 12.0, 0.4)
		var v: Vector3 = h.body.vel.rotated(Vector3.UP, -h.body.yaw)
		a.tick(dt * (2.0 if far > 30.0 else 1.0) * (0.5 if battle.slow > 0.0 else 1.0), Vector2(v.x, -v.z) if not h.body.dashing() else Vector2.ZERO, h.body.yaw)

## The raised dead, and the shadow that is left behind.
func _bones(dt: float) -> void:
	var seen := {}
	for m in battle.bones:
		seen[m.n] = true
		if not dead_men.has(m.n):
			var r := People.foe("bramble")
			add_child(r)
			People.plain(r, true)
			People.flash(r, Color(0.10, 0.55, 0.28), 0.6)
			dead_men[m.n] = Actor.new(r, "bramble")
			dead_men[m.n].rise()
		var a: Actor = dead_men[m.n]
		a.rig.position = m.pos
		var v: Vector3 = m.vel.rotated(Vector3.UP, -m.yaw)
		if m.bite > 0.45: a.cut(["ltr", "rtl"][randi() % 2], 0.12, 0.4, 20.0)
		a.tick(dt, Vector2(v.x, -v.z), m.yaw)
	for k in dead_men.keys():
		if not seen.has(k):
			dead_men[k].rig.queue_free()
			dead_men.erase(k)
	var who = battle.me
	if who.trick == Vector3.INF:
		if shade:
			shade.queue_free()
			shade = null
		return
	if shade == null:
		var q: Dictionary = who.get_meta("look")
		shade = People.make(q.who, q.cls, q.arm, q.coat, People.more_of(q))
		add_child(shade)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.5, 0.18, 0.9, 0.30)
		for p in People.parts(shade):
			p.material_override = m
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.play_clip("Sword_Idle", true)
	shade.position = who.trick
	var f = battle.foes.filter(func(g): return g.alive() and g.pos.distance_to(who.trick) < 9.0)
	if not f.is_empty(): shade.rotation.y = Battle.yaw_to(f[0].pos - who.trick)
	shade.advance(dt)

## Strength gathers on the weapon as long as the key is held.
func _gather() -> void:
	var h = battle.me
	var on: bool = h.hold and h.cls in ["mage", "great"] and h.hold_t > 0.08
	if _glint == null:
		_glint = MeshInstance3D.new()
		_glint.mesh = QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.width = 64
		g.height = 64
		g.gradient = Gradient.new()
		g.gradient.offsets = [0.0, 0.25, 1.0]
		g.gradient.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)]
		m.albedo_texture = g
		_glint.mesh.material = m
		_glint.layers = 3
		_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_glint)
	_glint.visible = on
	if not on:
		return
	var c: float = battle.charge_of(h)
	_glint.global_position = hero.rig.tip if h.cls == "mage" else hero.rig.tip.lerp(hero.rig.base, 0.35)
	_glint.scale = Vector3.ONE * (0.3 + 1.4 * c + (0.2 * sin(Time.get_ticks_msec() * 0.026) if c >= 1.0 else 0.0))
	_glint.mesh.material.albedo_color = Color(h.k.col.lightened(0.35 if c >= 1.0 else 0.0), 0.35 + 0.6 * c)
	if c >= 1.0 and not h.has_meta("rang"):
		h.set_meta("rang", true)
		play("charge", -9.0, 2.1)

func _steps(dt: float, speed: float) -> void:
	if main.me.gallop and speed > 1.0 and main.me.on_floor:
		step_t += dt * clampf(speed / 9.0, 0.5, 1.4)
		if step_t > 0.15:
			step_t = 0.0
			play("step", -7.0, randf_range(0.65, 0.85))
			if speed > 8.0: fx.smoke(main.me.global_position - main.me.vel * 0.05, "ring", 3, 0.7, 0.55, Color(0.6, 0.55, 0.5), 0.6)
		return
	if main.me.riding or not main.me.on_floor or speed < 1.0:
		return
	step_t += dt * clampf(speed / 6.0, 0.4, 1.1)
	if step_t > 0.31:
		step_t = 0.0
		play("step", -12.0, randf_range(0.9, 1.1))

## The light behind the sword.
func _wake(dt: float) -> void:
	if not main.me.riding:
		return
	trail_t += dt
	if battle.on_pet():
		if trail_t > 0.07 and main.me.vel.length() > 6.0 and crew.has(battle.pet.id):
			trail_t = 0.0
			fx.pets.wake(battle.pet.beast, crew[battle.pet.id], main.me.vel, main.me.gallop)
		return
	Flyer.follow(mount, hero.stance)
	for m in mount + wings: Flyer.beat(m, Time.get_ticks_msec() * 0.001, 1.0 if main.me.climb > 0.0 else 0.55)
	var v: Vector3 = main.me.vel
	if trail_t > 0.06 and v.length() > 4.0:
		trail_t = 0.0
		var o: Vector3 = main.me.global_position
		var side: Vector3 = v.normalized().cross(Vector3.UP).normalized() * (0.16 if main.flyer().get("kind", "") != "wing" else (0.9 if not battle.me.suit else 0.42))
		if battle.me.suit:
			for s in [-1.0, 1.0]: fx.streak(o + side * s + Vector3(0, 0.9, 0), o + side * s + Vector3(0, 0.9, 0) - v * 0.16, 0.26, Nano.NANO[battle.me.nano].col, 0.5)
			return
		for s in [-1.0, 1.0]:
			fx.streak(o + side * s, o + side * s - v * 0.13, 0.20, Fx.BLUE if s < 0 else Fx.ICE, 0.55)

func _fly(dt: float) -> void:
	var seen := {}
	for w in battle.shots:
		seen[w.n] = true
		if not flying.has(w.n):
			flying[w.n] = fx.shot(w.id, 0.35 if w.id != "nova" or w.burst < 2.0 else 0.3 + 0.25 * w.burst)
			flying[w.n].set_meta("last", 0.0)
			flying[w.n].set_meta("was", w.pos)
		var n: Node3D = flying[w.n]
		var low := Vector3(0, 1.15, 0) if w.id == "wave" else Vector3.ZERO
		var up := Vector3.UP if absf(w.dir.y) < 0.98 else Vector3.RIGHT
		n.global_transform = Transform3D(Basis.looking_at(w.dir, up), w.pos) * Transform3D(Basis(), -low)
		if w.t - n.get_meta("last") > 0.06 and w.id != "wave":
			n.set_meta("last", w.t)
			fx.trace(w.id, w.pos, n.get_meta("was"))
			n.set_meta("was", w.pos)
	for k in flying.keys():
		if not seen.has(k):
			flying[k].queue_free()
			flying.erase(k)

func level_up() -> void:
	var o: Vector3 = main.me.global_position
	fx.beam(o, 1.0, 7.0, Fx.GOLD, 1.3)
	fx.sigil(o, 2.4, Fx.GOLD, 1.8, 8.0)
	fx.shock(o, 4.0, Fx.GOLD, 0.8)
	fx.sparks(o, "up", 34, 4.0, Fx.GOLD, 1.4, 0.5)
	play("heal", 2.0, 1.35)

func shake(k: float) -> void:
	main.eye.shake = maxf(main.eye.shake, k)

func _on(what: String, d: Dictionary) -> void:
	match what:
		"called":
			_called(d.by)
			return
		"sent":
			_gone(d.by)
			return
	var h = d.get("by", battle.me)
	if not crew.has(h.id):
		return
	var mine: bool = h == battle.me or (h == battle.pet and battle.on_pet())
	var hero = crew[h.id]
	var r = hero.rig
	var me = h.body
	var yaw: float = me.yaw
	soft = 0.0 if mine else (-9.0 if h.cls != "pet" else -5.0)
	fx.quiet = not mine
	_event(what, d, h, mine, hero, r, me, yaw)
	soft = 0.0
	fx.quiet = false

func _event(what: String, d: Dictionary, h, mine: bool, hero, r, me, yaw: float) -> void:
	match what:
		"cut" when h.cls == "pet":
			hero.cut("x", d.hit, 0.3)
			fx.later(maxf(d.hit - 0.04, 0.0), func(): if is_instance_valid(r): fx.pets.bite(h.beast, r, me.yaw, d.last, h.k.far))
			play("swing2" if not h.k.far else "wave", -4.0, {"wolf": 1.2, "tiger": 0.95, "lava": 0.6}.get(h.beast, 1.0))
		"cut":
			hero.arm(true)
			if d.name == "cast":
				hero.cast(0.40, 1.5)
				play("wave" if d.last else "swing1", -6.0, 1.5)
				return
			if h.cls == "fist":
				hero.cut(d.name, d.hit, 0.34 if not d.last else 0.55, 22.0)
				fx.later(d.hit, func(): if is_instance_valid(r): fx.fists.punch(r, me.yaw, d.name, d.last))
				play("swing_big" if d.last else ["swing1", "swing2"][d.i % 2], -5.0, 1.0 if d.last else 1.35)
				return
			hero.cut(d.name, d.hit, 0.32 if not d.last else 0.5, 19.0)
			var v: Vector2 = S.ATK[d.name].dir
			fx.later(maxf(d.hit - 0.05, 0.0), func(): if is_instance_valid(r): fx.cut(r, me.yaw, v, h.cls, d.last))
			play("swing_big" if d.last or h.cls == "great" else ["swing1", "swing2"][d.i % 2], -3.0, 0.85 if h.cls == "great" else 1.0)
		"air_cut":
			if battle.on_pet():
				hero.stance.swing = 1.0
				var q = crew.get(battle.pet.id)
				if q: q.cut("x", 0.10, 0.2)
				fx.pets.spit(battle.pet.beast, battle.pet.body.mouth)
			else: hero.cast(0.34, 1.7)
			play("wave", -6.0, 1.35)
		"swung": pass
		"dodge":
			if me.riding:
				play("wave", -5.0, 1.5)
				fx.shock(r.global_position, 2.0, Fx.ICE, 0.4)
			else:
				hero.act("Slide_Start" if not d.back else "NinjaJump_Start", 0.30, 2.4 if not d.back else 2.2, 0.08 if not d.back else 0.3, 20.0, 0.1)
				play("swing2", -4.0, 0.7)
			var c: Array = cc(h)
			for i in 4:
				fx.later(0.02 + i * 0.05, func(): if is_instance_valid(hero.rig): fx.ghost(hero.rig, c, 0.32, 0.6))
		"skill": _skill(d.id, d)
		"area": _area(d.id, d)
		"burst":
			if d.id == "wave":
				fx.shock(d.at, d.r * 1.3, Fx.RED if h.cls == "great" else Fx.BLUE, 0.45)
				fx.flash(d.at + Vector3(0, 0.6, 0), 2.0, cc(h), 0.3, 7.0)
				play("bash", -6.0, 1.3)
			else:
				if d.id.begins_with("n_") or d.id.begins_with("ng_") or d.id.begins_with("nd_"):
					var nc: Array = Fx.NanoFx.col_of(d.id)
					fx.flash(d.at + Vector3(0, 0.6, 0), 1.7, nc, 0.28, 8.0)
					fx.shock(d.at, d.r * 1.2, nc, 0.4)
					fx.sparks(d.at + Vector3(0, 0.5, 0), "ball", 10, 1.6, nc, 0.4, 0.3)
					play("burn", -9.0, 1.4)
					return
				if d.id.begins_with("sv_"):
					fx.flash(d.at, 2.0, Fx.Pets.col_of(d.id), 0.3, 9.0)
					fx.shock(d.at, d.r * 1.3, Fx.Pets.col_of(d.id), 0.45)
					fx.sparks(d.at, "ball", 12, 1.8, Fx.Pets.col_of(d.id), 0.5, 0.4)
				else: fx.hit("nova" if d.id == "nova" else "fire", r, yaw, d.at, d.r)
				play("burn", -3.0, 1.1)
				if not d.id.begins_with("sv_") or mine: shake(0.45)
		"struck":
			if d.id.begins_with("n") and d.id != "nova": fx.flash(d.at, 0.8, Fx.NanoFx.col_of(d.id), 0.2, 6.0)
			else: fx.flash(d.at, 1.1, cc(h), 0.25, 6.0)
		"hit":
			var a = foes.get(d.foe.id)
			var f = d.foe
			var at: Vector3 = f.pos + Vector3(0, 1.15 + f.air, 0)
			if f.still or f.boss: # where the blade meets something big
				at = f.pos.move_toward(me.position, f.k.rad * 0.9) + Vector3(0, 1.3, 0)
			if d.get("tick", false):
				main.hud.number(f.pos + Vector3(0, 1.0, 0), d.dmg, false, true)
				if d.dead and a: a.die()
				return
			main.hud.number(f.pos + Vector3(0, minf(f.k.tall, 2.6) * 0.8 + f.air, 0), d.dmg, d.crit, not mine)
			fx.clash(at, cc(h), 1.6 if d.crit else 1.0)
			play("crit" if d.crit else ["hit1", "hit2"][randi() % 2], -2.0)
			if mine: shake(0.42 if d.crit else 0.24)
			if a == null:
				if d.dead:
					fx.slam(f.pos, 3.0, [f.k.col, f.k.col * 0.4], false)
				return
			_glow[a.rig] = [Color(0.8, 0.85, 1.0), 0.75 if not f.boss else 0.35]
			if d.dead:
				a.die()
				fx.fall(a.rig, cc(h), f.boss)
				if f.boss:
					fx.dim(0.6, 1.4)
					play("roar", 0.0, 0.7)
					shake(1.2)
			elif f.air > 0.0:
				a.act("Hit_Knockback", 0.5, 0.8, 0.0, 20.0, 0.1)
			elif not f.boss and f.st == Battle.HURT:
				a.act(["Hit_Chest", "Hit_Head"][randi() % 2], 0.34, 1.0, 0.0, 22.0, 0.1)
		"wind":
			var a = foes.get(d.foe.id)
			if a:
				_wind(a, d.foe, d.mv)
		"foe_cut":
			var a = foes.get(d.foe.id)
			if a:
				var c := col(d.foe)
				match d.mv.do:
					"cut":
						if a is Stray:
							fx.flash(a.rig.tip, 1.0, Fx.RED, 0.22, 5.0)
						else:
							fx.foe_cut(a.rig, d.foe.yaw, "", S.ATK[d.mv.cut].dir, Fx.RED if not d.foe.boss else c, d.foe.k.reach)
						play("swing_big", -7.0 if not d.foe.boss else -1.0, 1.1 if not d.foe.boss else 0.75)
					"fan":
						fx.flash(a.rig.tip, 1.2 * a.rig.scale.x, c, 0.3, 6.0)
						play("wave", -5.0, 0.8)
					"charge", "leap":
						play("swing_big", -2.0, 0.7)
						if d.foe.boss:
							fx.shock(d.foe.pos, 3.0, c, 0.5)
						if d.mv.do == "leap" and not a is Stray:
							a.act("NinjaJump_Idle_Loop", d.mv.secs, 1.0, 0.0, 14.0)
					"rain":
						play("charge", -4.0, 0.9)
						fx.beam(d.foe.pos, 0.8 * a.rig.scale.x, 5.0, c, 0.8)
					"summon": play("shadow", 0.0, 0.7)
		"boom":
			var c := col(d.foe)
			fx.slam(d.at, d.r, c, d.big)
			if not d.big:
				fx.beam(d.at, d.r * 0.4, 5.0, c, 0.45)
			var near := clampf(1.0 - d.at.distance_to(me.position) / 16.0, 0.0, 1.0)
			play("slam", -10.0 + 10.0 * near, 0.8 if d.big else 1.1)
			shake((1.0 if d.big else 0.5) * near)
		"come" when d.foe.has_meta("gate"):
			var g: Array = d.foe.get_meta("gate")
			fx.later(0.5, func():
				fx.sparks(Vector3(d.foe.pos.x, d.foe.pos.y + 0.4, d.foe.pos.z), "up", 10, 2.4, col(d.foe), 0.7, 0.3)
				if d.foe.boss: fx.shock(g[0] + g[1] * 1.5, 5.0, col(d.foe), 0.7))
			play("warp", -9.0 if not d.foe.boss else 0.0, 0.6)
		"come":
			fx.sigil(d.foe.pos, 1.4, col(d.foe), 1.0, 5.0)
			fx.beam(d.foe.pos, 0.6, 4.0, col(d.foe), 0.7)
		"dart_hit": fx.flash(d.at, 0.8, [d.col, d.col * 0.4], 0.2, 5.0)
		"land":
			fx.smoke(d.foe.pos, "ring", 6, 0.9, 0.7)
			play("step", -4.0, 0.7)
		"rage":
			var a = foes.get(d.foe.id)
			if a:
				_roar(a)
				fx.rage(a.rig, col(d.foe))
				play("roar", 1.0, 0.8)
				shake(1.2)
				main.hud.banner(d.foe.k.name + " คลั่งแล้ว", "ท่าโจมตีเร็วและแรงขึ้น", d.foe.k.col)
		"broken":
			var a = foes.get(d.foe.id)
			if a:
				a.act("Idle_Shield_Break", 3.9, 0.45, 0.0, 12.0)
				fx.flash(d.foe.pos + Vector3(0, 1.8, 0), 4.0, Fx.GOLD, 0.45, 9.0)
				fx.shock(d.foe.pos, 5.0, Fx.GOLD, 0.7)
				play("bash", 2.0, 0.7)
				shake(0.9)
				battle.stop = 0.14
				main.hud.pop("เสียหลัก!", Color(1.0, 0.85, 0.35))
		"seen":
			var a = foes.get(d.foe.id)
			if a and d.foe.boss:
				_roar(a)
				play("roar", 1.0, 0.85)
				shake(0.8)
				fx.shock(d.foe.pos, 6.0, col(d.foe), 0.8)
				main.hud.banner(d.foe.k.name, d.foe.k.title, d.foe.k.col)
		"smash":
			var a = foes.get(d.foe.id)
			if a:
				a.cut("down" if a is Stray else "ltr", 0.35, 0.4, 14.0)
		"drink":
			play("heal", -2.0, 1.2)
			fx.sparks(r.global_position, "up", 20, 2.4, Fx.LIFE, 0.9, 0.4)
		"hurt":
			_glow[r] = [Color(1.0, 0.25, 0.2), 0.7]
			play("hurt", -1.0)
			if mine: shake(0.7)
			if mine: fx.rush(Color(0.8, 0.05, 0.05), 0.5)
			hero.brace(false) if hero.guard else null
			if d.dead:
				hero.die()
			elif hero.lock <= 0.1:
				hero.act("Hit_Chest", 0.28, 1.2, 0.0, 22.0, 0.12)
		"dodged":
			fx.flash(r.global_position + Vector3(0, 1.1, 0), 2.4, Fx.ICE, 0.4, 7.0)
			fx.shock(r.global_position, 7.0, Fx.ICE, 0.9, 0.14)
			fx.rush(Color(0.45, 0.70, 1.0), 0.7)
			play("warp", -1.0, 0.55)
			main.hud.pop("หลบสมบูรณ์แบบ", Color(0.55, 0.85, 1.0))
		"up":
			if mine: main.back_on_feet()
			hero.rise()
		"hold":
			hero.arm(true)
			hero.brace(d.on)
			h.remove_meta("rang")
			if d.on: play("block" if h.cls == "tank" and h.shield else "swing1", -12.0, 1.3 if h.cls == "tank" and h.shield else 0.6)
		"release":
			hero.brace(false)
			if h.cls == "mage":
				hero.act("Spell_Simple_Shoot", 0.4, 1.3, 0.0, 22.0, 0.2)
				play("fire", 0.0, 1.5)
				play("charge", -7.0, 1.6)
			else:
				hero.cut("ltr", 0.15, 0.5, 22.0)
				play("swing_big", 0.0, 0.8)
			shake(0.3 + 0.4 * d.charge)
		"riposte":
			fx.ghost(r, Fx.VIOLET, 0.6)
			fx.hit("riposte", r, yaw, d.foe.pos, 1.5)
			hero.cut("rtl", 0.06, 0.4, 24.0)
			play("swing2", -2.0, 1.2)
			if mine: main.hud.pop("สวนกลับ!", Color(0.90, 0.60, 1.0))
		"parried":
			var c: Vector3 = r.global_position + Vector3(0, 1.25, 0) + Battle.fwd(yaw) * 0.6
			fx.clash(c, Fx.GOLD, 1.9)
			fx.shock(r.global_position, 2.6, Fx.GOLD, 0.45)
			if d.near:
				fx.ghost(r, Fx.BLUE, 0.4, 0.7)
				if h.cls == "fist": # out of the cover and back into it
					hero.rig.overlay("", {}, false)
					hero.rig.up_w = 0.0
					hero.cut("f_palm", 0.06, 0.36, 26.0)
					fx.later(0.06, func(): if is_instance_valid(r): fx.fists.punch(r, me.yaw, "f_palm", true))
					fx.later(0.40, func(): if is_instance_valid(r) and h.hold: hero.brace(true))
				else: hero.cut("ltr", 0.05, 0.30, 26.0)
				play("swing2", -3.0, 1.1)
			play("parry", 1.0)
			if mine:
				shake(0.6)
				main.hud.pop("ปัดแล้วสวน!" if d.near else "ปัดทิ้ง!", Color(1.0, 0.85, 0.45))
				battle.stop = maxf(battle.stop, 0.08)
		"blocked":
			var c: Vector3 = r.global_position + Vector3(0, 1.2, 0) + Battle.fwd(yaw) * 0.6
			var kc: Array = Fx.BLUE if h.cls == "tank" else Fx.ICE
			if d.has("ward"): kc = Nano.NANO[h.nano].col
			fx.clash(c, Fx.GOLD if d.neat else kc, 1.7 if d.neat else 1.2)
			fx.shock(r.global_position, 2.4, kc, 0.5)
			if h.cls == "tank" and h.shield and not d.has("aegis"):
				fx.put("ball", "dome", Transform3D(Basis.from_scale(Vector3(1.25, 1.35, 1.25)), r.global_position + Vector3(0, 1.05, 0)), Fx.BLUE, 0.5, Vector4(0.95, 0.9, 0, 0))
			play("parry" if d.neat else "block", 0.0)
			if mine:
				shake(0.6 if d.neat else 0.4)
				if d.neat:
					main.hud.pop("กันพอดีจังหวะ", Color(1.0, 0.85, 0.45))
					battle.stop = maxf(battle.stop, 0.08)
			if d.broke:
				play("break", -3.0, 1.2)
				if mine: main.hud.pop("การ์ดแตก" if h.cls == "fist" else "โล่แตก" if h.shield else "ดาบหลุดท่า", Color(1.0, 0.5, 0.45))
		"arms":
			hero.arm(true)
			var k: Array = Fx.CLASS_C[h.cls]
			fx.sigil(r.global_position, 1.7, k, 0.5, 8.0)
			fx.sparks(r.global_position + Vector3(0, 1.1, 0), "burst", 12, 2.6, k, 0.45, 0.22)
			play("parry", -7.0, 1.6)
			if d.entry:
				fx.ghost(r, k, 0.4, 0.7)
				if mine: main.hud.pop("สลับฟาด!", h.k.col)
		"super":
			hero.arm(true)
			if h.cls == "mage": hero.act("Spell_Simple_Enter", 0.7, 1.4, 0.0, 16.0)
			else: hero.cut("down", 0.12, 0.5, 20.0)
			var n: String = {"tank": "light", "swift": "storm", "mage": "meteor", "great": "rage"}[h.cls]
			play("charge", 0.0, 1.4)
			play(n, 0.0, 1.0 if h.cls != "mage" else 1.4)
			fx.later(S.SUPER_T[h.cls], func(): play("slam", 1.0, 0.85))
			fx.finale(h.cls, r, yaw, d.at)
			if mine:
				var fell: Vector3 = me.position
				fx.later(S.SUPER_T[h.cls], func(): wreck(fell, 0.5, 8.0, 1 if h.cls == "mage" else 2, yaw))
				shake(1.0)
				main.hud.pop(S.SUPER[h.cls], h.k.col)
		"shoot":
			if kit and d.i < 4:
				kit.shoot(d.i)
				if hero.riding or not h.suit or d.i >= 0: fx.nano.muzzle(h.nano, d.at, d.to, d.i >= 0)
				else: fx.nano.muzzle(h.nano, d.at, d.to, false)
			play("zap", -17.0 if d.i >= 0 else -11.0, {"titan": 2.2, "divine": 1.1, "nexus": 0.8}.get(h.nano, 1.6) * (1.35 if d.i >= 0 else 1.0))
		"shut":
			fx.nano.shut(d.kind, r)
			play("slam", 0.0, 1.1)
			play("clang3", 0.0, 0.6)
			if mine: shake(0.8)
		"suit":
			var fly: bool = main.me.riding and main.me.beast.is_empty()
			if d.on:
				if not main.me.riding:
					hero.arm(true, true)
					hero.act("Chest_Open", 0.95, 1.5, 0.0, 14.0, 0.2)
				fx.nano.close(d.kind, r)
				play("charge", 0.0, 1.1)
				for i in 4: fx.later(0.12 + 0.2 * i, func(): play(["clang1", "clang2"][i % 2], -7.0, 1.2 + 0.18 * i))
				if mine: main.hud.banner(Nano.NANO[d.kind].name, Nano.NANO[d.kind].title, Nano.NANO[d.kind].col[0])
			else:
				fx.nano.open(d.kind, r)
				play("warp", -4.0, 1.5)
			if fly:
				_ride(true, false)
				if not d.on and main.flyer().is_empty(): main.me.landing = true # nothing holds one up any more
		"god":
			dress(h, h.get_meta("look"))
			hero = crew[h.id]
			var up: bool = mine and main.me.riding
			if not up: hero.arm(true, true)
			if d.on:
				if not up: hero.act("Chest_Open", 0.95, 1.5, 0.0, 14.0, 0.2)
				fx.more.ascend(h.god.of, hero.rig)
				play("meteor", 0.0, 1.3)
				play("charge", 0.0, 0.8)
				fx.later(0.42, func():
					play("thunder")
					play("roar", -3.0, 0.8))
				if mine:
					shake(1.0)
					main.hud.banner("ร่าง" + S.GOD[h.god.of][0], h.god.names[0], S.GOD[h.god.of][1])
			else:
				fx.smoke(hero.rig.global_position + Vector3(0, 0.8, 0), "ball", 10, 1.2, 0.9, Color(0.9, 0.8, 0.5), 0.8)
				play("light", -6.0, 0.8)
		"thorn": fx.streak(r.global_position + Vector3(0, 1.1, 0), d.foe.pos + Vector3(0, 1.1, 0), 0.5, Fx.GOLD, 0.35)
		"perk":
			var word: Array = {"echo": ["เสียงสะท้อน", Color(0.6, 0.9, 1.0)], "ward": ["โล่ยามวิกฤต", Color(1.0, 0.82, 0.4)]}[d.id]
			fx.shock(r.global_position, 2.2, Fx.ICE if d.id == "echo" else Fx.GOLD, 0.5)
			fx.flash(r.global_position + Vector3(0, 1.2, 0), 1.8, Fx.ICE if d.id == "echo" else Fx.GOLD, 0.3)
			play("light", -4.0, 1.3)
			if mine: main.hud.pop(word[0], word[1])
		"rose":
			fx.beam(r.global_position, 1.0, 6.0, Fx.More.SAND, 1.0)
			fx.sigil(r.global_position, 2.4, Fx.More.SAND, 1.6, 6.0)
			play("heal", 2.0)
			if mine: main.hud.pop("คืนชีพ", Color(1.0, 0.75, 0.35))
		"healed":
			fx.sparks(r.global_position, "up", 20, 2.4, Fx.LIFE, 0.9, 0.4)
		"crumble":
			fx.smoke(d.at, "ring", 7, 0.9, 0.7, Color(0.16, 0.34, 0.24), 0.9)
			fx.rocks(d.at + Vector3(0, 0.5, 0), 8, 2.6, 0.08, Color(0.5, 1.0, 0.6), 1.0, 1.0)
		"blink": fx.smoke(d.at + Vector3(0, 0.8, 0), "ball", 5, 0.8, 0.7, Color(0.5, 0.5, 0.7), 0.6)

static func col(f) -> Array:
	return [f.k.col, Color(f.k.col.r * 0.55, f.k.col.g * 0.22, f.k.col.b * 0.55)]

func _roar(a) -> void:
	if a is Stray:
		a.roar(1.4)
	else:
		a.act("Chest_Open", 1.5, 1.25, 0.0, 9.0, 0.2)

## A foe draws back: how it stands, and what lights up on the ground so one can get away.
func _wind(a, f, mv: Dictionary) -> void:
	var T: float = mv.wind
	var c := col(f)
	var z: float = a.rig.scale.x
	if a is Stray:
		a.cut(mv.cut, T, 0.45)
	elif mv.cut == "cast":
		a.act("Spell_Simple_Enter", T + 0.35, 0.7 / T, 0.0, 10.0, 0.2)
	else:
		a.cut(mv.cut, T, 0.45 if not f.boss else 0.6, 10.0)
	match mv.do:
		"slam", "leap":
			fx.sigil(f.spots[0], mv.r, Fx.RED, T + mv.get("secs", 0.1) + 0.1, 3.0)
		"charge":
			var o: Vector3 = f.pos + Vector3(0, 0.15, 0)
			var e: Vector3 = f.spots[0] + Vector3(0, 0.15, 0)
			fx.streak(e, o, 0.9 + f.k.rad, Fx.RED, T)
		"fan": fx.sigil(f.pos, 1.0 * z, c, T + 0.2, 6.0)
		"rain", "summon": fx.sigil(f.pos, 1.9 * z, c, T + 0.3, 7.0)
	fx.later(T * 0.5, func():
		if is_instance_valid(a.rig) and f.st == Battle.WIND and mv.do in ["cut", "charge"]:
			fx.flash(a.rig.tip, 0.9 * z, Fx.RED, 0.35, 4.0))
	if f.boss:
		play("charge", -8.0, 0.8)

## Shots of the foes, and the rings under what is about to fall.
func _threats() -> void:
	var seen := {}
	for w in battle.darts:
		seen[w.n] = true
		if not warn_.has(w.n):
			warn_[w.n] = fx.shot("foe", 0.3, [w.col, Color(w.col.r * 0.5, w.col.g * 0.15, w.col.b * 0.5)])
		var up := Vector3.UP if absf(w.dir.y) < 0.98 else Vector3.RIGHT
		warn_[w.n].global_transform = Transform3D(Basis.looking_at(w.dir, up), w.pos)
	for m in battle.marks:
		seen[m.n] = true
		if not warn_.has(m.n):
			warn_[m.n] = null
			fx.sigil(m.pos, m.r, Fx.RED, m.t + 0.05, 3.0)
	for k in warn_.keys():
		if not seen.has(k):
			if warn_[k]:
				warn_[k].queue_free()
			warn_.erase(k)

## The moves and sounds of the sixteen skills, as in MeBlade.
func _skill(id: String, d: Dictionary) -> void:
	if d.by.cls == "pet":
		var q = crew[d.by.id]
		fx.cast(id, q, d.by.body.yaw, d.at)
		var m: Array = Fx.Pets.MOVE[id]
		match m[0]:
			"roar": q.roar(m[1])
			"bite": q.cut("x", m[1], 0.4)
			"leap":
				q.hop(m[1], 1.9)
				fx.later(m[1] * 0.4, func(): if is_instance_valid(q): q.cut("x", m[1] * 0.6, 0.3))
		play(m[2], m[3], m[4])
		if battle.on_pet(): main.hud.pop(S.SKILL[id].name, cc(d.by)[0])
		return
	var a: Actor = crew[d.by.id]
	a.arm(true)
	if a.guard: a.brace(false)
	var w: float = S.SKILL[id].get("wait", 0.2)
	fx.cast(id, a.rig, d.by.body.yaw, d.at)
	match id:
		"f_hundred":
			for i in 8: fx.later(w - 0.06 + i * 0.09, func(): if is_instance_valid(a.rig): a.cut(["f_jab", "f_cross"][i % 2], 0.06, 0.2, 30.0))
			fx.later(w + 0.72, func(): if is_instance_valid(a.rig): a.cut("f_cross", 0.16, 0.4, 20.0))
			play("swing_big", -2.0, 1.4)
		"f_sky":
			a.cut("f_upper", w, 0.5, 18.0)
			play("swing_big", 0.0, 1.1)
		"f_wind":
			a.cut("f_palm", w, 0.5, 16.0)
			play("wave", 0.0, 0.7)
		"f_moon":
			a.cut("f_kick", w, 0.55, 18.0)
			a.twirl(3.0, 0.75)
			play("storm", -3.0, 1.3)
		"f_quake":
			a.cut("f_stomp", w, 0.55, 14.0)
			play("swing_big", -2.0, 0.7)
		"f_soar":
			a.cut("f_knee", 0.26, 0.4, 20.0)
			play("swing2", 0.0, 0.8)
		"bash": a.act("Shield_OneShot", 0.5, 1.4, 0.0, 20.0, 0.15)
		"charge":
			a.act("Shield_Dash_RM", 0.55, 1.0, 0.03, 18.0, 0.1)
			play("swing_big", 0.0, 0.9)
		"quake": a.cut("down", w, 0.5, 12.0)
		"heal":
			a.cast(0.6, 0.9)
			play("heal")
		"pierce":
			a.cut("charge", 0.22, 0.45, 18.0)
			play("shadow", 0.0, 1.25)
		"storm":
			a.cut("rtl", 0.12, 0.7, 18.0)
			a.twirl(2.0, 0.72)
			play("storm")
		"knives":
			a.cut("down", w, 0.35, 16.0)
			play("blades")
		"vanish":
			play("shadow", 0.0, 0.9)
		"fire":
			a.cast(0.5, 1.2)
			play("fire")
		"bolt", "ice": a.cast(0.55, 1.1)
		"meteor":
			a.act("Spell_Simple_Enter", 0.95, 0.9, 0.0, 12.0, 0.4)
			play("meteor")
		"sweep":
			a.cut("rtl", w, 0.55, 14.0)
			a.twirl(1.0, 0.42)
			play("storm", 0.0, 0.72)
		"split": a.cut("ltr", w, 0.5, 11.0)
		"leap":
			a.act("NinjaJump_Start", 0.55, 1.5, 0.28, 16.0)
			a.hop(0.5)
			play("swing1", 0.0, 0.6)
		"rage":
			a.act("Chest_Open", 0.6, 2.2, 0.0, 14.0, 0.3)
			play("rage")
		"disk":
			a.cut("down", w, 0.35, 16.0)
			play("wave", 0.0, 1.3)
		"wave":
			a.cut("rtl", w, 0.45, 16.0)
			play("wave")
		"shout":
			a.act("Chest_Open", 0.85, 1.7, 0.0, 14.0, 0.2)
			play("roar", 0.0, 1.35)
		"clone": play("shadow", 0.0, 1.1)
		"poison":
			a.act("Sword_Block", 0.4, 2.0, 0.1, 18.0, 0.3)
			play("poison")
		"wall", "barrier":
			if a.kind == "mage": a.cast(0.5, 1.2)
			else: a.act("Shield_OneShot", 0.45, 1.3, 0.0, 18.0, 0.3)
			play("light")
	if NEW.has(id) or Fx.NanoFx.ACT.has(id):
		var q: Array = NEW[id] if NEW.has(id) else Fx.NanoFx.ACT[id]
		match q[0]:
			"cast": a.cast(maxf(0.55, w + 0.25), 1.1)
			"big": a.act("Spell_Simple_Enter", maxf(0.8, w + 0.4), 1.0, 0.0, 12.0, 0.35)
			"call": a.act("Chest_Open", 0.85, 1.7, 0.0, 14.0, 0.3)
			"shield": a.act("Shield_OneShot", 0.5, 1.4, 0.0, 20.0, 0.15)
			"smash":
				a.cut("down", w, 0.5, 14.0)
				a.hop(w + 0.05)
			"whirl":
				a.cut("rtl", 0.12, 0.9, 18.0)
				a.twirl(q[4], q[5])
			_: a.cut(q[0], w, 0.45, 16.0)
		play(q[1], q[2], q[3])

## the newer skills: move, sound, how loud, pitch
const NEW := {"w_lion1": ["rtl", "roar", 0, 0.9], "w_lion2": ["call", "roar", 0, 1.1], "w_moth1": ["charge", "shadow", 0, 1.5], "w_moth2": ["cast", "poison", 0, 1.3], "w_lotus1": ["big", "ice", 0, 0.8], "w_lotus2": ["cast", "blades", -2, 1.5], "w_magma1": ["smash", "swing_big", 0, 0.55], "w_magma2": ["charge", "rage", 0, 0.8],
	"w_tort1": ["shield", "light", 0, 0.7], "w_tort2": ["down", "poison", 0, 0.6], "w_bird1": ["rise", "fire", 0, 1.3], "w_bird2": ["cast", "fire", 0, 1.5], "w_drag1": ["big", "roar", 1, 0.6], "w_drag2": ["big", "storm", 0, 0.6], "w_tiger1": ["whirl", "roar", 0, 1.35, 1.0, 0.4], "w_tiger2": ["down", "roar", 0, 1.2],
	"w_spear": ["call", "charge", 0, 0.7], "w_sea": ["rtl", "wave", 1, 0.5], "w_khop": ["charge", "shadow", 0, 0.8], "w_wand1": ["big", "charge", 0, 1.3], "w_hamm": ["ltr", "charge", 0, 0.9], "w_gung": ["call", "charge", 0, 0.55], "w_reap": ["whirl", "swing_big", 0, 0.6, 1.0, 0.45], "w_fang1": ["charge", "shadow", 0, 0.7],
	"w_jade1": ["cast", "blades", 1, 1.2], "w_jade2": ["whirl", "blades", 0, 0.8, 1.0, 0.45], "w_star1": ["call", "charge", 0, 0.6], "w_star2": ["down", "light", 0, 0.7], "w_qin1": ["cast", "light", 1, 1.3], "w_qin2": ["call", "light", 1, 0.8], "w_ink1": ["rtl", "roar", 1, 0.55], "w_ink2": ["rise", "shadow", 0, 0.8],
	"w_sickle1": ["whirl", "swing_big", 0, 0.65, 1.0, 0.45], "w_sickle2": ["whirl", "storm", -1, 1.3, 3.0, 1.2], "w_ice1": ["big", "ice", 0, 0.7], "w_ice2": ["cast", "blades", -2, 1.6], "w_umb1": ["whirl", "storm", -2, 1.4, 2.0, 1.2], "w_umb2": ["cast", "wave", -2, 1.4], "w_flame1": ["rise", "fire", 0, 1.2], "w_flame2": ["cast", "fire", 0, 1.5],
	"w_fan1": ["big", "charge", 0, 1.4], "w_fan2": ["cast", "storm", 0, 0.9], "w_sun1": ["ltr", "fire", 0, 0.8], "w_sun2": ["call", "charge", 0, 0.75], "w_ring1": ["charge", "blades", 0, 0.9], "w_ring2": ["whirl", "blades", 0, 1.4, 2.0, 1.3], "w_storm1": ["call", "charge", 0, 0.7], "w_storm2": ["charge", "swing_big", 0, 0.9],
	"w_bell1": ["shield", "light", 1, 0.5], "w_bell2": ["call", "light", 1, 0.45], "w_brush1": ["rtl", "wave", 0, 0.9], "w_brush2": ["cast", "shadow", 0, 1.6],
	"judge": ["down", "charge", -4, 1.3], "rock": ["smash", "swing_big", -4, 0.7], "chain": ["rtl", "wave", -2, 1.2], "taunt": ["call", "roar", 0, 1.15], "thorn": ["call", "light", 0, 0.8], "banner": ["call", "win", -6, 1.3],
	"rain": ["rise", "blades", 0, 0.9], "disc": ["whirl", "storm", -3, 1.2, 1.0, 0.45], "step": ["charge", "shadow", 0, 1.35], "smoke": ["down", "burn", -4, 0.7], "drain": ["call", "poison", 0, 0.8], "mark": ["ltr", "blades", -2, 1.4],
	"hole": ["big", "shadow", 0, 0.6], "tornado": ["cast", "storm", 0, 0.75], "ray": ["cast", "charge", -1, 1.6], "chainbolt": ["cast", "charge", -5, 2.0], "firewall": ["cast", "fire", 0, 0.7], "slow": ["big", "warp", 0, 0.6],
	"erupt": ["down", "swing_big", 0, 0.7], "spin": ["whirl", "storm", 0, 0.8, 3.0, 1.25], "stab": ["charge", "swing_big", 0, 1.1], "blood": ["call", "rage", 0, 0.85], "execute": ["down", "swing_big", 0, 0.75], "pull": ["whirl", "storm", 0, 0.65, 1.0, 0.5],
	"g_storm": ["call", "charge", 0, 0.8], "g_spear": ["ltr", "swing_big", 0, 1.0], "g_tide": ["rtl", "wave", 0, 0.6], "g_whirl": ["cast", "wave", 0, 0.5], "g_dash": ["call", "light", 0, 1.4], "g_sand": ["cast", "storm", 0, 0.6], "g_scale": ["down", "light", 0, 0.7], "g_sun": ["big", "meteor", 0, 0.8], "g_scarab": ["call", "heal", 0, 0.8],
	"g_gung": ["call", "charge", 0, 0.6], "g_rune": ["smash", "charge", 0, 1.2], "g_smash": ["smash", "charge", 0, 0.7], "g_roar": ["call", "roar", 0, 0.7], "g_raven": ["cast", "shadow", 0, 1.6], "g_dead": ["big", "roar", 0, 0.55], "g_reap": ["whirl", "swing_big", 0, 0.7, 1.0, 0.45], "g_fear": ["call", "roar", 1, 1.6], "g_ghost": ["cast", "shadow", 0, 1.3]}
## and what is heard and felt when they land: sound, how loud, pitch, how much the picture shakes
const LAND := {"f_hundred": ["hit1", -4, 1.3, 0.2], "f_sky": ["crit", 0, 0.8, 0.8], "f_wind": ["slam", -1, 1.2, 0.9], "f_moon": ["bash", -5, 1.3, 0.35], "f_quake": ["slam", 1, 0.75, 1.0], "f_soar": ["bash", 0, 0.9, 0.8],
	"w_lion1": ["slam", 0, 0.9, 0.9], "w_lion2": ["burn", 0, 0.8, 0.8], "w_moth1": ["swing2", -2, 1.6, 0.35], "w_moth2": ["zap", -14, 0.5, 0.1], "w_lotus1": ["ice", 0, 0.9, 0.6], "w_magma1": ["slam", 2, 0.6, 1.2], "w_magma2": ["slam", 0, 0.9, 1.0],
	"w_tort1": ["thunder", 1, 0.6, 1.3], "w_tort2": ["bash", -6, 0.7, 0.35], "w_bird1": ["burn", 1, 0.7, 0.9], "w_bird2": ["burn", -7, 1.3, 0.25], "w_drag1": ["thunder", 1, 0.8, 1.1], "w_drag2": ["zap", -5, 0.8, 0.25], "w_tiger1": ["crit", 0, 0.9, 0.8], "w_tiger2": ["thunder", -2, 1.4, 0.8],
	"w_spear": ["thunder", 1, 0.9, 1.1], "w_sea": ["slam", 0, 0.55, 0.9], "w_khop": ["crit", -1, 0.8, 0.6], "w_wand1": ["burn", 0, 0.9, 0.5], "w_hamm": ["thunder", 0, 0.7, 0.9], "w_gung": ["meteor", -8, 1.5, 0.35], "w_reap": ["slam", -2, 0.8, 0.8], "w_fang1": ["crit", -1, 0.65, 0.6],
	"w_jade1": ["blades", -5, 1.3, 0.2], "w_jade2": ["swing1", -6, 1.5, 0.15], "w_star1": ["slam", -2, 1.3, 0.5], "w_star2": ["ice", -6, 0.7, 0.3], "w_qin1": ["light", -2, 1.5, 0.4], "w_qin2": ["light", -7, 1.1, 0.12], "w_ink1": ["thunder", 0, 0.7, 1.0], "w_sickle1": ["crit", 0, 0.7, 0.7], "w_sickle2": ["swing_big", -5, 1.4, 0.25],
	"w_ice1": ["ice", 0, 0.8, 0.6], "w_umb1": ["swing2", -5, 1.3, 0.2], "w_umb2": ["blades", -8, 1.5, 0.12], "w_flame1": ["burn", 1, 0.8, 0.9], "w_flame2": ["burn", -7, 1.4, 0.25], "w_fan1": ["thunder", -2, 1.5, 0.7], "w_fan2": ["storm", -9, 1.0, 0.25], "w_sun1": ["burn", 0, 0.7, 0.6], "w_sun2": ["meteor", -2, 1.2, 1.2], "w_ring1": ["clang2", -2, 1.5, 0.3], "w_ring2": ["blades", -9, 1.6, 0.12],
	"w_storm1": ["zap", -4, 0.9, 0.35], "w_storm2": ["thunder", 0, 1.1, 0.9], "w_bell1": ["thunder", 1, 0.5, 1.3], "w_bell2": ["slam", 0, 0.5, 0.8], "w_brush1": ["wave", -1, 0.8, 0.5],
	"judge": ["light", 0, 1.0, 0.8], "rock": ["slam", 0, 0.8, 0.6], "chain": ["clang2", 0, 0.7, 0.4], "rain": ["blades", -6, 1.1, 0.25], "disc": ["swing1", -7, 1.4, 0.15], "spin": ["swing_big", -5, 1.2, 0.3], "step": ["swing2", -1, 1.3, 0.4], "smoke": ["bash", -3, 0.6, 0.4], "mark": ["zap", -8, 0.7, 0.2],
	"hole": ["zap", -10, 0.5, 0.3], "tornado": ["storm", -9, 0.9, 0.2], "ray": ["thunder", -2, 1.5, 0.8], "chainbolt": ["zap", -2, 1.2, 0.35], "firewall": ["burn", -8, 0.9, 0.12], "slow": ["ice", -2, 0.6, 0.3], "erupt": ["slam", 1, 0.7, 1.0], "stab": ["crit", 0, 0.8, 0.6], "execute": ["slam", 0, 1.1, 0.9], "pull": ["bash", 0, 0.8, 0.7],
	"g_storm": ["thunder", 2, 1.0, 1.2], "g_spear": ["thunder", 0, 1.3, 1.0], "g_tide": ["slam", 0, 0.55, 0.9], "g_whirl": ["wave", -9, 0.7, 0.2], "g_sand": ["storm", -9, 0.7, 0.2], "g_scale": ["slam", 0, 1.0, 0.9], "g_sun": ["burn", -2, 0.7, 0.5], "g_gung": ["meteor", 2, 1.0, 1.3], "g_rune": ["ice", 1, 0.8, 0.8], "g_smash": ["thunder", 2, 0.8, 1.3], "g_roar": ["zap", -3, 0.9, 0.4], "g_raven": ["hit1", -10, 1.5, 0.1], "g_dead": ["slam", -2, 0.6, 0.6], "g_reap": ["crit", 0, 0.7, 0.8], "g_fear": ["shadow", 0, 0.5, 0.9],
	"strike": ["zap", -5, 1.3, 0.2], "star": ["ice", -7, 1.6, 0.2], "scales": ["ice", -8, 1.3, 0.1]}

## A heavy skill of one's own breaks the city: the house beside it takes a blow and the road keeps a mark.
## How hard is how much the picture shakes when it lands: from WRECK_FROM up, 0.2 to 0.5. Once for a cast, not for every hit of it.
const WRECK_FROM := 0.7
const WRECK := {"meteor": 1.1, "bolt": 0.9, "quake": 0.9, "split": 0.8, "leap": 0.8, "bash": 0.7, "charge": 0.7, "fire": 0.8} # those without a row in LAND
const SLASH := ["split", "leap", "stab", "execute", "g_reap", "w_reap", "w_ink1", "w_sickle1", "w_khop", "w_fang1", "w_tiger1"]
var _wrecked := {} # skill -> seconds before it marks the city again

func heft(id: String) -> float:
	if Fx.Pets.LAND.has(id): return Fx.Pets.LAND[id][3]
	if LAND.has(id): return LAND[id][3]
	if Fx.NanoFx.FALL.has(id): return Fx.NanoFx.FALL[id][3]
	return WRECK.get(id, 0.0)

func wreck(at: Vector3, power: float, size: float, kind: int, yaw: float) -> void:
	main.place.world.smash(at, power)
	main.place.world.scar(at, size, kind, yaw)

func _wreck(id: String, d: Dictionary) -> void:
	var k := heft(id)
	if k < WRECK_FROM or _wrecked.get(id, 0.0) > 0.0 or (d.get("what", "") == "shot" and not d.has("i")):
		return
	_wrecked[id] = 1.5
	var burnt: bool = id in ["fire", "meteor"] or S.SKILL.get(id, {}).has("burn")
	var kind := 1 if burnt else 2 if id in SLASH else 0
	wreck(d.get("to", d.at), clampf(remap(k, WRECK_FROM, 1.3, 0.2, 0.5), 0.2, 0.5), clampf(d.r * 1.3, 3.0, 8.0), kind, d.by.body.yaw)

func _area(id: String, d: Dictionary) -> void:
	if d.get("free", false): # lightning of its own accord, at the end of a long chain
		fx.bolt(d.at + Vector3(randf_range(-2, 2), 13.0, randf_range(-2, 2)), d.at, 0.9, Fx.BOLT, 0.45)
		fx.bolt(d.at + Vector3(randf_range(-3, 3), 11.0, randf_range(-3, 3)), d.at + Vector3(0, 0.6, 0), 0.5, Fx.BOLT, 0.35, 0.05)
		fx.shock(d.at, 3.0, Fx.BOLT, 0.5)
		fx.crack(d.at, 1.8, Fx.BOLT, 1.6)
		fx.flash(d.at + Vector3(0, 1, 0), 2.6, Fx.BOLT, 0.3, 9.0)
		play("thunder", -4.0, 1.2)
		shake(0.6)
		return
	var hero = crew[d.by.id]
	var mine: bool = d.by == battle.me or (d.by == battle.pet and battle.on_pet())
	fx.hit(id, hero.rig, d.by.body.yaw, d.at, d.r, d)
	if mine: _wreck(id, d)
	if Fx.Pets.LAND.has(id):
		var q: Array = Fx.Pets.LAND[id]
		if d.i % 10 == 0 or d.i == 0 or d.get("n", 1) < 4: play(q[0], q[1], q[2])
		if mine: shake(q[3])
		return
	if LAND.has(id) or Fx.NanoFx.FALL.has(id):
		var q: Array = LAND[id] if LAND.has(id) else Fx.NanoFx.FALL[id]
		play(q[0], q[1], q[2])
		if mine: shake(q[3])
		return
	match id:
		"bash", "charge": play("bash")
		"quake", "split", "leap":
			if id == "leap":
				hero.cut("ltr", 0.05, 0.45, 22.0)
			play("slam")
		"pierce": play("crit", -2.0, 1.2)
		"bolt": play("thunder")
		"ice": play("ice")
		"meteor": play("slam", 1.0, 0.8)
		"cleave": play("bash", -3.0, 0.7)
	if d.i == 0 and mine:
		shake({"meteor": 1.1, "bolt": 0.9, "quake": 0.9, "split": 0.8, "leap": 0.8, "bash": 0.7, "charge": 0.7}.get(id, 0.35))
