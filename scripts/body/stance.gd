extends RefCounted
## How one stands, sits or hangs in the air. Every way of flying has two poses, one for resting in the air and one for racing; speed leads from one to the
## other, and curves, climbing and breath are laid over it. In the space of the figure: -z is where one flies to, x is to the right.
const Rig = preload("res://scripts/body/rig.gd")
const Clips = preload("res://scripts/body/clips.gd")
## hip: place. pelvis, chest, head: [turned to the right, bent forward, to the side]. feet, right and left: [place, toes to the right, toes down, knee].
## arms, right and left, as a shoulder and an elbow can go: [swung forward, away from the body, turned inward, elbow bent, palm turned back] seen from the chest,
## or [place of the hand, elbow, true] when it lies on something
const POSE := {
	"board": [ # upright on the blade with a hand behind the back; at speed low over bent knees, the arms trailing
		{"hip": Vector3(0.025, 0.885, 0.06), "pelvis": [0.36, 0.02, 0.07], "chest": [0.16, -0.05, -0.05], "head": [-0.10, 0.04, 0.03],
			"feet": [[Vector3(0.06, 0.075, 0.20), 0.70, 0.0, Vector3(0.45, 0.0, -1.0)], [Vector3(-0.045, 0.075, -0.19), -0.06, 0.0, Vector3(-0.14, 0.0, -1.0)]],
			"arms": [[Vector3(-0.03, 1.045, 0.215), Vector3(0.9, -0.45, 0.25), true], [-0.10, 0.28, 0.0, 0.32, 0.5]]},
		{"hip": Vector3(0.0, 0.745, 0.10), "pelvis": [0.42, 0.34, 0.0], "chest": [0.16, 0.62, 0.0], "head": [0.0, 0.06, 0.0],
			"feet": [[Vector3(0.07, 0.075, 0.36), 0.62, 0.0, Vector3(0.40, 0.0, -1.0)], [Vector3(-0.05, 0.075, -0.25), -0.04, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[-0.40, 0.72, 0.05, 0.46, 0.7], [0.02, 0.85, 0.05, 0.55, 0.8]]}],
	"skate": [ # a blade under each foot: loose and upright; at speed a runner who never touches the ground
		{"hip": Vector3(0.015, 0.905, 0.0), "pelvis": [0.06, 0.0, 0.03], "chest": [-0.04, -0.03, -0.03], "head": [0.0, 0.02, 0.02],
			"feet": [[Vector3(0.13, 0.075, 0.10), 0.24, 0.0, Vector3(0.20, 0.0, -1.0)], [Vector3(-0.12, 0.075, -0.09), -0.08, 0.0, Vector3(-0.14, 0.0, -1.0)]],
			"arms": [[-0.10, 0.34, -0.05, 0.34, 0.4], [-0.04, 0.38, -0.10, 0.46, 0.4]]},
		{"hip": Vector3(0.0, 0.70, 0.10), "pelvis": [0.10, 0.52, 0.0], "chest": [0.0, 0.88, 0.0], "head": [0.0, 0.12, 0.0],
			"feet": [[Vector3(0.12, 0.075, 0.56), 0.10, 0.0, Vector3(0.25, 0.0, -1.0)], [Vector3(-0.11, 0.075, -0.24), -0.04, 0.0, Vector3(-0.16, 0.0, -1.0)]],
			"arms": [[-0.62, 0.42, 0.15, 0.26, 0.9], [-0.46, 0.50, 0.15, 0.36, 0.9]]}],
	"seat": [ # sideways on the staff as on a swing, the ankles crossed
		{"hip": Vector3(0.0, 0.66, 0.06), "pelvis": [1.25, -0.06, 0.0], "chest": [0.80, 0.0, 0.04], "head": [0.25, 0.04, 0.08],
			"feet": [[Vector3(0.50, 0.20, 0.06), 1.30, 0.55, Vector3(0.6, 1.0, 0.0)], [Vector3(0.44, 0.15, 0.13), 1.15, 0.60, Vector3(0.6, 1.0, -0.1)]],
			"arms": [[Vector3(0.27, 0.80, 0.04), Vector3(0.1, -0.5, 1.0), true], [Vector3(0.0, 0.715, -0.25), Vector3(-0.5, -0.3, -0.5), true]]},
		{"hip": Vector3(0.0, 0.66, 0.06), "pelvis": [1.10, 0.06, 0.0], "chest": [0.56, 0.24, 0.0], "head": [0.06, 0.02, 0.0],
			"feet": [[Vector3(0.40, 0.22, 0.30), 1.20, 0.65, Vector3(0.6, 1.0, 0.0)], [Vector3(0.36, 0.16, 0.36), 1.05, 0.70, Vector3(0.6, 1.0, -0.1)]],
			"arms": [[Vector3(0.24, 0.80, 0.10), Vector3(0.1, -0.5, 1.0), true], [Vector3(0.0, 0.715, -0.29), Vector3(-0.5, -0.3, -0.5), true]]}],
	"wing": [ # hanging from the wings, one knee drawn up; at speed stretched out, the back hollow, the arms along the wind
		{"hip": Vector3(0.0, 0.98, 0.0), "pelvis": [0.10, 0.06, 0.0], "chest": [0.0, -0.10, 0.0], "head": [0.0, 0.10, 0.0],
			"feet": [[Vector3(0.10, 0.36, 0.20), 0.05, 0.95, Vector3(0.18, 0.0, -1.0)], [Vector3(-0.07, 0.11, 0.10), -0.05, 1.00, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[-0.10, 0.50, -0.05, 0.36, 0.4], [-0.02, 0.48, -0.05, 0.44, 0.4]]},
		{"hip": Vector3(0.0, 0.98, 0.0), "pelvis": [0.0, 0.10, 0.0], "chest": [0.0, -0.26, 0.0], "head": [0.0, -0.95, 0.0],
			"feet": [[Vector3(0.08, 0.32, 0.46), 0.0, 1.25, Vector3(0.12, 0.0, -1.0)], [Vector3(-0.07, 0.13, 0.20), 0.0, 1.20, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[-0.26, 0.46, 0.05, 0.22, 0.8], [-0.20, 0.42, 0.05, 0.28, 0.8]]}]}
## how far the coat is blown up: hovering, racing
const BLOW := {"board": [0.26, 0.85], "skate": [0.26, 0.60], "seat": [0.12, 0.42], "wing": [0.20, 0.20]}
var kind := ""
var w := 0.0 # how much of the pose is ours, the rest is the clip
var rush := 0.0 # 0 hovering .. 1 full speed
var bank := 0.0 # the curve, right is positive
var rise := 0.0
var gust := Vector4.ZERO # for the cloth, see shaders/people/flow.gdshaderinc
var foot := [Vector3.ZERO, Vector3.ZERO] # how far the feet are from where they rest: what is under them goes along
var _late := 0.0 # chest and arms follow the curve a little later than the hips
var _slow := 0.0 # and the head and the arms the speed
var _t := 0.0
var _ix := {}

func tick(dt: float, on: bool, speed: float, curve: float, up: float) -> void:
	_t += dt
	w = move_toward(w, 1.0 if on else 0.0, dt * 3.6)
	rush = lerpf(rush, clampf(speed, 0.0, 1.1), 1.0 - exp(-dt * 4.0))
	_slow = lerpf(_slow, rush, 1.0 - exp(-dt * 4.5))
	bank = lerpf(bank, clampf(curve, -1.0, 1.0), 1.0 - exp(-dt * 5.0))
	_late = lerpf(_late, bank, 1.0 - exp(-dt * 3.5))
	rise = lerpf(rise, clampf(up, -1.0, 1.0), 1.0 - exp(-dt * 4.0))

static func turned(yaw: float, pitch := 0.0, roll := 0.0) -> Basis: # yaw to the right, then bent forward and to the side as seen along the flight
	return Basis(Vector3.FORWARD, roll) * Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, -pitch)

func bend(o: Dictionary, sh_w: float, fa: float) -> void:
	gust = Vector4.ZERO
	if w <= 0.0 or not POSE.has(kind):
		return
	var P: Dictionary = POSE[kind][0]
	var Q: Dictionary = POSE[kind][1]
	var u := smoothstep(0.10, 0.95, rush)
	var ul := smoothstep(0.10, 0.95, _slow)
	var B := {}
	var b1 := sin(_t * 1.7)
	var b2 := sin(_t * 1.7 - 0.9) # the chest breathes after the hips
	var b3 := sin(_t * 1.13 + 2.0)
	var shake := sin(_t * 11.0) * 0.006 * u + sin(_t * 17.3) * 0.004 * u # the wind pulls
	var hip: Vector3 = (P.hip as Vector3).lerp(Q.hip, u)
	hip += Vector3(0.05 * bank + 0.010 * b3, 0.012 * b1 - 0.05 * absf(bank) - 0.05 * rise, 0.0)
	var roll := bank * 0.12
	B.pelvis = _mix(P.pelvis, Q.pelvis, u, 0.18 * bank, 0.0, roll)
	B.chest = _mix(P.chest, Q.chest, ul, 0.20 * _late, 0.022 * b2 - 0.10 * rise + shake, roll * 0.3 - 0.16 * _late + 0.012 * b3)
	B.head = _mix(P.head, Q.head, ul, 0.34 * bank, 0.012 * b2 - 0.22 * rise, -0.06 * _late)
	var root := Transform3D(B.pelvis, hip)
	var chest := Transform3D(B.chest, hip + (B.pelvis as Basis).slerp(B.chest, 0.4) * Vector3(0, 0.15, 0))
	for k in 2:
		var N: Array = Rig.LIMB[k]
		var sg := 1.0 if k == 0 else -1.0
		var hj := root * Vector3(0.105 * sg, -0.05, 0)
		var f: Array = P.feet[k]
		var g: Array = Q.feet[k]
		var at: Vector3 = (f[0] as Vector3).lerp(g[0], u)
		if kind in ["seat", "wing"]: at += Vector3(0.02 * b3 * sg, 0.015 * b2, 0.035 * sin(_t * 2.1 + sg)) # nothing under them
		foot[k] = at - f[0]
		var knee: Vector3 = (f[3] as Vector3).lerp(g[3], u)
		var r := Rig.ik(hj, at, 0.44, 0.44, knee)
		B[N[3]] = Rig.along(Vector3.ZERO, hj - r[0], knee + Vector3(0, 0.001, 0)).basis
		B[N[4]] = Rig.along(Vector3.ZERO, r[0] - r[1], knee if kind != "seat" else Vector3(1, 0, 0)).basis
		B[N[5]] = turned(lerpf(f[1], g[1], u), lerpf(f[2], g[2], u))
		var s := chest * Vector3((sh_w - 0.19) * sg, 0.40, -0.07)
		var loose := Vector3(0.05 * b2 + shake * 3.0, 0.03 * b3 - 0.10 * rise + 0.16 * _late * sg, 0.05 * b2) # swing, away, elbow: breath, curve and wind
		var a := _arm(P.arms[k], s, fa, B.chest, sg, loose)
		var c := _arm(Q.arms[k], s, fa, B.chest, sg, loose)
		for j in 3: B[N[j]] = Basis((a[j] as Quaternion).slerp(c[j], ul))
	var v := smoothstep(0.0, 1.0, w)
	if _ix.is_empty():
		for i in Clips.order.size(): _ix[Clips.order[i]] = i
	for n in B:
		if _ix.has(n):
			o.q[_ix[n]] = (o.q[_ix[n]] as Quaternion).slerp((B[n] as Basis).orthonormalized().get_rotation_quaternion(), v)
	o.v[0] = (o.v[0] as Vector3).lerp(hip, v)
	for i in 2: o.v[1 + i] = (o.v[1 + i] as Vector3).lerp(Vector3.ZERO, v)
	gust = Vector4(lerpf(BLOW[kind][0], BLOW[kind][1], u) * v, lerpf(P.pelvis[0], Q.pelvis[0], u) - 0.5 * bank, hip.y + 0.10, hip.z)

static func _mix(a: Array, b: Array, u: float, yaw: float, pitch: float, roll: float) -> Basis:
	return turned(lerpf(a[0], b[0], u) + yaw, lerpf(a[1], b[1], u) + pitch, lerpf(a[2], b[2], u) + roll)
## An arm as the bones of the clips have it: y up along the bone, z to where the elbow bends; the hand x along the fingers, y to the thumb.
static func _arm(a: Array, s: Vector3, fa: float, chest: Basis, sg: float, loose: Vector3) -> Array:
	var ua: Basis
	var fo: Basis
	var palm := 0.4
	if a.size() == 3:
		var q := Rig.ik(s, a[0], 0.30, fa, a[1])
		var d1: Vector3 = (q[0] - s).normalized()
		var d2: Vector3 = (q[1] - q[0]).normalized()
		var z := (d2 - d1 * d2.dot(d1)).normalized()
		ua = Basis((-d1).cross(z), -d1, z)
		z = (d2 * d1.dot(d2) - d1).normalized()
		fo = Basis((-d2).cross(z), -d2, z)
		palm = 1.3
	else:
		var hang := chest * Basis(Vector3.UP, PI) # hanging down, z ahead
		ua = hang * Basis(Vector3.BACK, -sg * (a[1] + loose.y)) * Basis(Vector3.RIGHT, -(a[0] + loose.x)) * Basis(Vector3.UP, sg * a[2])
		fo = ua * Basis(Vector3.RIGHT, -(a[3] + loose.z))
		palm = a[4]
	var x := -fo.y
	var y := fo.z.rotated(x, -sg * palm)
	return [ua.orthonormalized().get_rotation_quaternion(), fo.orthonormalized().get_rotation_quaternion(), Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion()]

## The wind for everything that is worn: coats hang from the hips, hair from the head.
func blow(rig: Node3D) -> void:
	var head: Vector3 = rig.b["head"].position
	for p in rig.get_meta("parts", []):
		if p.has_meta("hair"): p.set_instance_shader_parameter("gust", Vector4(gust.x * 1.25, 0.0, head.y + 0.10, head.z + 0.05))
		else: p.set_instance_shader_parameter("gust", gust)
