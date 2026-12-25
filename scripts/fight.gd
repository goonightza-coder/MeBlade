extends RefCounted
## Rules of the arena for any number of heroes and foes. No graphics here, so bots can test it at full speed.
signal ev(name: String, d: Dictionary)
const R = preload("res://scripts/roster.gd")
enum S { IDLE, WIND, STRIKE, REC, OPEN, BROKEN, ROAR, DEAD }
const STRIKE_T := 0.22
const ARENA_R := 6.8
const POSTS := [[Vector2(4.3, -4.6), 0.62], [Vector2(-4.3, -4.6), 0.62]]
const DASH_V := 11.5
const DASH_T := 0.27
const DOWN_T := 12.0

class Hero:
	var id := 0
	var cls := ""
	var k := {}
	var ai := false
	var hp := 1.0
	var hp_max := 1.0
	var atk := 1.0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var vel := Vector2.ZERO
	var move := Vector2.ZERO
	var dash_t := -1.0
	var dash_dir := Vector2.ZERO
	var dash_n := 1
	var dash_cd := 0.0
	var rush: Foe = null
	var rush_t := 0.0
	var rush_id := ""
	var pull := Vector2.ZERO
	var pull_t := 0.0
	var slash_t := 0.0
	var last_dir := Vector2.ZERO
	var chain := 0
	var chain_t := 0.0
	var hurt_t := 0.0
	var safe_t := 0.0
	var busy := 0.0 # rooted while a skill winds up
	var super_m := 0.0
	var shield := 100.0 # strength of the shield, breath for the counter stance
	var blocking := false # the big button is held: shield, counter stance or charging
	var charge := 0.0
	var hold_cd := 0.0
	var name := ""
	var lvl := 1
	var skills: Array = [] # on the buttons now
	var plain: Array = [] # on the buttons of the ordinary shape
	var gods: Array = [] # on the buttons of the god shape
	var trained := {} # skill -> step
	var relic := false # wears something of a god
	var god_t := 0.0
	var god_m := 0.0
	var power := 1.0
	var regen := 0.0
	var dashes := 1
	var hits5 := 0
	var orbit_t := 0.0
	var crit := 0.05
	var def := 0.0
	var haste := 0.0
	var walk := 1.0
	var gain := 1.0
	var perks := {}
	var wave := false
	var ward_cd := 0.0
	var rose := false
	var shard_t := 1.0
	var cd := {}
	var buff := {}
	var counter := 0.0
	var down_t := 0.0
	var pend: Array = []
	# companion mind
	var plan := {}
	var think := 0.0
	var side := 1.0
	func alive() -> bool:
		return hp > 0.0
	func has(b: String) -> bool:
		return buff.get(b, 0.0) > 0.0
	func can_act() -> bool:
		return alive() and hurt_t <= 0.0 and dash_t < 0.0 and rush == null and busy <= 0.0

class Foe:
	var id := 0
	var kind := ""
	var k := {}
	var hp := 1.0
	var hp_max := 1.0
	var dmg := 1.0
	var poise := 100.0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var vel := Vector2.ZERO
	var st := S.IDLE
	var t := 0.0
	var dur := 1.0
	var combo: Array = []
	var ci := 0
	var a := {}
	var a_name := ""
	var clean := true
	var guard_hits := 0
	var phase := 1
	var last := -1
	var parry_q := 0
	var parry_by: Hero = null
	var far_t := 0.0
	var burn := 0.0
	var venom := 0.0
	var slow := 0.0
	var mark := 0.0
	var dot := 0.0
	var side := 1.0
	var tgt: Hero = null
	var token := false
	var cool := 0.0
	var firm := 0.0 # cannot be stunned by skills again for a while
	func tti() -> float:
		if st == S.WIND:
			return dur - t + STRIKE_T
		if st == S.STRIKE:
			return dur - t
		return 99.0
	func heavy() -> bool:
		return a.has("heavy")
	func alive() -> bool:
		return st != S.DEAD

var rng := RandomNumberGenerator.new()
var diff := 1
var stage := 1
var foes: Array[Foe] = []
var heroes: Array[Hero] = []
var me: Hero
var live := false
var over := false
var shots: Array = []
var bolts: Array = [] # what the foes shoot
var later: Array = [] # [time, Callable]
var rule := {} # god, one, cd, sup, calm, foe_hp, foe_dmg: set by the training ground and the admin page
var minions: Array = [] # raised dead: {pos, yaw, t, by, hit, n, id}
var decoys: Array = [] # [pos, time left, owner]
var stat := {"parry": 0, "perfect": 0, "dodge": 0, "hurt": 0, "best": 0, "dmg": 0.0, "team": 0.0, "time": 0.0, "skill": 0}

static func yaw_to(v: Vector2) -> float:
	return atan2(-v.x, -v.y)

static func fwd(y: float) -> Vector2:
	return Vector2(-sin(y), -cos(y))

## team: one kit per hero: {cls, lvl, name, gear, skills, gods, trained, relic}
func setup(stage_no: int, difficulty: int, team: Array, foe_n: int, sd := 0) -> void:
	if sd != 0:
		rng.seed = sd
	diff = difficulty
	stage = stage_no
	var spots := [Vector2(0, 4.4), Vector2(-1.7, 5.0), Vector2(1.7, 5.0), Vector2(0.2, 5.9)]
	for q in team:
		var h := Hero.new()
		h.id = heroes.size()
		h.cls = q.cls
		h.k = R.CLASS[q.cls]
		h.name = q.get("name", h.k.name)
		h.lvl = q.get("lvl", 1)
		h.ai = h.id > 0
		var g: Dictionary = q.get("gear", {})
		h.plain = q.get("skills", h.k.pick).filter(func(i): return i != "")
		h.gods = q.get("gods", []).filter(func(i): return i != "")
		h.skills = h.plain
		h.trained = q.get("trained", {})
		h.relic = q.get("relic", false)
		h.crit += g.get("crit", 0.0) * 0.01
		h.def = minf(g.get("def", 0.0) * 0.01, 0.6)
		h.haste = minf(g.get("cd", 0.0) * 0.01, 0.45)
		h.walk = 1.0 + minf(g.get("walk", 0.0), 40.0) * 0.01
		h.power = 1.0 + g.get("pow", 0.0) * 0.01
		h.regen = g.get("regen", 0.0) * 0.01
		h.perks = g.get("perks", {})
		h.gain = 1.25 if h.perks.has("flow") else 1.0
		h.hp_max = h.k.hp * (1.0 + 0.13 * (h.lvl - 1)) * (1.0 + g.get("hp", 0.0) * 0.01)
		h.hp = h.hp_max
		h.atk = h.k.atk * (1.0 + 0.13 * (h.lvl - 1)) * (1.0 + g.get("atk", 0.0) * 0.01)
		h.pos = spots[h.id]
		h.dashes = h.k.dashes + (1 if g.get("dash", 0.0) > 0.0 else 0)
		h.dash_n = h.dashes
		h.side = 1.0 if h.id % 2 == 0 else -1.0
		h.think = 0.4 * h.id
		for i in h.plain + h.gods:
			h.cd[i] = 0.0 if h.id == 0 else rng.randf_range(1.0, 6.0)
		heroes.append(h)
	me = heroes[0]
	var fs := [Vector2(0.4, -3.4), Vector2(-3.6, -0.8), Vector2(3.8, -0.6), Vector2(-1.9, -4.6), Vector2(2.9, -3.4)]
	for kind in rule.get("squad", R.squad(stage, clampi(foe_n, 1, 5))):
		var f := Foe.new()
		f.id = foes.size()
		f.kind = kind
		f.k = R.FOE[kind]
		f.hp_max = f.k.hp * (1.0 + 0.215 * (stage - 1)) * R.DIFF[diff][3] * (1.0 + 0.6 * (team.size() - 1)) * rule.get("foe_hp", 1.0)
		if f.id == 0 and not f.k.has("big"): # the first one leads the others
			f.hp_max *= 1.75
		f.hp = f.hp_max
		f.dmg = (1.15 if f.id == 0 and not f.k.has("big") else 1.0) * f.k.dmg * (1.0 + 0.145 * (stage - 1)) * R.DIFF[diff][2] * rule.get("foe_dmg", 1.0)
		f.pos = fs[f.id]
		f.yaw = yaw_to(me.pos - f.pos)
		f.dur = 0.7 + 0.35 * f.id
		foes.append(f)

