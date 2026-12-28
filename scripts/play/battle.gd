extends RefCounted
## The rules of the fight, without a picture: who hits whom, when and how hard. The show (show.gd) listens to "happened".
## In every message "by" is the hero it is about.
signal happened(what: String, d: Dictionary)
const S = preload("res://scripts/play/skills.gd")
const Pets = preload("res://scripts/play/pets.gd")
const Nano = preload("res://scripts/play/nano.gd")
const Servant = preload("res://scripts/play/servant.gd")
const SEE := 13.0 # how far a foe notices one
const COMBO := 3.2 # seconds until the count of blows is forgotten
const SLOW := 0.18 # how fast the others are while time stands almost still
const LEASH := 28.0 # and how far from its camp it follows
const AT_ONCE := 2 # so many strike at the same time, the others wait their turn
const MATE := 0.5 # the part of the harm a servant does
enum { IDLE, CHASE, WIND, STRIKE, REST, HURT, HOME, DEAD, MARCH, ROAR, BROKEN }

class Hero:
	var id := 0
	var who := 0 # which of the characters
	var name := "" # of a hunter of the city
	var body # a walker, or the legs of a servant
	var ai := false
	var cls := "tank"
	var k := {}
	var kit: Array = [] # the four keys, "" where there is nothing
	var big := true # the weapon has the big key
	var last := true # and the finishing move
	var lv := 1
	var atk := 1.0
	var crit := 0.12
	var def := 0.0
	var swift := 0.0 # part of the waiting time that is saved
	var might := 1.0 # what skills gain
	var walk := 1.0
	var regen := 0.0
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
	var dashes := 1
	var dash_n := 1
	var dash_cd := 0.0
	var buff := {}
	var calm := 9.0 # seconds since the last blow, given or taken
	var down := 0.0
	var aim := Vector3.ZERO
	var hold := false # the big key of the class
	var hold_t := 0.0
	var hold_cd := 0.0
	var arm_cd := 0.0 # until the weapons can be changed again
	var entry_cd := 0.0 # until coming in with the other one strikes at once
	var guard := 100.0
	var shield := false # one is on the arm
	var quick := 1.0 # the time between cuts, a free hand makes it shorter
	var god := {} # what he can turn into
	var god_t := 0.0 # 1 in the shape of a god; it lasts until one wants to go back
	var nano := "" # the machine that is out, see nano.gd
	var nano_lv := 1
	var suit := false # it is worn
	var gun_t := 0.6 # until its gun and its drones shoot again
	var fly_t := 0.4
	var turn := false # wants to change shape as soon as the feet are down
	var super_m := 0.0
	var cdmg := 0.0 # what a lucky blow does on top
	var boss := 0.0
	var leech := 0.0
	var gauge := 1.0 # how fast the gauges fill
	var brk := 1.0
	var perk := {} # powers that work by themselves, see sets.gd
	var whole := "" # the set that is worn whole
	var six := {} # what it makes of the skills
	var wait := {} # seconds until a power may work again
	var beast := "" # which servant it is, see pets.gd
	var trick := Vector3.INF # where the shadow stands that fools the foes
	func alive() -> bool: return down <= 0.0
	func has(b: String) -> bool: return buff.get(b, 0.0) > 0.0
	func hand() -> Array: # the skills under the thumb
		if suit: return Nano.NANO[nano].skills
		if god_t <= 0.0: return kit
		var o: Array = god.skills.duplicate()
		for id in kit:
			if o.size() < 4: o.append(id)
		while o.size() < 4: o.append("")
		return o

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
	var tgt: Hero # whom it is after
	var tgt_t := 0.0
	var mine := 0.0 # how much of it the player and his servant have done
	var mark := 0.0 # hurt more
	var late := 0.0 # seconds at half speed
	var burn := 0.0
	var burn_by: Hero
	var burn_t := 0.0
	func alive() -> bool: return st != DEAD

var me := Hero.new() # the one the player steers
var folk: Array[Hero] = [] # hunters of the city who fight on their own, see hunter.gd
var pet: Hero # the servant that is out, null when it rests. No foe ever goes for it
var body: Node3D: # the walker
	set(v):
		body = v
		me.body = v
var world: Node3D
var foes: Array[Foe] = []
var shots: Array = [] # {n, id, pos, dir, speed, dmg, t, burst, seek, by, pierce, had}
var darts: Array = [] # the same for the foes' shots: {n, pos, dir, speed, dmg, t, col}
var marks: Array = [] # {pos, r, t, dmg, foe}: here something will come down
var bones: Array = [] # the raised dead: {n, pos, yaw, t, by, hit, dmg, bite, vel}
var combo := 0
var combo_t := 0.0
var combo_dmg := 0.0
var slow := 0.0 # seconds for which time stands almost still for the others
var stop := 0.0 # seconds for which everything stands still, for the weight of a blow
var later: Array = [] # [seconds, Callable]
var aim: Vector3: # where the stick points, zero when it rests
	get: return me.aim
	set(v): me.aim = v
var lens := Vector3.INF # where the camera is: a servant does not stand in front of it
var calm := false # sparring foes that only stand, for the tests
var rule := {} # what the master has switched on: god, cd, meter, foe_hp, foe_dmg
var _n := 0
var rng := RandomNumberGenerator.new()

func be(cls: String, h: Hero = me) -> void:
	var part := h.hp / h.hp_max
	h.cls = cls
	h.k = S.CLASS[cls]
	h.hp_max = S.LIFE
	h.atk = h.k.atk
	h.hp = h.hp_max * clampf(part, 0.2, 1.0)
	h.cd = {}
	h.kit = ["", "", "", ""]
	h.dashes = h.k.dashes
	h.dash_n = h.dashes
	h.step = 0
	h.buff = {}
	h.hold = false
	if h.god_t > 0.0: _mortal(h)
	if h.suit: _strip(h)

## What level, things and learning make of a hero (profile.stats).
func arm(q: Dictionary, h: Hero = me) -> void:
	var part := h.hp / h.hp_max
	h.lv = q.lv
	h.atk = q.atk
	h.hp_max = q.hp
	h.crit = q.crit / 100.0
	h.def = q.def / 100.0
	h.swift = q.cd / 100.0
	h.might = 1.0 + q.get("pow", 0.0) / 100.0
	h.walk = 1.0 + q.get("walk", 0.0) / 100.0
	h.regen = q.get("regen", 0.0) / 100.0
	h.dashes = h.k.dashes + q.get("dash", 0)
	h.skill = q.skill
	h.kit = q.kit
	h.big = q.big
	h.shield = q.get("shield", false)
	h.quick = q.get("quick", 1.0)
	h.last = q.last
	if h.hold and not h.big: hold(false, h)
	h.god = q.get("god", {})
	h.cdmg = q.get("cdmg", 0.0) / 100.0
	h.boss = q.get("boss", 0.0) / 100.0
	h.leech = q.get("leech", 0.0) / 100.0
	h.gauge = 1.0 + q.get("gauge", 0.0) / 100.0
	h.brk = 1.0 + q.get("brk", 0.0) / 100.0
	h.perk = q.get("perk", {})
	h.whole = q.get("whole", "")
	h.six = q.get("six", {})
	if h.god.is_empty() and h.god_t > 0.0: _mortal(h)
	h.nano_lv = q.get("nano_lv", 1)
	if q.get("nano", "") != h.nano:
		if q.get("nano", "") == "" and h.suit: _strip(h)
		h.nano = q.get("nano", "")
	if h.nano != "": for id in Nano.NANO[h.nano].skills: h.skill[id] = h.nano_lv
	h.hp = h.hp_max * clampf(part, 0.05, 1.0)

## The other weapon comes into the hand in the middle of everything: the count of blows, the gauges and the waiting times of the skills go on.
## With a foe near and the chain running it strikes at once.
const ENTRY := 4.0
func can_turn(h: Hero = me) -> bool:
	return h.alive() and h.arm_cd <= 0.0 and h.busy <= 0.0 and not h.body.riding and not h.body.leaping()
func turn_arms(cls: String, q: Dictionary, h: Hero = me) -> void:
	h.hold = false
	h.cls = cls
	h.k = S.CLASS[cls]
	arm(q, h)
	h.dash_n = mini(h.dash_n, h.dashes)
	h.arm_cd = 0.7
	h.step = 0
	h.cool = 0.0
	var f := target(14.0 if cls == "mage" else 6.0, h) if combo_t > 0.0 or h.calm < 2.0 else null
	var hit: bool = f != null and h.entry_cd <= 0.0
	happened.emit("arms", {"by": h, "entry": hit})
	if hit: _entry(h, f)
