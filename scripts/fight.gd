extends RefCounted
## Rules of the duel. No graphics here, so bots can play it at full speed in tests.
signal ev(name: String, d: Dictionary)
enum S { IDLE, WIND, STRIKE, REC, OPEN, BROKEN, ROAR, DEAD, WAIT }

const STRIKE_T := 0.22
const ATK := {
	"ltr": {"dir": Vector2(1, 0), "wind": 0.95, "dmg": 1.0},
	"rtl": {"dir": Vector2(-1, 0), "wind": 0.95, "dmg": 1.0},
	"down": {"dir": Vector2(0, -1), "wind": 1.05, "dmg": 1.25},
	"dl": {"dir": Vector2(-0.707, -0.707), "wind": 0.95, "dmg": 1.1},
	"dr": {"dir": Vector2(0.707, -0.707), "wind": 0.95, "dmg": 1.1},
	"thrust": {"dir": Vector2(0, 0), "wind": 1.15, "dmg": 1.9, "heavy": true},
}
const COMBO1 := [["ltr"], ["rtl"], ["down"], ["ltr", "rtl"], ["dl", "ltr"], ["rtl", "down"], ["thrust"], ["dr", "rtl"], ["ltr", "rtl", "down"]]
const COMBO2 := [["ltr", "rtl", "ltr"], ["dl", "dr", "thrust"], ["rtl", "ltr", "down"], ["down", "thrust"], ["dr", "rtl", "ltr", "down"], ["thrust", "ltr"], ["dl", "ltr", "rtl"]]
## easy, normal, hard: parry window, wind-up scale, damage scale
const DIFF := [[0.56, 1.2, 0.5], [0.42, 1.0, 1.0], [0.30, 0.86, 1.3]]

var rng := RandomNumberGenerator.new()
var diff := 1
var plvl := 1
var elvl := 1
var p_max := 100.0
var p_hp := 100.0
var atk := 11.0
var e_max := 1200.0
var e_hp := 1200.0
var edmg := 14.0
var poise := 100.0
var shield := 100.0
var super_m := 0.0
var mana := 40.0
var st := S.WAIT
var t := 0.0
var dur := 1.0
var combo: Array = []
var ci := 0
var a := {}
var a_name := ""
var clean := true
var guard_hits := 0
var phase := 1
var last_combo := -1
# player
var slash_t := 0.0
var slash_dir := Vector2.ZERO
var last_dir := Vector2.ZERO
var chain := 0
var chain_t := 0.0
var dodge_t := -1.0
var dodge_cd := 0.0
var hurt_t := 0.0
var blocking := false
var parry_q := 0
var pend: Array = []
var stat := {"parry": 0, "perfect": 0, "dodge": 0, "block": 0, "hurt": 0, "best": 0, "dmg": 0.0, "time": 0.0}

func setup(player_level: int, enemy_level: int, difficulty: int, sd := 0) -> void:
	if sd != 0:
		rng.seed = sd
	diff = difficulty
	plvl = player_level
	elvl = enemy_level
	p_max = 100.0 + 14.0 * (plvl - 1)
	p_hp = p_max
	atk = 11.0 * (1.0 + 0.13 * (plvl - 1))
	e_max = 1200.0 * (1.0 + 0.24 * (elvl - 1)) * (0.6 if diff == 0 else 1.0)
	e_hp = e_max
	edmg = 17.0 * (1.0 + 0.17 * (elvl - 1)) * DIFF[diff][2]

func begin() -> void:
	_idle(1.3)

func _go(s: int, d: float) -> void:
	st = s
	t = 0.0
	dur = d

func _idle(d: float) -> void:
	guard_hits = 0
	_go(S.IDLE, d)
	ev.emit("idle", {})

func speed() -> float:
	return DIFF[diff][1] * (0.86 if phase == 2 else 1.0) * maxf(0.8, 1.0 - 0.02 * (elvl - 1))

func tti() -> float:
	if st == S.WIND:
		return dur - t + STRIKE_T
	if st == S.STRIKE:
		return dur - t
	return 99.0

