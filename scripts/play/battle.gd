extends RefCounted
## The rules of the fight, without a picture: who hits whom, when and how hard. The show (show.gd) listens to "happened".
signal happened(what: String, d: Dictionary)
const S = preload("res://scripts/play/skills.gd")
const SEE := 13.0 # how far a foe notices one
const COMBO := 3.2 # seconds until the count of blows is forgotten
const SLOW := 0.18 # how fast the others are while time stands almost still
const LEASH := 28.0 # and how far from its camp it follows
const AT_ONCE := 2 # so many strike at the same time, the others wait their turn
enum { IDLE, CHASE, WIND, STRIKE, REST, HURT, HOME, DEAD, MARCH, ROAR, BROKEN }

class Hero:
	var id := 0
	var cls := "tank"
	var k := {}
	var lv := 1
	var atk := 1.0
	var crit := 0.12
	var def := 0.0
	var swift := 0.0 # part of the waiting time that is saved
	var skill := {}
	var hp := 1.0
	var hp_max := 1.0
	var cd := {}
	var cool := 0.0 # until the next cut
	var step := 0 # which cut of the chain comes next
	var chain_t := 0.0 # the chain goes on as long as this runs
	var busy := 0.0 # cannot begin anything else
	var slow_t := 0.0 # walks slowly during a cut
	var safe := 0.0 # nothing hits
	var dodged := 0.0 # just got out of the way
	var dash_n := 1
	var dash_cd := 0.0
	var buff := {}
	var calm := 9.0 # seconds since the last blow, given or taken
	var down := 0.0
	func alive() -> bool: return down <= 0.0
	func has(b: String) -> bool: return buff.get(b, 0.0) > 0.0

class Foe:
	var id := 0
	var kind := ""
	var k := {}
	var hp := 1.0
	var hp_max := 1.0
	var pos := Vector3.ZERO
	var home := Vector3.ZERO
	var yaw := 0.0
	var vel := Vector3.ZERO
	var st := IDLE
	var t := 0.0
	var cool := 0.0
	var cut := ""
	var side := 1.0
	var knock := Vector3.ZERO
	var stun := 0.0
	var gone := 0.0
	var lv := 1
	var dmg := 1.0
	var boss := false
	var still := false # a thing, not a being
	var locked := false # cannot be touched yet
	var phase := 1
	var poise := 1.0 # a lord loses its footing when this is used up
	var poise_max := 1.0
	var air := 0.0 # height above the ground while it is thrown up
	var vy := 0.0
	var mv := {} # the move that is being made
	var spots: Array = [] # where it will land
	var dash := Vector3.ZERO
	var goal := Vector3.INF # where it marches
	var jam := 0.0 # seconds without getting on
	var tag := -1 # which seal, or which floor
	var hit_yet := false
	func alive() -> bool: return st != DEAD

var me := Hero.new()
var body: Node3D # the walker
var world: Node3D
var foes: Array[Foe] = []
var shots: Array = [] # {n, id, pos, dir, speed, dmg, t, burst, seek, hit}
var darts: Array = [] # the same for the foes' shots: {n, pos, dir, speed, dmg, t, col}
var marks: Array = [] # {pos, r, t, dmg, foe}: here something will come down
var combo := 0
var combo_t := 0.0
var combo_dmg := 0.0
var slow := 0.0 # seconds for which time stands almost still for the others
var stop := 0.0 # seconds for which everything stands still, for the weight of a blow
var later: Array = [] # [seconds, Callable]
var aim := Vector3.ZERO # where the stick points, zero when it rests
var calm := false # sparring foes that only stand, for the tests
var _n := 0
var rng := RandomNumberGenerator.new()

func be(cls: String) -> void:
	var part := me.hp / me.hp_max
	me.cls = cls
	me.k = S.CLASS[cls]
	me.hp_max = me.k.hp
	me.atk = me.k.atk
	me.hp = me.hp_max * clampf(part, 0.2, 1.0)
	me.cd = {}
	for id in me.k.pick:
		me.cd[id] = 0.0
	me.dash_n = me.k.dashes
	me.step = 0
	me.buff = {}

## What level, things and learning make of the player (profile.stats).
func arm(q: Dictionary) -> void:
	var part := me.hp / me.hp_max
	me.lv = q.lv
	me.atk = q.atk
	me.hp_max = q.hp
	me.crit = q.crit / 100.0
	me.def = q.def / 100.0
	me.swift = q.cd / 100.0
	me.skill = q.skill
	me.hp = me.hp_max * clampf(part, 0.05, 1.0)

func clear() -> void:
	darts.clear()
	marks.clear()
	slow = 0.0
	foes.clear()
	shots.clear()
	later.clear()

