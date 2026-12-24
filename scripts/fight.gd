extends RefCounted
## Rules of the open arena: everyone has a place on the floor (x, z). No graphics here, so bots can test it at full speed.
signal ev(name: String, d: Dictionary)
enum S { IDLE, WIND, STRIKE, REC, OPEN, BROKEN, ROAR, DEAD }
const STRIKE_T := 0.22
const ARENA_R := 6.8
const POSTS := [[Vector2(4.3, -4.6), 0.62], [Vector2(-4.3, -4.6), 0.62]]
const WALK := 3.7
const DASH_V := 11.5
const DASH_T := 0.27
const DASH_CD := 1.1
## seconds before a skill can be used again
const SKILL := {"thrust": 8.0, "wave": 10.0, "bolt": 12.0, "fire": 14.0, "aegis": 18.0, "heal": 25.0}
## dir = where the blade travels on screen
const ATK := {
	"ltr": {"dir": Vector2(1, 0), "wind": 0.95, "dmg": 1.0},
	"rtl": {"dir": Vector2(-1, 0), "wind": 0.95, "dmg": 1.0},
	"down": {"dir": Vector2(0, -1), "wind": 1.05, "dmg": 1.25},
	"dl": {"dir": Vector2(-0.707, -0.707), "wind": 0.95, "dmg": 1.1},
	"dr": {"dir": Vector2(0.707, -0.707), "wind": 0.95, "dmg": 1.1},
	"thrust": {"dir": Vector2.ZERO, "wind": 1.1, "dmg": 1.7, "heavy": true},
	"charge": {"dir": Vector2.ZERO, "wind": 1.15, "dmg": 1.6, "heavy": true},
}
const COMBO1 := [["ltr"], ["rtl"], ["down"], ["ltr", "rtl"], ["dl", "ltr"], ["rtl", "down"], ["thrust"], ["dr", "rtl"], ["ltr", "rtl", "down"]]
const COMBO2 := [["ltr", "rtl", "ltr"], ["dl", "dr", "thrust"], ["rtl", "ltr", "down"], ["down", "thrust"], ["dr", "rtl", "ltr", "down"], ["thrust", "ltr"], ["dl", "ltr", "rtl"]]
## easy, normal, hard: parry window, wind-up scale, damage scale, foe life scale
const DIFF := [[0.56, 1.2, 0.5, 0.65], [0.42, 1.0, 1.0, 1.0], [0.30, 0.86, 1.3, 1.1]]
const KIND := {
	"guard": {"name": "ผู้เฝ้าประตูเมฆา", "hp": 900.0, "dmg": 18.0, "reach": 3.0, "walk": 1.75, "rad": 0.62, "pace": 1.0},
	"frost": {"name": "อัศวินน้ำแข็ง", "hp": 380.0, "dmg": 12.0, "reach": 2.6, "walk": 2.2, "rad": 0.5, "pace": 0.92},
}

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
	var far_t := 0.0
	var burn := 0.0
	var side := 1.0
	var near := false
	func fwd() -> Vector2:
		return Vector2(-sin(yaw), -cos(yaw))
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
var plvl := 1
var stage := 1
var foes: Array[Foe] = []
var token := -1
var token_t := 0.0
var live := false
var over := false
# player
var p_max := 100.0
var p_hp := 100.0
var atk := 11.0
var pos := Vector2(0, 4.6)
var yaw := 0.0
var vel := Vector2.ZERO
var move := Vector2.ZERO # wish direction on the floor, length 0..1
var dash_t := -1.0
var dash_dir := Vector2.ZERO
var dash_cd := 0.0
var rush: Foe = null
var rush_t := 0.0
var pull := Vector2.ZERO
var pull_t := 0.0
var slash_t := 0.0
var last_dir := Vector2.ZERO
var chain := 0
var chain_t := 0.0
var hurt_t := 0.0
var safe_t := 0.0
var aegis := 0.0
var super_m := 0.0
var cd := {}
var pend: Array = []
var waves: Array = []
var stat := {"parry": 0, "perfect": 0, "dodge": 0, "hurt": 0, "best": 0, "dmg": 0.0, "time": 0.0, "skill": 0}

