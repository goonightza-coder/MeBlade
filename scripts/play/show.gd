extends Node3D
## Shows the fight: figures, blades of light, sounds and the shaking of the camera. Decides nothing.
const Battle = preload("res://scripts/play/battle.gd")
const People = preload("res://scripts/body/people.gd")
const Actor = preload("res://scripts/body/actor.gd")
const Stray = preload("res://scripts/body/stray.gd")
const Beast = preload("res://scripts/body/beast.gd")
const S = preload("res://scripts/play/skills.gd")
const Fx = preload("res://scripts/fx/fx.gd")
var main: Node
var battle: Battle
var fx := Fx.new()
var hero: Actor
var foes := {} # id -> Actor or Stray
var warn_ := {} # shots and falling things of the foes -> Node3D
var flying := {} # shot -> Node3D
var sword: Node3D # the one that is ridden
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

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not _voices.has(n):
		_voices[n] = load("res://assets/sfx/%s.wav" % n)
	var a := _ears[_next]
	_next = (_next + 1) % _ears.size()
	a.stream = _voices[n]
	a.volume_db = db - 4.0 + linear_to_db(maxf(loud, 0.0001) / 0.8)
	a.pitch_scale = pitch * randf_range(0.96, 1.04)
	a.play()

## The player takes on another look or another class.
func dress(who: String, cls: String, tier: String, coat := "r") -> void:
	if hero:
		hero.rig.queue_free()
	var r := People.make(who, cls, tier, coat)
	main.me.lean.add_child(r)
	hero = Actor.new(r, cls)
	hero.arm(false, true)
	if sword:
		sword.queue_free()
	sword = MeshInstance3D.new()
	sword.mesh = load("res://assets/arms/w_%s_%s.res" % ["great" if cls == "great" else "sword", tier if tier != "g" else "n"])
	sword.set_surface_override_material(0, People._arm)
	sword.layers = 3
	var z := 1.95 if cls != "great" else 1.35
	sword.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(z * 1.35, z, z)), Vector3(0.05, -0.04, 0.85))
	sword.visible = false
	main.me.lean.add_child(sword)
	if main.me.riding:
		_ride(true)

func _ride(on: bool) -> void:
	hero.ride(on)
	sword.visible = on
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
	var b := battle
	var me: Node3D = main.me
	var armed: bool = b.me.calm < 6.0
	if hero.lock <= 0.0:
		hero.arm(armed)
	var v: Vector3 = me.vel
	var loc := v.rotated(Vector3.UP, -me.yaw)
	hero.tick(dt, Vector2(loc.x, -loc.z) if me.on_floor and not me.dashing() else Vector2.ZERO, me.yaw)
	_steps(dt, v.length())
	_wake(dt)
	# foes
	var seen := {}
	var made := 0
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
		People.plain(a.rig, far > (13.0 if not f.boss else 24.0))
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

func _steps(dt: float, speed: float) -> void:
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
	var v: Vector3 = main.me.vel
	if trail_t > 0.06 and v.length() > 4.0:
		trail_t = 0.0
		var o: Vector3 = main.me.global_position
		var side: Vector3 = v.normalized().cross(Vector3.UP).normalized() * 0.16
		for s in [-1.0, 1.0]:
			fx.streak(o + side * s, o + side * s - v * 0.13, 0.20, Fx.BLUE if s < 0 else Fx.ICE, 0.55)