func _entry(h: Hero, f: Foe) -> void:
	h.entry_cd = ENTRY
	h.calm = 0.0
	h.busy = 0.22
	h.safe = maxf(h.safe, 0.25)
	h.cool = 0.34
	h.chain_t = 1.0
	h.body.yaw = yaw_to(f.pos - h.body.position)
	happened.emit("cut", {"by": h, "name": h.k.chain[-1], "i": h.k.chain.size() - 1, "last": true, "hit": 0.14, "to": f})
	if h.cls == "mage":
		later.append([0.14, func():
			var from: Vector3 = _muzzle(h)
			var d: Vector3 = (f.pos + Vector3(0, 1.1, 0) - from).normalized() if f.alive() else fwd(h.body.yaw)
			_shot(h, "nova", from, d, 24.0, 2.2, f, 2.6)])
		return
	var gap: float = flat(f.pos, h.body.position) - f.k.rad - h.k.get("gap", 1.15)
	if gap > 0.1: h.body.leap(h.body.position + (f.pos - h.body.position).normalized() * minf(gap, 4.6), 0.14)
	later.append([0.16, func(): _swing(h, h.k.reach * 1.25, 1.75, {"tank": 2.0, "swift": 2.4, "great": 2.2, "fist": 2.2}[h.cls], {"push": 2.6, "stun": 0.5, "up": 4.0, "stop": 0.08})])

## A servant comes out, or goes to rest.
func call_pet(kind: String) -> Hero:
	send_pet()
	var h := Hero.new()
	_n += 1
	h.id = _n
	h.who = -1
	h.ai = true
	h.cls = "pet"
	h.beast = kind
	h.k = Pets.klass(kind)
	h.kit = Pets.PET[kind].skills
	h.body = Servant.new()
	pet = h
	h.body._there(self, body.position + Vector3(-1.8, 0, -0.6).rotated(Vector3.UP, body.yaw))
	happened.emit("called", {"by": h})
	return h
func send_pet() -> void:
	if pet == null: return
	if on_pet(): body.dismount()
	var h := pet
	pet = null
	happened.emit("sent", {"by": h})
## Its strength follows that of its master and the level of the bond.
func arm_pet(lv: int) -> void:
	if pet == null: return
	pet.lv = lv
	pet.atk = me.atk * Pets.share(lv)
	pet.crit = me.crit
	pet.cdmg = me.cdmg
	pet.boss = me.boss
	pet.swift = me.swift * 0.5
	for id in pet.kit: pet.skill[id] = lv
func on_pet() -> bool: return pet != null and body.riding and not body.beast.is_empty()
## Where a shot leaves somebody.
func _muzzle(h: Hero) -> Vector3:
	if h.cls == "pet": return h.body.mouth
	return h.body.position + Vector3(0, 1.25, 0) + fwd(h.body.yaw) * 0.7

func here() -> Array: # those who can be hit
	var o: Array = [me] if me.alive() else []
	for h in folk: if h.alive(): o.append(h)
	return o

## A hunter of the city. Whoever calls him gives him his legs, his head and his strength.
func add_folk(cls: String) -> Hero:
	var h := Hero.new()
	_n += 1
	h.id = _n
	h.who = -2
	h.ai = true
	folk.append(h)
	be(cls, h)
	return h
func _whom(f: Foe, dt: float) -> void: # the foe turns to the one who is nearest, and stays with him for a moment
	f.tgt_t -= dt
	if f.tgt != me and not f.tgt in folk: f.tgt_t = 0.0
	if f.tgt_t > 0.0 and f.tgt.alive() and not f.tgt.has("hide"): return
	f.tgt_t = 1.2
	var best := 1e9
	var was := f.tgt
	f.tgt = me
	for h in here():
		if h.has("hide"): continue
		var s: float = f.pos.distance_to(h.body.position) * (1.15 if h != me else 1.0) * (0.75 if h.cls == "tank" else 1.0) * (0.8 if h == was else 1.0)
		if s < best:
			best = s
			f.tgt = h

func clear() -> void:
	darts.clear()
	marks.clear()
	bones.clear()
	slow = 0.0
	foes.clear()
	shots.clear()
	later.clear()
	me.trick = Vector3.INF
	me.hold = false

func add_foe(kind: String, at: Vector3, lv := 1) -> Foe:
	var f := Foe.new()
	_n += 1
	f.id = _n
	f.kind = kind
	f.k = S.FOE[kind] if S.FOE.has(kind) else preload("res://scripts/world/foes.gd").GUARD[kind]
	f.lv = lv
	f.boss = f.k.has("boss")
	f.still = f.k.has("still")
	f.hp_max = f.k.hp * pow(1.125, lv - 1) * rule.get("foe_hp", 1.0)
	f.dmg = f.k.dmg * pow(1.085, lv - 1) * rule.get("foe_dmg", 1.0)
	f.hp = f.hp_max
	f.poise_max = 38.0 if f.boss else 1.0
	f.poise = f.poise_max
	f.pos = at if f.still else Vector3(at.x, world.floor_at(at.x, at.y + 0.6, at.z), at.z)
	f.home = f.pos
	f.yaw = rng.randf() * TAU
	f.cool = rng.randf_range(0.5, 1.6)
	f.side = 1.0 if rng.randf() < 0.5 else -1.0
	f.tgt = me
	foes.append(f)
	return f

static func yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)
static func fwd(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))
static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, world.floor_at(p.x, p.y + 0.8, p.z), p.z)

## The foe one means: near, and in the direction of the stick or of the face.
func target(reach: float, h: Hero = me) -> Foe:
	var o: Vector3 = h.body.position
	var dir: Vector3 = h.aim if h.aim.length() > 0.3 else fwd(h.body.yaw)
	var best: Foe = null
	var bs := 1e9
	for f in foes:
		if not f.alive() or f.locked:
			continue
		var d := f.pos - o
		var far: float = maxf(d.length() - f.k.rad, 0.1)
		if far > reach:
			continue
		var s := far + 2.2 * absf(Vector2(dir.x, dir.z).angle_to(Vector2(d.x, d.z))) * (1.0 if h.aim.length() > 0.3 else 0.6) + (3.0 if f.still else 0.0)
		if s < bs and (f.still or world.ray(o + Vector3(0, 1.2, 0) if h.cls != "pet" else h.body.mouth, f.pos + Vector3(0, 1.2, 0)) > 0.97):
			bs = s
			best = f
	return best

# ---------------------------------------------------------------- what a hero does
func attack(h: Hero = me, at: Foe = null) -> bool:
	if not h.alive() or h.cool > 0.0 or h.busy > 0.0 or h.hold or h.body.leaping():
		return false
	var c: Dictionary = h.k
	var b = h.body
	h.calm = 0.0
	if b.riding: # from the air every class throws light
		var g := target(34.0, h)
		var from: Vector3 = b.position + Vector3(0, 1.0, 0) if not on_pet() else pet.body.mouth - fwd(b.yaw)
		var d: Vector3 = (g.pos + Vector3(0, 1.0, 0) - from).normalized() if g else (fwd(b.yaw) + Vector3(0, -0.12, 0)).normalized()
		h.cool = 0.32
		h.step = (h.step + 1) % 2
		if on_pet():
			h.cool = maxf(0.30, pet.k.cut * 0.55)
			_shot(h, "sv_%s0" % pet.beast, from + d * 1.2, d, 30.0, 0.9 + 0.5 * pet.k.mult[0] * (h.cool / 0.42), g, 1.8)
		else: _shot(h, "nova" if h.cls == "mage" else "wave", from + d * 1.2, d, 30.0, 0.9, g, 1.6)
		happened.emit("air_cut", {"by": h, "dir": d})
		return true
	if h.chain_t <= 0.0:
		h.step = 0
	var i: int = h.step % c.chain.size()
	var last: bool = i == c.chain.size() - 1
	h.step = 0 if last else i + 1
	var hit: float = c.hit * h.quick
	h.cool = c.cut * h.quick * (1.55 if last else 1.0)
	h.chain_t = h.cool + 0.55
	h.slow_t = h.cool
	var ranged: bool = h.cls == "mage" or h.k.get("far", false)
	var f := at if at else target(c.reach if ranged else 6.0, h)
	if f:
		b.yaw = yaw_to(f.pos - b.position)
	elif h.aim.length() > 0.3:
		b.yaw = yaw_to(h.aim)
	var mult: float = c.mult[i]
	happened.emit("cut", {"by": h, "name": c.chain[i], "i": i, "last": last, "hit": hit, "to": f})
	if ranged:
		later.append([hit, func():
			var from: Vector3 = _muzzle(h)
			var d: Vector3 = (f.pos + Vector3(0, 1.1, 0) - from).normalized() if f and f.alive() else fwd(h.body.yaw)
			_shot(h, "sv_%s0" % h.beast if h.cls == "pet" else "nova" if last else "orb", from, d, 21.0, mult, f, 1.7 if last else 0.0)])
		return true
	if f: # one step into the blow, never through the foe
		var gap: float = flat(f.pos, b.position) - f.k.rad - c.get("gap", 1.15)
		if gap > 0.1:
			b.leap(b.position + (f.pos - b.position).normalized() * minf(gap, 3.4), hit + 0.05)
	later.append([hit + 0.02, func(): _swing(h, c.reach * (1.15 if last else 1.0), 1.25 if not last else 1.75, mult, {"push": 2.6 if last else 0.9, "stun": 0.25 if last else 0.0, "up": 5.4 if last else 0.0, "stop": 0.07 if last else 0.028})])
	return true