static func yaw_to(v: Vector2) -> float:
	return atan2(-v.x, -v.y)

func setup(player_level: int, stage_no: int, difficulty: int, sd := 0) -> void:
	if sd != 0:
		rng.seed = sd
	diff = difficulty
	plvl = player_level
	stage = stage_no
	p_max = 100.0 + 14.0 * (plvl - 1)
	p_hp = p_max
	atk = 11.0 * (1.0 + 0.13 * (plvl - 1))
	for k in SKILL:
		cd[k] = 0.0
	var list := [["guard", Vector2(1.0, -3.4)], ["frost", Vector2(-3.6, -0.6)]]
	if stage >= 3:
		list.append(["frost", Vector2(3.9, 0.2)])
	for q in list:
		var f := Foe.new()
		f.id = foes.size()
		f.kind = q[0]
		f.k = KIND[q[0]]
		f.hp_max = f.k.hp * (1.0 + 0.19 * (stage - 1)) * DIFF[diff][3]
		f.hp = f.hp_max
		f.dmg = f.k.dmg * (1.0 + 0.12 * (stage - 1)) * DIFF[diff][2]
		f.pos = q[1]
		f.yaw = yaw_to(pos - f.pos)
		f.dur = 0.8
		foes.append(f)

func begin() -> void:
	live = true

func alive() -> Array:
	return foes.filter(func(f): return f.alive())

## The foe the player and the camera care about: an attacker first, then the nearest.
func target(max_d := 99.0) -> Foe:
	var best: Foe = null
	var bs := 1e9
	for f in foes:
		if not f.alive():
			continue
		var d: float = f.pos.distance_to(pos)
		if d > max_d:
			continue
		if f.tti() < 9.0 and d < f.k.reach + 2.0:
			d -= 4.0
		elif f.st == S.BROKEN or f.st == S.OPEN:
			d -= 1.0
		if d < bs:
			bs = d
			best = f
	return best

func pace(f: Foe) -> float:
	return DIFF[diff][1] * f.k.pace * (0.86 if f.phase == 2 else 1.0) * maxf(0.8, 1.0 - 0.02 * (stage - 1))

func _emit(n: String, f: Foe, d := {}) -> void:
	d["foe"] = f.id if f else -1
	ev.emit(n, d)

func _go(f: Foe, s: int, d: float) -> void:
	f.st = s
	f.t = 0.0
	f.dur = d

func _idle(f: Foe, d: float) -> void:
	f.guard_hits = 0
	_go(f, S.IDLE, d)
	_emit("idle", f)

func _start_combo(f: Foe, c: Array = []) -> void:
	if c.is_empty():
		var pool := COMBO1 if f.phase == 1 else COMBO2
		var top := pool.size() if (f.phase == 2 or stage > 1 or stat.time > 20.0) else 5
		var i := rng.randi_range(0, top - 1)
		if i == f.last:
			i = (i + 1) % top
		f.last = i
		c = pool[i]
	f.combo = c
	f.ci = 0
	f.clean = true
	_attack(f)

func _attack(f: Foe) -> void:
	f.a_name = f.combo[f.ci]
	f.a = ATK[f.a_name]
	f.parry_q = 0
	f.near = f.pos.distance_to(pos) < f.k.reach + 0.4
	var w: float = f.a.wind * pace(f) * (1.0 if f.ci == 0 else 0.68)
	if f.phase == 2 and rng.randf() < 0.25:
		w *= 1.3
	_go(f, S.WIND, w)
	_emit("wind", f, {"name": f.a_name, "dir": f.a.dir, "time": w, "heavy": f.heavy(), "window": DIFF[diff][0]})

func reach(f: Foe) -> float:
	return f.k.reach + (0.35 if f.a_name in ["thrust", "charge"] else 0.0)

func arc(f: Foe) -> float:
	return 0.5 if f.heavy() else 1.15