func begin() -> void:
	live = true

## Everyone stands up again and the fight goes on where it stopped.
func revive() -> void:
	for h in heroes:
		h.hp = maxf(h.hp, h.hp_max * 0.7)
		h.safe_t = 2.0
		h.hurt_t = 0.0
		h.down_t = 0.0
		h.dash_t = -1.0
		h.busy = 0.0
		h.pull_t = 0.0
		h.shield = 100.0
	for f in alive():
		if f.st != S.ROAR:
			_idle(f, 1.4)
	bolts.clear()
	over = false

func alive() -> Array:
	return foes.filter(func(f): return f.alive())

func standing() -> Array:
	return heroes.filter(func(h): return h.alive())

func _fill(h: Hero, x: float) -> void:
	h.super_m = minf(100.0, h.super_m + x * h.gain)
	if h.relic and h.god_t <= 0.0:
		h.god_m = minf(100.0, h.god_m + x * 0.7 * h.gain)

func _emit(n: String, h: Hero, f: Foe, d := {}) -> void:
	d["hero"] = h.id if h else -1
	d["foe"] = f.id if f else -1
	ev.emit(n, d)

## The foe a hero cares about: one that is attacking them, then an open one, then the nearest.
func target(h: Hero = null, max_d := 99.0) -> Foe:
	if h == null:
		h = me
	var best: Foe = null
	var bs := 1e9
	for f in foes:
		if not f.alive():
			continue
		var d: float = f.pos.distance_to(h.pos)
		if d > max_d:
			continue
		if f.tti() < 9.0 and f.tgt == h and d < f.k.reach + 2.0:
			d -= 4.0
		elif f.st == S.BROKEN or f.st == S.OPEN:
			d -= 1.2
		if d < bs:
			bs = d
			best = f
	return best

## Hand control to another standing hero.
func take(i: int) -> bool:
	if i < 0 or i >= heroes.size() or heroes[i] == me or not heroes[i].alive() or over:
		return false
	me.ai = true
	me.move = Vector2.ZERO
	me.blocking = false
	me = heroes[i]
	me.ai = false
	me.move = Vector2.ZERO
	me.blocking = false
	_emit("take", me, null)
	return true

func pace(f: Foe) -> float:
	return R.DIFF[diff][1] * f.k.pace * (0.86 if f.phase == 2 else 1.0) * maxf(0.8, 1.0 - 0.02 * (stage - 1))

func _go(f: Foe, s: int, d: float) -> void:
	f.st = s
	f.t = 0.0
	f.dur = d

func _idle(f: Foe, d: float) -> void:
	f.guard_hits = 0
	_go(f, S.IDLE, d)
	_emit("idle", null, f)

func _start_combo(f: Foe, c: Array = []) -> void:
	if c.is_empty():
		var pool: Array = f.k.get("c1", R.COMBO1) if f.phase == 1 else f.k.get("c2", R.COMBO2)
		var top := pool.size() if (f.phase == 2 or stage > 1 or stat.time > 20.0) else mini(5, pool.size())
		var i := rng.randi_range(0, top - 1)
		if i == f.last:
			i = (i + 1) % top
		f.last = i
		c = pool[i]
	f.combo = c
	f.ci = 0
	if f.k.has("blink") and f.tgt and f.tgt.alive() and rng.randf() < 0.45: # out of the shadow behind you
		var from := f.pos
		f.pos = _bound(f.tgt.pos - fwd(f.tgt.yaw) * 1.9, f.k.rad)
		f.yaw = yaw_to(f.tgt.pos - f.pos)
		_emit("blink", null, f, {"from": from})
	f.clean = true
	_attack(f)

func _attack(f: Foe) -> void:
	f.a_name = f.combo[f.ci]
	f.a = R.ATK[f.a_name]
	f.parry_q = 0
	f.parry_by = null
	var w: float = f.a.wind * pace(f) * (1.0 if f.ci == 0 else 0.68)
	if f.phase == 2 and rng.randf() < 0.25:
		w *= 1.3
	_go(f, S.WIND, w)
	for h in heroes:
		h.plan.erase(f.id)
	_emit("wind", f.tgt, f, {"name": f.a_name, "dir": f.a.dir, "time": w, "heavy": f.heavy(), "window": R.DIFF[diff][0]})

func reach(f: Foe) -> float:
	if f.a.has("around"):
		return f.a.around * (f.k.size / 1.5 if f.k.has("boss") else 0.78)
	if f.a.has("shot"):
		return 8.5
	return f.k.reach + (0.35 if f.heavy() else 0.0)

func arc(f: Foe) -> float:
	if f.a.has("around"):
		return 3.3
	if f.a.has("shot"):
		return 0.07 if f.a.shot == 1 else 0.62
	return 0.5 if f.heavy() else 1.15

func in_blade(f: Foe, h: Hero = null) -> bool:
	var v := (h if h else me).pos - f.pos
	return v.length() < reach(f) and absf(angle_difference(f.yaw, yaw_to(v))) < arc(f)

# ---------------------------------------------------------------- hero actions
func slash(v: Vector2, h: Hero = null) -> bool:
	if h == null:
		h = me
	if not live or over or not h.can_act() or h.slash_t > 0.0 or v.length() < 0.01:
		return false
	v = v.normalized()
	h.blocking = false
	if h.cls != "mage":
		var thr: Foe = null
		for f in foes:
			if f.tti() <= R.DIFF[diff][0] and f.pos.distance_to(h.pos) < reach(f) + 0.6 and (thr == null or f.tti() < thr.tti()):
				thr = f
		if thr and not thr.heavy() and v.dot(thr.a.dir) < -0.5:
			thr.parry_q = 2 if thr.tti() <= 0.19 else 1
			thr.parry_by = h
			h.slash_t = thr.tti() + 0.06
			h.yaw = yaw_to(thr.pos - h.pos)
			_emit("slash", h, thr, {"dir": v, "parry": true, "time": thr.tti()})
			return true
	var f := target(h, 3.9 if h.cls != "mage" else 9.5)
	h.slash_t = h.k.cut * (0.85 if (f and f.st == S.BROKEN) else 1.0)
	if f:
		var to := f.pos - h.pos
		h.yaw = yaw_to(to)
		if h.cls != "mage" and to.length() > 1.8 and f.st != S.WIND and f.st != S.STRIKE:
			h.pull = to.normalized() * minf(to.length() - 1.6, 1.2) / 0.12
			h.pull_t = 0.12
	h.pend.append([h.k.hit, v])
	if h.wave:
		h.wave = false
		_shoot(h, h.yaw, "sunwave", R.SKILL.sunwave.speed)
	_emit("slash", h, f, {"dir": v, "parry": false, "time": h.k.hit})
	return true

## Without a direction it goes where the hero walks, or away from the foe when standing.
func dash(h: Hero = null, dir := Vector2.ZERO) -> bool:
	if h == null:
		h = me
	if not live or over or not h.alive() or h.dash_t >= 0.0 or h.dash_n < 1 or h.rush or h.hurt_t > 0.12:
		return false
	var v := dir if dir != Vector2.ZERO else h.move
	if v.length() < 0.2:
		var f := target(h, 6.0)
		v = (h.pos - f.pos) if f else -fwd(h.yaw)
	h.dash_dir = v.normalized()
	h.dash_t = 0.0
	h.dash_n -= 1
	if h.dash_cd <= 0.0:
		h.dash_cd = h.k.dash_cd
	h.hurt_t = 0.0
	h.slash_t = 0.0
	h.busy = 0.0
	h.blocking = false
	h.charge = 0.0
	h.pend.clear()
	for f in foes:
		if f.parry_by == h:
			f.parry_q = 0
	var from := h.pos
	if h.cls == "mage": # a blink, not a run
		h.pos = _bound(h.pos + h.dash_dir * 3.4, 0.35)
	if h.perks.has("shade"):
		decoys.append([from, 1.6, h])
	for p in ["foxstep", "shock"]:
		if h.perks.has(p):
			for f in alive():
				if f.pos.distance_to(from) < 2.4:
					if p == "foxstep":
						f.burn = 3.0
					else:
						_damage(h, f, h.atk * 0.8, "zap")
						_stagger(h, f, 0.5)
			_emit("spark", h, null, {"at": from, "kind": p})
	_emit("dash", h, null, {"dir": h.dash_dir, "from": from})
	return true

