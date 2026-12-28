extends RefCounted
## How one stands, sits or hangs in the air: upright and at ease, whatever the speed. The breath, the chest and the free arms come from recorded people
## (CLIP); only the legs, the lean and a hand that rests somewhere are laid over it. Everything follows on springs: hips first, then chest, head, arms and cloth.
## In the space of the figure: -z is where one flies to, x is to the right.
const Rig = preload("res://scripts/body/rig.gd")
const Clips = preload("res://scripts/body/clips.gd")
const CLIP := {"sword": "Swim_Idle_Loop", "board": "Idle_Loop", "skate": "Swim_Idle_Loop", "seat": "Sitting_Idle_Loop", "wing": "Swim_Idle_Loop", "mount": "Sitting_Idle_Loop"}
## Resting in the air and racing. hip: place. pelvis, chest, head: [turned to the right, bent forward, to the side]. feet, right and left: [place, toes to the right, toes down, knee].
## arms, right and left: how far the recorded arm is moved, seen from the chest: [swung forward, away from the body], or [place of the hand, elbow, true] when it lies on something
const POSE := {
	"sword": [
		{"hip": Vector3(0.03, 0.918, 0.03), "pelvis": [0.42, 0.0, 0.07], "chest": [0.20, 0.03, -0.045], "head": [-0.02, -0.02, 0.02],
			"feet": [[Vector3(0.055, 0.075, 0.155), 0.80, 0.0, Vector3(0.55, 0.0, -1.0)], [Vector3(-0.035, 0.075, -0.135), 0.02, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[0.02, -0.70], [0.02, -0.66]]},
		{"hip": Vector3(0.02, 0.885, -0.02), "pelvis": [0.40, 0.17, 0.05], "chest": [0.18, 0.25, -0.03], "head": [-0.02, 0.05, 0.0],
			"feet": [[Vector3(0.055, 0.075, 0.185), 0.75, 0.0, Vector3(0.50, 0.0, -1.0)], [Vector3(-0.035, 0.075, -0.155), 0.02, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[-0.34, -0.62], [-0.28, -0.58]]}],
	"board": [
		{"hip": Vector3(0.03, 0.918, 0.03), "pelvis": [0.42, 0.0, 0.07], "chest": [0.20, 0.03, -0.045], "head": [-0.02, -0.02, 0.02],
			"feet": [[Vector3(0.055, 0.075, 0.155), 0.80, 0.0, Vector3(0.55, 0.0, -1.0)], [Vector3(-0.035, 0.075, -0.135), 0.02, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[Vector3(-0.045, 1.075, 0.188), Vector3(0.9, -0.45, 0.25), true], [0.0, -0.06]]},
		{"hip": Vector3(0.02, 0.885, -0.02), "pelvis": [0.40, 0.17, 0.05], "chest": [0.18, 0.25, -0.03], "head": [-0.02, 0.05, 0.0],
			"feet": [[Vector3(0.055, 0.075, 0.185), 0.75, 0.0, Vector3(0.50, 0.0, -1.0)], [Vector3(-0.035, 0.075, -0.155), 0.02, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[Vector3(-0.045, 1.045, 0.070), Vector3(0.9, -0.45, 0.25), true], [-0.30, 0.10]]}],
	"skate": [
		{"hip": Vector3(0.02, 0.915, 0.01), "pelvis": [0.20, 0.0, 0.06], "chest": [0.08, 0.04, -0.04], "head": [0.0, 0.0, 0.03],
			"feet": [[Vector3(0.115, 0.075, 0.085), 0.40, 0.0, Vector3(0.30, 0.0, -1.0)], [Vector3(-0.10, 0.075, -0.075), -0.05, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[0.02, -0.64], [0.02, -0.68]]},
		{"hip": Vector3(0.01, 0.875, -0.05), "pelvis": [0.18, 0.20, 0.04], "chest": [0.08, 0.30, -0.02], "head": [0.0, 0.06, 0.0],
			"feet": [[Vector3(0.115, 0.075, 0.170), 0.34, 0.0, Vector3(0.30, 0.0, -1.0)], [Vector3(-0.10, 0.075, -0.125), -0.05, 0.0, Vector3(-0.10, 0.0, -1.0)]],
			"arms": [[-0.40, -0.58], [-0.34, -0.62]]}],
	"seat": [
		{"hip": Vector3(0.0, 0.66, 0.06), "pelvis": [1.15, -0.04, 0.0], "chest": [0.92, 0.04, 0.03], "head": [0.36, 0.05, 0.06],
			"feet": [[Vector3(0.415, 0.245, -0.045), 1.10, 0.75, Vector3(0.6, 1.0, -0.2)], [Vector3(0.325, 0.185, 0.005), 1.00, 0.85, Vector3(0.6, 1.0, -0.2)]],
			"arms": [[0.0, 0.0], [Vector3(-0.01, 0.720, -0.25), Vector3(-0.6, -0.2, 0.3), true]]},
		{"hip": Vector3(0.0, 0.66, 0.06), "pelvis": [1.05, 0.02, 0.0], "chest": [0.78, 0.14, 0.0], "head": [0.16, 0.02, 0.0],
			"feet": [[Vector3(0.395, 0.250, 0.045), 1.05, 0.85, Vector3(0.6, 1.0, -0.2)], [Vector3(0.305, 0.195, 0.100), 0.95, 0.95, Vector3(0.6, 1.0, -0.2)]],
			"arms": [[0.0, 0.0], [Vector3(-0.01, 0.720, -0.28), Vector3(-0.6, -0.2, 0.3), true]]}],
	"wing": [
		{"hip": Vector3(0.0, 0.98, 0.0), "pelvis": [0.14, 0.02, 0.05], "chest": [0.04, 0.05, -0.03], "head": [0.0, 0.08, 0.02],
			"feet": [[Vector3(0.045, 0.40, 0.13), 0.35, 1.05, Vector3(0.62, 0.0, -0.80)], [Vector3(-0.050, 0.095, 0.065), -0.05, 1.10, Vector3(-0.08, 0.0, -1.0)]],
			"arms": [[0.05, -0.62], [0.05, -0.62]]},
		{"hip": Vector3(0.0, 0.98, 0.0), "pelvis": [0.08, 0.0, 0.0], "chest": [0.0, 0.08, 0.0], "head": [0.0, -0.20, 0.0],
			"feet": [[Vector3(0.055, 0.26, 0.17), 0.25, 1.20, Vector3(0.42, 0.0, -0.90)], [Vector3(-0.050, 0.110, 0.070), -0.05, 1.20, Vector3(-0.08, 0.0, -1.0)]],
			"arms": [[-0.45, -0.72], [-0.45, -0.72]]}],
	"mount": [ # astride a servant: knees round the flanks, the left hand at the mane, the right one with the weapon. The saddle is at zero
		{"hip": Vector3(0.0, 0.10, 0.03), "pelvis": [0.0, 0.10, 0.0], "chest": [0.0, 0.08, 0.0], "head": [0.0, 0.02, 0.0],
			"feet": [[Vector3(0.36, -0.50, 0.10), 0.25, -0.12, Vector3(0.75, 0.15, -1.0)], [Vector3(-0.36, -0.50, 0.10), -0.25, -0.12, Vector3(-0.75, 0.15, -1.0)]],
			"arms": [[Vector3(0.38, 0.30, -0.26), Vector3(0.8, -0.5, 0.5), true], [Vector3(-0.09, 0.30, -0.36), Vector3(-0.7, -0.6, 0.35), true]]},
		{"hip": Vector3(0.0, 0.15, 0.08), "pelvis": [0.0, 0.32, 0.0], "chest": [0.0, 0.42, 0.0], "head": [0.0, 0.08, 0.0],
			"feet": [[Vector3(0.36, -0.50, 0.16), 0.25, -0.12, Vector3(0.75, 0.15, -1.0)], [Vector3(-0.36, -0.50, 0.16), -0.25, -0.12, Vector3(-0.75, 0.15, -1.0)]],
			"arms": [[Vector3(0.40, 0.26, -0.34), Vector3(0.8, -0.5, 0.5), true], [Vector3(-0.09, 0.28, -0.42), Vector3(-0.7, -0.6, 0.35), true]]}]}
## how far the coat is blown up: hovering, racing
const BLOW := {"sword": [0.24, 0.62], "board": [0.24, 0.62], "skate": [0.24, 0.56], "seat": [0.12, 0.36], "wing": [0.20, 0.24], "mount": [0.10, 0.40]}
const UPPER := [["ua_r", "fa_r", "hd_r"], ["ua_l", "fa_l", "hd_l"]]
var kind := ""
var w := 0.0 # how much of the pose is ours, the rest is the clip
var swing := 0.0 # a blow from the saddle: 1 the arm is up .. 0 it is through
var trot := 0.0 # how far the steps of what one sits on throw one up, -1..1
var gust := Vector4.ZERO # for the cloth, see shaders/people/flow.gdshaderinc
var foot := [Vector3.ZERO, Vector3.ZERO] # how far the feet are from where they rest: what is under them goes along
var nose := 0.0 # how far what carries one points up: one leans against it and stays over the feet, never back
var _t := 0.0
var _ix := {}
## springs: [value, speed]. The later ones are softer and swing a little past the end
var _hip := [Vector3.ZERO, Vector3.ZERO] # speed 0..1, curve, climbing
var _chest := [Vector3.ZERO, Vector3.ZERO]
var _arms := [Vector3.ZERO, Vector3.ZERO]
var _cloth := [Vector3.ZERO, Vector3.ZERO]

static func _spring(s: Array, to: Vector3, f: float, damp: float, dt: float) -> void: # f: swings a second
	var k := f * TAU
	var n := maxi(1, ceili(dt / 0.02))
	for i in n:
		s[1] += ((to - s[0]) * k * k - s[1] * 2.0 * damp * k) * dt / n
		s[0] += s[1] * dt / n

func tick(dt: float, on: bool, speed: float, curve: float, up: float) -> void:
	_t += dt
	swing = move_toward(swing, 0.0, dt * 3.2)
	w = move_toward(w, 1.0 if on else 0.0, dt * 2.8)
	var to := Vector3(clampf(speed, 0.0, 1.0), clampf(curve, -1.0, 1.0), clampf(up, -1.0, 1.0))
	_spring(_hip, to, 0.75, 0.85, dt)
	_spring(_chest, to, 1.05, 0.72, dt) # the chest goes first, so that the head is never left behind
	_spring(_arms, _chest[0], 0.95, 0.55, dt)
	_spring(_cloth, to, 0.85, 0.42, dt)

static func turned(yaw: float, pitch := 0.0, roll := 0.0) -> Basis: # yaw to the right, then bent forward and to the side as seen along the flight
	return Basis(Vector3.FORWARD, roll) * Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, -pitch)

func bend(o: Dictionary, sh_w: float, fa: float) -> void:
	gust = Vector4.ZERO
	if w <= 0.0 or not POSE.has(kind):
		return
	if _ix.is_empty():
		for i in Clips.order.size(): _ix[Clips.order[i]] = i
	var P: Dictionary = POSE[kind][0]
	var Q: Dictionary = POSE[kind][1]
	var h: Vector3 = _hip[0]
	var c: Vector3 = _chest[0]
	h.x = clampf(h.x, 0.0, 1.05)
	c.x = clampf(c.x, 0.0, 1.05)
	var a: Vector3 = _arms[0]
	var b1 := sin(_t * 1.15) # a slow drift, as on water
	var b2 := sin(_t * 1.15 - 1.1)
	var b3 := sin(_t * 0.73 + 2.0)
	var hip: Vector3 = (P.hip as Vector3).lerp(Q.hip, h.x)
	hip += Vector3(0.035 * h.y + 0.012 * b3, 0.010 * b1 - 0.025 * absf(h.y) - 0.03 * h.z, 0.010 * b2)
	if kind == "mount": hip = hip * Vector3(1, 0, 1) + Vector3(0.0, lerpf(P.hip.y, Q.hip.y, h.x * absf(trot)) + 0.035 * trot, 0.0)
	var B := {}
	B.pelvis = _mix(P.pelvis, Q.pelvis, h.x, 0.14 * h.y + 0.02 * b3, 0.012 * b1, 0.10 * h.y + 0.018 * b1)
	var chest := _mix(P.chest, Q.chest, c.x, 0.16 * c.y + 0.03 * b2, 0.018 * b2 + 0.03 * maxf(c.z, 0.0) * h.x - 0.06 * minf(c.z, 0.0), -0.06 * c.y - 0.020 * b1)
	var head := _mix(P.head, Q.head, c.x, 0.26 * h.y + 0.04 * b3, 0.02 * b3 - 0.07 * c.z, -0.05 * a.y)
	# what the recorded person does on top of standing still
	var was: Basis = Basis(o.q[_ix.chest] as Quaternion)
	var face: Basis = Basis(o.q[_ix.head] as Quaternion)
	if kind == "mount": chest = turned(-swing * (1.0 - swing) * 1.0, 0.05 * trot) * chest
	B.chest = chest * _rest(was, _mean.get(kind, [Basis(), Basis()])[0], lerpf(0.9, 0.35, clampf(c.x, 0.0, 1.0))) # racing it is held still
	B.head = head * _rest(face, _mean.get(kind, [Basis(), Basis()])[1], lerpf(0.9, 0.35, clampf(c.x, 0.0, 1.0)))
	var up := maxf(nose, 0.0)
	if up > 0.001 and kind != "mount":
		var R := Basis(Vector3.RIGHT, -up)
		if kind in ["sword", "board", "skate"]:
			hip = R * (hip - Vector3(0, up * 0.24, 0)) # the knees give, both feet stay down
		B.pelvis = R * (B.pelvis as Basis)
		B.chest = R * (B.chest as Basis)
		B.head = R * (B.head as Basis)
	# whatever came together above: nobody ever leans back in the air, and the back is not hollow
	if kind != "mount":
		B.pelvis = _not_back(B.pelvis, nose + 0.01)
		B.chest = _not_back(B.chest, maxf(nose + 0.03, _tilt(B.pelvis) - 0.03))
		B.head = _not_back(B.head, _tilt(B.chest) - 0.30)
	var root := Transform3D(B.pelvis, hip)
	var body := Transform3D(B.chest, hip + (B.pelvis as Basis).slerp((B.chest as Basis).orthonormalized(), 0.4) * Vector3(0, 0.15, 0))
	var back := was.inverse()
	for k in 2:
		var N: Array = Rig.LIMB[k]
		var sg := 1.0 if k == 0 else -1.0
		var hj := root * Vector3(0.105 * sg, -0.05, 0)
		var f: Array = P.feet[k]
		var g: Array = Q.feet[k]
		var at: Vector3 = (f[0] as Vector3).lerp(g[0], h.x)
		if kind in ["seat", "wing"]: at += Vector3(0.020 * b3, 0.012 * b2 * sg, 0.030 * sin(_t * 1.4 + sg) + 0.05 * (a.x - h.x)) # nothing under them
		foot[k] = at - f[0]
		var knee: Vector3 = (f[3] as Vector3).lerp(g[3], h.x)
		var r := Rig.ik(hj, at, 0.44, 0.44, knee)
		B[N[3]] = Rig.along(Vector3.ZERO, hj - r[0], knee + Vector3(0, 0.001, 0)).basis
		B[N[4]] = Rig.along(Vector3.ZERO, r[0] - r[1], knee if kind != "seat" else Vector3(1, 0, 0)).basis
		B[N[5]] = turned(lerpf(f[1], g[1], h.x), lerpf(f[2], g[2], h.x))
		if (P.arms[k] as Array).size() == 3:
			var s := body * Vector3((sh_w - 0.19) * sg, 0.40, -0.07)
			var place: Vector3 = (P.arms[k][0] as Vector3).lerp(Q.arms[k][0], c.x) + (body.origin - Vector3(0, 0.15, 0) - (P.hip as Vector3).lerp(Q.hip, c.x)) * (1.0 if kind == "board" else 0.0)
			if kind == "mount":
				place.y += 0.02 * trot + 0.02 * b2
				if k == 0 and swing > 0.0: # up over the head, down in front, and home again
					var go := smoothstep(0.0, 1.0, 1.0 - swing)
					place = place.lerp(Vector3(0.34 - 0.22 * go, 1.20 - 1.05 * go, -0.05 - 0.62 * sin(minf(go * 1.3, 1.0) * PI * 0.5)), sin(swing * PI))
			var L := _on(place, P.arms[k][1], s, fa, sg)
			for j in 3: B[N[j]] = L[j]
		else: # the recorded arm goes along with the chest, a little later than it
			var m := lerpf(P.arms[k][0], Q.arms[k][0], a.x) - 0.10 * a.z + 0.05 * b2
			var out := lerpf(P.arms[k][1], Q.arms[k][1], a.x) + 0.10 * a.y * sg + 0.05 * absf(a.z) + 0.025 * b1
			if kind == "seat": # it lies in the lap
				m *= 0.0
				out *= 0.0
			var late := (B.chest as Basis) * Basis(Vector3.BACK, sg * out) * Basis(Vector3.RIGHT, m)
			for j in 3: B[N[j]] = late * back * Basis(o.q[_ix[N[j]]] as Quaternion)
	var v := smoothstep(0.0, 1.0, w)
	for n in B:
		if _ix.has(n): o.q[_ix[n]] = (o.q[_ix[n]] as Quaternion).slerp((B[n] as Basis).orthonormalized().get_rotation_quaternion(), v)
	o.v[0] = (o.v[0] as Vector3).lerp(hip, v)
	for i in 2:
		if (P.arms[i] as Array).size() == 3: o.v[1 + i] = (o.v[1 + i] as Vector3).lerp(Vector3.ZERO, v)
	var d: Vector3 = _cloth[0]
	gust = Vector4(maxf(lerpf(BLOW[kind][0], BLOW[kind][1], d.x) - 0.10 * d.z, 0.05) * v, lerpf(P.pelvis[0], Q.pelvis[0], h.x) - 0.6 * d.y, hip.y + 0.10, hip.z)

## How far a part is bent forward, and the same part bent at least that far. Near the end it gives softly, so that nothing jerks.
static func _tilt(b: Basis) -> float: return atan2(-b.y.z, b.y.y)
static func _not_back(b: Basis, least: float) -> Basis:
	var d := _tilt(b) - least
	var to := 0.5 * (d + sqrt(d * d + 0.0025))
	return Basis(Vector3.RIGHT, -(to - d)) * b

## The middle of what a clip does with chest and head, so that only its small movements are taken.
static var _mean := {}
static func learn() -> void:
	if not _mean.is_empty(): return
	Clips.ready()
	for k in CLIP:
		var q := []
		for n in ["chest", "head"]:
			var sum := Quaternion(0, 0, 0, 0)
			var one := Quaternion.IDENTITY
			for i in 12:
				var x: Quaternion = Clips.sample(CLIP[k], Clips.length(CLIP[k]) * i / 12.0, true).q[Clips.order.find(n)]
				if i == 0: one = x
				if x.dot(one) < 0.0: x = -x
				sum += x
			q.append(Basis(sum.normalized()))
		_mean[k] = q
static func _rest(now: Basis, mean: Basis, k: float) -> Basis:
	var q := (mean.inverse() * now).orthonormalized().get_rotation_quaternion().normalized()
	if q.w < 0.0: q = -q
	var a := q.get_angle()
	return Basis(q.get_axis().normalized(), clampf(a * k, 0.0, 0.35)) if a > 0.002 else Basis()

static func _mix(a: Array, b: Array, u: float, yaw: float, pitch: float, roll: float) -> Basis:
	return turned(lerpf(a[0], b[0], u) + yaw, lerpf(a[1], b[1], u) + pitch, lerpf(a[2], b[2], u) + roll)

## An arm whose hand lies on something, as the bones of the clips have it: y up along the bone, z to where the elbow bends; the hand x along the fingers, y to the thumb.
static func _on(at: Vector3, pole: Vector3, s: Vector3, fa: float, sg: float) -> Array:
	var q := Rig.ik(s, at, 0.30, fa, pole)
	var d1: Vector3 = (q[0] - s).normalized()
	var d2: Vector3 = (q[1] - q[0]).normalized()
	var z := (d2 - d1 * d2.dot(d1)).normalized()
	var ua := Basis((-d1).cross(z), -d1, z)
	z = (d2 * d1.dot(d2) - d1).normalized()
	var fo := Basis((-d2).cross(z), -d2, z)
	var y := z.rotated(d2, -sg * 1.3)
	return [ua, fo, Basis(d2, y, d2.cross(y))]

## The wind for everything that is worn: coats hang from the hips, hair from the head.
## Somebody who stands about in peace: upright, weight on both legs, the arms hanging the same on both sides. The clip bends the neck forward and rounds the back.
static func ease(o: Dictionary, k: float, t: float) -> void:
	var L: Array = Clips.order
	var q: Array = o.q
	var cq := Basis(q[L.find("chest")])
	var back := Basis(Vector3.UP, -atan2(cq.z.x, cq.z.z))
	var air := 0.012 * sin(t * 1.7) # breath
	for i in L.size():
		var n: String = L[i]
		var g := 1.0 if n.ends_with("_r") else -1.0
		var to: Quaternion
		if n in ["ua_l", "fa_l", "hd_l"]: continue
		if n in ["ua_r", "fa_r", "hd_r"]:
			to = Quaternion(back * Basis(q[i])).normalized()
			var j: int = L.find(n.replace("_r", "_l"))
			q[j] = (q[j] as Quaternion).slerp(Quaternion(to.x, -to.y, -to.z, to.w), k)
			q[i] = (q[i] as Quaternion).slerp(to, k)
			continue
		var e := Vector3.ZERO
		if n.begins_with("th"): e = Vector3(0.03, -0.12 * g, 0.075 * g)
		elif n.begins_with("sn"): e = Vector3(-0.05, -0.12 * g, 0.05 * g)
		elif n.begins_with("ft"): e = Vector3(0, -0.22 * g, 0)
		elif n == "chest": e = Vector3(0.03 - air, 0.02 * sin(t * 0.6), 0)
		elif n == "head": e = Vector3(0.01 + 0.012 * sin(t * 0.9), 0.07 * sin(t * 0.37), 0)
		q[i] = (q[i] as Quaternion).slerp(Basis.from_euler(e).get_rotation_quaternion(), k)
	o.v[0] = (o.v[0] as Vector3).lerp(Vector3(0, 0.995, 0), k)
	o.v[1] = (o.v[1] as Vector3).lerp(Vector3(0.185, -0.075 + air * 0.4, 0.05), k)
	o.v[2] = (o.v[2] as Vector3).lerp(Vector3(-0.185, -0.075 + air * 0.4, 0.05), k)

## With the weapon in the hand the clips crouch very low: the back comes up by half, the look stays on the foe.
static func ready_(o: Dictionary, k: float) -> void:
	var L: Array = Clips.order
	var q: Array = o.q
	for x in [["pelvis", 0.45], ["chest", 0.58], ["head", 0.45]]:
		var i: int = L.find(x[0])
		var b := Basis(q[i])
		q[i] = (q[i] as Quaternion).slerp(Basis(Vector3.UP, atan2(b.z.x, b.z.z)).get_rotation_quaternion(), x[1] * k)

func blow(rig: Node3D) -> void:
	var head: Vector3 = rig.b["head"].position
	for p in rig.get_meta("parts", []):
		if p.has_meta("hair"): p.set_instance_shader_parameter("gust", Vector4(gust.x * 1.35, 0.0, head.y + 0.10, head.z + 0.05))
		else: p.set_instance_shader_parameter("gust", gust)
