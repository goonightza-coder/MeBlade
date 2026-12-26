extends RefCounted
## How one stands, sits or hangs in the air. Worked out anew every frame, so that knees, arms and chest answer to speed, curves and climbing
## instead of playing the same clip over and over. In the space of the figure: -z is where one flies to, x is to the right.
const Rig = preload("res://scripts/body/rig.gd")
const Clips = preload("res://scripts/body/clips.gd")
var kind := ""
var w := 0.0 # how much of the pose is ours, the rest is the clip
var rush := 0.0 # 0 hovering .. 1 full speed
var bank := 0.0 # the curve, right is positive
var rise := 0.0
var _late := 0.0 # the arms follow the curve a little later than the hips
var _t := 0.0
var _ix := {}

func tick(dt: float, on: bool, speed: float, curve: float, up: float) -> void:
	_t += dt
	w = move_toward(w, 1.0 if on else 0.0, dt * 4.5)
	rush = lerpf(rush, clampf(speed, 0.0, 1.2), 1.0 - exp(-dt * 3.0))
	bank = lerpf(bank, clampf(curve, -1.0, 1.0), 1.0 - exp(-dt * 6.0))
	_late = lerpf(_late, bank, 1.0 - exp(-dt * 3.0))
	rise = lerpf(rise, clampf(up, -1.0, 1.0), 1.0 - exp(-dt * 4.0))

static func turned(yaw: float, pitch := 0.0, roll := 0.0) -> Basis: # yaw to the right, then bent forward and to the side as seen along the flight
	return Basis(Vector3.FORWARD, roll) * Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, -pitch)

static func hand(dir: Vector3, up := Vector3.UP) -> Basis:
	var x := dir.normalized()
	var y := (up - x * up.dot(x)).normalized()
	return Basis(x, y, x.cross(y))