func dodge(h: Hero = me) -> bool:
	var b = h.body
	if not h.alive() or h.dash_n <= 0 or b.leaping() or b.dashing():
		return false
	h.hold = false
	h.dash_n -= 1
	if h.dash_cd <= 0.0:
		h.dash_cd = h.k.dash_cd
	var d: Vector3 = h.aim if h.aim.length() > 0.3 else (fwd(b.yaw) if b.riding else -fwd(b.yaw))
	var keep: float = b.yaw
	b.dash(d, 0.30 if b.riding else 0.24)
	var back: bool = h.aim.length() <= 0.3 and not b.riding
	if back: # a hop backwards keeps the face to the foe
		b.yaw = keep
	h.safe = 0.38
	h.dodged = 0.45
	h.busy = 0.0
	h.cool = minf(h.cool, 0.12)
	if h.perk.has("gale"): h.buff.might = maxf(h.buff.get("might", 0.0), 3.0)
	happened.emit("dodge", {"by": h, "dir": d, "back": back})
	return true

# ------------------------------------------------ the big key: shield, counter stance, gathered magic, the blade drawn back
func hold(on: bool, h: Hero = me) -> void:
	if on == h.hold:
		return
	if on:
		if not h.big or not h.alive() or h.busy > 0.0 or h.hold_cd > 0.0 or h.body.riding or h.body.leaping() or (h.cls in ["tank", "swift", "fist"] and h.guard < 15.0):
			return
		h.hold = true
		h.hold_t = 0.0
		h.calm = 0.0
	else:
		h.hold = false
		if parries(h): h.hold_cd = 0.3 # tapping without end is no parry
		if h.cls in ["mage", "great"]:
			_release(h)
	happened.emit("hold", {"by": h, "on": on})

func charge_of(h: Hero = me) -> float:
	return clampf(h.hold_t / 1.1, 0.0, 1.0)

func _release(h: Hero) -> void:
	var c := charge_of(h)
	if not h.alive() or h.busy > 0.0:
		return
	if c < 0.25: # hardly held: an ordinary cut
		attack(h)
		return
	var f := target(14.0 if h.cls == "mage" else 5.5, h)
	if f:
		h.body.yaw = yaw_to(f.pos - h.body.position)
	h.hold_cd = 0.5 if h.cls == "mage" else 0.8
	h.calm = 0.0
	happened.emit("release", {"by": h, "charge": c, "to": f})
	if h.cls == "mage":
		h.busy = 0.12
		later.append([0.12, func():
			var from: Vector3 = h.body.position + Vector3(0, 1.25, 0) + fwd(h.body.yaw) * 0.7
			var d: Vector3 = (f.pos + Vector3(0, 1.0, 0) - from).normalized() if f and f.alive() else fwd(h.body.yaw)
			_shot(h, "nova", from, d, 20.0, 0.8 + 3.0 * c, f, 2.0 + 0.9 * c)])
		return
	h.busy = 0.2
	if f and flat(f.pos, h.body.position) > 2.4 + f.k.rad:
		h.body.leap(h.body.position + (f.pos - h.body.position).normalized() * minf(flat(f.pos, h.body.position) - 1.8 - f.k.rad, 2.4), 0.15)
	later.append([0.16, func():
		_area(h, "cleave", h.body.position + fwd(h.body.yaw) * 0.6, {"r": 4.2, "front": true, "dmg": 1.0 + 3.6 * c, "push": 4.0 * c, "stun": 0.9 if c > 0.95 else 0.2, "stop": 0.09}, 0)])

## Swift, struck while in the stance: slips behind the foe and stabs.
func _riposte(h: Hero, f: Foe) -> void:
	h.guard = maxf(0.0, h.guard - (40.0 if f.boss else 28.0))
	h.safe = 0.5
	var to: Vector3 = world.push(f.pos - fwd(f.yaw) * (f.k.rad + 1.1), 0.35)
	to = ground(Vector3(to.x, h.body.position.y, to.z))
	if absf(to.y - h.body.position.y) < 1.5:
		h.body.put(to, 0.0)
	h.body.yaw = yaw_to(f.pos - h.body.position)
	happened.emit("riposte", {"by": h, "foe": f})
	_strike(h, f, 3.4, {"stun": 0.8, "push": 1.0, "stop": 0.10}, h.body.position)

## A sword without a shield, held up in the very moment: the blow slides off and comes back.
const PARRY := 0.30
static func parries(h: Hero) -> bool: return h.cls == "fist" or (h.cls == "tank" and not h.shield)
func _parry(h: Hero, f: Foe, near: bool) -> void:
	h.guard = minf(100.0, h.guard + 12.0)
	h.super_m = minf(100.0, h.super_m + 9.0)
	h.safe = 0.35
	h.hold_t = 0.0 # and ready for the next one
	if h == me: slow = 0.7
	happened.emit("parried", {"by": h, "foe": f, "near": near})
	if not near: return
	h.body.yaw = yaw_to(f.pos - h.body.position)
	if f.boss: f.poise -= 7.0
	_strike(h, f, 3.0 if h.cls != "fist" else 3.4, {"stun": 1.2, "push": 1.6, "stop": 0.10}, h.body.position)

## The finishing move: everything around is thrown off its feet.
func finisher(h: Hero = me) -> bool:
	if not h.last or h.super_m < 100.0 or not h.alive() or h.busy > 0.0 or h.body.riding or h.body.leaping():
		return false
	h.super_m = 0.0
	h.safe = 1.1
	h.hold = false
	h.busy = 0.6
	h.calm = 0.0
	var o: Vector3 = h.body.position
	var hit: Array = foes.filter(func(f): return f.alive() and not f.locked and flat(f.pos, o) < 8.0 and absf(f.pos.y - o.y) < 4.0)
	for f in hit:
		if not f.boss and not f.still:
			f.stun = maxf(f.stun, S.SUPER_T[h.cls] + 0.4)
			f.st = HURT
			f.t = 0.0
	happened.emit("super", {"by": h, "at": hit.map(func(f): return f.pos)})
	later.append([S.SUPER_T[h.cls], func():
		for f in foes:
			if f.alive() and not f.locked and flat(f.pos, h.body.position) - f.k.rad < 8.0 and absf(f.pos.y - h.body.position.y) < 4.0:
				_strike(h, f, S.SUPER_DMG, {"stun": 1.2, "push": 3.0, "stop": 0.16, "poise": 14.0, "quiet": true}, h.body.position)])
	return true

## Into the shape of a god and back again, whenever one likes, on the ground or in the air: other skills under the thumb and more strength.
## The gifts of the change (life, a moment of safety, the blow around) only come again after GOD_REST, or changing to and fro would heal without end.
func ascend(h: Hero = me) -> bool:
	if h.god.is_empty() or not h.alive() or h.wait.get("turn", 0.0) > 0.0:
		return false
	if h.body.leaping():
		h.turn = true
		return true
	h.turn = false
	h.wait.turn = 0.7
	h.hold = false
	if h.god_t > 0.0:
		_mortal(h)
		return true
	if h.suit: _strip(h)
	h.god_t = 1.0
	h.calm = 0.0
	if not h.body.riding: h.busy = maxf(h.busy, 0.5)
	happened.emit("god", {"by": h, "on": true})
	if h.wait.get("gift", 0.0) > 0.0: return true
	h.wait.gift = S.GOD_REST
	h.safe = maxf(h.safe, 1.4)
	h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.35)
	later.append([0.42, func():
		for f in foes:
			if f.alive() and not f.locked and not f.still and flat(f.pos, h.body.position) < 6.0 and absf(f.pos.y - h.body.position.y) < 3.0:
				_strike(h, f, 2.0, {"stun": 1.0, "push": 6.0, "quiet": true}, h.body.position)])
	return true

func _mortal(h: Hero) -> void:
	h.god_t = 0.0
	happened.emit("god", {"by": h, "on": false})