func in_blade(f: Foe) -> bool:
	var v := pos - f.pos
	return v.length() < reach(f) and absf(angle_difference(f.yaw, yaw_to(v))) < arc(f)

func can_act() -> bool:
	return live and not over and hurt_t <= 0.0 and dash_t < 0.0 and rush == null

# ---------------------------------------------------------------- player actions
func slash(v: Vector2) -> bool:
	if not can_act() or slash_t > 0.0 or v.length() < 0.01:
		return false
	v = v.normalized()
	var thr: Foe = null
	for f in foes:
		if f.tti() <= DIFF[diff][0] and f.pos.distance_to(pos) < reach(f) + 0.6 and (thr == null or f.tti() < thr.tti()):
			thr = f
	if thr and not thr.heavy() and v.dot(thr.a.dir) < -0.5:
		thr.parry_q = 2 if thr.tti() <= 0.19 else 1
		slash_t = thr.tti() + 0.06
		yaw = yaw_to(thr.pos - pos)
		_emit("slash", thr, {"dir": v, "parry": true, "time": thr.tti()})
		return true
	var f := target(3.8)
	slash_t = 0.22 if (f and f.st == S.BROKEN) else 0.27
	if f:
		var to := f.pos - pos
		yaw = yaw_to(to)
		if to.length() > 1.75 and f.st != S.WIND and f.st != S.STRIKE:
			pull = to.normalized() * minf(to.length() - 1.6, 1.1) / 0.12
			pull_t = 0.12
	pend.append([0.10, v])
	_emit("slash", f, {"dir": v, "parry": false, "time": 0.10})
	return true

func dash() -> bool:
	if not live or over or dash_t >= 0.0 or dash_cd > 0.0 or rush or hurt_t > 0.12:
		return false
	var v := move
	if v.length() < 0.2:
		var f := target(6.0)
		v = (pos - f.pos) if f else Vector2(sin(yaw), cos(yaw))
	dash_dir = v.normalized()
	dash_t = 0.0
	dash_cd = DASH_CD
	hurt_t = 0.0
	slash_t = 0.0
	pend.clear()
	for f in foes:
		f.parry_q = 0
	_emit("dash", null, {"dir": dash_dir})
	return true

func ready_skill(id: String) -> bool:
	return can_act() and cd[id] <= 0.0

func skill(id: String) -> bool:
	if not ready_skill(id):
		return false
	var f := target(9.0)
	if f == null and id in ["thrust", "bolt", "fire"]:
		return false
	cd[id] = SKILL[id]
	stat.skill += 1
	if f:
		yaw = yaw_to(f.pos - pos)
	_emit("skill", f, {"id": id})
	match id:
		"thrust":
			rush = f
			rush_t = 0.0
		"wave":
			waves.append({"pos": pos, "dir": Vector2(-sin(yaw), -cos(yaw)), "t": 0.0, "hit": []})
			slash_t = 0.3
		"bolt":
			_damage(f, atk * 4.0, "bolt")
			_stagger(f, 1.4)
		"fire":
			for g in alive():
				if g.pos.distance_to(f.pos) < 2.8:
					_damage(g, atk * 4.5, "fire")
					g.burn = 3.0
		"aegis":
			aegis = 4.0
		"heal":
			p_hp = minf(p_max, p_hp + p_max * 0.32)
	return true

func use_super() -> bool:
	if super_m < 100.0 or not can_act():
		return false
	super_m = 0.0
	safe_t = 0.6
	_emit("super", null)
	for f in alive():
		if f.pos.distance_to(pos) < 4.5:
			_damage(f, atk * 3.0, "super")
			if f.alive() and f.st != S.ROAR:
				_break(f, 2.8)
	return true

# ---------------------------------------------------------------- damage
func _stagger(f: Foe, d: float) -> void:
	if f.st in [S.DEAD, S.ROAR, S.BROKEN]:
		return
	f.parry_q = 0
	_go(f, S.OPEN, d)
	_emit("open", f, {"time": d})

func _poise(f: Foe, x: float) -> void:
	if f.st in [S.DEAD, S.ROAR, S.BROKEN]:
		return
	f.poise -= x * (1.0 if f.kind == "guard" else 1.5)
	if f.poise <= 0.0:
		_break(f, 3.0)