func add_foe(kind: String, at: Vector3, lv := 1) -> Foe:
	var f := Foe.new()
	_n += 1
	f.id = _n
	f.kind = kind
	f.k = S.FOE[kind]
	f.lv = lv
	f.boss = f.k.has("boss")
	f.still = f.k.has("still")
	f.hp_max = f.k.hp * pow(1.125, lv - 1)
	f.dmg = f.k.dmg * pow(1.085, lv - 1)
	f.hp = f.hp_max
	f.poise_max = 38.0 if f.boss else 1.0
	f.poise = f.poise_max
	f.pos = at if f.still else Vector3(at.x, world.floor_at(at.x, at.y + 0.6, at.z), at.z)
	f.home = f.pos
	f.yaw = rng.randf() * TAU
	f.cool = rng.randf_range(0.5, 1.6)
	f.side = 1.0 if rng.randf() < 0.5 else -1.0
	foes.append(f)
	return f

static func yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)
static func fwd(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))
static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## The foe one means: near, and in the direction of the stick or of the face.
func target(reach: float) -> Foe:
	var dir := aim if aim.length() > 0.3 else fwd(body.yaw)
	var best: Foe = null
	var bs := 1e9
	for f in foes:
		if not f.alive() or f.locked:
			continue
		var d := f.pos - body.position
		var far: float = maxf(d.length() - f.k.rad, 0.1)
		if far > reach:
			continue
		var s := far + 2.2 * absf(Vector2(dir.x, dir.z).angle_to(Vector2(d.x, d.z))) * (1.0 if aim.length() > 0.3 else 0.6) + (3.0 if f.still else 0.0)
		if s < bs and (f.still or world.ray(body.position + Vector3(0, 1.2, 0), f.pos + Vector3(0, 1.2, 0)) > 0.97):
			bs = s
			best = f
	return best

# ---------------------------------------------------------------- what the player does
func attack() -> bool:
	if not me.alive() or me.cool > 0.0 or me.busy > 0.0 or body.leaping():
		return false
	var h: Dictionary = me.k
	me.calm = 0.0
	if body.riding: # from the air every class throws light
		var g := target(34.0)
		var from: Vector3 = body.position + Vector3(0, 1.0, 0)
		var d: Vector3 = (g.pos + Vector3(0, 1.0, 0) - from).normalized() if g else (fwd(body.yaw) + Vector3(0, -0.12, 0)).normalized()
		me.cool = 0.32
		me.step = (me.step + 1) % 2
		_shot("nova" if me.cls == "mage" else "wave", from + d * 1.2, d, 30.0, 0.9, g, 1.6)
		happened.emit("air_cut", {"dir": d})
		return true
	if me.chain_t <= 0.0:
		me.step = 0
	var i := me.step
	var last: bool = i == h.chain.size() - 1
	me.step = 0 if last else i + 1
	me.cool = h.cut * (1.55 if last else 1.0)
	me.chain_t = me.cool + 0.55
	me.slow_t = me.cool
	var ranged: bool = me.cls == "mage"
	var f := target(h.reach if ranged else 6.0)
	if f:
		body.yaw = yaw_to(f.pos - body.position)
	elif aim.length() > 0.3:
		body.yaw = yaw_to(aim)
	var mult: float = h.mult[i]
	happened.emit("cut", {"name": h.chain[i], "i": i, "last": last, "hit": h.hit, "to": f})
	if ranged:
		later.append([h.hit, func():
			var from: Vector3 = body.position + Vector3(0, 1.25, 0) + fwd(body.yaw) * 0.7
			var d: Vector3 = (f.pos + Vector3(0, 1.1, 0) - from).normalized() if f and f.alive() else fwd(body.yaw)
			_shot("nova" if last else "orb", from, d, 21.0, mult, f, 1.7 if last else 0.0)])
		return true
	if f: # one step into the blow, never through the foe
		var gap: float = flat(f.pos, body.position) - f.k.rad - 1.15
		if gap > 0.1:
			body.leap(body.position + (f.pos - body.position).normalized() * minf(gap, 3.4), h.hit + 0.05)
	later.append([h.hit + 0.02, func(): _swing(h.reach * (1.15 if last else 1.0), 1.25 if not last else 1.75, mult, {"push": 2.6 if last else 0.9, "stun": 0.25 if last else 0.0, "up": 5.4 if last else 0.0, "stop": 0.07 if last else 0.028})])
	return true

func dodge() -> bool:
	if not me.alive() or me.dash_n <= 0 or body.leaping() or body.dashing():
		return false
	me.dash_n -= 1
	if me.dash_cd <= 0.0:
		me.dash_cd = me.k.dash_cd
	var d := aim if aim.length() > 0.3 else (fwd(body.yaw) if body.riding else -fwd(body.yaw))
	var keep: float = body.yaw
	body.dash(d, 0.30 if body.riding else 0.24)
	var back: bool = aim.length() <= 0.3 and not body.riding
	if back: # a hop backwards keeps the face to the foe
		body.yaw = keep
	me.safe = 0.38
	me.dodged = 0.45
	me.busy = 0.0
	me.cool = minf(me.cool, 0.12)
	happened.emit("dodge", {"dir": d, "back": back})
	return true