func bend(o: Dictionary, sh_w: float, fa: float) -> void:
	if w <= 0.0 or kind == "":
		return
	var B := {}
	var hip := Vector3.ZERO
	var b1 := sin(_t * 1.9)
	var b2 := sin(_t * 1.27 + 1.0)
	var feet := [] # right, left: [place, way the toes point, knee]
	var reach := [[], []] # right, left: [upper arm, forearm] or [place of the hand, pole]
	match kind:
		"board": # sideways on the blade, left foot ahead, knees soft, arms open for balance
			var low := 0.055 * rush + 0.035 * absf(bank) - 0.03 * rise + 0.008 * b1
			hip = Vector3(0.035 + 0.03 * bank, 0.865 - low, 0.03 - 0.03 * rush)
			B.pelvis = turned(1.12, 0.10 + 0.06 * rush, 0.10 * bank)
			B.chest = turned(0.66 - 0.12 * _late, 0.10 + 0.16 * rush - 0.10 * rise, -0.16 * _late + 0.015 * b2)
			B.head = turned(0.10 + 0.25 * _late, 0.02 + 0.05 * rush - 0.18 * rise, 0.05 * _late)
			feet = [[Vector3(0.03, 0.075, 0.27), 1.38, Vector3(1.0, 0.0, 0.35)], [Vector3(-0.01, 0.075, -0.25), 0.86, Vector3(0.80, 0.0, -0.62)]]
			reach = [[Vector3(0.10, -0.80 + 0.22 * rush + 0.10 * _late, 0.58 + 0.10 * rush), Vector3(0.50, -0.42 + 0.20 * rush + 0.05 * b1, 0.70)],
				[Vector3(0.16, -0.86 + 0.16 * rush - 0.10 * _late, -0.52), Vector3(0.42, -0.40 + 0.10 * rush + 0.05 * b2, -0.84)]]
		"skate": # a blade under each foot: ahead with bent knees like on skis, the arms swept back
			hip = Vector3(0.05 * bank, 0.84 - 0.09 * rush + 0.008 * b1, 0.10 + 0.05 * rush)
			B.pelvis = turned(0.0, 0.18 + 0.20 * rush, 0.10 * bank)
			B.chest = turned(0.10 * _late, 0.22 + 0.36 * rush - 0.12 * rise, -0.12 * _late)
			B.head = turned(0.22 * _late, 0.02 + 0.06 * rush - 0.18 * rise, 0.0)
			feet = [[Vector3(0.15, 0.075, 0.10), 0.10, Vector3(0.22, 0.0, -1.0)], [Vector3(-0.15, 0.075, -0.08), -0.10, Vector3(-0.22, 0.0, -1.0)]]
			reach = [[Vector3(0.52, -0.80, 0.34 + 0.30 * rush), Vector3(0.40, -0.55 + 0.10 * b1 * 0.5, 0.30 + 0.62 * rush)], [Vector3(-0.52, -0.80, 0.34 + 0.30 * rush), Vector3(-0.40, -0.55 + 0.10 * b2 * 0.5, 0.30 + 0.62 * rush)]]
		"seat": # sideways on the staff as on a swing, one hand on it, the legs hang
			hip = Vector3(0.0, 0.66 + 0.012 * b1, 0.06)
			B.pelvis = turned(1.30, -0.06, 0.06 * bank)
			B.chest = turned(0.78 - 0.08 * _late, 0.04 + 0.10 * rush, -0.10 * _late + 0.015 * b2)
			B.head = turned(0.12 + 0.25 * _late, 0.02 - 0.15 * rise, 0.06)
			var swing := 0.10 * rush + 0.02 * b2
			feet = [[Vector3(0.50, 0.17, 0.17 + swing), 1.35, Vector3(0.6, 1.0, 0.0)], [Vector3(0.46, 0.13, 0.05 + swing), 1.25, Vector3(0.6, 1.0, -0.1)]]
			reach = [[Vector3(0.13, 0.665, 0.36), Vector3(0.2, -0.5, 0.8), true], [Vector3(0.0, 0.665, -0.40), Vector3(0.3, -0.6, -0.5), true]]
		"wing": # stretched out in the wind, legs together, arms open under the wings
			hip = Vector3(0.0, 0.95 + 0.03 * b1, 0.0)
			B.pelvis = turned(0.0, 0.10, 0.0)
			B.chest = turned(0.10 * _late, 0.02 - 0.10 * rush, -0.08 * _late)
			B.head = turned(0.25 * _late, -0.10 - 0.62 * rush - 0.10 * rise, 0.0)
			var kick := 0.05 * sin(_t * 2.6)
			feet = [[Vector3(0.085, 0.16 + 0.05 * rush, 0.24 + kick), 0.0, Vector3(0.1, 0.0, -1.0)], [Vector3(-0.085, 0.06 + 0.02 * rush, 0.10 - kick), 0.0, Vector3(-0.1, 0.0, -1.0)]]
			reach = [[Vector3(0.66, -0.70 + 0.12 * b1, 0.10 + 0.30 * rush), Vector3(0.52, -0.78, -0.06 + 0.30 * rush)], [Vector3(-0.66, -0.70 + 0.12 * b1, 0.10 + 0.30 * rush), Vector3(-0.52, -0.78, -0.06 + 0.30 * rush)]]
	var root := Transform3D(B.pelvis, hip)
	var chest := Transform3D(B.chest, hip + (B.pelvis as Basis).slerp(B.chest, 0.4) * Vector3(0, 0.15, 0))
	for k in 2:
		var N: Array = Rig.LIMB[k]
		var sg := 1.0 if k == 0 else -1.0
		var hj := root * Vector3(0.105 * sg, -0.05, 0)
		var f: Array = feet[k]
		var r := Rig.ik(hj, f[0], 0.44, 0.44, f[2])
		B[N[3]] = Rig.along(Vector3.ZERO, hj - r[0], f[2] + Vector3(0, 0.001, 0)).basis
		B[N[4]] = Rig.along(Vector3.ZERO, r[0] - r[1], f[2] if kind != "seat" else Vector3(1, 0, 0)).basis
		B[N[5]] = turned(f[1], (0.55 if k == 0 else 0.45) if kind == "seat" else (0.95 if kind == "wing" else 0.0))
		var s := chest * Vector3((sh_w - 0.19) * sg, 0.40, -0.07)
		var a: Array = reach[k]
		var d1: Vector3 = a[0]
		var d2: Vector3 = a[1]
		if a.size() > 2: # the hand lies on something
			var q := Rig.ik(s, a[0], 0.30, fa, a[1])
			d1 = q[0] - s
			d2 = q[1] - q[0]
		B[N[0]] = Rig.along(Vector3.ZERO, -d1, d2 + Vector3(0.01, 0, 0.02)).basis
		B[N[1]] = Rig.along(Vector3.ZERO, -d2, -d1 + d2.normalized() * d1.dot(d2.normalized()) + Vector3(0, 0.02, 0)).basis
		B[N[2]] = hand(d2, Vector3(0.0, 0.35, -1.0) if kind != "seat" else Vector3(0, 0, -1))
	var u := smoothstep(0.0, 1.0, w)
	if _ix.is_empty():
		for i in Clips.order.size(): _ix[Clips.order[i]] = i
	for n in B:
		if _ix.has(n):
			o.q[_ix[n]] = (o.q[_ix[n]] as Quaternion).slerp((B[n] as Basis).orthonormalized().get_rotation_quaternion(), u)
	o.v[0] = (o.v[0] as Vector3).lerp(hip, u)
	for i in 2: o.v[1 + i] = (o.v[1 + i] as Vector3).lerp(Vector3.ZERO, u)