func _break(f: Foe, d: float) -> void:
	f.poise = 100.0
	f.parry_q = 0
	_go(f, S.BROKEN, d)
	_emit("broken", f, {"time": d})

func _damage(f: Foe, x: float, kind: String, dir := Vector2.ZERO) -> void:
	if not f.alive() or over:
		return
	if f.st == S.ROAR:
		x *= 0.1
	f.hp = maxf(0.0, f.hp - x)
	stat.dmg += x
	super_m = minf(100.0, super_m + x * 0.07)
	_emit("ehit", f, {"dmg": x, "kind": kind, "chain": chain, "dir": dir})
	if f.hp <= 0.0:
		_go(f, S.DEAD, 0.0)
		f.vel = Vector2.ZERO
		if alive().is_empty():
			over = true
			_emit("win", f)
		else:
			_emit("kill", f)
	elif f.kind == "guard" and f.phase == 1 and f.hp <= f.hp_max * 0.5 and f.st != S.BROKEN:
		_roar(f)

func _roar(f: Foe) -> void:
	f.phase = 2
	f.parry_q = 0
	f.poise = 100.0
	_go(f, S.ROAR, 1.7)
	_emit("roar", f)

func _land(v: Vector2) -> void:
	var f := target(2.65)
	if f == null:
		return
	var m := 0.0
	var behind := absf(angle_difference(f.yaw, yaw_to(pos - f.pos))) > 1.9
	match f.st:
		S.OPEN: m = 1.0
		S.BROKEN: m = 1.6
		S.REC: m = 0.5
		S.WIND: m = 0.3
		S.STRIKE: m = 0.2
	if behind and f.st != S.BROKEN:
		m = maxf(m, 1.1)
	if m == 0.0:
		if f.st == S.IDLE:
			f.guard_hits += 1
			chain = 0
			_emit("clink", f, {"dir": v})
			if f.guard_hits >= 2:
				token = f.id
				token_t = 0.0
				f.t = maxf(f.t, f.dur)
		return
	if chain_t > 0.0 and v.dot(last_dir) < 0.6:
		chain += 1
	else:
		if chain_t > 0.0:
			m *= 0.65
		chain = 1
	stat.best = maxi(stat.best, chain)
	last_dir = v
	chain_t = 0.9
	m *= 1.0 + minf(chain - 1, 10) * 0.08
	_damage(f, atk * m * rng.randf_range(0.93, 1.07), "crit" if (f.st == S.BROKEN and chain % 5 == 0) else ("back" if behind and f.st != S.BROKEN else "slash"), v)

func _impact(f: Foe) -> void:
	var dm: float = f.dmg * f.a.dmg
	if f.parry_q > 0:
		var perfect := f.parry_q == 2
		stat.parry += 1
		if perfect:
			stat.perfect += 1
		super_m = minf(100.0, super_m + (13.0 if perfect else 8.0))
		f.parry_q = 0
		slash_t = 0.0
		last_dir = Vector2.ZERO
		_emit("parry", f, {"perfect": perfect, "dir": f.a.dir})
		_poise(f, 27.0 if perfect else 17.0)
	elif not in_blade(f):
		if f.near:
			stat.dodge += 1
			super_m = minf(100.0, super_m + 4.0)
		_emit("missed", f, {"near": f.near})
		if f.near:
			_poise(f, 9.0)
	elif (dash_t >= 0.0 and dash_t < 0.30) or safe_t > 0.0 or rush:
		stat.dodge += 1
		super_m = minf(100.0, super_m + 6.0)
		_emit("missed", f, {"near": true})
		_poise(f, 11.0)
	elif aegis > 0.0:
		_emit("blocked", f)
		_poise(f, 12.0)
	else:
		f.clean = false
		_hurt(f, dm)
	if f.st == S.STRIKE and not over:
		_go(f, S.REC, 0.26 * pace(f))

