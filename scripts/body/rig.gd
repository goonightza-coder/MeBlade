extends Node3D
## A person moved by clips. The arms are solved again with two bones, so the hands stay on what they hold. Faces -Z.
const Clips = preload("res://scripts/body/clips.gd")
const LIMB := [["ua_r", "fa_r", "hd_r", "th_r", "sn_r", "ft_r"], ["ua_l", "fa_l", "hd_l", "th_l", "sn_l", "ft_l"]]
var b := {}
var sh_w := 0.21
var leg := 1.0 # a nano suit stands on longer legs with thick soles, suit.gd turns this up while it closes
var fa_len := 0.28
var neck := 0.0 # how much deeper the head sits in the collar
var two_handed := false
var clock := 0.0
var tip := Vector3.ZERO
var base := Vector3.ZERO
var blade_len := 0.95

# clip playing: a new clip starts at once and the difference to the old pose melts away like a spring,
# so moves flow into each other without a cross-fade
var clip := ""
var ct := 0.0
var c_loop := false
var c_rate := Callable() # maps seconds since the start to clip seconds, empty = real time
var c_speed := 1.0
var up_clip := "" # second clip for the arms and part of the chest
var up_w := 0.0
var up_goal := 0.0
var up_t := 0.0
var up_bones := {}
var up_loop := true
var up_speed := 1.0
var pin := false # the game moves the figure, the clip only poses it
var heading := 0.0 # hips and legs turned toward the walk while the chest keeps facing the foe
var skel: Skeleton3D
var _names := []
var hold := [[], []] # [place from the chest, way the handle points] for the right and the left hand
var hold_w := 1.0 # how much the hands obey it; the rest comes from the clip
var _hold_to := [[], []]
var _hold_goal := 1.0
var wr_len := 0.0 # elbow to wrist; 0 = the old blocky hands
var wr_at := [Vector3.ZERO, Vector3.ZERO] # the wrist seen from the middle of the handle
var staff := 0.0 # 1 = the right hand keeps its weapon upright
var post := Callable() # last touch on {"v","q"} before solving
var melt := 13.0
var _now := {}
var _prev := {} # the pose one frame ago; the speeds are only worked out when a new clip starts
var _pdt := 0.0
var _part := PackedFloat32Array() # how much each bone turns with the heading
var _nd := []
var _off := {}
var _cur_start := 0.0

func _init() -> void:
	for n in ["pelvis", "chest", "head", "ua_r", "ua_l", "fa_r", "fa_l", "th_r", "th_l", "sn_r", "sn_l", "ft_r", "ft_l", "hd_r", "hd_l", "weapon", "shield"]:
		var x := Node3D.new()
		x.name = n
		add_child(x)
		b[n] = x

func _play(name: String, loop: bool, speed: float, start: float, flow: float) -> void:
	Clips.ready()
	clip = name
	c_loop = loop
	c_speed = speed
	ct = start
	melt = flow
	var nw := _pick(0.0)
	if _now.is_empty():
		_now = nw
		_prev = nw
		_pdt = 0.0
		_off = {"v": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], "q": nw.q.map(func(_q): return Vector3.ZERO), "vv": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], "qv": nw.q.map(func(_q): return Vector3.ZERO)}
		return
	# the body stays where it is: the travel of the old clip becomes travel of the figure
	var vv := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var qv := []
	for i in 3:
		if _pdt > 0.0:
			vv[i] = ((_now.v[i] - _prev.v[i]) / _pdt).limit_length(6.0)
	for i in nw.q.size():
		qv.append((_rv(_now.q[i] * _prev.q[i].inverse()) / _pdt).limit_length(14.0) if _pdt > 0.0 else Vector3.ZERO)
	var go: Vector3 = _now.v[0] - nw.v[0]
	go.y = 0.0
	if pin:
		go = Vector3.ZERO
	position += basis * go
	_now.v[0] -= go
	_prev.v[0] -= go
	for i in 3:
		_off.v[i] = _now.v[i] - nw.v[i]
		_off.vv[i] = vv[i]
	for i in nw.q.size():
		_off.q[i] = _rv(_now.q[i] * nw.q[i].inverse())
		_off.qv[i] = qv[i]

## Turns on the spot (round the hips, not the origin). The body keeps its pose in the world and swings round with the next clip.
func turn(yaw: float) -> void:
	if _now.is_empty():
		rotation.y = yaw
		return
	var at: Vector3 = position + basis * (_now.v[0] * Vector3(1, 0, 1))
	var old := basis.orthonormalized()
	rotation.y = yaw
	position = at - basis * (_now.v[0] * Vector3(1, 0, 1))
	var d := (basis.orthonormalized().inverse() * old).get_rotation_quaternion()
	for i in _now.q.size():
		_now.q[i] = d * _now.q[i]
		_prev.q[i] = d * _prev.q[i]
		_off.q[i] = _rv(d * _rq(_off.q[i]))

