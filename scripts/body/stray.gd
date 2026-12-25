extends RefCounted
## Moves a beast (beast.gd). Answers to the same calls as actor.gd, so the show need not know which of the two it has.
const Beast = preload("res://scripts/body/beast.gd")
var rig: Beast
var kind := ""
var lock := 0.0
var hop_t := -1.0
var dead := false
var a_t := -1.0 # time inside the attack
var a_T := 0.5
var a_tail := 0.4
var a_move := ""
var pain := 0.0
var fall := 0.0
var spin := 0.0
var spin_v := 0.0
var cry := 0.0

func _init(r: Beast, k: String) -> void:
	rig = r
	kind = k

func arm(_on: bool, _now := false) -> void: pass
func act(clip: String, secs: float, _speed := 1.0, _start := 0.0, _flow := 15.0, _cancel := 0.0) -> void:
	if clip.begins_with("Hit"):
		pain = 1.0
	lock = secs
func cut(move: String, T: float, tail := 0.34, _flow := 16.0) -> void:
	a_t = 0.0
	a_T = maxf(T, 0.05)
	a_tail = maxf(tail, 0.15)
	a_move = move
	lock = T + tail
func cast(secs := 0.42, _speed := 1.25) -> void: cut("cast", secs * 0.5, secs * 0.5)
func twirl(turns: float, secs: float) -> void:
	spin = TAU * turns
	spin_v = spin / secs
func hop(_secs: float) -> void: pass
func roar(secs: float) -> void: cry = secs
func die() -> void:
	dead = true
	a_t = -1.0
func rise() -> void:
	dead = false
	fall = 0.0