# ------------------------------------------------ nano machines
## The arms close round the body, or go back into the air. The gifts of putting it on only come again after a while, as with the gods.
func transform(h: Hero = me) -> bool:
	if h.nano == "" or not h.alive() or h.wait.get("turn", 0.0) > 0.0 or h.body.leaping(): return false
	h.wait.turn = 0.9
	h.hold = false
	if h.suit:
		_strip(h)
		return true
	if h.god_t > 0.0: _mortal(h)
	h.suit = true
	h.calm = 0.0
	if not h.body.riding: h.busy = maxf(h.busy, 0.75)
	happened.emit("suit", {"by": h, "on": true, "kind": h.nano})
	if h.wait.get("gift", 0.0) > 0.0: return true
	h.wait.gift = Nano.REST
	h.safe = maxf(h.safe, 1.3)
	h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.30)
	later.append([0.95, func():
		if not h.suit: return
		happened.emit("shut", {"by": h, "kind": h.nano})
		for f in foes:
			if f.alive() and not f.locked and not f.still and flat(f.pos, h.body.position) < 6.0 and absf(f.pos.y - h.body.position.y) < 3.0:
				_strike(h, f, 2.0, {"stun": 0.8, "push": 6.0, "quiet": true}, h.body.position)])
	return true
func _strip(h: Hero) -> void:
	h.suit = false
	happened.emit("suit", {"by": h, "on": false, "kind": h.nano})
## Whom the gun and the drones look at: only somebody who is in the fight already, they do not start one.
func prey(h: Hero = me) -> Foe:
	var o: Foe = null
	var near := Nano.FAR
	var up: float = 8.0 if h.body.riding else 4.0
	for f in foes:
		if not f.alive() or f.locked or f.still or absf(f.pos.y - h.body.position.y) > up * 2.0: continue
		if h.calm > 3.0 and (f.st == IDLE or f.tgt != h): continue
		var d: float = flat(f.pos, h.body.position) - f.k.rad
		if d < near and world.ray(h.body.position + Vector3(0, 1.6, 0), f.pos + Vector3(0, 1.2, 0)) > 0.97:
			near = d
			o = f
	return o
func _nano(h: Hero, dt: float) -> void:
	h.gun_t -= dt
	h.fly_t -= dt
	if h.nano == "" or not h.alive() or h.has("hide") or (h.gun_t > 0.0 and h.fly_t > 0.0): return
	var f := prey(h)
	if f == null:
		h.gun_t = maxf(h.gun_t, 0.15)
		h.fly_t = maxf(h.fly_t, 0.15)
		return
	var n: Dictionary = Nano.NANO[h.nano]
	var k: float = Nano.might(h.nano_lv) * (1.35 if h.suit else 1.0)
	var to: Vector3 = f.pos + Vector3(0, 1.05 + f.air, 0)
	if h.gun_t <= 0.0:
		h.gun_t = n.gun[0] * rng.randf_range(0.92, 1.08)
		_bullet(h, "ng_" + h.nano, Nano.WORN_GUN if h.suit else Nano.GUN, -1, to, f, n.gun, k)
	if h.fly_t <= 0.0:
		h.fly_t = n.drone[0] * rng.randf_range(0.92, 1.08)
		h.set_meta("next", (h.get_meta("next", -1) + 1) % 4)
		var i: int = h.get_meta("next")
		_bullet(h, "nd_" + h.nano, Nano.WORN_DRONE[i] if h.suit else Nano.DRONE[i], i, to, f, n.drone, k)
func _bullet(h: Hero, id: String, from: Vector3, i: int, to: Vector3, f: Foe, q: Array, k: float) -> void:
	var o: Vector3 = h.body.position + from.rotated(Vector3.UP, h.body.yaw)
	o += (to - o).normalized() * 0.35
	_shot(h, id, o, (to - o).normalized(), q[2], q[1] * k, f, q[3])
	happened.emit("shoot", {"by": h, "i": i, "at": o, "to": to})
## What else a shot does besides hurting.
func _of_shot(w: Dictionary) -> Dictionary:
	if w.id.begins_with("ng_") or w.id.begins_with("nd_"): return {"tick": true, "drain": 0.10} if w.id == "nd_shadow" else {"tick": true}
	if w.id.begins_with("n_") and S.SKILL[w.id].has("drain"): return {"drain": S.SKILL[w.id].drain}
	return {}

# ------------------------------------------------ skills
func ready_skill(id: String, h: Hero = me) -> bool:
	return id != "" and h.alive() and h.cd.get(id, 0.0) <= 0.0 and h.busy <= 0.0 and not h.body.leaping() and not h.body.riding

## How much harder a skill is for being practised.
func _taught(h: Hero, id: String) -> float:
	return (1.0 + 0.10 * (h.skill.get(id, 1) - 1)) * h.might