func _hurt(f: Foe, x: float) -> void:
	p_hp = maxf(0.0, p_hp - x)
	stat.hurt += 1
	hurt_t = 0.32
	slash_t = 0.0
	pend.clear()
	chain = 0
	super_m = minf(100.0, super_m + 6.0)
	pull = (pos - f.pos).normalized() * 3.6
	pull_t = 0.16
	_emit("hurt", f, {"dmg": x, "dir": f.a.dir})
	if p_hp <= 0.0:
		over = true
		_emit("lose", f)

# ---------------------------------------------------------------- time
func step(dt: float) -> void:
	if not live or over:
		return
	stat.time += dt
	hurt_t = maxf(0.0, hurt_t - dt)
	slash_t = maxf(0.0, slash_t - dt)
	safe_t = maxf(0.0, safe_t - dt)
	dash_cd = maxf(0.0, dash_cd - dt)
	if aegis > 0.0:
		aegis -= dt
		if aegis <= 0.0:
			_emit("aegis_end", null)
	for k in cd:
		cd[k] = maxf(0.0, cd[k] - dt)
	if chain_t > 0.0:
		chain_t -= dt
		if chain_t <= 0.0:
			chain = 0
	_player(dt)
	for q in pend.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			pend.erase(q)
			_land(q[1])
	for w in waves.duplicate():
		w.t += dt
		w.pos += w.dir * 13.0 * dt
		for f in alive():
			if not f in w.hit and f.pos.distance_to(w.pos) < 1.35:
				w.hit.append(f)
				_damage(f, atk * 3.6, "wave")
				_poise(f, 16.0)
		if w.t > 0.8:
			waves.erase(w)
	_token(dt)
	for f in foes:
		if over:
			return
		if f.alive():
			_foe(f, dt)
	for f in alive():
		_keep(f, dt)

func _bound(p: Vector2, r: float) -> Vector2:
	for q in POSTS:
		var v: Vector2 = p - q[0]
		if v.length() < q[1] + r:
			p = q[0] + v.normalized() * (q[1] + r)
	return p.limit_length(ARENA_R - r)

func _player(dt: float) -> void:
	var want := Vector2.ZERO
	if dash_t >= 0.0:
		dash_t += dt
		want = dash_dir * DASH_V
		vel = want
		if dash_t >= DASH_T:
			dash_t = -1.0
			vel = dash_dir * WALK
	elif rush:
		rush_t += dt
		var to := rush.pos - pos
		vel = to.normalized() * 17.0
		if to.length() < 1.7 or rush_t > 0.55 or not rush.alive():
			var f := rush
			rush = null
			vel = Vector2.ZERO
			if to.length() < 2.2 and f.alive():
				_damage(f, atk * 4.0, "thrust")
				_poise(f, 30.0)
				if f.st in [S.IDLE, S.WIND, S.STRIKE, S.REC]:
					_stagger(f, 0.9)
	elif pull_t > 0.0:
		pull_t -= dt
		vel = pull
	else:
		want = move.limit_length(1.0) * WALK * (0.45 if slash_t > 0.0 else 1.0) * (0.0 if hurt_t > 0.0 else 1.0)
		vel = vel.lerp(want, 1.0 - exp(-dt * 14.0))
	pos = _bound(pos + vel * dt, 0.35)
	if slash_t <= 0.0 and rush == null and dash_t < 0.0:
		var f := target(5.0)
		if f:
			yaw = rotate_toward(yaw, yaw_to(f.pos - pos), dt * 11.0)
		elif vel.length() > 0.5:
			yaw = rotate_toward(yaw, yaw_to(vel), dt * 11.0)

func _token(dt: float) -> void:
	token_t += dt
	var cur: Foe = foes[token] if token >= 0 else null
	if cur and cur.st in [S.WIND, S.STRIKE, S.REC]:
		token_t = 0.0
		return
	if cur == null or not cur.alive() or cur.st in [S.BROKEN, S.OPEN, S.ROAR] or token_t > 3.5:
		var best := -1
		var bd := 1e9
		for f in foes:
			var d: float = f.pos.distance_to(pos) + (2.5 if f.id == token else 0.0)
			if f.alive() and f.st == S.IDLE and d < bd:
				bd = d
				best = f.id
		if best != token:
			token_t = 0.0
		token = best