func ready_skill(id: String) -> bool:
	return me.alive() and me.cd.get(id, 1.0) <= 0.0 and me.busy <= 0.0 and not body.leaping() and not body.riding

func skill(id: String) -> bool:
	if not ready_skill(id):
		return false
	var s: Dictionary = S.SKILL[id]
	var f := target(12.0)
	if f == null and s.what == "at" and id != "split":
		return false
	me.cd[id] = s.cd * (1.0 - me.swift)
	me.calm = 0.0
	if f:
		body.yaw = yaw_to(f.pos - body.position)
	elif aim.length() > 0.3:
		body.yaw = yaw_to(aim)
	var wait: float = s.get("wait", 0.2)
	var at: Vector3 = f.pos if f else body.position + fwd(body.yaw) * 2.6
	at.y = world.floor_at(at.x, at.y + 0.6, at.z)
	match s.what:
		"buff":
			if id == "heal":
				me.hp = minf(me.hp_max, me.hp + me.hp_max * 0.45)
			else:
				me.buff[s.buff] = s.t
			me.busy = 0.25
			happened.emit("skill", {"id": id, "at": body.position})
		"rush":
			var d := at - body.position
			var far := clampf(flat(at, body.position), 2.0, 11.0)
			var dir := Vector3(d.x, 0, d.z).normalized() if f else fwd(body.yaw)
			var to: Vector3 = body.position + dir * (far + (1.9 if s.has("through") else -1.3) if f else 5.0)
			body.leap(to, s.secs, 1.0 if s.has("high") else 0.0)
			me.safe = s.secs + 0.1
			me.busy = s.secs
			happened.emit("skill", {"id": id, "at": at, "secs": s.secs})
			later.append([s.secs, func():
				var o: Vector3 = at if f and s.has("through") else body.position + (dir * 0.8 if not s.has("high") else Vector3.ZERO)
				_area(id, o, s, 0)])
		"around":
			me.busy = wait
			me.slow_t = wait + 0.25
			happened.emit("skill", {"id": id, "at": body.position})
			for i in s.get("hits", 1):
				later.append([wait + i * s.get("every", 0.2), func(): _area(id, body.position, s, i)])
		"at":
			me.busy = minf(wait, 0.45)
			me.slow_t = me.busy + 0.2
			happened.emit("skill", {"id": id, "at": at})
			later.append([wait, func():
				if f and f.alive() and id != "meteor":
					at = f.pos
				_area(id, at, s, 0)])
		"shot":
			me.busy = wait
			me.slow_t = wait + 0.2
			happened.emit("skill", {"id": id, "at": at})
			var n: int = s.get("count", 1)
			for i in n:
				later.append([wait + i * 0.07, func():
					var from: Vector3 = body.position + Vector3(0, 1.25, 0) + fwd(body.yaw) * 0.7
					var d: Vector3 = (f.pos + Vector3(0, 1.0, 0) - from).normalized() if f and f.alive() else fwd(body.yaw)
					_shot(id, from, d.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.16), s.speed, s.dmg, f, s.get("burst", 0.0))])
	return true

func _shot(id: String, from: Vector3, dir: Vector3, speed: float, dmg: float, to: Foe, burst: float) -> void:
	_n += 1
	shots.append({"n": _n, "id": id, "pos": from, "dir": dir, "speed": speed, "dmg": dmg, "t": 0.0, "burst": burst, "seek": to})

func _swing(reach: float, wide: float, mult: float, s: Dictionary) -> void:
	if not me.alive():
		return
	var n := 0
	for f in foes:
		if not f.alive() or f.locked or absf(f.pos.y - body.position.y) > 2.4:
			continue
		var d := f.pos - body.position
		var far := Vector2(d.x, d.z).length()
		if far - f.k.rad < reach and (far < 0.9 or absf(angle_difference(body.yaw, yaw_to(d))) < wide):
			_strike(f, mult, s, body.position)
			n += 1
	happened.emit("swung", {"n": n})

func _area(id: String, at: Vector3, s: Dictionary, i: int) -> void:
	if not me.alive():
		return
	happened.emit("area", {"id": id, "at": at, "r": s.r, "i": i})
	for f in foes:
		if not f.alive() or f.locked or absf(f.pos.y - at.y) > 3.0 or flat(f.pos, at) - f.k.rad > s.r:
			continue
		if s.get("front", false) and flat(f.pos, at) > 1.0 and absf(angle_difference(body.yaw, yaw_to(f.pos - at))) > 1.35:
			continue
		_strike(f, s.dmg * (1.0 + 0.10 * (me.skill.get(id, 1) - 1)), s, at)