func skill(id: String, h: Hero = me, at_: Foe = null) -> bool:
	if not ready_skill(id, h):
		return false
	var s: Dictionary = S.SKILL[id]
	var full: bool = h.six.has(id) # the whole set makes more of it
	if full:
		s = s.duplicate()
		for x in h.six[id]:
			if x != "more": s[x] = h.six[id][x]
		s.self = S.SKILL[id].get("self", {}).merged(h.six[id].get("self", {}), true)
	var b = h.body
	var f := at_ if at_ else target(12.0 if h.cls != "pet" else 22.0, h)
	if s.get("strong", false): # looks for the strongest
		for g in foes:
			if g.alive() and not g.locked and not g.still and flat(g.pos, b.position) < 14.0 and (f == null or g.hp > f.hp):
				f = g
	if f == null and s.what in ["at", "chain", "hook", "step"] and not id in ["split", "firewall"]:
		return false
	h.cd[id] = s.cd * (1.0 - h.swift) if not rule.get("cd", false) else 0.4
	if h.perk.has("echo") and s.what != "buff" and h.wait.get("echo", 0.0) <= 0.0 and rng.randf() < 0.15:
		h.wait.echo = s.get("wait", 0.2) + 2.5
		h.cd[id] = 0.8
		happened.emit("perk", {"by": h, "id": "echo", "at": b.position})
	h.calm = 0.0
	h.hold = false
	if f:
		b.yaw = yaw_to(f.pos - b.position)
	elif h.aim.length() > 0.3:
		b.yaw = yaw_to(h.aim)
	var wait: float = s.get("wait", 0.2)
	var at: Vector3 = ground(f.pos if f else b.position + fwd(b.yaw) * 2.6)
	var hits: int = s.get("hits", 1)
	var every: float = s.get("every", 0.2)
	var more: float = 1.0 + 0.08 * (h.skill.get(id, 1) - 1)
	happened.emit("skill", {"by": h, "id": id, "at": at if s.what != "buff" else b.position, "secs": s.get("secs", 0.0), "full": full})
	if s.has("heal"):
		for q in here():
			q.hp = minf(q.hp_max, q.hp + q.hp_max * s.heal * more)
			happened.emit("healed", {"by": q})
	if s.has("then") or full: # what follows the first blow
		var first: float = 0.0 if s.what == "buff" else (s.secs if s.what == "rush" else wait)
		var turn: float = b.yaw
		var L: Array = s.get("then", []) + (h.six[id].get("more", []) if full else [])
		for i in L.size():
			var g: Dictionary = L[i][1]
			if g.get("boom", false) and s.has("boom"):
				g = g.duplicate()
				g.dmg *= s.boom
			later.append([first + L[i][0] * (1.0 if not g.get("boom", false) or not full else 1.5), func(): _stage(h, id, g, 10 + i, f, turn)])
	if s.has("cost"):
		h.hp = maxf(1.0, h.hp - h.hp_max * s.cost)
	var near: Array = [h]
	if s.has("team"):
		near = [me] + ([pet] if pet else [])
		near = near.filter(func(q): return q == h or (q.alive() and flat(q.body.position, b.position) < s.team))
	for x in s.get("self", {}):
		for q in near:
			q.buff[x] = s.self[x] * more
		if x == "wings":
			h.dash_n = maxi(h.dash_n, 3)
	match s.what:
		"buff":
			if id == "heal":
				for q in here():
					q.hp = minf(q.hp_max, q.hp + q.hp_max * (0.45 if q == h else 0.30) * more)
					happened.emit("healed", {"by": q})
			elif s.get("buff", "") == "clone":
				h.buff.clone = s.t * more
				h.trick = b.position
			elif s.has("buff"):
				for q in near:
					q.buff[s.buff] = s.t * more
			h.busy = 0.25
		"rush":
			var d: Vector3 = at - b.position
			var far := clampf(flat(at, b.position), 2.0, 11.0)
			var dir := Vector3(d.x, 0, d.z).normalized() if f else fwd(b.yaw)
			var to: Vector3 = b.position + dir * (far + (1.9 if s.has("through") else -1.3) if f else 5.0)
			b.leap(to, s.secs, 1.0 if s.has("high") else 0.0)
			h.safe = s.secs + 0.1
			h.busy = s.secs
			later.append([s.secs, func():
				var o: Vector3 = at if f and s.has("through") else h.body.position + (dir * 0.8 if not s.has("high") else Vector3.ZERO)
				_area(h, id, o, s, 0)])
		"around":
			if not s.has("free"):
				h.busy = wait
				h.slow_t = wait + 0.25
			if s.has("taunt"):
				for g in foes:
					if g.alive() and not g.still and not g.locked and flat(g.pos, b.position) < s.r + 3.0:
						g.tgt = h
						g.tgt_t = 6.0
			for i in hits:
				later.append([wait + i * every, func(): _area(h, id, h.body.position, s, i)])
		"at":
			h.busy = minf(wait, 0.45)
			h.slow_t = h.busy + 0.2
			var spot := [at]
			for i in hits:
				later.append([wait + i * every, func():
					if f and f.alive() and id != "meteor" and (i == 0 or s.has("follow")):
						spot[0] = ground(f.pos)
					elif s.has("follow"):
						var g := target(12.0 if h.cls != "pet" else 22.0, h)
						if g: spot[0] = ground(g.pos)
					_area(h, id, spot[0], s, i)])
		"line":
			h.busy = wait + 0.05
			h.slow_t = wait + 0.3
			later.append([wait, func(): _line(h, id, s)])
		"chain":
			h.busy = wait
			later.append([wait, func(): _jump(h, f, id, s)])
		"hook":
			h.busy = wait + 0.1
			for g in foes: # the farthest within reach
				if g.alive() and not g.locked and not g.still and flat(g.pos, b.position) < 12.0 and flat(g.pos, b.position) > flat(f.pos, b.position) and absf(g.pos.y - b.position.y) < 2.5:
					f = g
			later.append([wait, func():
				if not f.alive() or not h.alive(): return
				var from := f.pos
				h.body.yaw = yaw_to(f.pos - h.body.position)
				if not f.boss and not f.still:
					_place(f, h.body.position + fwd(h.body.yaw) * (1.2 + f.k.rad))
				happened.emit("area", {"by": h, "id": id, "at": f.pos, "r": 1.4, "from": from, "i": 0, "n": 1})
				_strike(h, f, s.dmg * _taught(h, id), s, h.body.position)])
		"step":
			h.safe = 1.0
			h.busy = 0.8
			var L: Array = foes.filter(func(g): return g.alive() and not g.locked and flat(g.pos, b.position) < 12.0 and absf(g.pos.y - b.position.y) < 2.5).slice(0, 5)
			if L.size() == 1: L = [L[0], L[0], L[0]]
			for i in L.size():
				later.append([0.10 + i * 0.13, func():
					var g: Foe = L[i]
					if not g.alive() or not h.alive(): return
					var from: Vector3 = h.body.position
					var to: Vector3 = world.push(g.pos + Vector3(g.pos.x - from.x, 0, g.pos.z - from.z).normalized().rotated(Vector3.UP, 0.4) * (g.k.rad + 1.1), 0.35)
					to = ground(Vector3(to.x, from.y, to.z))
					if absf(to.y - from.y) < 1.5: h.body.put(to, 0.0)
					h.body.yaw = yaw_to(g.pos - h.body.position)
					happened.emit("area", {"by": h, "id": id, "at": g.pos, "r": 1.4, "from": from, "i": 0, "n": 1})
					_strike(h, g, s.dmg * _taught(h, id), s, h.body.position)])
		"summon":
			h.busy = wait
			later.append([wait, func(): _raise(h, id, s)])
		"shot":
			h.busy = wait
			h.slow_t = wait + 0.2
			var n: int = s.get("count", 1)
			for i in n:
				later.append([wait + i * 0.07, func():
					var from: Vector3 = _muzzle(h)
					var d: Vector3 = (f.pos + Vector3(0, 1.0, 0) - from).normalized() if f and f.alive() else fwd(h.body.yaw)
					_shot(h, id, from, d.rotated(Vector3.UP, (i - (n - 1) * 0.5) * (0.16 if not s.has("home") else 0.5)), s.speed, s.dmg * _taught(h, id), f, s.get("burst", 0.0), s.has("pierce"))])
	return true

## A later part of a skill with several. i counts from 10, so that the show can tell them apart.
func _stage(h: Hero, id: String, s: Dictionary, i: int, f: Foe, yaw: float) -> void:
	if not h.alive(): return
	var o: Vector3 = h.body.position
	var g := f if f and f.alive() and flat(f.pos, o) < (14.0 if h.cls != "pet" else 24.0) else target(12.0 if h.cls != "pet" else 22.0, h)
	if s.get("strong", false):
		for q in foes:
			if q.alive() and not q.locked and not q.still and flat(q.pos, o) < 13.0 and (g == null or q.hp > g.hp): g = q
	var spot: Vector3 = ground(g.pos if g else o + fwd(yaw) * 3.0)
	match s.what:
		"around": _area(h, id, o, s, i)
		"ahead": _area(h, id, ground(o + fwd(yaw) * s.far), s, i)
		"at":
			for k in s.get("hits", 1):
				later.append([k * s.get("every", 0.2), func(): _area(h, id, spot, s, i)])
		"line": _line(h, id, s, yaw if not g else yaw_to(g.pos - o), i)
		"chain": _jump(h, g, id, s, i)
		"shot":
			var n: int = s.count
			happened.emit("area", {"by": h, "id": id, "at": o, "r": 1.0, "i": i, "n": 1, "what": "shot"})
			for k in n:
				later.append([k * 0.05, func():
					var a: float = TAU * k / n + yaw
					var d := Vector3(sin(a), 0.35, cos(a)).normalized()
					var all: Array = foes.filter(func(q): return q.alive() and not q.locked and flat(q.pos, h.body.position) < 13.0)
					_shot(h, id, h.body.position + Vector3(0, 1.4, 0) + d * 0.6, d, s.speed, s.dmg * _taught(h, id), all[k % all.size()] if not all.is_empty() else null, 0.0)])
		"summon":
			_raise(h, id, s, i)

func _raise(h: Hero, id: String, s: Dictionary, i := 0) -> void:
	for q in s.n:
		var a: float = h.body.yaw + PI + (q - (s.n - 1) * 0.5) * 0.9
		_n += 1
		bones.append({"n": _n, "pos": ground(world.push(h.body.position + Vector3(sin(a), 0, cos(a)) * 1.9, 0.35)), "yaw": h.body.yaw, "t": s.t + 0.15 * q, "by": h, "hit": 0.9 + 0.2 * q, "dmg": s.dmg * _taught(h, id), "bite": 0.0, "vel": Vector3.ZERO, "born": s.t})
	happened.emit("area", {"by": h, "id": id, "at": h.body.position, "r": 2.6, "i": i, "n": 1, "what": "summon"})

func _shot(h: Hero, id: String, from: Vector3, dir: Vector3, speed: float, dmg: float, to: Foe, burst: float, pierce := false) -> void:
	_n += 1
	shots.append({"n": _n, "id": id, "pos": from, "dir": dir, "speed": speed, "dmg": dmg, "t": 0.0, "burst": burst, "seek": to, "by": h, "pierce": pierce, "had": [], "left": 3 if id == "disk" else 0, "home": id.begins_with("w_") or id.begins_with("n_") or id.begins_with("ng_") or id.begins_with("nd_") or (id.begins_with("sv_") and not id.ends_with("0"))})

func _swing(h: Hero, reach: float, wide: float, mult: float, s: Dictionary) -> void:
	if not h.alive():
		return
	var o: Vector3 = h.body.position
	var n := 0
	for f in foes:
		if not f.alive() or f.locked or absf(f.pos.y - o.y) > 2.4:
			continue
		var d := f.pos - o
		var far := Vector2(d.x, d.z).length()
		if far - f.k.rad < reach and (far < 0.9 or absf(angle_difference(h.body.yaw, yaw_to(d))) < wide):
			_strike(h, f, mult, s, o)
			n += 1
	happened.emit("swung", {"by": h, "n": n})

func _place(f: Foe, at: Vector3) -> void: # moved by force, but not through a wall or over an edge
	var p := ground(world.push(Vector3(at.x, f.pos.y, at.z), f.k.rad))
	if absf(p.y - f.pos.y) < 1.4: f.pos = p