func _foe(f: Foe, dt: float) -> void:
	if f.burn > 0.0:
		f.burn -= dt
		if int((f.burn + dt) * 2.0) != int(f.burn * 2.0):
			_damage(f, atk * 0.35, "burn")
			if not f.alive():
				return
	var to := pos - f.pos
	var d := to.length()
	var n := to.normalized()
	var face := yaw_to(to)
	f.t += dt
	var want := Vector2.ZERO
	match f.st:
		S.IDLE:
			f.yaw = rotate_toward(f.yaw, face, dt * 3.0)
			var mine := token == f.id
			if mine:
				if d > f.k.reach * 0.72:
					want = n * f.k.walk
				f.far_t = f.far_t + dt if d > 4.0 else 0.0
				if f.t >= f.dur and absf(angle_difference(f.yaw, face)) < 0.4:
					if d < f.k.reach * 0.88:
						_start_combo(f)
					elif f.far_t > 2.2 and d < 6.5:
						f.far_t = 0.0
						_start_combo(f, ["charge"])
			else:
				if fmod(f.t + f.id, 5.0) < dt:
					f.side = -f.side
				want = Vector2(-n.y, n.x) * f.side * 0.8
				if d < 3.9:
					want -= n * 1.3
				elif d > 5.2:
					want += n * 1.3
		S.WIND:
			if f.tti() > 0.34:
				f.yaw = rotate_toward(f.yaw, face, dt * (2.4 if f.ci == 0 else 3.4))
			if d > f.k.reach * 0.7 and f.a_name != "charge":
				want = n * (0.7 if f.ci == 0 else 1.9)
			if f.t >= f.dur:
				_go(f, S.STRIKE, STRIKE_T)
				_emit("strike", f, {"name": f.a_name, "dir": f.a.dir, "heavy": f.heavy()})
		S.STRIKE:
			var v: float = {"thrust": 4.0, "charge": 14.0}.get(f.a_name, 1.8)
			if d > 1.5:
				want = f.fwd() * v
			if f.t >= f.dur:
				_impact(f)
		S.REC:
			if f.t >= f.dur:
				f.ci += 1
				if f.ci < f.combo.size() and d < f.k.reach + 1.6:
					_attack(f)
				elif f.clean:
					var o: float = 1.25 + 0.15 * f.combo.size()
					_go(f, S.OPEN, o)
					_emit("open", f, {"time": o})
				else:
					_idle(f, rng.randf_range(0.6, 1.1) * pace(f))
				token_t = 3.0
		S.OPEN:
			if f.t >= f.dur:
				_idle(f, rng.randf_range(0.6, 1.2) * pace(f))
		S.BROKEN:
			if f.t >= f.dur:
				if f.kind == "guard" and f.phase == 1 and f.hp <= f.hp_max * 0.5:
					_roar(f)
				else:
					_idle(f, 0.7)
		S.ROAR:
			if f.t >= f.dur:
				_idle(f, 0.3)
	f.vel = f.vel.lerp(want, 1.0 - exp(-dt * (30.0 if f.st == S.STRIKE else 7.0)))

func _keep(f: Foe, dt: float) -> void:
	f.pos = _bound(f.pos + f.vel * dt, f.k.rad)
	var v := pos - f.pos
	var m: float = f.k.rad + 0.62
	if v.length() < m:
		var n := v.normalized() if v.length() > 0.01 else Vector2(0, 1)
		pos = _bound(f.pos + n * m, 0.35)
		if pos.distance_to(f.pos) < m:
			f.pos = _bound(pos - n * m, f.k.rad)
	for g in alive():
		if g.id > f.id:
			var w: Vector2 = g.pos - f.pos
			if w.length() < 1.7:
				var u := (w.normalized() if w.length() > 0.01 else Vector2(1, 0)) * (1.7 - w.length()) * 0.5
				g.pos += u
				f.pos -= u