## The big button. Tank: shield. Swift: counter stance. Mage and greatsword: gather strength, let go to strike.
func block(on: bool, h: Hero = null) -> void:
	if h == null:
		h = me
	var was := h.blocking
	match h.cls:
		"tank": h.blocking = on and h.can_act() and h.shield > 0.0
		"swift": h.blocking = on and h.can_act() and h.shield > (0.0 if was else 25.0)
		_:
			if on:
				if not was and live and not over and h.can_act() and h.slash_t <= 0.0 and h.hold_cd <= 0.0:
					h.blocking = true
					h.charge = 0.0
			elif was:
				h.blocking = false
				_release(h)
	if was != h.blocking:
		_emit("guard", h, null, {"on": h.blocking})

func _release(h: Hero) -> void:
	var c := h.charge
	h.charge = 0.0
	if not live or over or not h.can_act():
		return
	if c < 0.3: # hardly held: an ordinary cut
		slash(Vector2(h.side, 0.2), h)
		return
	var f := target(h, 9.5 if h.cls == "mage" else 4.5)
	if f:
		h.yaw = yaw_to(f.pos - h.pos)
	h.hold_cd = 0.5 if h.cls == "mage" else 0.9
	_emit("release", h, f, {"charge": c})
	if h.cls == "mage":
		h.busy = 0.12
		later.append([0.12, func(): _shoot(h, yaw_to(f.pos - h.pos) if f and f.alive() else h.yaw, "nova", R.SKILL.nova.speed, 0.3 + 0.7 * c)])
		return
	h.busy = 0.18
	if f and h.pos.distance_to(f.pos) > 2.0:
		h.pull = (f.pos - h.pos).normalized() * minf(h.pos.distance_to(f.pos) - 1.7, 1.6) / 0.14
		h.pull_t = 0.14
	later.append([0.15, func():
		var s: Dictionary = R.SKILL.cleave.duplicate()
		if c > 0.95:
			s.stun = 0.9
		if h.perks.has("ember"):
			s.burn = 4.0
		_area(h, h.pos, s, "cleave", 0.35 + 0.65 * c)
		if h.perks.has("thunder") and f and f.alive():
			_area(h, f.pos, R.SKILL.strike, "strike", 0.5 + 0.5 * c)])

## Swift, struck while in the stance: slips behind the foe and stabs.
func _riposte(h: Hero, f: Foe) -> void:
	h.shield = maxf(0.0, h.shield - (40.0 if f.heavy() else 28.0))
	h.safe_t = 0.4
	h.pos = _bound(f.pos - fwd(f.yaw) * 1.45, 0.35)
	h.yaw = yaw_to(f.pos - h.pos)
	if h == me:
		stat.dodge += 1
	_fill(h, 9.0)
	_emit("riposte", h, f)
	_damage(h, f, h.atk * 2.6, "back", Vector2(h.side, 0.2))
	if f.alive():
		_poise(h, f, 16.0)
		_stagger(h, f, 0.8)

func ready_skill(id: String, h: Hero = null) -> bool:
	if h == null:
		h = me
	return live and not over and h.can_act() and h.cd.get(id, 1.0) <= 0.0

func skill(id: String, h: Hero = null) -> bool:
	if h == null:
		h = me
	if not ready_skill(id, h):
		return false
	var s: Dictionary = R.trained(id, h.trained.get(id, 1))
	var f := target(h, 9.5)
	if s.get("strong", false):
		for g in alive():
			if f == null or g.hp > f.hp:
				f = g
	if f == null and s.what in ["rush", "at", "line", "chain", "hook", "step"]:
		return false
	h.cd[id] = s.cd * (1.0 - h.haste)
	h.blocking = false
	if h == me:
		stat.skill += 1
	if f:
		h.yaw = yaw_to(f.pos - h.pos)
	var wait: float = s.get("wait", 0.0)
	var at: Vector2 = f.pos if f else h.pos
	var hits: int = s.get("hits", 1)
	var every: float = s.get("every", 0.17)
	_emit("skill", h, f, {"id": id, "at": at})
	if s.has("cost"):
		h.hp = maxf(1.0, h.hp - h.hp_max * s.cost)
	for b in s.get("self", {}):
		for q in heroes:
			if q == h or (s.has("team") and q.alive() and q.pos.distance_to(h.pos) < s.team):
				q.buff[b] = s.self[b]
		if b == "wings":
			h.dash_n = maxi(h.dash_n, 3)
	match s.what:
		"rush":
			h.rush = f
			h.rush_t = 0.0
			h.rush_id = id
		"around":
			if not s.get("free", false):
				h.busy = wait
			if s.get("taunt", false):
				for g in alive():
					g.tgt = h
			for i in hits:
				later.append([wait + i * every, func(): _area(h, h.pos, s, id, 1.0, i, hits)])
		"at":
			h.busy = minf(wait, 0.4)
			for i in hits:
				later.append([wait + i * every, func():
					if f.alive() and (i == 0 or s.get("follow", false)) and id != "meteor":
						at = f.pos
					elif s.get("follow", false):
						var g := target(h, 9.0)
						at = g.pos if g else at
					_area(h, at, s, id, 1.0, i, hits)])
		"line":
			h.busy = wait + 0.05
			later.append([wait, func(): _line(h, s, id)])
		"chain":
			h.busy = wait
			later.append([wait, func(): _leap_bolt(h, f, s, id)])
		"hook":
			h.busy = wait + 0.1
			for g in alive(): # the farthest within reach
				if g.pos.distance_to(h.pos) < 9.0 and g.pos.distance_to(h.pos) > f.pos.distance_to(h.pos):
					f = g
			later.append([wait, func():
				if not f.alive() or not h.alive():
					return
				var from := f.pos
				h.yaw = yaw_to(f.pos - h.pos)
				if not f.k.has("boss"):
					f.pos = _bound(h.pos + fwd(h.yaw) * (1.3 + f.k.rad), f.k.rad)
				_emit("area", h, f, {"id": id, "at": f.pos, "r": 1.4, "from": from, "i": 0, "n": 1})
				_strike(h, f, s, id)])
		"step":
			h.safe_t = 0.9
			h.busy = 0.75
			var n := 0
			for g in alive().slice(0, 5):
				later.append([0.10 + n * 0.13, func():
					if g.alive() and h.alive():
						var from := h.pos
						h.pos = _bound(g.pos + (g.pos - h.pos).normalized() * 1.4, 0.35)
						h.yaw = yaw_to(g.pos - h.pos)
						_emit("area", h, g, {"id": id, "at": g.pos, "r": 1.4, "from": from, "i": 0, "n": 1})
						_strike(h, g, s, id)])
				n += 1
		"summon":
			h.busy = wait
			later.append([wait, func():
				for i in s.n:
					var a: float = h.yaw + PI + (i - (s.n - 1) * 0.5) * 0.9
					minions.append({"pos": _bound(h.pos + Vector2(sin(a), cos(a)) * 1.9, 0.35), "yaw": h.yaw, "t": s.t + 0.15 * i, "by": h, "hit": 0.8 + 0.2 * i, "n": rng.randi(), "dmg": s.dmg, "bite": 0.0})
				_emit("area", h, null, {"id": id, "at": h.pos, "r": 2.6, "i": 0, "n": 1})])
		"shot":
			h.busy = wait
			later.append([wait, func():
				var n: int = s.get("count", 1)
				var y := yaw_to(f.pos - h.pos) if f and f.alive() else h.yaw
				for i in n:
					_shoot(h, y + (i - (n - 1) * 0.5) * (0.22 if not s.has("home") else 0.7), id, s.speed)])
		"buff":
			match s.get("buff", ""):
				"":
					pass
				"heal":
					for q in heroes:
						if q.alive() and q.pos.distance_to(h.pos) < s.team:
							q.hp = minf(q.hp_max, q.hp + q.hp_max * (0.32 if q == h else 0.24) * (1.0 + 0.08 * (h.trained.get(id, 1) - 1)))
							_emit("healed", q, null)
				"clone":
					decoys.append([h.pos, s.t, h])
				"aegis":
					for q in heroes:
						if q == h or (s.has("team") and q.alive() and q.pos.distance_to(h.pos) < s.team):
							q.buff.aegis = s.t
				_:
					h.buff[s.buff] = s.t * (1.0 + 0.08 * (h.trained.get(id, 1) - 1))
	return true