func _area(h: Hero, id: String, at: Vector3, s: Dictionary, i: int) -> void:
	if not h.alive():
		return
	var n: int = s.get("hits", 1)
	happened.emit("area", {"by": h, "id": id, "at": at, "r": s.r, "i": i, "n": n})
	for f in foes:
		if not f.alive() or f.locked or absf(f.pos.y - at.y) > 3.0 or flat(f.pos, at) - f.k.rad > s.r:
			continue
		if s.get("front", false) and flat(f.pos, at) > 1.0 and absf(angle_difference(h.body.yaw, yaw_to(f.pos - at))) > 1.35:
			continue
		if s.has("pull") and not f.boss and not f.still:
			var rest: float = 0.5 if s.what == "at" else 1.6
			var far := flat(f.pos, at)
			if far > rest:
				_place(f, at + Vector3(f.pos.x - at.x, 0, f.pos.z - at.z).normalized() * maxf(rest, far - s.pull * (0.28 if n > 1 else 1.0)))
		_strike(h, f, s.dmg * _taught(h, id), s, at)

## Everyone in a lane in front of the hero.
func _line(h: Hero, id: String, s: Dictionary, yaw := INF, i := 0) -> void:
	if not h.alive(): return
	var o: Vector3 = h.body.position
	var d := fwd((yaw if yaw != INF else h.body.yaw) + s.get("turn", 0.0))
	happened.emit("area", {"by": h, "id": id, "at": o + d * s.len * 0.5, "r": s.wide, "from": o, "to": o + d * s.len, "i": i, "n": 1, "what": "line"})
	for f in foes:
		if not f.alive() or f.locked or absf(f.pos.y - o.y) > 3.0: continue
		var v := Vector3(f.pos.x - o.x, 0, f.pos.z - o.z)
		var x := v.dot(d)
		if x > -0.3 and x < s.len + f.k.rad and absf(v.x * d.z - v.z * d.x) < s.wide + f.k.rad:
			_strike(h, f, s.dmg * _taught(h, id), s, o)

func _jump(h: Hero, f: Foe, id: String, s: Dictionary, stage := 0) -> void:
	var seen := []
	var from: Vector3 = h.body.position
	for i in s.n:
		if f == null: return
		seen.append(f)
		happened.emit("area", {"by": h, "id": id, "at": f.pos, "r": 1.2, "from": from, "i": i + stage, "n": s.n, "what": "chain"})
		from = f.pos
		var g := f
		f = null
		for q in foes:
			if q.alive() and not q.locked and not q in seen and flat(q.pos, from) < 7.0 and absf(q.pos.y - from.y) < 3.0 and (f == null or flat(q.pos, from) < flat(f.pos, from)):
				f = q
		_strike(h, g, s.dmg * _taught(h, id) * pow(0.9, i), s, from)

func _strike(h: Hero, f: Foe, mult: float, s: Dictionary, from: Vector3) -> void:
	if not f.alive(): return
	var crit := rng.randf() < h.crit
	var d: float = h.atk * mult * rng.randf_range(0.92, 1.08) * (1.8 + h.cdmg if crit else 1.0)
	if h.ai: d *= MATE
	if f.boss: d *= 1.0 + h.boss + (0.15 if h.perk.has("hunter") else 0.0)
	if not h.perk.is_empty():
		if h.perk.has("reaper") and f.hp < f.hp_max * 0.3: d *= 1.25
		if h.perk.has("opener") and f.hp >= f.hp_max: d *= 1.4
	if h.has("rage"): d *= 1.4
	if h.has("might"): d *= 1.25
	if h.has("fury"): d *= 1.8
	if h.god_t > 0.0: d *= 1.35
	elif h.suit: d *= 1.30
	if h.has("hide"): # out of the shadow
		d *= 2.5
		h.buff.hide = 0.0
	if f.mark > 0.0: d *= 1.35
	if s.has("exec") and f.hp < f.hp_max * s.exec[0]: d *= s.exec[1]
	if slow > 0.0: d *= 1.5
	if f.st == BROKEN: d *= 1.35
	if h == me: d *= 1.0 + minf(combo / 10, 5) * 0.04
	if rule.get("one", false) and h == me: d = f.hp_max * (1.0 if not f.boss else 0.34)
	if h == me or h == pet: f.mine += minf(d, maxf(f.hp, 0.0))
	f.hp -= d
	h.calm = 0.0
	if s.has("drain") or h.has("drain"):
		var to: Hero = h if h.cls != "pet" else me # what the servant drinks is for its master
		to.hp = minf(to.hp_max, to.hp + minf(d * (s.get("drain", 0.0) + (0.12 if h.has("drain") else 0.0)), to.hp_max * (0.12 if to == h else 0.04)))
	elif h.leech > 0.0 and not s.has("tick"):
		h.hp = minf(h.hp_max, h.hp + minf(d * h.leech, h.hp_max * 0.03))
	if s.has("mark"): f.mark = s.mark
	if s.has("slow"): f.late = s.slow
	if s.has("burn") or h.has("poison"):
		f.burn = maxf(f.burn, s.get("burn", 0.0) + (3.0 if h.has("poison") else 0.0))
		f.burn_by = h
	if not s.has("tick"):
		if h == me:
			combo += 1
			combo_t = COMBO
			combo_dmg += d
			stop = maxf(stop, s.get("stop", 0.02) + (0.03 if crit else 0.0))
		if not s.has("quiet"):
			var fill := (100.0 if rule.get("meter", false) else 1.0) * (1.0 if not h.ai else 0.7) * h.gauge
			h.super_m = minf(100.0, h.super_m + (0.7 + 0.45 * minf(mult, 6.0)) * fill)
	var away := f.pos - from
	away.y = 0
	if not f.still and not s.has("tick"):
		f.knock = (away.normalized() if away.length() > 0.05 else fwd(h.body.yaw)) * s.get("push", 0.8) * (0.12 if f.boss else 1.0)
		if f.tgt_t <= 0.0 and h != f.tgt and h.cls != "pet" and rng.randf() < 0.3: # turns to whoever hurts it
			f.tgt = h
	var dead := f.hp <= 0.0
	if not h.perk.is_empty() and not s.has("tick") and not s.has("proc"): _powers(h, f, crit, dead)
	happened.emit("hit", {"by": h, "foe": f, "dmg": d, "crit": crit, "dead": dead, "tick": s.has("tick")})
	if dead:
		f.hp = 0.0
		f.st = DEAD
		f.t = 0.0
		if f.boss: # the others lose heart
			darts.clear()
			marks.clear()
		return
	if s.has("tick"): return
	if h == me and combo % 15 == 0 and not s.has("storm"): # every fifteenth blow calls down lightning
		var at := f.pos
		later.append([0.10, func():
			happened.emit("area", {"by": h, "id": "bolt", "at": at, "r": 2.2, "i": 0, "n": 1, "free": true})
			for g in foes:
				if g.alive() and not g.locked and flat(g.pos, at) - g.k.rad < 2.2:
					_strike(h, g, 1.6, {"storm": true, "stun": 0.4, "stop": 0.06}, at)])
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
			f.poise -= (minf(mult, 9.0) * (1.0 + s.get("stun", 0.0)) + s.get("poise", 0.0)) * (1.0 if not h.ai else MATE) * h.brk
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

## The powers of what one wears, at every blow that lands.
func _powers(h: Hero, f: Foe, crit: bool, dead: bool) -> void:
	if crit and h.perk.has("ember") and not f.still:
		f.burn = maxf(f.burn, 3.0)
		f.burn_by = h
	if h.perk.has("frost") and not f.still and rng.randf() < 0.12: f.late = maxf(f.late, 3.0)
	if h.perk.has("feast") and dead: h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.05)
	if h.perk.has("chainer") and h == me and combo > 0 and combo % 10 == 0:
		for id in h.kit: h.cd[id] = maxf(0.0, h.cd.get(id, 0.0) - 1.0)
	if h.perk.has("thunder") and h.wait.get("thunder", 0.0) <= 0.0 and rng.randf() < 0.09:
		h.wait.thunder = 1.2
		var at := f.pos
		later.append([0.08, func():
			happened.emit("area", {"by": h, "id": "bolt", "at": at, "r": 2.2, "i": 0, "n": 1, "free": true})
			for g in foes:
				if g.alive() and not g.locked and flat(g.pos, at) - g.k.rad < 2.2:
					_strike(h, g, 1.3, {"storm": true, "proc": true, "stun": 0.3, "stop": 0.04}, at)])