func tick(dt: float, v: Vector2, yaw: float) -> void:
	var r := rig
	lock -= dt
	r.t += dt
	r.speed = r.speed.lerp(Vector2.ZERO if dead else v, 1.0 - exp(-dt * 9.0))
	pain = maxf(0.0, pain - dt * 3.2)
	cry = maxf(0.0, cry - dt)
	if spin > 0.0:
		spin = maxf(0.0, spin - spin_v * dt)
	r.rotation.y = yaw + spin
	r.rest()
	var w := 0.0 # how far the attack is drawn, and how far it has been let go
	var go := 0.0
	if a_t >= 0.0:
		a_t += dt
		if a_t < a_T:
			w = smoothstep(0.0, 1.0, minf(a_t / (a_T * 0.8), 1.0))
			go = smoothstep(a_T * 0.86, a_T, a_t)
		else:
			var u := (a_t - a_T) / a_tail
			w = maxf(0.0, 1.0 - u * 3.0)
			go = 1.0 - smoothstep(0.25, 1.0, u)
			if u >= 1.0:
				a_t = -1.0
	if dead:
		fall = minf(1.0, fall + dt * 2.0)
	var f := fall * fall * (3.0 - 2.0 * fall)
	var fast := clampf(r.speed.length() / 5.0, 0.0, 1.0)
	var s := sin(r.phase * TAU * 2.0)
	var br := sin(r.t * 2.1)
	w *= 1.0 - go
	match r.kind:
		"wolf":
			r.mv("body", Vector3(0, -0.02 + 0.012 * br + 0.05 * s * fast - 0.13 * w + 0.08 * go, 0.16 * w - 0.55 * go))
			r.tw("body", 0.05 * cos(r.phase * TAU * 2.0) * fast + 0.10 * w - 0.12 * go - 0.18 * pain, 0, 0)
			r.tw("chest", -0.06 * s * fast + 0.12 * w, 0.05 * sin(r.phase * TAU) * fast)
			r.tw("neck", -0.10 + 0.10 * fast - 0.35 * w + 0.45 * go + 0.4 * pain, 0.10 * sin(r.t * 0.7) * (1.0 - fast))
			r.tw("head", 0.12 + 0.25 * w - 0.25 * go, 0.14 * sin(r.t * 0.7) * (1.0 - fast), 0.25 * go)
			r.tw("jaw", -0.06 - 0.45 * w - 0.75 * sin(go * PI) - 0.5 * pain - 0.7 * float(cry > 0.0))
			r.tw("t1", -0.35 + 0.35 * fast, 0.22 * sin(r.t * 2.3))
			r.tw("t2", 0.25, 0.30 * sin(r.t * 2.3 - 0.8))
			if f > 0.0:
				r.mv("body", Vector3(0, -0.62 * f, 0))
				r.tw("body", 0, 0, 1.45 * f)
		"scorp":
			r.mv("body", Vector3(0.02 * sin(r.phase * TAU) * fast, 0.015 * br - 0.08 * w + 0.03 * go, 0.12 * w - 0.35 * go))
			r.tw("body", 0.10 * w - 0.16 * go - 0.2 * pain, 0.05 * sin(r.phase * TAU) * fast)
			var sting: bool = a_move != "rise"
			for i in 5:
				r.tw("t%d" % i, 0.05 * sin(r.t * 1.8 - i * 0.6) + ((0.20 * w - 0.42 * go) if sting else 0.0), 0.06 * sin(r.t * 1.3 - i * 0.5))
			for q in ["r", "l"]:
				var sg := 1.0 if q == "r" else -1.0
				var c := 0.0 if sting else 1.0
				r.tw("ca" + q, 0.10 * br + 0.35 * w * c - 0.1 * go, sg * (-0.10 + 0.10 * sin(r.t * 1.6 + sg) - 0.55 * w * c + 0.55 * go * c))
				r.tw("cb" + q, 0.0, sg * (0.25 * w - 0.45 * go) * c)
				r.tw("cc" + q, 0, sg * (-0.18 - 0.10 * sin(r.t * 3.0 + sg) - 0.45 * w + 0.35 * go))
			if f > 0.0:
				r.mv("body", Vector3(0, -0.20 * f, 0))
				r.tw("body", 0.0, 0, 0.35 * f)
				for i in 5: r.tw("t%d" % i, 0.42 * f, 0.1 * f)
		"crab":
			r.mv("body", Vector3(0, 0.02 * br + 0.02 * absf(s) * fast - 0.06 * w - 0.05 * go, 0.12 * w - 0.32 * go))
			r.tw("body", 0.14 * w - 0.20 * go - 0.18 * pain, 0, 0.05 * sin(r.phase * TAU) * fast)
			for q in ["r", "l"]:
				var sg := 1.0 if q == "r" else -1.0
				var c := 1.0 if q == "r" or a_move == "cross" else 0.35
				r.tw("ca" + q, 0.10 * sin(r.t * 1.5 + sg) + (1.05 * w - 0.55 * go) * c, sg * 0.10 * br)
				r.tw("cb" + q, (0.35 * w - 0.50 * go) * c, sg * (-0.15 + 0.3 * go * c))
				r.tw("cc" + q, 0.10 + 0.10 * sin(r.t * 2.6 + sg) + 0.40 * w * c - 0.25 * go)
			if f > 0.0:
				r.mv("body", Vector3(0, -0.30 * f, 0))
				r.tw("body", 0, 0, 2.7 * f)
		"jelly":
			var beat := 0.5 + 0.5 * sin(r.t * 2.4)
			r.mv("body", Vector3(0, 0.14 * sin(r.t * 1.2) + 0.05 * beat + 0.18 * w - 0.10 * go, 0.10 * w - 0.20 * go))
			r.tw("body", -0.28 * fast * signf(r.speed.y) - 0.45 * pain + 0.25 * w - 0.45 * go, r.t * 0.0, 0.08 * sin(r.t * 0.9))
			for i in 8:
				var an := i * TAU / 8.0
				var ax := Vector3(-cos(an), 0, -sin(an)) # turning about it lifts the arm outwards
				for j in 3:
					var n: String = ["a", "b", "c"][j] + str(i)
					var amt := 0.10 + 0.16 * sin(r.t * 2.4 - j * 0.9 + i) + 0.30 * w - 0.35 * go * float(j < 2) + 0.25 * fast + 0.35 * f
					r.turn_[r.ix[n]] = Basis(ax, -amt)
			if f > 0.0:
				r.mv("body", Vector3(0, -1.35 * f, 0))
				r.tw("body", 0.5 * f, 0, 0.7 * f)
	r.solve(dt, f)