func _strike(f: Foe, mult: float, s: Dictionary, from: Vector3) -> void:
	var crit := rng.randf() < me.crit
	var d: float = me.atk * mult * rng.randf_range(0.92, 1.08) * (1.8 if crit else 1.0)
	if me.has("rage"):
		d *= 1.4
	if me.has("hide"): # out of the shadow
		d *= 2.5
		me.buff.hide = 0.0
	if slow > 0.0:
		d *= 1.5
	if f.st == BROKEN:
		d *= 1.35
	d *= 1.0 + minf(combo / 10, 5) * 0.04
	f.hp -= d
	me.calm = 0.0
	combo += 1
	combo_t = COMBO
	combo_dmg += d
	stop = maxf(stop, s.get("stop", 0.02) + (0.03 if crit else 0.0))
	var away := f.pos - from
	away.y = 0
	if not f.still:
		f.knock = (away.normalized() if away.length() > 0.05 else fwd(body.yaw)) * s.get("push", 0.8) * (0.12 if f.boss else 1.0)
	var dead := f.hp <= 0.0
	happened.emit("hit", {"foe": f, "dmg": d, "crit": crit, "dead": dead})
	if dead:
		f.hp = 0.0
		f.st = DEAD
		f.t = 0.0
		if f.boss: # the others lose heart
			darts.clear()
			marks.clear()
		return
	if combo % 15 == 0 and not s.has("storm"): # every fifteenth blow calls down lightning
		var at := f.pos
		later.append([0.10, func():
			happened.emit("area", {"id": "bolt", "at": at, "r": 2.2, "i": 0, "free": true})
			for g in foes:
				if g.alive() and not g.locked and flat(g.pos, at) - g.k.rad < 2.2:
					_strike(g, 1.6, {"storm": true, "stun": 0.4, "stop": 0.06}, at)])
	if f.still:
		return
	if f.boss:
		if f.phase == 1 and f.hp < f.hp_max * 0.5 and f.st != BROKEN:
			f.phase = 2
			f.st = ROAR
			f.t = 0.0
			f.mv = {}
			happened.emit("rage", {"foe": f})
			return
		if f.st != BROKEN and f.st != ROAR:
			f.poise -= mult * (1.0 + s.get("stun", 0.0))
			if f.poise <= 0.0:
				f.st = BROKEN
				f.t = 0.0
				f.poise = f.poise_max * 1.15
				f.poise_max = f.poise
				happened.emit("broken", {"foe": f})
		return
	f.stun = maxf(f.stun, s.get("stun", 0.0))
	if f.air > 0.0: # one stays up as long as one is hit
		f.vy = maxf(f.vy, 2.4)
	elif s.get("up", 0.0) > 0.0 and f.k.rad < 0.7:
		f.vy = s.up
		f.air = 0.01
	if f.st != WIND or f.stun > 0.0 or f.air > 0.0 or f.t < f.mv.get("wind", 0.8) * 0.5: # late in its wind-up it cannot be shaken any more
		f.st = HURT
		f.t = 0.0

# ---------------------------------------------------------------- time
# ---------------------------------------------------------------- time
func tick(dt: float) -> void:
	for q in later.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			later.erase(q)
			q[1].call()
	var h := me
	h.cool = maxf(h.cool - dt, 0.0)
	h.busy = maxf(h.busy - dt, 0.0)
	h.slow_t = maxf(h.slow_t - dt, 0.0)
	h.safe = maxf(h.safe - dt, 0.0)
	h.dodged = maxf(h.dodged - dt, 0.0)
	h.chain_t = maxf(h.chain_t - dt, 0.0)
	h.calm += dt
	slow = maxf(slow - dt, 0.0)
	if combo > 0:
		combo_t -= dt
		if combo_t <= 0.0:
			happened.emit("combo", {"n": combo, "dmg": combo_dmg})
			combo = 0
			combo_dmg = 0.0
	for id in h.cd:
		h.cd[id] = maxf(h.cd[id] - dt, 0.0)
	for b in h.buff:
		h.buff[b] = maxf(h.buff[b] - dt, 0.0)
	if h.dash_n < h.k.dashes:
		h.dash_cd -= dt
		if h.dash_cd <= 0.0:
			h.dash_n += 1
			h.dash_cd = h.k.dash_cd
	if h.calm > 5.0 and h.alive():
		h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.05 * dt)
	if h.down > 0.0:
		h.down -= dt
		if h.down <= 0.0:
			h.down = 0.0
			h.hp = h.hp_max
			h.safe = 2.0
			happened.emit("up", {})
	_fly(dt)
	var ft := dt * (SLOW if slow > 0.0 else 1.0)
	_come(ft)
	var busy := 0
	for f in foes:
		if (f.st == WIND or f.st == STRIKE) and not f.boss:
			busy += 1
	for f in foes.duplicate():
		busy += _think(f, ft, busy)
	for f in foes.duplicate():
		if f.st == DEAD and f.t > 1.6:
			f.gone += dt
			if f.gone > 1.5:
				foes.erase(f)