func overlay(name: String, bones: Dictionary, on := true, loop := true, speed := 1.0) -> void:
	if on:
		up_loop = loop
		up_speed = speed
		up_clip = name
		up_bones = bones
		up_t = 0.0
	up_goal = 1.0 if on else 0.0

static func _rv(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var a := q.get_angle()
	return q.get_axis() * a if a > 0.0001 else Vector3.ZERO

static func _rq(v: Vector3) -> Quaternion:
	var a := v.length()
	return Quaternion(v / a, a) if a > 0.0001 else Quaternion.IDENTITY

func _pick(dt: float) -> Dictionary:
	ct += dt * c_speed
	var o := Clips.sample(clip, c_rate.call(ct) if c_rate.is_valid() else ct, c_loop)
	up_w = move_toward(up_w, up_goal, dt * 7.0)
	if up_w > 0.0 and up_clip != "":
		up_t += dt * up_speed
		var u := Clips.sample(up_clip, up_t, up_loop)
		var w := smoothstep(0.0, 1.0, up_w)
		for i in Clips.order.size():
			if up_bones.has(Clips.order[i]):
				o.q[i] = o.q[i].slerp(u.q[i], w * up_bones[Clips.order[i]])
	if pin:
		o.v[0].x = 0.0
		o.v[0].z = 0.0
	return o

## A knock that the springs swallow: v is a turn in body space.
func jolt(v: Vector3) -> void:
	if _off.is_empty():
		return
	for q in [["chest", 1.0], ["head", 1.5], ["ua_l", 1.1], ["fa_l", 1.1], ["ua_r", 0.6], ["pelvis", 0.35]]:
		_off.qv[Clips.order.find(q[0])] += v * q[1]

## A cut timed so that the blade lands at second T: wind up, snap, follow through.
func cut_clip(a: Dictionary, T: float, flow := 16.0, after := 1.0) -> void:
	var lead: float = a.hit - a.back
	var fast := clampf(T * 0.6, 0.05, lead * 1.3)
	var from: float = maxf(a.from, a.back - maxf(T - fast, 0.0) * 1.1)
	var hold := T - fast
	play_clip_with(a.clip, func(t: float) -> float:
		if t < hold:
			return lerpf(from, a.back, sin(minf(t / hold, 1.0) * PI * 0.5))
		if t < T:
			return lerpf(a.back, a.hit, pow((t - hold) / fast, 1.25))
		return a.hit + (t - T) * after, flow)

func play_clip_with(name: String, rate: Callable, flow: float) -> void:
	c_rate = rate
	_play(name, false, 1.0, 0.0, flow)

func play_clip(name: String, loop := false, speed := 1.0, start := 0.0, flow := 13.0) -> void:
	c_rate = Callable()
	_play(name, loop, speed, start, flow)

## Idle, walk or run for a floor speed v in body space (x right, y forward).
func loco(v: Vector2, idle: String, dt: float) -> void:
	var s := v.length() / scale.x
	var want := idle
	var sp := 1.0
	if s > 5.3 and v.y > 0.7 * v.length():
		want = "Sprint_Loop"
		sp = clampf(s / 6.6, 0.8, 1.35)
	elif s > 2.4:
		want = "Jog_Fwd_Loop"
		sp = clampf(s / 4.9, 0.72, 1.15)
	elif s > 0.35:
		want = "Walk_Loop"
		sp = clampf(s / 1.15, 0.7, 1.75)
	var h := 0.0
	if s > 0.35:
		var back := v.y < -0.25 * v.length()
		h = clampf(atan2(-v.x, v.y) if not back else atan2(v.x, -v.y), -1.45, 1.45)
		if back:
			sp = -sp
	heading = lerp_angle(heading, h, 1.0 - exp(-dt * 11.0))
	if clip != want or c_rate.is_valid():
		var keep := 0.0
		if clip in ["Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop"] and want != idle:
			keep = fposmod(ct / Clips.length(clip), 1.0) * Clips.length(want)
		play_clip(want, true, sp, keep, 10.0)
	c_speed = sp

func _advance_clip(dt: float) -> void:
	var o := _pick(dt)
	var oq: Array = o.q
	var e := exp(-melt * dt)
	for i in 3:
		var p: Vector3 = _off.v[i]
		var w: Vector3 = _off.vv[i]
		var j := w + p * melt
		p = (p + j * dt) * e
		_off.v[i] = p
		_off.vv[i] = (w - j * melt * dt) * e
		o.v[i] += p
	var fq: Array = _off.q
	var fw: Array = _off.qv
	for i in oq.size():
		var p: Vector3 = fq[i]
		var w: Vector3 = fw[i]
		if p.length_squared() < 1e-7 and w.length_squared() < 1e-5:
			continue
		var j := w + p * melt
		p = (p + j * dt) * e
		fq[i] = p
		fw[i] = (w - j * melt * dt) * e
		var a := p.length()
		if a > 0.0001:
			oq[i] = (Quaternion(p / a, a) * (oq[i] as Quaternion)).normalized()
	if dt > 0.0:
		_prev = _now
		_pdt = dt
	_now = {"v": o.v.duplicate(), "q": oq.duplicate()}
	if post.is_valid():
		post.call(o)
	if absf(heading) > 0.01:
		if _part.is_empty():
			for n: String in Clips.order:
				_part.append(0.65 if n == "pelvis" else (1.0 if n.begins_with("th") or n.begins_with("sn") or n.begins_with("ft") else 0.0))
		for i in oq.size():
			if _part[i] > 0.0:
				oq[i] = Quaternion(Vector3.UP, heading * _part[i]) * (oq[i] as Quaternion)
	_solve_clip(o)

func _solve_clip(o: Dictionary) -> void:
	var B := {}
	for i in Clips.order.size():
		B[Clips.order[i]] = Basis((o.q[i] as Quaternion).normalized())
	var hip: Vector3 = o.v[0] + Vector3(0, 1.17 * (leg - 1.0), 0) # 0.88 of leg and the sole
	var pel: Basis = B.pelvis
	var cb: Basis = B.chest
	var root := Transform3D(pel, hip)
	var chest := Transform3D(cb, hip + pel.orthonormalized().slerp(cb.orthonormalized(), 0.4) * Vector3(0, 0.15, 0))
	var X := {"pelvis": root, "chest": chest, "head": Transform3D(B.head, chest * Vector3(0, 0.43 - neck, 0))}
	for k in 2:
		var N: Array = LIMB[k]
		var sg := 1.0 if k == 0 else -1.0
		var ua: Basis = B[N[0]]
		var fa: Basis = B[N[1]]
		var hb: Basis = B[N[2]]
		var s: Vector3 = chest * (Vector3((sh_w - 0.19) * sg, 0.40, -0.07) + (o.v[1 + k] as Vector3))
		var el := s - ua.y * 0.30
		var h := el - fa.y * fa_len
		var hd: Array = hold[k]
		if not hd.is_empty(): # the arm goes to a place in front of the chest and the wrist stays straight
			var up: Vector3 = (cb * (hd[1] as Vector3)).normalized()
			h = chest * (hd[0] as Vector3)
			for pass_ in 3:
				var ln := h - el
				hb = _grip(up, ln, k)
				var r := ik(s, h + hb * wr_at[k], 0.30, wr_len, cb * Vector3(0.45 * sg, -1.0, 0.55))
				el = r[0]
				ua = along(Vector3.ZERO, s - el, (el - r[1])).basis
				fa = along(Vector3.ZERO, el - r[1], (el - r[1]).cross(ua.x) if false else -(hb.y)).basis
				h = r[1] - hb * wr_at[k]
			if hold_w < 0.999: # on the way there or back
				ua = (B[N[0]] as Basis).slerp(ua.orthonormalized(), hold_w).orthonormalized()
				fa = (B[N[1]] as Basis).slerp(fa.orthonormalized(), hold_w).orthonormalized()
				hb = _wrist(B[N[1]], B[N[2]]).slerp(hb.orthonormalized(), hold_w).orthonormalized()
				el = s - ua.y * 0.30
				h = el - fa.y * wr_len - hb * wr_at[k]
			fa = _untwist(fa, ua, hb)
		elif k == 1 and two_handed:
			var w: Transform3D = X.weapon
			var hilt := w * Vector3(0, -0.2, 0)
			var u := smoothstep(0.74, 0.60, s.distance_to(hilt)) # lets go when the hilt is out of reach
			if u > 0.01:
				var gb := _grip(w.basis.y, hilt - el, k)
				var r := ik(s, hilt + gb * wr_at[k], 0.30, wr_len if wr_len > 0.0 else fa_len, ua * Vector3(0, 0, -1))
				ua = ua.slerp(along(s, s - r[0], r[0] - r[1]).basis, u).orthonormalized()
				el = s - ua.y * 0.30
				fa = fa.slerp(along(r[0], r[0] - r[1], -gb.y).basis, u).orthonormalized()
				gb = _grip(w.basis.y, -fa.y, k)
				hb = hb.slerp(gb, u).orthonormalized()
			fa = _untwist(fa, ua, hb)
			h = el - fa.y * wr_len - hb * wr_at[k] if wr_len > 0.0 else el - fa.y * fa_len
		elif wr_len > 0.0:
			hb = _wrist(fa, hb)
			fa = _untwist(fa, ua, hb)
			h = el - fa.y * wr_len - hb * wr_at[k]
		if k == 0:
			X.weapon = Transform3D(hb, h)
		X[N[0]] = Transform3D(ua, s)
		X[N[1]] = Transform3D(fa, el)
		X[N[2]] = Transform3D(hb, h)
		if k == 1:
			X.shield = Transform3D(hb, h - hb.z * 0.09)
		var th: Basis = B[N[3]]
		var sn: Basis = B[N[4]]
		var hj := root * Vector3(0.105 * sg, -0.05, 0)
		var kn := hj - th.y * 0.44 * leg
		X[N[3]] = Transform3D(th, hj)
		X[N[4]] = Transform3D(sn, kn)
		X[N[5]] = Transform3D(B[N[5]], kn - sn.y * 0.44 * leg)
	var g := global_transform
	var wt: Transform3D = X.weapon
	tip = g * (wt * Vector3(0, blade_len, 0))
	base = g * (wt * Vector3(0, blade_len * 0.3, 0))
	if skel == null:
		for n in X:
			b[n].transform = X[n]
		return
	# welded figures: the skeleton carries the plates, only parts that something hangs on or reads move as nodes
	for i in _names.size():
		skel.set_bone_pose(i, X[_names[i]])
	if _nd.is_empty():
		for n in b:
			if n in ["chest", "weapon", "shield", "pelvis", "head", "hd_l", "hd_r"] or b[n].get_child_count() > 0:
				_nd.append(n)
	for n in _nd:
		b[n].transform = X[n]

## The hands glide to a new way of holding the weapon; an empty list gives them back to the clip.
func carry(to: Array, now := false) -> void:
	var free: bool = to.is_empty() or (to[0].is_empty() and to[1].is_empty())
	_hold_goal = 0.0 if free else 1.0
	if not free:
		if hold[0].is_empty() and hold[1].is_empty():
			hold = to.duplicate(true)
			hold_w = 0.0
		_hold_to = to
	if now:
		hold = [[], []] if free else to.duplicate(true)
		hold_w = 1.0

func _carry(dt: float) -> void:
	if hold[0].is_empty() and hold[1].is_empty():
		return
	var u := 1.0 - exp(-dt * 13.0)
	hold_w = lerpf(hold_w, _hold_goal, u)
	if _hold_goal == 0.0:
		if hold_w < 0.02:
			hold = [[], []]
			hold_w = 1.0
		return
	for k in 2:
		if _hold_to[k].is_empty():
			continue
		if hold[k].is_empty():
			hold[k] = _hold_to[k].duplicate()
		hold[k][0] = (hold[k][0] as Vector3).lerp(_hold_to[k][0], u)
		hold[k][1] = (hold[k][1] as Vector3).normalized().lerp((_hold_to[k][1] as Vector3).normalized(), u)

func advance(dt: float) -> void:
	clock += dt
	_carry(dt)
	if clip != "":
		_advance_clip(dt)

## The hand round a handle that runs along y, reaching the way the forearm points.
static func _grip(y: Vector3, fore: Vector3, _k: int) -> Basis:
	var x := fore - y * fore.dot(y)
	x = x.normalized() if x.length() > 0.01 else y.cross(Vector3.UP).normalized()
	return Basis(x, y, x.cross(y))

## Half of the turn of the hand happens in the forearm, as in a real arm.
static func _untwist(fa: Basis, ua: Basis, hb: Basis) -> Basis:
	var ax := fa.y
	var t := hb.y - ax * hb.y.dot(ax)
	var c := ua.y - ax * ua.y.dot(ax) # the inner side of the elbow
	if t.length() < 0.05: return fa
	t = t.normalized()
	if c.length() < 0.12: c = fa.z
	c = c.normalized()
	var a := c.signed_angle_to(t, ax)
	var z := c.rotated(ax, a * 0.55)
	return Basis(ax.cross(z), ax, z).orthonormalized()

## A wrist only bends so far.
static func _wrist(fa: Basis, hb: Basis) -> Basis:
	var out := hb.x * cos(0.30) + hb.y * sin(0.30)
	var ang := out.angle_to(-fa.y)
	if ang < 0.85: return hb
	var ax := out.cross(-fa.y)
	return hb if ax.length() < 0.01 else hb.rotated(ax.normalized(), ang - 0.85)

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
	return Transform3D(Basis(y.cross(z), y, z).orthonormalized(), p)
