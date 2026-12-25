extends RefCounted
## The rules of the fight, without a picture: who hits whom, when and how hard. The show (show.gd) listens to "happened".
signal happened(what: String, d: Dictionary)
const S = preload("res://scripts/play/skills.gd")
const SEE := 13.0 # how far a foe notices one
const LEASH := 28.0 # and how far from its camp it follows
const AT_ONCE := 2 # so many strike at the same time, the others wait their turn
enum { IDLE, CHASE, WIND, STRIKE, REST, HURT, HOME, DEAD }

class Hero:
	var id := 0
	var cls := "tank"
	var k := {}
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
	func alive() -> bool: return st != DEAD

var me := Hero.new()
var body: Node3D # the walker
var world: Node3D
var foes: Array[Foe] = []
var shots: Array = [] # {n, id, pos, dir, speed, dmg, t, burst, seek, hit}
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
	me.hp = me.hp_max * clampf(part, 0.2, 1.0)
	me.cd = {}
	for id in me.k.pick:
		me.cd[id] = 0.0
	me.dash_n = me.k.dashes
	me.step = 0
	me.buff = {}

func clear() -> void:
	foes.clear()
	shots.clear()
	later.clear()

func add_foe(kind: String, at: Vector3) -> Foe:
	var f := Foe.new()
	_n += 1
	f.id = _n
	f.kind = kind
	f.k = S.FOE[kind]
	f.hp_max = f.k.hp
	f.hp = f.hp_max
	f.pos = Vector3(at.x, world.floor_at(at.x, at.y + 0.6, at.z), at.z)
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
		if not f.alive():
			continue
		var d := f.pos - body.position
		if d.length() > reach:
			continue
		var s := d.length() + 2.2 * absf(Vector2(dir.x, dir.z).angle_to(Vector2(d.x, d.z))) * (1.0 if aim.length() > 0.3 else 0.6)
		if s < bs and world.ray(body.position + Vector3(0, 1.2, 0), f.pos + Vector3(0, 1.2, 0)) > 0.97:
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
	later.append([h.hit + 0.02, func(): _swing(h.reach * (1.15 if last else 1.0), 1.25 if not last else 1.75, mult, {"push": 2.6 if last else 0.9, "stun": 0.25 if last else 0.0})])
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
	me.cd[id] = s.cd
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
		if not f.alive() or absf(f.pos.y - body.position.y) > 2.4:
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
		if not f.alive() or absf(f.pos.y - at.y) > 3.0 or flat(f.pos, at) - f.k.rad > s.r:
			continue
		if s.get("front", false) and flat(f.pos, at) > 1.0 and absf(angle_difference(body.yaw, yaw_to(f.pos - at))) > 1.35:
			continue
		_strike(f, s.dmg, s, at)

func _strike(f: Foe, mult: float, s: Dictionary, from: Vector3) -> void:
	var crit := rng.randf() < 0.14
	var d: float = me.k.atk * mult * rng.randf_range(0.92, 1.08) * (1.8 if crit else 1.0)
	if me.has("rage"):
		d *= 1.4
	if me.has("hide"): # out of the shadow
		d *= 2.5
		me.buff.hide = 0.0
	f.hp -= d
	me.calm = 0.0
	var away := f.pos - from
	away.y = 0
	f.knock = (away.normalized() if away.length() > 0.05 else fwd(body.yaw)) * s.get("push", 0.8)
	f.stun = maxf(f.stun, s.get("stun", 0.0))
	var dead := f.hp <= 0.0
	happened.emit("hit", {"foe": f, "dmg": d, "crit": crit, "dead": dead})
	if dead:
		f.st = DEAD
		f.t = 0.0
		return
	if f.st != WIND or f.stun > 0.0 or f.t < f.k.wind * 0.5: # late in its wind-up it cannot be shaken any more
		f.st = HURT
		f.t = 0.0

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
	var busy := 0
	for f in foes:
		if f.st == WIND or f.st == STRIKE:
			busy += 1
	for f in foes:
		busy += _think(f, dt, busy)
	for f in foes.duplicate():
		if f.st == DEAD and f.t > 1.6:
			f.gone += dt
			if f.gone > 14.0 and flat(f.home, body.position) > 11.0:
				foes.erase(f)
				add_foe(f.kind, f.home)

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
			if f.alive() and flat(f.pos, now) < f.k.rad + 0.55 and now.y > f.pos.y - 0.4 and now.y < f.pos.y + 2.4:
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
					if f.alive() and f.pos.distance_to(Vector3(now.x, f.pos.y + clampf(now.y - f.pos.y, 0.0, 1.5), now.z)) - f.k.rad < w.burst:
						_strike(f, w.dmg, {"push": 2.0, "stun": 0.2}, now)
			elif hit:
				happened.emit("struck", {"id": w.id, "at": now})
				_strike(hit, w.dmg, {}, was)