# ---------------------------------------------------------------- time
func tick(dt: float) -> void:
	for q in later.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			later.erase(q)
			q[1].call()
	slow = maxf(slow - dt, 0.0)
	if combo > 0:
		combo_t -= dt
		if combo_t <= 0.0:
			happened.emit("combo", {"n": combo, "dmg": combo_dmg})
			combo = 0
			combo_dmg = 0.0
	_live(me, dt)
	_nano(me, dt)
	if pet:
		_live(pet, dt)
		if on_pet(): pet.body.carry(self, pet, dt)
		else: pet.body.think(self, pet, dt)
	_fly(dt)
	_dead_men(dt)
	for h in folk:
		var ht := dt * (0.5 if slow > 0.0 else 1.0)
		_live(h, ht)
		h.body.think(self, h, ht)
	var ft := dt * (SLOW if slow > 0.0 else 1.0)
	_come(ft)
	var busy := 0
	for f in foes:
		if (f.st == WIND or f.st == STRIKE) and not f.boss:
			busy += 1
	for f in foes.duplicate():
		busy += _think(f, ft * (0.5 if f.late > 0.0 else 1.0), busy)
		if f.burn > 0.0 and f.alive():
			f.burn -= dt
			f.burn_t -= dt
			if f.burn_t <= 0.0:
				f.burn_t = 0.5
				_strike(f.burn_by, f, 0.28 * f.burn_by.might, {"tick": true}, f.pos)
		f.mark = maxf(f.mark - dt, 0.0)
		f.late = maxf(f.late - dt, 0.0)
	for f in foes.duplicate():
		if f.st == DEAD and f.t > 1.6:
			f.gone += dt
			if f.gone > 1.5:
				foes.erase(f)

func _live(h: Hero, dt: float) -> void:
	h.cool = maxf(h.cool - dt, 0.0)
	h.busy = maxf(h.busy - dt, 0.0)
	h.slow_t = maxf(h.slow_t - dt, 0.0)
	h.safe = maxf(h.safe - dt, 0.0)
	h.dodged = maxf(h.dodged - dt, 0.0)
	h.chain_t = maxf(h.chain_t - dt, 0.0)
	h.hold_cd = maxf(h.hold_cd - dt, 0.0)
	h.arm_cd = maxf(h.arm_cd - dt, 0.0)
	h.entry_cd = maxf(h.entry_cd - dt, 0.0)
	h.calm += dt
	for id in h.cd:
		h.cd[id] = maxf(h.cd[id] - dt, 0.0)
	for b in h.buff:
		h.buff[b] = maxf(h.buff[b] - dt, 0.0)
	for x in h.wait:
		h.wait[x] = maxf(h.wait[x] - dt, 0.0)
	if not h.has("clone"): h.trick = Vector3.INF
	var most: int = maxi(h.dashes, 3 if h.has("wings") else 0)
	if h.dash_n < most:
		h.dash_cd -= dt
		if h.dash_cd <= 0.0:
			h.dash_n += 1
			h.dash_cd = h.k.dash_cd
	if h.hold:
		h.hold_t += dt
		h.calm = 0.0
		if h.cls == "swift":
			h.guard -= 16.0 * dt
			if h.guard <= 0.0: hold(false, h)
	else:
		h.guard = minf(100.0, h.guard + 15.0 * dt)
	if h.turn and not h.body.leaping(): ascend(h)
	if rule.get("meter", false):
		h.super_m = 100.0
	if h.alive():
		h.hp = minf(h.hp_max, h.hp + h.hp_max * ((0.05 if h.calm > 5.0 else 0.0) + h.regen) * dt)
	if h.down > 0.0:
		h.down -= dt
		if h.down <= 0.0:
			h.down = 0.0
			h.hp = h.hp_max * (1.0 if h == me else 0.6)
			h.safe = 2.0
			happened.emit("up", {"by": h})

## The raised dead walk up to the nearest foe and hack at it.
func _dead_men(dt: float) -> void:
	for m in bones.duplicate():
		m.t -= dt
		m.bite = maxf(0.0, m.bite - dt)
		m.vel = Vector3.ZERO
		if m.t <= 0.0:
			bones.erase(m)
			happened.emit("crumble", {"by": m.by, "at": m.pos})
			continue
		var f: Foe = null
		for g in foes:
			if g.alive() and not g.locked and flat(g.pos, m.pos) < 16.0 and absf(g.pos.y - m.pos.y) < 3.0 and (f == null or flat(g.pos, m.pos) < flat(f.pos, m.pos)):
				f = g
		if f == null or m.t > m.born - 0.6:
			continue
		var v := Vector3(f.pos.x - m.pos.x, 0, f.pos.z - m.pos.z)
		m.yaw = rotate_toward(m.yaw, yaw_to(v), dt * 9.0)
		if v.length() > f.k.rad + 1.0:
			m.vel = v.normalized() * 4.0
		for o in bones:
			if o != m and flat(o.pos, m.pos) < 0.7:
				m.vel += Vector3(m.pos.x - o.pos.x + 0.01, 0, m.pos.z - o.pos.z).normalized() * 1.6
		var p := ground(world.push(m.pos + m.vel * dt, 0.3))
		if absf(p.y - m.pos.y) < 1.2: m.pos = p
		m.hit -= dt
		if m.hit <= 0.0 and v.length() < f.k.rad + 1.5:
			m.hit = 1.1
			m.bite = 0.5
			_strike(m.by, f, m.dmg, {"quiet": true, "push": 0.3, "stop": 0.0}, m.pos)

func _fly(dt: float) -> void:
	for w in shots.duplicate():
		w.t += dt
		var g: Foe = w.seek
		if g and g.alive() and w.t < 0.9 and not w.pierce:
			var to: Vector3 = (g.pos + Vector3(0, 1.0, 0) - w.pos).normalized()
			if to.dot(w.dir) > 0.2 or w.left > 0 or (w.home and w.t > 0.12):
				w.dir = w.dir.slerp(to, 1.0 - exp(-dt * (7.0 if w.left == 0 and not w.home else 14.0))).normalized()
		var was: Vector3 = w.pos
		var now: Vector3 = was + w.dir * w.speed * dt
		var end: bool = w.t > 1.6
		var hit: Foe = null
		for f in foes:
			if f.alive() and not f.locked and not f in w.had and flat(f.pos, now) < f.k.rad + (0.55 if not w.pierce else 1.3) and now.y > f.pos.y - 0.4 and now.y < f.pos.y + f.k.tall + 0.4 + f.air:
				hit = f
				break
		if world.ray(was, now) < 0.99 or now.y < world.floor_at(now.x, now.y + 0.8, now.z) + 0.05:
			end = true
		w.pos = now
		if hit and (w.pierce or w.left > 0) and not end: # goes on
			w.had.append(hit)
			happened.emit("struck", {"by": w.by, "id": w.id, "at": now})
			_strike(w.by, hit, w.dmg, {"push": 2.0, "stun": 0.2}, was)
			if not w.pierce:
				w.left -= 1
				w.t = 0.0
				w.seek = null
				for f in foes:
					if f.alive() and not f.locked and not f in w.had and flat(f.pos, now) < 8.0 and (w.seek == null or flat(f.pos, now) < flat(w.seek.pos, now)):
						w.seek = f
				if w.seek == null: shots.erase(w)
				else: w.dir = (w.seek.pos + Vector3(0, 1.0, 0) - now).normalized()
			continue
		if hit or end:
			shots.erase(w)
			var at := Vector3(now.x, world.floor_at(now.x, now.y + 0.8, now.z), now.z)
			if w.burst > 0.0 and (hit or w.t < 1.6):
				happened.emit("burst", {"by": w.by, "id": w.id, "at": at if now.y - at.y < 3.0 else now, "r": w.burst})
				for f in foes:
					if f.alive() and not f.locked and f.pos.distance_to(Vector3(now.x, f.pos.y + clampf(now.y - f.pos.y, 0.0, 1.5), now.z)) - f.k.rad < w.burst:
						_strike(w.by, f, w.dmg, {"push": 2.0, "stun": 0.2, "stop": 0.05} if not w.id.begins_with("n") or w.id == "nova" else _of_shot(w), now)
			elif hit:
				happened.emit("struck", {"by": w.by, "id": w.id, "at": now})
				_strike(w.by, hit, w.dmg, _of_shot(w), was)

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
	if not folk.is_empty() or f.tgt != self.me: _whom(f, dt)
	var me := f.tgt
	var body = me.body
	var there_at: Vector3 = body.position if me.trick == Vector3.INF else me.trick # a shadow fools it
	f.cool -= dt
	f.stun = maxf(f.stun - dt, 0.0)
	var d: Vector3 = there_at - f.pos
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
				elif not f.hit_yet:
					for h in here():
						if flat(f.pos, h.body.position) < f.k.rad + 0.9 and absf(f.pos.y - h.body.position.y) < 3.0 and _hurt(h, f, f.dmg * f.mv.get("mul", 1.0)):
							f.hit_yet = true
				f.vel = (f.pos - was) / maxf(dt, 0.0001)
			if f.t > last:
				if f.mv.do == "leap":
					f.air = 0.0
					happened.emit("boom", {"at": f.pos, "r": f.mv.r, "foe": f, "big": true})
					_press(f, f.pos, f.mv.r + 0.3, f.mv.get("mul", 1.0))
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
			var p: Vector3 = world.push(f.tgt.body.position if f.tgt.trick == Vector3.INF else f.tgt.trick, f.k.rad)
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
	var me := f.tgt
	var body = me.body
	match m.do:
		"cut":
			if absf(d.y) < 3.2 and there and far < f.k.reach + (0.35 if not f.boss else 0.6) and absf(angle_difference(f.yaw, yaw_to(d))) < (1.0 if not f.boss else 1.25) or (there and me.safe > 0.0 and me.dodged > 0.0 and far < f.k.reach + 3.2):
				if me.trick == Vector3.INF: _hurt(me, f, f.dmg * mul)
			for h in here(): # whoever else stands in its way
				var e: Vector3 = h.body.position - f.pos
				if h != me and absf(e.y) < 3.2 and Vector2(e.x, e.z).length() < f.k.reach and absf(angle_difference(f.yaw, yaw_to(e))) < 0.9:
					_hurt(h, f, f.dmg * mul)
		"slam":
			var at: Vector3 = f.spots[0]
			happened.emit("boom", {"at": at, "r": m.r, "foe": f, "big": f.boss})
			_press(f, at, m.r + 0.2, mul)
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
		var got := false
		for h in here():
			var mid: Vector3 = h.body.position + Vector3(0, 1.0, 0)
			if Vector2(w.pos.x - mid.x, w.pos.z - mid.z).length() < 0.62 and absf(w.pos.y - mid.y) < 1.2:
				got = _hurt(h, w.foe, w.dmg, w.dir) or got
		if got:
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
			for h in here():
				if flat(m.pos, h.body.position) < m.r + 0.1 and absf(h.body.position.y - m.pos.y) < 3.0:
					_hurt(h, m.foe, m.dmg)