func _fly(dt: float) -> void:
	for w in shots.duplicate():
		w.t += dt
		var g: Foe = w.seek
		if g and g.alive() and w.t < 0.9:
			var to: Vector3 = (g.pos + Vector3(0, 1.0, 0) - w.pos).normalized()
			if to.dot(w.dir) > 0.2:
				w.dir = w.dir.slerp(to, 1.0 - exp(-dt * 7.0)).normalized()
		var was: Vector3 = w.pos
		var now: Vector3 = was + w.dir * w.speed * dt
		var end: bool = w.t > 1.6
		var hit: Foe = null
		for f in foes:
			if f.alive() and not f.locked and flat(f.pos, now) < f.k.rad + 0.55 and now.y > f.pos.y - 0.4 and now.y < f.pos.y + f.k.tall + 0.4 + f.air:
				hit = f
				break
		if world.ray(was, now) < 0.99 or now.y < world.floor_at(now.x, now.y + 0.8, now.z) + 0.05:
			end = true
		w.pos = now
		if hit or end:
			shots.erase(w)
			var at := Vector3(now.x, world.floor_at(now.x, now.y + 0.8, now.z), now.z)
			if w.burst > 0.0 and (hit or w.t < 1.6):
				happened.emit("burst", {"id": w.id, "at": at if now.y - at.y < 3.0 else now, "r": w.burst})
				for f in foes:
					if f.alive() and not f.locked and f.pos.distance_to(Vector3(now.x, f.pos.y + clampf(now.y - f.pos.y, 0.0, 1.5), now.z)) - f.k.rad < w.burst:
						_strike(f, w.dmg * _taught(w.id), {"push": 2.0, "stun": 0.2, "stop": 0.05}, now)
			elif hit:
				happened.emit("struck", {"id": w.id, "at": now})
				_strike(hit, w.dmg * _taught(w.id), {}, was)