## Everyone in a lane in front of the hero.
func _line(h: Hero, s: Dictionary, id: String) -> void:
	if not h.alive() or over:
		return
	var d := fwd(h.yaw)
	_emit("area", h, null, {"id": id, "at": h.pos + d * s.len * 0.5, "r": s.wide, "from": h.pos, "to": h.pos + d * s.len, "i": 0, "n": 1})
	for f in alive():
		var v: Vector2 = f.pos - h.pos
		var x := v.dot(d)
		if x > -0.3 and x < s.len + f.k.rad and absf(v.cross(d)) < s.wide + f.k.rad:
			if s.has("push") and not f.k.has("boss"):
				f.pos = _bound(f.pos + d * minf(s.push * 0.35, s.len + 1.0 - x), f.k.rad)
			_strike(h, f, s, id)
			if over:
				return

func _leap_bolt(h: Hero, f: Foe, s: Dictionary, id: String) -> void:
	var seen := []
	var from := h.pos
	for i in s.n:
		if f == null or over:
			return
		seen.append(f)
		_emit("area", h, f, {"id": id, "at": f.pos, "r": 1.2, "from": from, "i": i, "n": s.n})
		from = f.pos
		var g := f
		f = null
		for q in alive():
			if not q in seen and q != g and q.pos.distance_to(from) < 5.5 and (f == null or q.pos.distance_to(from) < f.pos.distance_to(from)):
				f = q
		_strike(h, g, s, id, pow(0.9, i))

## Into the shape of a god: strong for a while, with other skills under the thumb.
func ascend(h: Hero = null) -> bool:
	if h == null:
		h = me
	if not h.relic or h.god_m < 100.0 or h.god_t > 0.0 or not live or over or not h.alive() or h.rush:
		return false
	h.god_m = 0.0
	h.god_t = R.GOD_T
	h.safe_t = 1.3
	h.busy = 0.75
	h.hurt_t = 0.0
	h.blocking = false
	h.pend.clear()
	h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.25)
	h.skills = h.gods if not h.gods.is_empty() else h.plain
	for i in h.gods:
		h.cd[i] = 0.0
	_emit("god", h, null, {"on": true})
	later.append([0.42, func():
		for f in alive():
			if f.pos.distance_to(h.pos) < 5.0:
				if not f.k.has("boss"):
					f.pos = _bound(f.pos + (f.pos - h.pos).normalized() * 1.4, f.k.rad)
				_damage(h, f, h.atk * 2.0, "god")
				_stagger(h, f, 1.0)
				if over:
					return])
	return true

func _shoot(h: Hero, y: float, id: String, speed: float, k := 1.0) -> void:
	shots.append({"pos": h.pos + fwd(y) * 0.6, "dir": fwd(y), "speed": speed, "t": 0.0, "hit": [], "id": id, "by": h, "k": k, "n": shots.size() + rng.randi()})

func _area(h: Hero, at: Vector2, s: Dictionary, id: String, k := 1.0, i := 0, n := 1) -> void:
	if not h.alive() or over:
		return
	_emit("area", h, null, {"id": id, "at": at, "r": s.r, "i": i, "n": n})
	for f in alive():
		var v: Vector2 = f.pos - at
		if v.length() > s.r + f.k.rad * 0.5:
			continue
		if s.get("front", false) and absf(angle_difference(h.yaw, yaw_to(v))) > 1.3:
			continue
		if s.has("pull") and not f.k.has("boss"):
			var stop: float = 0.4 if s.what == "at" else 1.5
			if v.length() > stop:
				f.pos = _bound(at + v.normalized() * maxf(stop, v.length() - s.pull * (0.28 if n > 1 else 1.0)), f.k.rad)
		_strike(h, f, s, id, k)
		if over:
			return

func _strike(h: Hero, f: Foe, s: Dictionary, id: String, k := 1.0) -> void:
	var x: float = h.atk * s.dmg * k * h.power
	if s.has("exec") and f.hp < f.hp_max * s.exec[0]:
		x *= s.exec[1]
	_damage(h, f, x, id)
	if s.has("drain"):
		h.hp = minf(h.hp_max, h.hp + minf(x, h.hp_max * 0.5) * s.drain)
	if not f.alive():
		return
	if s.has("mark"):
		f.mark = s.mark
	if s.has("slow"):
		f.slow = s.slow
	if s.has("burn"):
		f.burn = s.burn
	_poise(h, f, s.get("poise", 0.0) * k)
	if s.has("stun"):
		_stagger(h, f, s.stun)

func use_super(h: Hero = null) -> bool:
	if h == null:
		h = me
	if h.super_m < 100.0 or not live or over or not h.can_act():
		return false
	h.super_m = 0.0
	h.safe_t = 0.7
	h.blocking = false
	_emit("super", h, null)
	if h.perks.has("starheal"):
		h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.15)
		_emit("healed", h, null)
	h.busy = 0.45
	for f in alive(): # nobody walks out of it
		if f.pos.distance_to(h.pos) < 7.0 and f.st != S.ROAR:
			_stagger(h, f, 0.6)
	later.append([R.SUPER_T[h.cls], func():
		for f in alive():
			if f.pos.distance_to(h.pos) < (5.4 if h.cls != "mage" else 7.0):
				_damage(h, f, h.atk * R.SUPER, "super")
				if over:
					return
				if f.alive() and f.st != S.ROAR:
					_break(h, f, 2.8)])
	return true

# ---------------------------------------------------------------- damage
func _stagger(h: Hero, f: Foe, d: float) -> void:
	if f.st in [S.DEAD, S.ROAR, S.BROKEN]:
		return
	if f.firm > 0.0 or (f.st == S.OPEN and f.dur - f.t > d):
		return
	f.parry_q = 0
	f.firm = d + 4.0
	_go(f, S.OPEN, d)
	_emit("open", h, f, {"time": d})

func _poise(h: Hero, f: Foe, x: float) -> void:
	if f.st in [S.DEAD, S.ROAR, S.BROKEN]:
		return
	f.poise -= x * ((0.75 if f.k.has("boss") else 1.0) if f.k.has("big") else 1.5) / (1.0 + 0.25 * (heroes.size() - 1))
	if f.poise <= 0.0:
		_break(h, f, 3.0)

func _break(h: Hero, f: Foe, d: float) -> void:
	f.poise = 100.0
	f.parry_q = 0
	_go(f, S.BROKEN, d)
	_emit("broken", h, f, {"time": d})

func _damage(h: Hero, f: Foe, x: float, kind: String, dir := Vector2.ZERO) -> void:
	if not f.alive() or over:
		return
	if h:
		if h.has("rage"):
			x *= 1.5
		if h.has("fury"):
			x *= 1.8
		if h.has("might"):
			x *= 1.25
		if h.god_t > 0.0:
			x *= 1.25
		if f.mark > 0.0:
			x *= 1.35
		if h.ai:
			x *= 0.5
		if rng.randf() < h.crit and kind != "super":
			x *= 1.7
			if kind in ["slash", "orb"]:
				kind = "crit"
				if h.perks.has("arcing"):
					for g in alive():
						if g != f and g.pos.distance_to(f.pos) < 4.0:
							later.append([0.06, func():
								if g.alive():
									_emit("spark", h, g, {"at": g.pos, "from": f.pos, "kind": "arcing"})
									_damage(h, g, h.atk * 0.8, "zap")])
							break
	if f.st == S.ROAR:
		x *= 0.1
	if h == me and h and rule.get("one", false):
		x = f.hp + 1.0
	f.hp = maxf(1.0 if rule.get("dummy", false) else 0.0, f.hp - x)
	if rule.get("dummy", false) and f.hp < f.hp_max * 0.05:
		f.hp = f.hp_max
	stat.team += x
	if h:
		if h == me:
			stat.dmg += x
		_fill(h, minf(x * 0.08 / (1.0 + 0.13 * (h.lvl - 1)), 12.0))
		if h.has("drain") and h.alive():
			h.hp = minf(h.hp_max, h.hp + minf(x * 0.25, h.hp_max * 0.06))
	_emit("ehit", h, f, {"dmg": x, "kind": kind, "chain": h.chain if h else 0, "dir": dir})
	if f.hp <= 0.0:
		_go(f, S.DEAD, 0.0)
		f.vel = Vector2.ZERO
		f.token = false
		if alive().is_empty():
			over = true
			_emit("win", h, f)
		else:
			_emit("kill", h, f)
	elif f.k.has("big") and f.phase == 1 and f.hp <= f.hp_max * 0.5 and f.st != S.BROKEN:
		_roar(f)

