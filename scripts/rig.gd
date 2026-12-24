extends Node3D
## A humanoid posed by targets (hips, hands, feet, blade direction) and solved with two-bone IK. Faces -Z.
const Kit = preload("res://scripts/kit.gd")
const F := Vector3(0, 0, -1)
var b := {}
var sh_w := 0.21
var two_handed := false
var pose := {}
var _from := {}
var _fn := Callable()
var _t := 0.0
var _bl := 0.15
var clock := 0.0
var tip := Vector3.ZERO
var base := Vector3.ZERO
var blade_len := 0.95
var step_v := Vector2.ZERO # floor speed in body space (x right, y forward), metres per second at body scale
var phase := 0.0
var stride := 0.0

func _init() -> void:
	for n in ["pelvis", "chest", "head", "ua_r", "ua_l", "fa_r", "fa_l", "th_r", "th_l", "sn_r", "sn_l", "ft_r", "ft_l", "hd_r", "hd_l", "weapon", "shield"]:
		var x := Node3D.new()
		x.name = n
		add_child(x)
		b[n] = x

static func stand() -> Dictionary:
	return {"hip": Vector3(0, 0.93, 0), "hr": Vector3.ZERO, "cr": Vector3.ZERO, "nr": Vector3.ZERO, "g": Vector3(0.32, 1.05, -0.3), "d": Vector3(0, 0.8, -0.6), "e": Vector3(1, 0, 0),
		"l": Vector3(-0.3, 1.1, -0.32), "sn": Vector3(-0.3, 0, -1), "two": 0.0, "fr": Vector3(0.17, 0, 0.16), "fl": Vector3(-0.15, 0, -0.16), "yr": -0.5, "yl": 0.15}

static func mixp(a: Dictionary, c: Dictionary, k: float) -> Dictionary:
	var o := {}
	for n in a:
		if n == "d" or n == "e" or n == "sn":
			var x: Vector3 = a[n].normalized()
			var y: Vector3 = c[n].normalized()
			o[n] = x.slerp(y, k) if x.dot(y) > -0.99 else (x.lerp(y, k) + Vector3(0.01, 0.02, 0.01)).normalized()
		else:
			o[n] = lerp(a[n], c[n], k)
	return o

func play(fn: Callable, blend := 0.15) -> void:
	_from = pose
	_fn = fn
	_t = 0.0
	_bl = blend

func advance(dt: float) -> void:
	clock += dt
	_t += dt
	if not _fn.is_valid():
		return
	var p: Dictionary = _fn.call(_t)
	if _t < _bl and not _from.is_empty():
		p = mixp(_from, p, smoothstep(0.0, 1.0, _t / _bl))
	pose = p
	var v := step_v.length()
	stride = lerpf(stride, clampf(v / 1.0, 0.0, 1.0), 1.0 - exp(-dt * 12.0))
	if stride > 0.02:
		var s := clampf(0.20 + v * 0.075, 0.2, 0.46)
		phase += dt * TAU * v / (4.0 * s)
		p = p.duplicate()
		var d := (step_v / maxf(v, 0.01)) * s
		for q in [["fr", 0.12, 0.0], ["fl", -0.12, PI]]:
			var a: float = phase + q[2]
			var at := Vector3(q[1] - d.x * cos(a), maxf(0.0, sin(a)) * (0.10 + 0.035 * v), d.y * cos(a))
			p[q[0]] = p[q[0]].lerp(at, stride)
		p.hip = p.hip + Vector3(0, -0.035 - 0.022 * cos(2.0 * phase), 0) * stride
		p.cr = p.cr + Vector3(-0.045 * step_v.y, 0.10 * sin(phase), -0.03 * step_v.x) * stride
	solve(p)