func _next_combo() -> void:
	var pool := COMBO1 if phase == 1 else COMBO2
	var top := pool.size() if (phase == 2 or elvl > 1 or stat.time > 25.0) else 5
	var i := rng.randi_range(0, top - 1)
	if i == last_combo:
		i = (i + 1) % top
	last_combo = i
	combo = pool[i]
	ci = 0
	clean = true
	_attack()

func _attack() -> void:
	a_name = combo[ci]
	a = ATK[a_name]
	parry_q = 0
	var w: float = a.wind * speed() * (1.0 if ci == 0 else 0.68)
	if phase == 2 and rng.randf() < 0.25:
		w *= 1.3 # delayed swing, punishes early hands
	_go(S.WIND, w)
	ev.emit("wind", {"name": a_name, "dir": a.dir, "time": w, "heavy": a.has("heavy"), "window": DIFF[diff][0]})

func can_act() -> bool:
	return hurt_t <= 0.0 and dodge_t < 0.0 and p_hp > 0.0 and st != S.DEAD and st != S.WAIT

## Swipe direction in screen terms, y up.
func slash(v: Vector2) -> bool:
	if not can_act() or slash_t > 0.0 or v.length() < 0.01:
		return false
	v = v.normalized()
	blocking = false
	var left := tti()
	if left <= DIFF[diff][0] and not a.has("heavy") and v.dot(a.dir) < -0.5:
		parry_q = 2 if left <= 0.19 else 1
		slash_t = left + 0.06
		ev.emit("slash", {"dir": v, "parry": true, "time": left})
		return true
	slash_t = 0.21 if st == S.BROKEN else 0.27
	slash_dir = v
	pend.append([0.10, v])
	ev.emit("slash", {"dir": v, "parry": false, "time": 0.10})
	return true

func dodge(side: int) -> bool:
	if not can_act() or dodge_cd > 0.0 or parry_q > 0:
		return false
	blocking = false
	slash_t = 0.0
	pend.clear()
	dodge_t = 0.0
	ev.emit("dodge", {"side": side})
	return true

func set_block(on: bool) -> void:
	var was := blocking
	blocking = on and can_act() and shield > 0.0
	if was != blocking:
		ev.emit("guard", {"on": blocking})

func use_super() -> bool:
	if super_m < 100.0 or not can_act() or st in [S.BROKEN, S.ROAR]:
		return false
	super_m = 0.0
	parry_q = 0
	ev.emit("super", {})
	_damage(atk * 2.5, "super")
	if st != S.DEAD and st != S.ROAR:
		_break(2.8)
	return true

func can_cast() -> bool:
	return mana >= 100.0 and can_act() and st != S.ROAR

func cast(kind: String) -> void:
	mana = 0.0
	ev.emit("cast", {"kind": kind})
	if kind == "heal":
		p_hp = minf(p_max, p_hp + p_max * 0.35)
	elif kind == "bolt":
		_damage(atk * 5.0, "bolt")
		if st != S.DEAD and st != S.ROAR and st != S.BROKEN:
			_poise(45.0)
			if st != S.BROKEN:
				_go(S.OPEN, 1.1)
				ev.emit("open", {"time": 1.1})
	elif kind == "fire":
		_damage(atk * 9.0, "fire")

func _gain(s: float, m: float) -> void:
	super_m = minf(100.0, super_m + s)
	mana = minf(100.0, mana + m)

func _poise(x: float) -> void:
	poise -= x
	if poise <= 0.0:
		_break(3.2)

func _break(d: float) -> void:
	poise = 100.0
	parry_q = 0
	_go(S.BROKEN, d)
	ev.emit("broken", {"time": d})

func _damage(x: float, kind: String) -> void:
	if st == S.DEAD or st == S.WAIT:
		return
	if st == S.ROAR:
		x *= 0.1
	e_hp = maxf(0.0, e_hp - x)
	stat.dmg += x
	_gain(x * 0.10, x * 0.05)
	ev.emit("ehit", {"dmg": x, "kind": kind, "chain": chain, "dir": slash_dir})
	if e_hp <= 0.0:
		_go(S.DEAD, 0.0)
		ev.emit("win", {})
	elif phase == 1 and e_hp <= e_max * 0.5 and st != S.BROKEN:
		_roar()