## One foe for one moment. Returns 1 when it begins to strike.
func _think(f: Foe, dt: float, busy: int) -> int:
	f.t += dt
	if f.still:
		return 0
	if f.air > 0.0 or f.vy > 0.0:
		f.vy -= 13.0 * dt
		f.air += f.vy * dt
		if f.air <= 0.0:
			f.air = 0.0
			f.vy = 0.0
			f.stun = maxf(f.stun, 0.35)
			f.t = 0.0
			happened.emit("land", {"foe": f})
	if f.st == DEAD:
		_slide(f, dt, Vector3.ZERO)
		return 0
	if f.st == IDLE and f.air <= 0.0 and (absf(f.pos.y - body.position.y) > 12.0 or flat(f.pos, body.position) > 30.0): # those far away cost nothing
		return 0
	f.cool -= dt
	f.stun = maxf(f.stun - dt, 0.0)
	var d: Vector3 = body.position - f.pos
	var far := Vector2(d.x, d.z).length()
	var there: bool = me.alive() and not me.has("hide") and absf(d.y) < (3.2 if not f.boss else 9.0) and not calm
	var go := Vector3.ZERO
	var out := 0
	var hot := 1.0 if f.phase == 1 else 1.28
	match f.st:
		IDLE:
			if f.locked:
				return 0
			if there and far < (SEE if not f.boss else 20.0) and world.ray(f.pos + Vector3(0, 1.5, 0), body.position + Vector3(0, 1.2, 0)) > 0.97:
				f.st = CHASE if not f.boss else ROAR
				f.t = 0.0
				happened.emit("seen", {"foe": f})
		MARCH:
			if there and far < 8.0:
				f.st = CHASE
				f.t = 0.0
				happened.emit("seen", {"foe": f})
			else:
				var b := f.goal - f.pos
				b.y = 0
				if b.length() < 2.6:
					f.yaw = lerp_angle(f.yaw, yaw_to(b), 1.0 - exp(-dt * 5.0))
					if f.t > 2.6:
						f.t = 0.0
						happened.emit("smash", {"foe": f, "at": f.goal})
				else:
					var w := b.normalized()
					if f.jam > 0.8: # something is in the way: round it
						w = w.rotated(Vector3.UP, f.side * 1.3)
						if f.jam > 2.4:
							f.jam = 0.0
							f.side = -f.side
					go = w * f.k.walk * 0.9
					f.yaw = lerp_angle(f.yaw, yaw_to(go), 1.0 - exp(-dt * 5.0))
					f.jam = f.jam + dt if f.vel.length() > 0.5 and f.dash.distance_to(f.pos) < f.k.walk * 0.35 * dt or f.jam > 0.8 else maxf(0.0, f.jam - dt)
					f.dash = f.pos
					f.t = 0.0
		HOME:
			var b := f.home - f.pos
			b.y = 0
			f.hp = minf(f.hp_max, f.hp + f.hp_max * 0.3 * dt)
			if b.length() < 0.6 or f.t > 14.0:
				f.st = IDLE
				if f.boss:
					f.phase = 1
					f.poise = f.poise_max
			else:
				go = b.normalized() * f.k.walk
				f.yaw = lerp_angle(f.yaw, yaw_to(b), 1.0 - exp(-dt * 6.0))
			if there and far < SEE * 0.5 and f.t > 3.0:
				f.st = CHASE
		ROAR:
			f.yaw = lerp_angle(f.yaw, yaw_to(d), 1.0 - exp(-dt * 4.0))
			if f.t > 1.7:
				f.st = CHASE
				f.t = 0.0
				f.cool = 0.3
		BROKEN:
			if f.t > 4.0:
				f.st = CHASE
				f.t = 0.0
				f.cool = 0.4
		CHASE:
			if f.goal != Vector3.INF and (far > 13.0 or not there):
				f.st = MARCH
				f.t = 0.0
			elif f.goal == Vector3.INF and (flat(f.home, f.pos) > (LEASH if not f.boss else 40.0) or (not there and f.t > 2.0) or far > (24.0 if not f.boss else 42.0)):
				f.st = HOME
				f.t = 0.0
			else:
				f.yaw = lerp_angle(f.yaw, yaw_to(d), 1.0 - exp(-dt * 7.0))
				var free := f.cool <= 0.0 and (busy < AT_ONCE or f.boss) and there
				if free and _choose(f, far):
					f.st = WIND
					f.t = 0.0
					f.hit_yet = false
					out = 0 if f.boss else 1
					_aim_at(f, d)
					happened.emit("wind", {"foe": f, "secs": f.mv.wind, "mv": f.mv})
				else:
					go = _walk(f, d, far, busy)
		WIND:
			var T: float = f.mv.wind
			if f.t < T * (0.75 if f.mv.do != "charge" else 0.55):
				f.yaw = lerp_angle(f.yaw, yaw_to(d), 1.0 - exp(-dt * 5.0))
				if f.mv.do in ["charge", "slam"]:
					_aim_at(f, d)
			if f.mv.do == "cut" and far > f.k.reach * 0.7:
				go = fwd(f.yaw) * f.k.walk * 0.5
			if f.t >= T:
				f.st = STRIKE
				f.t = 0.0
				happened.emit("foe_cut", {"foe": f, "mv": f.mv})
				_let_go(f, d, far, there)
		STRIKE:
			var last: float = f.mv.get("secs", 0.22)
			if f.mv.do == "charge" or f.mv.do == "leap":
				var u := clampf(f.t / last, 0.0, 1.0)
				var to: Vector3 = f.spots[0]
				var was := f.pos
				var p: Vector3 = world.push(f.dash.lerp(to, u), f.k.rad)
				var y: float = world.floor_at(p.x, p.y + 0.8, p.z)
				if absf(y - f.pos.y) < 1.6:
					f.pos = Vector3(p.x, y, p.z)
				if f.mv.do == "leap":
					f.air = sin(u * PI) * 3.2 if u < 1.0 else 0.0
				elif not f.hit_yet and there and flat(f.pos, body.position) < f.k.rad + 0.9:
					f.hit_yet = _reach_me(f, f.mv.get("mul", 1.0))
				f.vel = (f.pos - was) / maxf(dt, 0.0001)
			if f.t > last:
				if f.mv.do == "leap":
					f.air = 0.0
					happened.emit("boom", {"at": f.pos, "r": f.mv.r, "foe": f, "big": true})
					if there and far < f.mv.r + 0.3:
						_reach_me(f, f.mv.get("mul", 1.0))
				f.st = REST
				f.t = 0.0
		REST:
			if f.t > f.mv.get("rest", 0.75) / hot:
				f.st = CHASE
				f.t = 0.0
				f.cool = rng.randf_range(1.0, 2.4) if not f.boss else rng.randf_range(0.35, 1.0) / hot
				if rng.randf() < 0.4:
					f.side = -f.side
		HURT:
			if f.t > 0.38 and f.stun <= 0.0 and f.air <= 0.0:
				f.st = CHASE
				f.t = 0.0
				f.cool = maxf(f.cool, 0.35)
	if f.st != STRIKE or not f.mv.get("do", "") in ["charge", "leap"]:
		_slide(f, dt, go)
	return out