## Everybody inside a circle on the ground gets it.
func _press(f: Foe, at: Vector3, r: float, mul: float) -> void:
	for h in here():
		var p: Vector3 = h.body.position
		if flat(at, p) < r + (2.8 if h.dodged > 0.0 else 0.0) and absf(p.y - at.y) < 3.0:
			_hurt(h, f, f.dmg * mul)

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
		for h in [me] + folk:
			var b := Vector3(p.x - h.body.position.x, 0, p.z - h.body.position.z)
			if b.length() < f.k.rad + 0.4 and b.length() > 0.001 and absf(p.y - h.body.position.y) < 1.8:
				p += b.normalized() * (f.k.rad + 0.4 - b.length())
	p = world.push(p, f.k.rad)
	var y: float = world.floor_at(p.x, p.y + 0.6, p.z)
	if absf(y - f.pos.y) > 1.2 and f.st != DEAD: # does not step over an edge
		return
	p.y = y
	f.pos = p

## The blow has come as far as a hero: it hurts, it is caught, or it was dodged at the last moment and time stands still.
func _hurt(h: Hero, f: Foe, dmg: float, way := Vector3.ZERO) -> bool:
	var o: Vector3 = h.body.position
	if h.safe > 0.0:
		if h.dodged > 0.0:
			h.dodged = 0.0
			h.safe = maxf(h.safe, 0.5)
			if h == me:
				slow = 1.9
				happened.emit("dodged", {"by": h, "foe": f})
		return false
	var from: Vector3 = -way if way != Vector3.ZERO else f.pos - o
	if h.hold and h.cls == "swift" and way == Vector3.ZERO and flat(f.pos, o) < 7.0 and f.alive():
		_riposte(h, f)
		return false
	if h.hold and parries(h) and absf(angle_difference(h.body.yaw, yaw_to(from))) < 1.9:
		if h.hold_t < PARRY:
			_parry(h, f, way == Vector3.ZERO and f.alive() and flat(f.pos, o) < 7.0)
			return true
		dmg *= 0.55 if h.cls != "fist" else 0.65 # too late: the blade takes only a part of it
		h.guard -= 14.0 + 40.0 * dmg / h.hp_max
		happened.emit("blocked", {"by": h, "foe": f, "neat": false, "broke": h.guard <= 0.0})
		if h.guard <= 0.0:
			h.guard = 0.0
			h.hold = false
			h.hold_cd = 2.5
			happened.emit("hold", {"by": h, "on": false})
	if h.hold and h.cls == "tank" and h.shield and absf(angle_difference(h.body.yaw, yaw_to(from))) < 1.9:
		var neat: bool = h.hold_t < 0.28
		h.guard -= (6.0 if neat else 10.0 + 45.0 * dmg / h.hp_max)
		h.safe = 0.2
		h.super_m = minf(100.0, h.super_m + (9.0 if neat else 3.0))
		if neat and way == Vector3.ZERO: # caught in the very moment: the foe loses its footing
			if f.boss: f.poise -= 7.0
			elif f.alive():
				f.stun = 1.5
				f.st = HURT
				f.t = 0.0
			if h == me: slow = 0.7
		if h.guard <= 0.0:
			h.guard = 0.0
			h.hold = false
			h.hold_cd = 2.5
			happened.emit("hold", {"by": h, "on": false})
		happened.emit("blocked", {"by": h, "foe": f, "neat": neat, "broke": h.guard <= 0.0})
		return true
	if h.has("aegis"):
		h.safe = 0.2
		happened.emit("blocked", {"by": h, "foe": f, "neat": false, "broke": false, "aegis": true})
		return true
	if h.nano != "" and h.wait.get("wall", 0.0) <= 0.0: # the shield of light takes one blow, then it has to gather itself
		h.wait.wall = Nano.NANO[h.nano].ward * (0.75 if h.suit else 1.0)
		h.safe = 0.2
		happened.emit("blocked", {"by": h, "foe": f, "neat": false, "broke": false, "aegis": true, "ward": true})
		return true
	var d: float = dmg * rng.randf_range(0.9, 1.1) * (1.0 - h.def)
	if h.has("stone"): d *= 0.5
	if h.perk.has("giant") and h.hp > h.hp_max * 0.7: d *= 0.8
	if h.god_t > 0.0: d *= 0.65
	elif h.suit: d *= 0.62 if h.nano != "titan" else 0.52
	if h.ai: d *= 0.6
	if h.hold and h.cls == "great": d *= 0.7
	if rule.get("god", false): d = 0.0
	h.hp -= d
	h.calm = 0.0
	if h == me: combo_t = minf(combo_t, 0.01) if combo > 0 else 0.0
	if h.perk.has("ward") and h.hp < h.hp_max * 0.35 and h.wait.get("ward", 0.0) <= 0.0:
		h.wait.ward = 30.0
		h.buff.aegis = 3.0
		h.hp = maxf(h.hp, h.hp_max * 0.05)
		happened.emit("perk", {"by": h, "id": "ward", "at": o})
	if (h.has("thorn") or h.perk.has("spikes")) and f and f.alive():
		happened.emit("thorn", {"by": h, "foe": f})
		_strike(h, f, 1.5 if h.has("thorn") else 0.8, {"quiet": true, "proc": true}, o)
	if h.hp <= 0.0 and (h.has("scarab") or (h.perk.has("phoenix") and h.wait.get("phoenix", 0.0) <= 0.0)):
		if h.has("scarab"): h.buff.scarab = 0.0
		else: h.wait.phoenix = 120.0
		h.hp = h.hp_max * 0.5
		h.safe = 1.4
		happened.emit("rose", {"by": h})
		return true
	happened.emit("hurt", {"by": h, "foe": f, "dmg": d, "dead": h.hp <= 0.0})
	if h.hp <= 0.0:
		h.hp = 0.0
		h.down = 3.2
		h.buff = {}
		h.hold = false
		h.trick = Vector3.INF
		if h.god_t > 0.0: _mortal(h)
		if h.suit: _strip(h)
		if h == me:
			slow = 0.0
			if body.riding:
				body.dismount()
			later.clear()
	else:
		h.safe = 0.35
		if h.cls == "mage": h.hold = false
	return true

## A drink from the bag.
func drink(h: Hero = me) -> bool:
	if not h.alive() or h.hp >= h.hp_max or h.cd.get("drink", 0.0) > 0.0:
		return false
	h.hp = minf(h.hp_max, h.hp + h.hp_max * 0.45)
	h.cd["drink"] = 8.0
	happened.emit("drink", {"by": h})
	return true