func _roar(f: Foe) -> void:
	f.phase = 2
	f.parry_q = 0
	f.poise = 100.0
	_go(f, S.ROAR, 1.5)
	_emit("roar", null, f)

func _land(h: Hero, v: Vector2) -> void:
	if h.cls == "mage":
		_shoot(h, h.yaw, "orb", 15.0)
		return
	var f := target(h, h.k.reach)
	if f == null:
		return
	_cut(h, f, v, 1.0)
	if h.cls == "great": # the long blade catches neighbours too
		for g in alive():
			if g != f and g.pos.distance_to(h.pos) < h.k.reach and absf(angle_difference(h.yaw, yaw_to(g.pos - h.pos))) < 1.2:
				_cut(h, g, v, 0.6)

func _cut(h: Hero, f: Foe, v: Vector2, k: float) -> void:
	var m := 0.0
	var wall: bool = f.k.has("wall") and not f.st in [S.OPEN, S.BROKEN]
	var behind := absf(angle_difference(f.yaw, yaw_to(h.pos - f.pos))) > 1.7
	match f.st:
		S.OPEN: m = 1.0
		S.BROKEN: m = 1.6
		S.REC: m = 0.5
		S.WIND: m = 0.35
		S.STRIKE: m = 0.25
	if wall:
		m = 0.0
	if behind and f.st != S.BROKEN:
		m = maxf(m, 1.0) * h.k.back
	if h.has("hide"):
		m = maxf(m, 1.0) * 2.6
		h.buff.hide = 0.0
	if m == 0.0:
		f.guard_hits += 1
		h.chain = 0
		_emit("clink", h, f, {"dir": v})
		if f.guard_hits >= 2:
			f.tgt = h
			f.t = maxf(f.t, f.dur)
			f.cool = 0.0
		return
	if h.chain_t > 0.0 and v.dot(h.last_dir) < 0.6:
		h.chain += 1
	else:
		if h.chain_t > 0.0 and h.cls != "swift":
			m *= 0.7
		h.chain = 1
	if h == me:
		stat.best = maxi(stat.best, h.chain)
	h.last_dir = v
	h.chain_t = 1.0
	m *= (1.0 + minf(h.chain - 1, 10) * 0.08) * k
	var kind := "slash"
	if h.counter > 0.0:
		m *= 1.9
		h.counter = 0.0
		kind = "crit"
	elif behind and f.st != S.BROKEN:
		kind = "back"
	elif f.st == S.BROKEN and h.chain % 5 == 0:
		kind = "crit"
	if h.has("poison"):
		f.venom = 4.0
	if h.perks.has("foxfire"):
		f.burn = maxf(f.burn, 2.5)
	_five(h, f)
	_damage(h, f, h.atk * m * rng.randf_range(0.93, 1.07), kind, v)

## Some weapons do something at every fifth hit.
func _five(h: Hero, f: Foe) -> void:
	if not (h.perks.has("dragon") or h.perks.has("starfall")):
		return
	h.hits5 += 1
	if h.hits5 >= 5:
		h.hits5 = 0
		if h.perks.has("dragon"):
			_shoot(h, yaw_to(f.pos - h.pos), "dragon", R.SKILL.dragon.speed)
		else:
			later.append([0.22, func(): _area(h, f.pos, R.SKILL.star, "star")])

func _impact(f: Foe) -> void:
	var dm: float = f.dmg * f.a.dmg
	if f.a.has("shot"):
		for i in f.a.shot:
			var y: float = f.yaw + (i - (f.a.shot - 1) * 0.5) * 0.24
			bolts.append({"pos": f.pos + fwd(y) * (f.k.rad + 0.3), "dir": fwd(y), "t": 0.0, "by": f, "dmg": dm, "seen": [], "n": bolts.size() + rng.randi()})
		_go(f, S.REC, 0.5 * pace(f))
		return
	if f.a.has("around"):
		_emit("slam", null, f, {"r": reach(f)})
	if f.parry_q > 0 and f.parry_by and f.parry_by.alive():
		var h := f.parry_by
		var perfect := f.parry_q == 2
		if h == me:
			stat.parry += 1
			stat.perfect += 1 if perfect else 0
		_fill(h, (13.0 if perfect else 8.0))
		f.parry_q = 0
		h.slash_t = 0.0
		h.last_dir = Vector2.ZERO
		if h.cls == "great":
			h.counter = 2.0
		h.wave = h.perks.has("sunwave")
		_emit("parry", h, f, {"perfect": perfect, "dir": f.a.dir})
		_poise(h, f, 27.0 if perfect else 17.0)
	else:
		var any := false
		for d in decoys:
			if d[0].distance_to(f.pos) < reach(f) and f.tgt == d[2]:
				any = true
		for h in heroes:
			if not h.alive():
				continue
			if not in_blade(f, h):
				if h == f.tgt and h.pos.distance_to(f.pos) < reach(f) + 1.6:
					_dodged(h, f, 9.0)
				continue
			any = true
			if (h.dash_t >= 0.0 and h.dash_t < 0.30) or h.safe_t > 0.0 or h.rush or h.has("hide"):
				_dodged(h, f, 11.0)
			elif h.has("aegis"):
				_emit("blocked", h, f, {"aegis": true})
				_poise(h, f, 12.0)
			elif h.blocking and h.cls == "swift":
				_riposte(h, f)
				if over:
					return
			elif h.blocking and h.cls == "tank" and h.shield > 0.0 and absf(angle_difference(h.yaw, yaw_to(f.pos - h.pos))) < 1.5:
				h.shield = maxf(0.0, h.shield - dm * (2.8 if f.heavy() else 1.9) / (1.0 + 0.08 * (h.lvl - 1)) * (1.0 - h.def))
				_fill(h, 5.0)
				if h.shield <= 0.0:
					h.blocking = false
				_emit("blocked", h, f, {"broke": h.shield <= 0.0})
				_poise(h, f, 13.0)
				if h.perks.has("scales"):
					_area(h, h.pos, R.SKILL.scales, "scales")
					if over:
						return
				if h.perks.has("mirror"):
					_damage(h, f, h.atk * 1.3, "mirror")
					if over:
						return
			else:
				f.clean = false
				_hurt(h, f, dm * (0.8 if h.cls == "tank" else 1.0))
		if not any or f.st == S.STRIKE:
			_emit("follow", null, f)
	if f.st == S.STRIKE and not over:
		_go(f, S.REC, 0.26 * pace(f))

func _dodged(h: Hero, f: Foe, poise: float) -> void:
	if h == me:
		stat.dodge += 1
	_fill(h, 5.0)
	_emit("missed", h, f)
	_poise(h, f, poise)