## Picks one of the moves that fit the distance; false when none does.
func _choose(f: Foe, far: float) -> bool:
	var all: Array = f.k.get("moves", [])
	if all.is_empty():
		if far > f.k.reach * 0.92:
			return false
		f.mv = {"do": "cut", "cut": f.k.cuts[rng.randi() % f.k.cuts.size()], "wind": f.k.wind}
		return true
	var fit := []
	var sum := 0.0
	for m in all:
		var top: float = m.get("max", f.k.reach * 0.92 if m.do == "cut" else 30.0)
		if far > top or far < m.get("min", 0.0) or m.get("p", 1) > f.phase:
			continue
		if m.do == "summon" and foes.filter(func(g): return g.alive() and not g.boss and not g.still and flat(g.pos, f.pos) < 25.0).size() > 2:
			continue
		var w: float = m.get("w", 1.0) * (0.25 if m == f.get_meta("was", {}) and f.boss else 1.0)
		sum += w
		fit.append([m, w])
	if fit.is_empty():
		return false
	var x := rng.randf() * sum
	for q in fit:
		x -= q[1]
		if x <= 0.0 or q == fit[-1]:
			f.set_meta("was", q[0])
			f.mv = q[0].duplicate()
			break
	if f.phase == 2:
		f.mv.wind *= 0.82
	if not f.mv.has("cut"):
		f.mv.cut = f.k.cuts[0] if f.mv.do == "cut" else "cast"
	if f.mv.do == "charge":
		f.mv.secs = f.mv.far / (17.0 if f.boss else 13.0)
	elif f.mv.do == "leap":
		f.mv.secs = 0.62
	return true

## Where the move will strike: seen on the ground before it comes.
func _aim_at(f: Foe, d: Vector3) -> void:
	var on := Vector3(d.x, 0, d.z)
	match f.mv.do:
		"slam": f.spots = [f.pos + fwd(f.yaw) * f.mv.get("ahead", 0.0)]
		"charge":
			f.spots = [f.pos + (on.normalized() if on.length() > 0.1 else fwd(f.yaw)) * f.mv.far]
			f.dash = f.pos
		"leap":
			var p: Vector3 = world.push(body.position, f.k.rad)
			f.spots = [f.pos + (p - f.pos).limit_length(f.mv.get("max", 18.0))]
			f.dash = f.pos
		_: f.spots = []

func _walk(f: Foe, d: Vector3, far: float, busy: int) -> Vector3:
	var on := Vector3(d.x, 0, d.z).normalized()
	var side := Vector3(d.z, 0, -d.x).normalized() * f.side
	if f.boss:
		if far > f.k.reach * 0.75:
			return on * f.k.walk * (1.5 if far > 9.0 else 1.0) * (1.0 if f.phase == 1 else 1.2)
		return side * f.k.walk * 0.4
	if f.k.reach > 8.0: # the ones who throw keep away
		if far > 9.0:
			return on * f.k.walk
		return (-on if far < 5.0 else side * 0.6) * f.k.walk
	if far > (f.k.reach * 0.8 if f.cool <= 0.3 and busy < AT_ONCE else 3.6 + 0.35 * (f.id % 3)):
		return on * f.k.walk * (1.35 if far > 6.0 else 1.0)
	if far < 2.2 and f.cool > 0.3:
		return -on * f.k.walk * 0.6
	return side * f.k.walk * 0.45

## The blow itself.
func _let_go(f: Foe, d: Vector3, far: float, there: bool) -> void:
	var m := f.mv
	var mul: float = m.get("mul", 1.0)
	match m.do:
		"cut":
			if absf(d.y) < 3.2 and there and far < f.k.reach + (0.35 if not f.boss else 0.6) and absf(angle_difference(f.yaw, yaw_to(d))) < (1.0 if not f.boss else 1.25) or (there and me.safe > 0.0 and me.dodged > 0.0 and far < f.k.reach + 3.2):
				_reach_me(f, mul)
		"slam":
			var at: Vector3 = f.spots[0]
			happened.emit("boom", {"at": at, "r": m.r, "foe": f, "big": f.boss})
			if there and flat(at, body.position) < m.r + (3.0 if me.dodged > 0.0 else 0.2) and not (body.riding and body.position.y - at.y > 3.0):
				_reach_me(f, mul)
		"fan":
			var n: int = m.n
			var wide: float = m.get("wide", 0.30 * (n - 1))
			var from: Vector3 = f.pos + Vector3(0, minf(f.k.tall * 0.55, 1.5), 0) + fwd(f.yaw) * (f.k.rad + 0.3)
			var to: Vector3 = (body.position + Vector3(0, 1.0, 0) - from).normalized()
			for i in n:
				_n += 1
				var a: float = (i - (n - 1) * 0.5) / maxf(n - (0 if wide > 6.0 else 1), 1.0) * wide
				darts.append({"n": _n, "pos": from, "dir": to.rotated(Vector3.UP, a), "speed": m.speed, "dmg": f.dmg * mul, "t": 0.0, "col": f.k.col, "foe": f})
		"rain":
			for i in m.n:
				var a := rng.randf() * TAU
				var q: Vector3 = body.position + (body.vel * 0.5 if i == 0 else Vector3(sin(a), 0, cos(a)) * rng.randf_range(1.5, 7.5))
				q.y = world.floor_at(q.x, body.position.y + 0.6, q.z)
				_n += 1
				marks.append({"n": _n, "pos": q, "r": m.r, "t": 0.85 + 0.16 * i, "all": 0.85 + 0.16 * i, "dmg": f.dmg * mul, "foe": f, "col": f.k.col})
		"summon":
			for i in m.n:
				var a: float = f.yaw + (i - (m.n - 1) * 0.5) * 1.2
				var g := add_foe(f.k.adds, world.push(f.pos + fwd(a) * 3.4, 0.6), f.lv)
				g.st = CHASE
				g.hp_max *= 0.6
				g.hp = g.hp_max
				g.goal = f.goal
				g.home = f.home
				happened.emit("come", {"foe": g})