## One foe for one moment. Returns 1 when it begins to strike.
func _think(f: Foe, dt: float, busy: int) -> int:
	f.t += dt
	if f.st == DEAD:
		_slide(f, dt, Vector3.ZERO)
		return 0
	f.cool -= dt
	f.stun = maxf(f.stun - dt, 0.0)
	var d: Vector3 = body.position - f.pos
	var far := Vector2(d.x, d.z).length()
	var there: bool = me.alive() and not me.has("hide") and absf(d.y) < 3.2 and not calm
	var go := Vector3.ZERO
	var out := 0
	match f.st:
		IDLE:
			if there and far < SEE and world.ray(f.pos + Vector3(0, 1.5, 0), body.position + Vector3(0, 1.2, 0)) > 0.97:
				f.st = CHASE
				f.t = 0.0
				happened.emit("seen", {"foe": f})
		HOME:
			var b := f.home - f.pos
			b.y = 0
			f.hp = minf(f.hp_max, f.hp + f.hp_max * 0.3 * dt)
			if b.length() < 0.6 or f.t > 14.0:
				f.st = IDLE
			else:
				go = b.normalized() * f.k.walk
				f.yaw = lerp_angle(f.yaw, yaw_to(b), 1.0 - exp(-dt * 6.0))
			if there and far < SEE * 0.5 and f.t > 3.0:
				f.st = CHASE
		CHASE:
			if flat(f.home, f.pos) > LEASH or (not there and f.t > 2.0) or far > 24.0:
				f.st = HOME
				f.t = 0.0
			else:
				f.yaw = lerp_angle(f.yaw, yaw_to(d), 1.0 - exp(-dt * 7.0))
				var reach: float = f.k.reach
				if far < reach * 0.92 and f.cool <= 0.0 and busy < AT_ONCE and there:
					f.st = WIND
					f.t = 0.0
					f.cut = f.k.cuts[rng.randi() % f.k.cuts.size()]
					out = 1
					happened.emit("wind", {"foe": f, "secs": f.k.wind})
				elif far > (reach * 0.8 if f.cool <= 0.3 and busy < AT_ONCE else 3.6 + 0.35 * (f.id % 3)):
					go = Vector3(d.x, 0, d.z).normalized() * f.k.walk * (1.35 if far > 6.0 else 1.0)
				elif far < 2.2 and f.cool > 0.3:
					go = -Vector3(d.x, 0, d.z).normalized() * f.k.walk * 0.6
				else: # walks round while it waits
					go = Vector3(d.z, 0, -d.x).normalized() * f.side * f.k.walk * 0.45
		WIND:
			if f.t < f.k.wind * 0.75:
				f.yaw = lerp_angle(f.yaw, yaw_to(d), 1.0 - exp(-dt * 5.0))
			if far > f.k.reach * 0.7:
				go = fwd(f.yaw) * f.k.walk * 0.5
			if f.t >= f.k.wind:
				f.st = STRIKE
				f.t = 0.0
				happened.emit("foe_cut", {"foe": f})
				if there and me.safe > 0.0 and me.dodged > 0.0 and far < f.k.reach + 3.2:
					me.dodged = 0.0
					happened.emit("dodged", {"foe": f}) # got away at the last moment
				elif far < f.k.reach + 0.35 and absf(angle_difference(f.yaw, yaw_to(d))) < 1.0 and there:
					_hurt(f)
		STRIKE:
			if f.t > 0.22:
				f.st = REST
				f.t = 0.0
		REST:
			if f.t > 0.75:
				f.st = CHASE
				f.t = 0.0
				f.cool = rng.randf_range(1.0, 2.4)
				if rng.randf() < 0.4:
					f.side = -f.side
		HURT:
			if f.t > 0.38 and f.stun <= 0.0:
				f.st = CHASE
				f.t = 0.0
				f.cool = maxf(f.cool, 0.35)
	_slide(f, dt, go)
	return out

func _slide(f: Foe, dt: float, go: Vector3) -> void:
	f.vel = f.vel.lerp(go, 1.0 - exp(-dt * 9.0))
	f.knock = f.knock.lerp(Vector3.ZERO, 1.0 - exp(-dt * 7.0))
	var p := f.pos + (f.vel + f.knock * 1.6) * dt
	if f.st != DEAD:
		for g in foes: # nobody stands inside another
			if g != f and g.alive():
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

func _hurt(f: Foe) -> void:
	if me.safe > 0.0:
		return
	var d: float = f.k.dmg * rng.randf_range(0.9, 1.1)
	me.hp -= d
	me.calm = 0.0
	happened.emit("hurt", {"foe": f, "dmg": d, "dead": me.hp <= 0.0})
	if me.hp <= 0.0:
		me.hp = 0.0
		me.down = 3.2
		me.buff = {}
		later.clear()
	else:
		me.safe = 0.35