func _hurt(h: Hero, f: Foe, x: float) -> void:
	if h.ai:
		x *= 0.7
	x *= 1.0 - minf(h.def + (0.3 if h.perks.has("jadeskin") and h.hp < h.hp_max * 0.35 else 0.0), 0.75)
	if h.has("stone"):
		x *= 0.5
	if h.god_t > 0.0:
		x *= 0.65
	if h.has("thorn") and f.alive():
		_emit("spark", h, f, {"at": f.pos, "from": h.pos, "kind": "thorn"})
		_damage(h, f, maxf(x * 1.5, h.atk * 1.5), "mirror")
		if over:
			return
	if rule.get("god", false):
		x = 0.0
	var firm := h.cls == "great" and h.blocking and not f.heavy() # a wind-up is not broken by a light blow
	if firm:
		x *= 0.7
	h.hp = maxf(0.0, h.hp - x)
	if h.hp <= 0.0 and h.has("scarab"):
		h.buff.erase("scarab")
		h.hp = h.hp_max * 0.5
		h.safe_t = 1.4
		_emit("rose", h, null)
	if h.hp <= 0.0 and h.perks.has("phoenix") and not h.rose:
		h.rose = true
		h.hp = h.hp_max * 0.35
		h.safe_t = 1.2
		_emit("rose", h, null)
	if h.perks.has("ward") and h.ward_cd <= 0.0 and x > h.hp_max * 0.15:
		h.ward_cd = 18.0
		h.buff.aegis = 2.5
	if h == me:
		stat.hurt += 1
	if firm and h.hp > 0.0:
		_emit("hurt", h, f, {"dmg": x, "dir": f.a.get("dir", Vector2.ZERO), "firm": true})
		return
	h.hurt_t = 0.32
	h.charge = 0.0
	h.slash_t = 0.0
	h.busy = 0.0
	h.blocking = false
	h.charge = 0.0
	h.pend.clear()
	h.chain = 0
	_fill(h, 6.0)
	h.pull = (h.pos - f.pos).normalized() * 3.6
	h.pull_t = 0.16
	_emit("hurt", h, f, {"dmg": x, "dir": f.a.get("dir", Vector2.ZERO)})
	if h.hp <= 0.0:
		h.down_t = DOWN_T
		h.vel = Vector2.ZERO
		h.buff.clear()
		h.rush = null
		if h.god_t > 0.0:
			_mortal(h)
		var left := standing()
		if left.is_empty():
			over = true
			_emit("lose", h, f)
		else:
			_emit("down", h, f)
			if h == me:
				take(left[0].id)
				h.ai = true

# ---------------------------------------------------------------- time
func step(dt: float) -> void:
	if not live or over:
		return
	stat.time += dt
	if rule.get("sup", false):
		me.super_m = 100.0
		me.god_m = 100.0
	if rule.get("cd", false):
		for q in me.cd:
			me.cd[q] = minf(me.cd[q], 0.35)
		me.dash_n = me.dashes
	for q in later.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			later.erase(q)
			q[1].call()
			if over:
				return
	for h in heroes:
		if h.alive():
			if h.ai:
				_mind(h, dt)
			_hero(h, dt)
		else:
			h.down_t -= dt
			if h.down_t <= 0.0:
				h.hp = h.hp_max * 0.4
				h.safe_t = 1.0
				h.hurt_t = 0.0
				_emit("up", h, null)
		if over:
			return
	for w in shots.duplicate():
		_shot(w, dt)
		if over:
			return
	for w in bolts.duplicate():
		_bolt(w, dt)
		if over:
			return
	for d in decoys.duplicate():
		d[1] -= dt
		if d[1] <= 0.0:
			decoys.erase(d)
	for m in minions.duplicate():
		_minion(m, dt)
		if over:
			return
	_tokens(dt)
	for f in foes:
		if over:
			return
		if f.alive():
			f.slow = maxf(0.0, f.slow - dt)
			f.mark = maxf(0.0, f.mark - dt)
			_foe(f, dt * (0.5 if f.slow > 0.0 else 1.0))
	for f in alive():
		_keep(f, dt)
	for a in standing():
		for b in standing():
			if a.id < b.id:
				var v: Vector2 = b.pos - a.pos
				if v.length() < 0.85:
					var u := (v.normalized() if v.length() > 0.01 else Vector2(1, 0)) * (0.85 - v.length())
					if a == me:
						b.pos = _bound(b.pos + u, 0.35)
					elif b == me:
						a.pos = _bound(a.pos - u, 0.35)
					else:
						a.pos = _bound(a.pos - u * 0.5, 0.35)
						b.pos = _bound(b.pos + u * 0.5, 0.35)

func _mortal(h: Hero) -> void:
	h.god_t = 0.0
	h.skills = h.plain
	_emit("god", h, null, {"on": false})

## One of the raised dead: walks up to the nearest foe and hacks at it.
func _minion(m: Dictionary, dt: float) -> void:
	m.t -= dt
	m.bite = maxf(0.0, m.bite - dt)
	if m.t <= 0.0:
		minions.erase(m)
		_emit("crumble", m.by, null, {"at": m.pos})
		return
	var f: Foe = null
	for g in alive():
		if f == null or g.pos.distance_to(m.pos) < f.pos.distance_to(m.pos):
			f = g
	if f == null or m.t > R.SKILL.g_dead.t - 0.6:
		return
	var v: Vector2 = f.pos - m.pos
	m.yaw = rotate_toward(m.yaw, yaw_to(v), dt * 9.0)
	if v.length() > f.k.rad + 1.0:
		m.pos = _bound(m.pos + v.normalized() * 3.3 * dt, 0.3)
	for o in minions:
		if o != m and o.pos.distance_to(m.pos) < 0.7:
			m.pos = _bound(m.pos + (m.pos - o.pos).normalized() * dt * 2.0 + Vector2(0.002, 0), 0.3)
	m.hit -= dt
	if m.hit <= 0.0 and v.length() < f.k.rad + 1.5:
		m.hit = 1.1
		m.bite = 0.5
		_damage(m.by, f, m.by.atk * m.dmg * m.by.power, "bone")
		if f.alive():
			_poise(m.by, f, 4.0)

func _shot(w: Dictionary, dt: float) -> void:
	w.t += dt
	if R.SKILL.get(w.id, {}).has("home"):
		var g := target(w.by, 12.0) if w.t > 0.25 else null
		if g:
			w.dir = w.dir.slerp((g.pos - w.pos).normalized(), minf(1.0, dt * 7.0)).normalized()
	w.pos += w.dir * w.speed * dt
	var s: Dictionary = R.SKILL.get(w.id, {"dmg": 1.15, "poise": 3.0})
	for f in alive():
		if f in w.hit or f.pos.distance_to(w.pos) > (1.35 if s.has("pierce") else f.k.rad + 0.35):
			continue
		w.hit.append(f)
		var h: Hero = w.by
		if w.id == "orb":
			var m := 1.15 * (1.5 if f.st == S.BROKEN else (1.15 if f.st == S.OPEN else 0.9))
			h.chain = h.chain + 1 if h.chain_t > 0.0 else 1
			h.chain_t = 1.4
			if h == me:
				stat.best = maxi(stat.best, h.chain)
			_five(h, f)
			_damage(h, f, h.atk * m * (1.0 + minf(h.chain - 1, 10) * 0.05) * (1.0 + (h.power - 1.0) * 0.6), "orb")
			_poise(h, f, 3.0)
		elif s.has("burst"):
			_emit("area", h, f, {"id": w.id, "at": w.pos, "r": s.burst})
			for g in alive():
				if g.pos.distance_to(w.pos) < s.burst:
					_strike(h, g, s, w.id, w.k)
		else:
			_strike(h, f, s, w.id, w.k)
		if w.id == "disk": # bounces on to the next foe
			var nx: Foe = null
			for g in alive():
				if not g in w.hit and (nx == null or g.pos.distance_to(w.pos) < nx.pos.distance_to(w.pos)):
					nx = g
			if nx:
				w.dir = (nx.pos - w.pos).normalized()
				w.t = 0.2
				return
		if not s.has("pierce"):
			shots.erase(w)
			return
		if over:
			return
	if w.t > (0.95 if w.id != "g_ghost" else 2.2) or w.pos.length() > 9.5:
		shots.erase(w)

## A foe's shot: step aside, take it on the shield, or cut it out of the air.
func _bolt(w: Dictionary, dt: float) -> void:
	w.t += dt
	w.pos += w.dir * 8.5 * dt
	if w.t > 1.6 or w.pos.length() > 9.5:
		bolts.erase(w)
		return
	for h in heroes:
		if not h.alive() or h in w.seen or h.pos.distance_to(w.pos) > 0.62:
			continue
		w.seen.append(h)
		var face: bool = absf(angle_difference(h.yaw, yaw_to(-w.dir))) < 1.4
		if (h.dash_t >= 0.0 and h.dash_t < 0.30) or h.safe_t > 0.0 or h.rush or h.has("hide"):
			_dodged(h, w.by, 0.0)
			continue
		if h.has("aegis"):
			_emit("blocked", h, w.by, {"aegis": true})
		elif h.perks.has("orbit") and h.orbit_t <= 0.0:
			h.orbit_t = 8.0
			_emit("blocked", h, w.by, {"aegis": true})
		elif h.blocking and h.cls == "swift":
			_emit("deflect", h, w.by, {"at": w.pos})
			_fill(h, 5.0)
		elif h.blocking and h.cls == "tank" and h.shield > 0.0 and face:
			h.shield = maxf(0.0, h.shield - w.dmg * 0.9)
			if h.shield <= 0.0:
				h.blocking = false
			_emit("blocked", h, w.by, {"broke": h.shield <= 0.0})
		elif h.slash_t > 0.0 and h.cls != "mage" and face:
			_emit("deflect", h, w.by, {"at": w.pos})
			_fill(h, 5.0)
			if h == me:
				stat.parry += 1
		else:
			_hurt(h, w.by, w.dmg)
		bolts.erase(w)
		return