## Shots and falling things of the foes.
func _come(dt: float) -> void:
	for w in darts.duplicate():
		w.t += dt
		var was: Vector3 = w.pos
		w.pos = was + w.dir * w.speed * dt
		var mid: Vector3 = body.position + Vector3(0, 1.0, 0)
		if me.alive() and Vector2(w.pos.x - mid.x, w.pos.z - mid.z).length() < 0.62 and absf(w.pos.y - mid.y) < 1.2:
			if _hurt(w.foe, w.dmg):
				darts.erase(w)
				happened.emit("dart_hit", {"at": w.pos, "col": w.col})
			continue
		if w.t > 3.2 or world.ray(was, w.pos) < 0.99:
			darts.erase(w)
			if w.t <= 3.2:
				happened.emit("dart_hit", {"at": w.pos, "col": w.col})
	for m in marks.duplicate():
		m.t -= dt
		if m.t <= 0.0:
			marks.erase(m)
			happened.emit("boom", {"at": m.pos, "r": m.r, "foe": m.foe, "big": false})
			if me.alive() and flat(m.pos, body.position) < m.r + 0.1 and absf(body.position.y - m.pos.y) < 3.0:
				_hurt(m.foe, m.dmg)

## The blow has come as far as the player: it hurts, or it was dodged at the last moment and time stands still.
func _reach_me(f: Foe, mul: float) -> bool:
	return _hurt(f, f.dmg * mul)

func _taught(id: String) -> float:
	return 1.0 + 0.10 * (me.skill.get(id, 1) - 1)

func _slide(f: Foe, dt: float, go: Vector3) -> void:
	f.vel = f.vel.lerp(go, 1.0 - exp(-dt * 9.0))
	f.knock = f.knock.lerp(Vector3.ZERO, 1.0 - exp(-dt * 7.0))
	var p := f.pos + (f.vel + f.knock * 1.6) * dt
	if f.st != DEAD:
		for g in foes: # nobody stands inside another
			if g != f and g.alive() and not g.still:
				var a := Vector3(p.x - g.pos.x, 0, p.z - g.pos.z)
				var room: float = f.k.rad + g.k.rad + 0.15
				if a.length() < room and a.length() > 0.001:
					p += a.normalized() * (room - a.length()) * 0.5
		var b := Vector3(p.x - body.position.x, 0, p.z - body.position.z)
		if b.length() < f.k.rad + 0.4 and b.length() > 0.001 and absf(p.y - body.position.y) < 1.8:
			p += b.normalized() * (f.k.rad + 0.4 - b.length())
	p = world.push(p, f.k.rad)
	var y: float = world.floor_at(p.x, p.y + 0.6, p.z)
	if absf(y - f.pos.y) > 1.2 and f.st != DEAD: # does not step over an edge
		return
	p.y = y
	f.pos = p

func _hurt(f: Foe, dmg: float) -> bool:
	if me.safe > 0.0:
		if me.dodged > 0.0:
			me.dodged = 0.0
			slow = 1.9
			me.safe = maxf(me.safe, 0.5)
			happened.emit("dodged", {"foe": f})
		return false
	var d: float = dmg * rng.randf_range(0.9, 1.1) * (1.0 - me.def)
	me.hp -= d
	me.calm = 0.0
	combo_t = minf(combo_t, 0.01) if combo > 0 else 0.0
	happened.emit("hurt", {"foe": f, "dmg": d, "dead": me.hp <= 0.0})
	if me.hp <= 0.0:
		me.hp = 0.0
		me.down = 3.2
		me.buff = {}
		slow = 0.0
		later.clear()
		if body.riding:
			body.dismount()
	else:
		me.safe = 0.35
	return true

## A drink from the bag.
func drink() -> bool:
	if not me.alive() or me.hp >= me.hp_max or me.cd.get("drink", 0.0) > 0.0:
		return false
	me.hp = minf(me.hp_max, me.hp + me.hp_max * 0.45)
	me.cd["drink"] = 8.0
	happened.emit("drink", {})
	return true