func _fly(dt: float) -> void:
	var seen := {}
	for w in battle.shots:
		seen[w.n] = true
		if not flying.has(w.n):
			flying[w.n] = fx.shot(w.id, 0.35)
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
	var r = hero.rig
	var me: Node3D = main.me
	var yaw: float = me.yaw
	match what:
		"cut":
			hero.arm(true)
			if d.name == "cast":
				hero.cast(0.40, 1.5)
				play("wave" if d.last else "swing1", -6.0, 1.5)
				return
			hero.cut(d.name, d.hit, 0.32 if not d.last else 0.5, 19.0)
			var v: Vector2 = S.ATK[d.name].dir
			fx.later(maxf(d.hit - 0.05, 0.0), func(): fx.cut(r, me.yaw, v, battle.me.cls, d.last))
			play("swing_big" if d.last or battle.me.cls == "great" else ["swing1", "swing2"][d.i % 2], -3.0, 0.85 if battle.me.cls == "great" else 1.0)
		"air_cut":
			hero.cast(0.34, 1.7)
			play("wave", -6.0, 1.35)
		"swung": pass
		"dodge":
			if me.riding:
				play("wave", -5.0, 1.5)
				fx.shock(me.global_position, 2.0, Fx.ICE, 0.4)
			else:
				hero.act("Slide_Start" if not d.back else "NinjaJump_Start", 0.30, 2.4 if not d.back else 2.2, 0.08 if not d.back else 0.3, 20.0, 0.1)
				play("swing2", -4.0, 0.7)
			var c: Array = Fx.CLASS_C[battle.me.cls]
			for i in 4:
				fx.later(0.02 + i * 0.05, func(): fx.ghost(hero.rig, c, 0.32, 0.6))
		"skill": _skill(d.id, d)
		"area": _area(d.id, d)
		"burst":
			if d.id == "wave":
				fx.shock(d.at, d.r * 1.3, Fx.RED if battle.me.cls == "great" else Fx.BLUE, 0.45)
				fx.flash(d.at + Vector3(0, 0.6, 0), 2.0, Fx.CLASS_C[battle.me.cls], 0.3, 7.0)
				play("bash", -6.0, 1.3)
			else:
				fx.hit("nova" if d.id == "nova" else "fire", r, yaw, d.at, d.r)
				play("burn", -3.0, 1.1)
				shake(0.45)
		"struck":
			fx.flash(d.at, 1.1, Fx.CLASS_C[battle.me.cls], 0.25, 6.0)
		"hit":
			var a = foes.get(d.foe.id)
			var f = d.foe
			var at: Vector3 = f.pos + Vector3(0, 1.15 + f.air, 0)
			if f.still or f.boss: # where the blade meets something big
				at = f.pos.move_toward(me.position, f.k.rad * 0.9) + Vector3(0, 1.3, 0)
			main.hud.number(f.pos + Vector3(0, minf(f.k.tall, 2.6) * 0.8 + f.air, 0), d.dmg, d.crit)
			fx.clash(at, Fx.CLASS_C[battle.me.cls], 1.6 if d.crit else 1.0)
			play("crit" if d.crit else ["hit1", "hit2"][randi() % 2], -2.0)
			shake(0.42 if d.crit else 0.24)
			if a == null:
				if d.dead:
					fx.slam(f.pos, 3.0, [f.k.col, f.k.col * 0.4], false)
				return
			_glow[a.rig] = [Color(0.8, 0.85, 1.0), 0.75 if not f.boss else 0.35]
			if d.dead:
				a.die()
				fx.fall(a.rig, Fx.CLASS_C[battle.me.cls], f.boss)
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
			fx.sparks(me.global_position, "up", 20, 2.4, Fx.LIFE, 0.9, 0.4)
		"hurt":
			_glow[r] = [Color(1.0, 0.25, 0.2), 0.7]
			play("hurt", -1.0)
			shake(0.7)
			fx.rush(Color(0.8, 0.05, 0.05), 0.5)
			if d.dead:
				hero.die()
			elif hero.lock <= 0.1:
				hero.act("Hit_Chest", 0.28, 1.2, 0.0, 22.0, 0.12)
		"dodged":
			fx.flash(me.global_position + Vector3(0, 1.1, 0), 2.4, Fx.ICE, 0.4, 7.0)
			fx.shock(me.global_position, 7.0, Fx.ICE, 0.9, 0.14)
			fx.rush(Color(0.45, 0.70, 1.0), 0.7)
			play("warp", -1.0, 0.55)
			main.hud.pop("หลบสมบูรณ์แบบ", Color(0.55, 0.85, 1.0))
		"up":
			main.back_on_feet()
			hero.rise()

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
	var a := hero
	a.arm(true)
	var w: float = S.SKILL[id].get("wait", 0.2)
	fx.cast(id, a.rig, main.me.yaw, d.at)
	match id:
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
	fx.hit(id, hero.rig, main.me.yaw, d.at, d.r)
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
	if d.i == 0:
		shake({"meteor": 1.1, "bolt": 0.9, "quake": 0.9, "split": 0.8, "leap": 0.8, "bash": 0.7, "charge": 0.7}.get(id, 0.35))