func _bound(p: Vector2, r: float) -> Vector2:
	for q in POSTS:
		var v: Vector2 = p - q[0]
		if v.length() < q[1] + r:
			p = q[0] + v.normalized() * (q[1] + r)
	return p.limit_length(ARENA_R - r)

func _hero(h: Hero, dt: float) -> void:
	h.hurt_t = maxf(0.0, h.hurt_t - dt)
	h.slash_t = maxf(0.0, h.slash_t - dt)
	h.safe_t = maxf(0.0, h.safe_t - dt)
	h.busy = maxf(0.0, h.busy - dt)
	h.counter = maxf(0.0, h.counter - dt)
	h.hold_cd = maxf(0.0, h.hold_cd - dt)
	h.ward_cd = maxf(0.0, h.ward_cd - dt)
	h.orbit_t = maxf(0.0, h.orbit_t - dt)
	if h.regen > 0.0:
		h.hp = minf(h.hp_max, h.hp + h.hp_max * h.regen * dt)
	if h.god_t > 0.0:
		h.god_t -= dt
		if h.god_t <= 0.0:
			_mortal(h)
	elif h.relic:
		h.god_m = minf(100.0, h.god_m + dt * 1.2)
	if h.blocking:
		if h.cls == "swift":
			h.shield -= dt * 34.0
			if h.shield <= 0.0:
				h.shield = 0.0
				block(false, h)
		elif h.cls != "tank":
			h.charge = minf(1.0, h.charge + dt / (1.05 if h.cls == "mage" else 0.85))
	if h.perks.has("shards"):
		h.shard_t -= dt
		if h.shard_t <= 0.0:
			h.shard_t = 1.8
			var g := target(h, 9.0)
			if g:
				_shoot(h, yaw_to(g.pos - h.pos), "shard", R.SKILL.shard.speed)
	if h.dash_n < h.dashes:
		h.dash_cd -= dt * (3.0 if h.has("wings") else 1.0)
		if h.dash_cd <= 0.0:
			h.dash_n += 1
			h.dash_cd = h.k.dash_cd if h.dash_n < h.dashes else 0.0
	for b in h.buff.keys():
		h.buff[b] -= dt
		if h.buff[b] <= 0.0:
			h.buff.erase(b)
	for s in h.cd:
		h.cd[s] = maxf(0.0, h.cd[s] - dt)
	if not h.blocking:
		h.shield = minf(100.0, h.shield + dt * (5.0 if h.cls == "tank" else 14.0))
	if h.chain_t > 0.0:
		h.chain_t -= dt
		if h.chain_t <= 0.0:
			h.chain = 0
	if h.dash_t >= 0.0:
		h.dash_t += dt
		h.vel = h.dash_dir * DASH_V if h.cls != "mage" else Vector2.ZERO
		h.yaw = yaw_to(h.dash_dir) if h.cls != "mage" else h.yaw
		if h.dash_t >= DASH_T:
			h.dash_t = -1.0
			h.vel = h.dash_dir * h.k.walk * h.walk
	elif h.rush:
		_rush(h, dt)
	elif h.pull_t > 0.0:
		h.pull_t -= dt
		h.vel = h.pull
	else:
		var sp: float = h.k.walk * h.walk
		if h.slash_t > 0.0 or h.blocking:
			sp *= 0.45
		if h.hurt_t > 0.0 or h.busy > 0.0:
			sp = 0.0
		if h.has("hide") or h.has("wings"):
			sp *= 1.25
		if h.god_t > 0.0:
			sp *= 1.1
		h.vel = h.vel.lerp(h.move.limit_length(1.0) * sp, 1.0 - exp(-dt * 14.0))
	h.pos = _bound(h.pos + h.vel * dt, 0.35)
	# run where you go, look at the foe when you stop, strike or guard
	if h.dash_t < 0.0 and h.rush == null and h.slash_t <= 0.0 and h.busy <= 0.0:
		var f := target(h, 6.5)
		if h.vel.length() > 1.4 and not h.blocking:
			h.yaw = rotate_toward(h.yaw, yaw_to(h.vel), dt * 13.0)
		elif f:
			h.yaw = rotate_toward(h.yaw, yaw_to(f.pos - h.pos), dt * 9.0)
	for q in h.pend.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			h.pend.erase(q)
			_land(h, q[1])

func _rush(h: Hero, dt: float) -> void:
	h.rush_t += dt
	var f := h.rush
	var s: Dictionary = R.SKILL[h.rush_id]
	var to := f.pos - h.pos
	h.vel = to.normalized() * (17.0 if not s.has("high") else maxf(9.0, to.length() / maxf(0.5 - h.rush_t, 0.05)))
	h.yaw = yaw_to(to)
	if (to.length() < 1.7 and (not s.has("high") or h.rush_t > 0.42)) or h.rush_t > 0.6 or not f.alive():
		h.rush = null
		h.vel = Vector2.ZERO
		h.safe_t = 0.15
		if to.length() < 2.4 and f.alive():
			if s.has("through"):
				h.pos = _bound(f.pos + to.normalized() * 1.5, 0.35)
				h.yaw = yaw_to(-to)
			_emit("area", h, f, {"id": h.rush_id, "at": f.pos, "r": 1.6})
			for g in alive():
				if g == f or (s.has("high") and g.pos.distance_to(f.pos) < 2.2):
					_strike(h, g, s, h.rush_id)

## A companion: keeps its distance, answers blows aimed at it, strikes when a foe is open or looking away.
func _mind(h: Hero, dt: float) -> void:
	h.think -= dt
	var f := target(h)
	if f == null:
		h.move = Vector2.ZERO
		return
	# spread out: prefer a foe the player is not already fighting
	if h.think <= 0.0:
		h.think = rng.randf_range(0.5, 0.9)
		if rng.randf() < 0.3:
			h.side = -h.side
	var to := f.pos - h.pos
	var d := to.length()
	var n := to.normalized()
	var want := 5.6 if h.cls == "mage" else 2.0
	var threat: Foe = null
	for g in foes:
		if g.tti() < 1.2 and in_blade(g, h) and (threat == null or g.tti() < threat.tti()):
			threat = g
	if threat:
		if not h.plan.has(threat.id):
			h.plan[threat.id] = {"at": rng.randf_range(0.10, 0.34), "how": rng.randf()}
		var p: Dictionary = h.plan[threat.id]
		var away := (h.pos - threat.pos).normalized()
		if h.cls == "tank" and p.how < 0.85:
			h.move = Vector2.ZERO
			if not h.blocking and threat.tti() < 0.6:
				h.yaw = yaw_to(threat.pos - h.pos)
				block(true, h)
			return
		if h.cls == "swift" and p.how < 0.25 and h.shield > 25.0:
			h.move = Vector2.ZERO
			if not h.blocking and threat.tti() < 0.2:
				block(true, h)
			return
		if threat.tti() < p.at:
			if threat.heavy() or h.cls == "mage" or p.how > 0.55:
				if p.how < 0.88:
					h.move = away.rotated(h.side * 1.0)
					dash(h)
			elif p.how < 0.45:
				slash(-threat.a.dir, h)
		elif h.cls == "mage":
			h.move = away
		return
	if h.blocking:
		block(false, h)
	var safe := f.st in [S.OPEN, S.BROKEN, S.REC]
	var behind := absf(angle_difference(f.yaw, yaw_to(-to))) > 1.8
	if h.cls == "mage":
		h.move = n * (1.0 if d > want + 1.0 else (-1.0 if d < want - 1.4 else 0.0)) + Vector2(-n.y, n.x) * h.side * 0.25
		if d < 9.0 and h.slash_t <= 0.0 and h.think < 0.25:
			slash(Vector2(1, 0), h)
	elif safe or behind:
		h.move = n if d > 1.9 else Vector2.ZERO
		if d < h.k.reach + 0.7 and h.slash_t <= 0.0 and h.can_act():
			h.side = -h.side
			slash(Vector2(h.side, rng.randf_range(-0.8, 0.6)), h)
	else:
		# circle toward the foe's back while it is busy with someone else
		h.move = n * clampf((d - want - 0.5) * 1.2, -1.0, 1.0) + Vector2(-n.y, n.x) * h.side * (0.9 if f.tgt != h else 0.35)
	if h.relic and h.god_m >= 100.0 and d < 5.0 and ascend(h):
		pass
	elif h.super_m >= 100.0 and d < 4.0 and f.st == S.IDLE:
		use_super(h)
	elif rng.randf() < dt * 0.55 and h.can_act():
		var hurt := heroes.any(func(q): return q.alive() and q.hp < q.hp_max * 0.5)
		for id in h.skills:
			if h.cd[id] > 0.0:
				continue
			var s: Dictionary = R.SKILL[id]
			if (s.get("buff", "") in ["heal", "aegis"] or s.get("self", {}).has("thorn") or s.has("cost") or id == "g_scarab") and not hurt:
				continue
			if s.what == "around" and d > s.r:
				continue
			if skill(id, h):
				h.cd[id] *= 1.5
				break