func _roar() -> void:
	phase = 2
	parry_q = 0
	poise = 100.0
	pend.clear()
	_go(S.ROAR, 1.9)
	ev.emit("roar", {})

func _land(v: Vector2) -> void:
	var m := 0.0
	match st:
		S.OPEN: m = 1.0
		S.BROKEN: m = 1.6
		S.REC: m = 0.5
		S.WIND: m = 0.25
		S.STRIKE: m = 0.2
	if m == 0.0:
		if st == S.IDLE:
			guard_hits += 1
			chain = 0
			ev.emit("clink", {"dir": v})
			if guard_hits >= 2:
				t = maxf(t, dur - 0.05)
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
	_damage(atk * m * rng.randf_range(0.93, 1.07), "crit" if (st == S.BROKEN and chain % 5 == 0) else "slash")

func _impact() -> void:
	var heavy: bool = a.has("heavy")
	var dm: float = edmg * a.dmg
	if parry_q > 0:
		var perfect := parry_q == 2
		stat.parry += 1
		if perfect:
			stat.perfect += 1
		_gain(14.0 if perfect else 9.0, 9.0 if perfect else 6.0)
		parry_q = 0
		slash_t = 0.0
		last_dir = Vector2.ZERO
		ev.emit("parry", {"perfect": perfect, "dir": a.dir})
		_poise(27.0 if perfect else 17.0)
	elif dodge_t >= 0.03 and dodge_t < 0.46:
		stat.dodge += 1
		_gain(5.0, 6.0)
		ev.emit("dodged", {})
		_poise(12.0 if heavy else 7.0)
	elif blocking and shield > 0.0:
		stat.block += 1
		shield = maxf(0.0, shield - dm * (1.6 if heavy else 0.85))
		if heavy:
			clean = false
			_hurt(dm * 0.45)
		ev.emit("blocked", {"broke": shield <= 0.0, "heavy": heavy})
		if shield <= 0.0:
			set_block(false)
	else:
		clean = false
		_hurt(dm)
	if st == S.STRIKE:
		_go(S.REC, 0.26 * speed())
		ev.emit("rec", {"time": dur})

func _hurt(x: float) -> void:
	p_hp = maxf(0.0, p_hp - x)
	stat.hurt += 1
	hurt_t = 0.32
	slash_t = 0.0
	pend.clear()
	chain = 0
	blocking = false
	_gain(6.0, 3.0)
	ev.emit("hurt", {"dmg": x, "dir": a.dir})
	if p_hp <= 0.0:
		st = S.WAIT
		ev.emit("lose", {})

func step(dt: float) -> void:
	if st == S.WAIT or st == S.DEAD:
		return
	stat.time += dt
	hurt_t = maxf(0.0, hurt_t - dt)
	slash_t = maxf(0.0, slash_t - dt)
	dodge_cd = maxf(0.0, dodge_cd - dt)
	if chain_t > 0.0:
		chain_t -= dt
		if chain_t <= 0.0:
			chain = 0
	if dodge_t >= 0.0:
		dodge_t += dt
		if dodge_t > 0.52:
			dodge_t = -1.0
			dodge_cd = 0.10
	if not blocking:
		shield = minf(100.0, shield + dt * 2.0)
	for q in pend.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			pend.erase(q)
			_land(q[1])
			if st == S.DEAD:
				return
	t += dt
	if t < dur:
		return
	match st:
		S.IDLE:
			_next_combo()
		S.WIND:
			_go(S.STRIKE, STRIKE_T)
			ev.emit("strike", {"name": a_name, "dir": a.dir, "heavy": a.has("heavy")})
		S.STRIKE:
			_impact()
		S.REC:
			ci += 1
			if ci < combo.size():
				_attack()
			elif clean:
				var d := 1.35 + 0.15 * combo.size()
				_go(S.OPEN, d)
				ev.emit("open", {"time": d})
			else:
				_idle(rng.randf_range(0.7, 1.2) * speed())
		S.OPEN:
			_idle(rng.randf_range(0.7, 1.4) * speed())
		S.BROKEN:
			if phase == 1 and e_hp <= e_max * 0.5:
				_roar()
			else:
				_idle(0.8)
		S.ROAR:
			_idle(0.4)