static func ik(a: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var v := t - a
	var d := clampf(v.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	var n := v.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var p := (pole - n * pole.dot(n)).normalized()
	return [a + n * x + p * h, a + n * d]

static func along(p: Vector3, y: Vector3, front: Vector3) -> Transform3D:
	y = y.normalized()
	var z := -(front - y * front.dot(y))
	if z.length() < 0.01:
		z = y.cross(Vector3.RIGHT)
	z = z.normalized()
	return Transform3D(Basis(y.cross(z), y, z), p)

func solve(p: Dictionary) -> void:
	var pb := Basis.from_euler(p.hr)
	b.pelvis.transform = Transform3D(pb, p.hip)
	var cb := Basis.from_euler(p.cr)
	var co: Vector3 = p.hip + pb.slerp(cb, 0.4) * Vector3(0, 0.15, 0)
	var ct := Transform3D(cb, co)
	b.chest.transform = ct
	b.head.transform = Transform3D(Basis.from_euler(p.nr), ct * Vector3(0, 0.43, 0.0))
	# sword arm first: the weapon sits where the hand can really reach
	var sr := ct * Vector3(sh_w, 0.34, 0)
	var r := ik(sr, p.g, 0.30, 0.28, cb * Vector3(0.65, -0.8, 0.35))
	b.ua_r.transform = along(sr, sr - r[0], cb * Vector3(0.65, -0.8, 0.35))
	b.fa_r.transform = along(r[0], r[0] - r[1], cb * Vector3(0.65, -0.8, 0.35))
	var y: Vector3 = p.d.normalized()
	var x: Vector3 = p.e - y * p.e.dot(y)
	x = x.normalized() if x.length() > 0.05 else y.cross(Vector3(0.1, 0.2, 1)).normalized()
	var w := Transform3D(Basis(x, y, x.cross(y)), r[1])
	b.weapon.transform = w
	b.hd_r.transform = w
	var sl := ct * Vector3(-sh_w, 0.34, 0)
	var lt: Vector3 = p.l.lerp(r[1] - y * 0.2, p.two)
	var pl := cb * Vector3(-0.65, -0.8, 0.35)
	var l := ik(sl, lt, 0.30, 0.28, pl)
	b.ua_l.transform = along(sl, sl - l[0], pl)
	b.fa_l.transform = along(l[0], l[0] - l[1], pl)
	b.hd_l.transform = Transform3D(w.basis.slerp(along(Vector3.ZERO, Vector3.UP, F).basis, 1.0 - p.two).orthonormalized(), l[1])
	b.shield.transform = along(l[1] + p.sn.normalized() * 0.09, Vector3.UP, p.sn)
	for q in [["r", 1.0, p.fr, p.yr], ["l", -1.0, p.fl, p.yl]]:
		var hj: Vector3 = b.pelvis.transform * Vector3(0.105 * q[1], -0.05, 0)
		var toe := Vector3(-sin(q[3]), 0, -cos(q[3]))
		var k := ik(hj, q[2] + Vector3(0, 0.09, 0), 0.44, 0.44, toe + Vector3(0.12 * q[1], 0.15, 0))
		b["th_" + q[0]].transform = along(hj, hj - k[0], toe)
		b["sn_" + q[0]].transform = along(k[0], k[0] - k[1], toe)
		b["ft_" + q[0]].transform = along(k[1], Vector3.UP, toe)
	tip = global_transform * (w * Vector3(0, blade_len, 0))
	base = global_transform * (w * Vector3(0, blade_len * 0.3, 0))

## Blade swept in the plane of "dir" (x right, y up, seen by this fighter) and forward. th in degrees: 0 = pointing at the foe.
func swing(dir: Vector2, th: float, reach := 1.0, lunge := 0.0) -> Dictionary:
	var a := deg_to_rad(th)
	var D := Vector3(dir.x, dir.y, 0)
	var p := stand()
	var s := sin(a)
	var c := cos(a)
	var flat := absf(dir.x)
	p.cr = Vector3(-0.1 + dir.y * s * 0.34, -dir.x * s * 0.75, -dir.x * s * 0.08)
	p.hr = p.cr * Vector3(0.3, 0.45, 0.3)
	p.nr = Vector3(0.02, -dir.x * s * 0.15, 0)
	p.hip = Vector3(0.04 * dir.x * s, 0.86 - 0.05 * lunge, -0.06 - 0.24 * lunge)
	p.g = Vector3(0.05, 1.32, p.hip.z) + F * (0.26 + 0.28 * maxf(c, -0.4)) * reach + D * 0.44 * s
	p.g.y = maxf(p.g.y, 0.75)
	p.d = (F * c + D * s + Vector3(0, 0.35 * flat * maxf(-s, 0.0) + 0.1 * flat, 0)).normalized()
	p.e = (F * -s + D * c)
	p.two = 1.0 if two_handed else 0.0
	p.l = Vector3(-0.34, 1.12, p.hip.z - 0.12)
	p.sn = Vector3(-0.9, 0, -0.5)
	p.fr = Vector3(0.19, 0, 0.24)
	p.fl = Vector3(-0.17, 0.0, -0.2 - 0.4 * lunge)
	return p

func thrust(k: float, lunge := 0.0) -> Dictionary:
	var p := swing(Vector2(1, 0), 0.0, 1.0, lunge)
	p.g = Vector3(0.30, 1.12, 0.22).lerp(Vector3(0.05, 1.34, -0.62), k) + Vector3(0, 0, -0.24 * lunge)
	p.d = Vector3(-0.08 * (1.0 - k), 0.06, -1)
	p.cr = Vector3(-0.08 - 0.22 * k, -0.7 + 1.0 * k, 0)
	p.nr = Vector3.ZERO
	p.e = Vector3(1, 0, 0)
	return p