# ---------------------------------------------------------------- foes
## Only one foe at a time may swing at the same hero, two when the heroes are badly outnumbered.
func _tokens(dt: float) -> void:
	var taken := {}
	var busy := {}
	var room := 2 if alive().size() > standing().size() * 2 else 1 # a crowd presses harder
	for f in foes:
		f.cool = maxf(0.0, f.cool - dt)
		f.firm = maxf(0.0, f.firm - dt)
		if f.alive() and f.st in [S.WIND, S.STRIKE, S.REC]:
			busy[f.tgt] = busy.get(f.tgt, 0) + 1
			if busy[f.tgt] >= room:
				taken[f.tgt] = f
	for f in foes:
		if not f.alive() or f.st in [S.WIND, S.STRIKE, S.REC]:
			continue
		f.token = false
		if f.st != S.IDLE:
			continue
		if f.tgt == null or not f.tgt.alive() or f.tgt.has("hide") or f.cool <= 0.0:
			f.tgt = _choose(f, taken)
			f.cool = rng.randf_range(3.0, 5.0)
	var by := {}
	for f in foes:
		if f.alive() and f.st == S.IDLE and f.tgt and not taken.has(f.tgt):
			if not by.has(f.tgt) or f.pos.distance_to(f.tgt.pos) + f.far_t * 0.0 < by[f.tgt].pos.distance_to(f.tgt.pos):
				by[f.tgt] = f
	for h in by:
		by[h].token = true

func _choose(f: Foe, taken: Dictionary) -> Hero:
	var best: Hero = null
	var bs := 1e9
	for h in heroes:
		if not h.alive() or h.has("hide"):
			continue
		var d: float = f.pos.distance_to(h.pos) + rng.randf_range(0.0, 1.5)
		if taken.has(h):
			d += 2.5
		if h.cls == "tank":
			d -= 1.6 # the tank draws attention
		for g in foes:
			if g != f and g.alive() and g.tgt == h:
				d += 1.4
		if d < bs:
			bs = d
			best = h
	return best if best else (standing()[0] if not standing().is_empty() else null)

func _aim(f: Foe) -> Vector2:
	for d in decoys:
		if d[2] == f.tgt or f.pos.distance_to(d[0]) < 4.0:
			return d[0]
	return f.tgt.pos

func _foe(f: Foe, dt: float) -> void:
	if f.burn > 0.0 or f.venom > 0.0:
		f.dot += dt
		f.burn -= dt
		f.venom -= dt
		if f.dot > 0.5:
			f.dot = 0.0
			_damage(null, f, me.atk * 0.35, "venom" if f.venom > 0.0 else "burn")
			if not f.alive() or over:
				return
	if f.tgt == null:
		f.tgt = me
	f.t += dt
	var to := _aim(f) - f.pos
	var d := maxf(to.length(), 0.01)
	var n := to / d
	var face := yaw_to(to)
	var want := Vector2.ZERO
	match f.st:
		S.IDLE:
			f.yaw = rotate_toward(f.yaw, face, dt * 3.0)
			if f.token and not rule.get("calm", false):
				if f.k.has("far"):
					want = -n * f.k.walk if d < 4.4 else (n * f.k.walk if d > 6.6 else Vector2(-n.y, n.x) * f.side * 0.6)
				elif d > f.k.reach * 0.72:
					want = n * f.k.walk
				f.far_t = f.far_t + dt if d > 4.0 else 0.0
				if f.t >= f.dur and absf(angle_difference(f.yaw, face)) < 0.4:
					if d < (7.5 if f.k.has("far") else f.k.reach * 0.88):
						_start_combo(f)
					elif f.far_t > 2.2 and d < 6.5:
						f.far_t = 0.0
						_start_combo(f, ["charge"])
			else:
				if fmod(f.t + f.id * 1.7, 5.0) < dt:
					f.side = -f.side
				want = Vector2(-n.y, n.x) * f.side * 0.9
				if d < 3.9:
					want -= n * 1.3
				elif d > 5.2:
					want += n * 1.3
		S.WIND:
			if f.tti() > 0.34:
				f.yaw = rotate_toward(f.yaw, face, dt * (2.4 if f.ci == 0 else 3.4))
			if d > f.k.reach * 0.7 and f.a_name != "charge" and not f.a.has("shot"):
				want = n * (0.7 if f.ci == 0 else 1.9)
			if f.t >= f.dur:
				_go(f, S.STRIKE, STRIKE_T)
				_emit("strike", f.tgt, f, {"name": f.a_name, "dir": f.a.dir, "heavy": f.heavy()})
		S.STRIKE:
			var v: float = {"thrust": 4.0, "charge": 14.0, "cast": 0.0, "fan": 0.0, "slam": 0.4}.get(f.a_name, 1.8)
			if d > 1.5:
				want = fwd(f.yaw) * v
			if f.t >= f.dur:
				_impact(f)
		S.REC:
			if f.t >= f.dur:
				f.ci += 1
				if f.ci < f.combo.size() and (d < f.k.reach + 1.6 or f.k.has("far")) and f.tgt.alive():
					_attack(f)
				elif f.clean:
					var o: float = 1.25 + 0.15 * f.combo.size()
					_go(f, S.OPEN, o)
					_emit("open", null, f, {"time": o})
				else:
					_idle(f, rng.randf_range(0.6, 1.1) * pace(f))
				f.cool = minf(f.cool, 0.6)
		S.OPEN:
			if f.t >= f.dur:
				_idle(f, rng.randf_range(0.6, 1.2) * pace(f))
		S.BROKEN:
			if f.t >= f.dur:
				if f.k.has("big") and f.phase == 1 and f.hp <= f.hp_max * 0.5:
					_roar(f)
				else:
					_idle(f, 0.7)
		S.ROAR:
			if f.t >= f.dur:
				_idle(f, 0.3)
	f.vel = f.vel.lerp(want, 1.0 - exp(-dt * (30.0 if f.st == S.STRIKE else 7.0)))

func _keep(f: Foe, dt: float) -> void:
	f.pos = _bound(f.pos + f.vel * dt, f.k.rad)
	for h in heroes:
		if not h.alive() or h.dash_t >= 0.0 or h.rush:
			continue
		var v: Vector2 = h.pos - f.pos
		var m: float = f.k.rad + 0.62
		if v.length() < m:
			var n := v.normalized() if v.length() > 0.01 else Vector2(0, 1)
			h.pos = _bound(f.pos + n * m, 0.35)
			if h.pos.distance_to(f.pos) < m:
				f.pos = _bound(h.pos - n * m, f.k.rad)
	for g in alive():
		if g.id > f.id:
			var w: Vector2 = g.pos - f.pos
			if w.length() < 1.7:
				var u := (w.normalized() if w.length() > 0.01 else Vector2(1, 0)) * (1.7 - w.length()) * 0.5
				g.pos += u
				f.pos -= u
