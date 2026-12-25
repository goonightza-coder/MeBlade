extends Node3D
## A humanoid posed by targets (hips, hands, feet, blade direction) and solved with two-bone IK. Faces -Z.
const Kit = preload("res://scripts/kit.gd")
const Clips = preload("res://scripts/clips.gd")
const F := Vector3(0, 0, -1)
const LIMB := [["ua_r", "fa_r", "hd_r", "th_r", "sn_r", "ft_r"], ["ua_l", "fa_l", "hd_l", "th_l", "sn_l", "ft_l"]]
var b := {}
var sh_w := 0.21
var fa_len := 0.28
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
var seed_t := 0.0 # so that two fighters never sway together
var _sp := {} # springs: name -> [value, speed]
var _roll := {"r": 0.0, "l": 0.0} # foot pitch from the walk, + = heel up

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
var cloths: Array = []
var _drag := Vector3.ZERO
var _drag_v := Vector3.ZERO
var _last_at := Vector3.INF

func _init() -> void:
	seed_t = randf() * 20.0
	for n in ["pelvis", "chest", "head", "ua_r", "ua_l", "fa_r", "fa_l", "th_r", "th_l", "sn_r", "sn_l", "ft_r", "ft_l", "hd_r", "hd_l", "weapon", "shield"]:
		var x := Node3D.new()
		x.name = n
		add_child(x)
		b[n] = x

static func stand() -> Dictionary:
	return {"hip": Vector3(0, 0.93, 0), "hr": Vector3.ZERO, "cr": Vector3.ZERO, "nr": Vector3.ZERO, "g": Vector3(0.32, 1.05, -0.3), "d": Vector3(0, 0.8, -0.6), "e": Vector3(1, 0, 0),
		"l": Vector3(-0.3, 1.1, -0.32), "sn": Vector3(-0.3, 0, -1), "ld": Vector3(0, 1, -0.15), "two": 0.0, "tight": 0.0, "fr": Vector3(0.17, 0, 0.16), "fl": Vector3(-0.15, 0, -0.16), "yr": -0.5, "yl": 0.15}

static func mixp(a: Dictionary, c: Dictionary, k: float) -> Dictionary:
	var o := {}
	for n in a:
		if n == "d" or n == "e" or n == "sn" or n == "ld":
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
	_last_at = Vector3.INF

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
	if s > 2.4:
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
		if clip in ["Walk_Loop", "Jog_Fwd_Loop"] and want != idle:
			keep = fposmod(ct / Clips.length(clip), 1.0) * Clips.length(want)
		play_clip(want, true, sp, keep, 10.0)
	c_speed = sp

func _push() -> void:
	if skel:
		for i in _names.size():
			skel.set_bone_pose(i, b[_names[i]].transform)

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
	var hip: Vector3 = o.v[0]
	var pel: Basis = B.pelvis
	var cb: Basis = B.chest
	var root := Transform3D(pel, hip)
	var chest := Transform3D(cb, hip + pel.orthonormalized().slerp(cb.orthonormalized(), 0.4) * Vector3(0, 0.15, 0))
	var X := {"pelvis": root, "chest": chest, "head": Transform3D(B.head, chest * Vector3(0, 0.43, 0))}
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
		var kn := hj - th.y * 0.44
		X[N[3]] = Transform3D(th, hj)
		X[N[4]] = Transform3D(sn, kn)
		X[N[5]] = Transform3D(B[N[5]], kn - sn.y * 0.44)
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

## Capes and scarves trail behind the real movement of the chest.
func _cloth(dt: float) -> void:
	if dt <= 0.0:
		return
	var at: Vector3 = global_transform * (b.chest.transform * Vector3(0, 0.1, 0.25))
	if _last_at == Vector3.INF or at.distance_to(_last_at) > 0.8:
		_last_at = at
	var v := (at - _last_at) / dt
	_last_at = at
	var want := (-v * 0.17).limit_length(0.75)
	want.y = clampf(want.y, -0.1, 0.35)
	var h := minf(dt, 0.033)
	_drag_v += ((want - _drag) * 95.0 - _drag_v * 9.0) * h
	_drag += _drag_v * h
	if cloths.is_empty():
		for m in find_children("*", "MeshInstance3D", true, false):
			if m.material_override is ShaderMaterial:
				cloths.append(m)
	for m in cloths:
		if is_instance_valid(m):
			var back: Basis = m.global_basis.orthonormalized().inverse()
			m.material_override.set_shader_parameter("drag", back * _drag)
			m.material_override.set_shader_parameter("hang", back * Vector3.DOWN)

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
	_t += dt
	_cloth(dt)
	if clip != "":
		_advance_clip(dt)
		return
	if not _fn.is_valid():
		return
	var p: Dictionary = _fn.call(_t)
	if _t < _bl and not _from.is_empty():
		p = mixp(_from, p, smoothstep(0.0, 1.0, _t / _bl))
	pose = p
	solve(_live(p.duplicate(), dt))

## A body part follows its target like a weight on a spring: it lags, passes it a little and settles.
func _spring(n: String, want: Vector3, hz: float, damp: float, dt: float) -> Vector3:
	if not _sp.has(n):
		_sp[n] = [want, Vector3.ZERO]
	var q: Array = _sp[n]
	if dt <= 0.0:
		return q[0]
	var w := TAU * hz
	var k := ceili(dt * 120.0)
	var h := dt / k
	for i in k:
		q[1] += ((want - q[0]) * w * w - q[1] * 2.0 * damp * w) * h
		q[0] += q[1] * h
	return q[0]

func settle() -> void:
	_sp.clear()

func _live(p: Dictionary, dt: float) -> Dictionary:
	var loose: float = 1.0 - p.tight
	var ref := Vector3(p.hip)
	var rc := Vector3(p.cr)
	# breathing and slow shifts of weight from leg to leg
	var c := clock + seed_t
	var br := sin(c * 1.7)
	var sway := (sin(c * 0.62) + 0.45 * sin(c * 1.13 + 1.0)) * loose * (1.0 - stride)
	p.hip += Vector3(0.032 * sway, 0.007 * br - 0.008 * absf(sway), 0.014 * sin(c * 0.47))
	p.hr += Vector3(0.0, 0.03 * sway, -0.045 * sway)
	p.cr += Vector3(0.026 * br, -0.07 * sway, 0.075 * sway)
	p.nr += Vector3(0.012 * sin(c * 0.9), 0.05 * sin(c * 0.53 + 2.0), 0.02 * sway) * loose
	_walk(p, dt)
	p.hip = _spring("hip", p.hip, 5.5, 0.62, dt)
	p.hr = _spring("hr", p.hr, 5.0, 0.60, dt)
	p.cr = _spring("cr", p.cr, 4.2, 0.52, dt)
	p.nr = _spring("nr", p.nr, 3.6, 0.55, dt)
	# relaxed hands ride on the chest, working hands stay on their path
	var ride := Vector3(p.hip) - ref + (Basis.from_euler(p.cr) * Vector3(0, 0.36, -0.2) - Basis.from_euler(rc) * Vector3(0, 0.36, -0.2))
	p.g += ride * 0.8 * loose
	p.l += ride * 0.8 * loose
	p.l = _spring("l", p.l, 6.0, 0.60, dt)
	return p

func _walk(p: Dictionary, dt: float) -> void:
	var v := step_v.length()
	stride = lerpf(stride, clampf(v / 0.9, 0.0, 1.0), 1.0 - exp(-dt * 9.0))
	_roll.r = 0.0
	_roll.l = 0.0
	if stride < 0.02:
		return
	var run := clampf((v - 1.2) / 2.5, 0.0, 1.0)
	var s := 0.20 + 0.10 * v
	var ground := lerpf(0.60, 0.44, run) # share of the step with the foot planted
	phase += dt * TAU * ground * v / (2.0 * s)
	var u := step_v / maxf(v, 0.01)
	var fw: float = u.y
	var swing_x := 0.0
	for q in [["fr", 0.095, 0.0, "r", "yr"], ["fl", -0.095, 0.5, "l", "yl"]]:
		var a := fposmod(phase / TAU + q[2], 1.0)
		var x: float
		var up := 0.0
		var tilt := 0.0
		if a < ground:
			var w := a / ground
			x = lerpf(1.0, -1.0, w)
			tilt = -0.32 * (1.0 - smoothstep(0.0, 0.22, w)) + 0.55 * smoothstep(0.62, 1.0, w)
		else:
			var w := (a - ground) / (1.0 - ground)
			x = lerpf(-1.0, 1.0, w * w * (3.0 - 2.0 * w))
			up = sin(PI * pow(w, 0.8)) * lerpf(0.09, 0.21, run)
			tilt = lerpf(0.55, 0.95 * run + 0.4 * (1.0 - run), sin(PI * minf(w * 1.4, 1.0))) * (1.0 - smoothstep(0.35, 0.95, w)) - 0.32 * smoothstep(0.75, 1.0, w)
		var at := Vector3(q[1] + u.x * x * s, up, -u.y * x * s)
		p[q[0]] = p[q[0]].lerp(at, stride)
		p[q[4]] = lerpf(p[q[4]], -0.12 if q[3] == "r" else 0.12, stride * 0.8)
		_roll[q[3]] = tilt * stride * (fw if fw > 0.0 else 0.35 * absf(fw))
		if q[3] == "r":
			swing_x = x
	var k := stride
	var bob := cos(2.0 * (phase - TAU * ground * 0.5))
	p.hip.y = lerpf(p.hip.y, 0.945, k)
	p.hip.z = lerpf(p.hip.z, 0.0, k)
	p.hip += Vector3(0.022 * sin(phase - 0.4) * (1.0 - run * 0.5), -0.03 - 0.015 * run - (0.018 + 0.016 * run) * bob, -0.03 * fw * run) * k
	p.hr = p.hr.lerp(Vector3(-0.05 * fw, 0.0, 0.0), k * 0.7) + Vector3(0, 0.17 * swing_x * fw, 0.05 * sin(phase - 0.4)) * k
	p.cr += Vector3(-0.07 * fw * (0.6 + run), -0.20 * swing_x * fw, -0.07 * u.x - 0.03 * sin(phase - 0.4)) * k
	p.nr += Vector3(0.02 * bob, 0.0, 0.0) * k
	var loose: float = (1.0 - p.tight) * k
	p.g += Vector3(0.0, 0.02 * bob, 0.11 * swing_x * fw * (0.5 + run)) * loose
	p.l += Vector3(0.0, 0.02 * bob, -0.09 * swing_x * fw * (0.5 + run)) * loose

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

## Shoulders slide toward what the hand reaches for.
func _shoulder(ct: Transform3D, side: float, hand: Vector3) -> Vector3:
	var s := ct * Vector3(sh_w * side, 0.34, 0)
	var v := hand - s
	return s + (v * 0.16).limit_length(0.065)

## Elbow direction: down and out at rest, lifting outward as the hand goes above the shoulder.
func _pole(cb: Basis, side: float, v: Vector3) -> Vector3:
	var up := smoothstep(-0.15, 0.35, v.y)
	var across := clampf(-(cb.inverse() * v).x * side * 2.0, 0.0, 1.0)
	return cb * Vector3(lerpf(0.42, 0.95, up) * side * (1.0 - 0.3 * across), lerpf(-0.95, -0.35, maxf(up, across * 0.4)), lerpf(0.45, 0.25, up))

func solve(p: Dictionary) -> void:
	var pb := Basis.from_euler(p.hr)
	b.pelvis.transform = Transform3D(pb, p.hip)
	var cb := Basis.from_euler(p.cr)
	var co: Vector3 = p.hip + pb.slerp(cb, 0.4) * Vector3(0, 0.15, 0)
	var ct := Transform3D(cb, co)
	b.chest.transform = ct
	b.head.transform = Transform3D(Basis.from_euler(p.nr), ct * Vector3(0, 0.43, 0.0))
	# sword arm first: the weapon sits where the hand can really reach
	var sr := _shoulder(ct, 1.0, p.g)
	var pr := _pole(cb, 1.0, p.g - sr)
	var r := ik(sr, p.g, 0.30, 0.28, pr)
	b.ua_r.transform = along(sr, sr - r[0], pr)
	b.fa_r.transform = along(r[0], r[0] - r[1], pr)
	var y: Vector3 = p.d.normalized()
	var x: Vector3 = p.e - y * p.e.dot(y)
	x = x.normalized() if x.length() > 0.05 else y.cross(Vector3(0.1, 0.2, 1)).normalized()
	var w := Transform3D(Basis(x, y, x.cross(y)), r[1])
	b.weapon.transform = w
	b.hd_r.transform = w
	var lt: Vector3 = p.l.lerp(r[1] - y * 0.2, p.two)
	var sl := _shoulder(ct, -1.0, lt)
	var pl := _pole(cb, -1.0, lt - sl)
	var l := ik(sl, lt, 0.30, 0.28, pl)
	b.ua_l.transform = along(sl, sl - l[0], pl)
	b.fa_l.transform = along(l[0], l[0] - l[1], pl)
	b.hd_l.transform = Transform3D(w.basis.slerp(along(Vector3.ZERO, p.ld, F + Vector3(0, 0, 0.001)).basis, 1.0 - p.two).orthonormalized(), l[1])
	b.shield.transform = along(l[1] + p.sn.normalized() * 0.09, Vector3.UP, p.sn)
	for q in [["r", 1.0, p.fr, p.yr], ["l", -1.0, p.fl, p.yl]]:
		var hj: Vector3 = b.pelvis.transform * Vector3(0.105 * q[1], -0.05, 0)
		var toe := Vector3(-sin(q[3]), 0, -cos(q[3]))
		# the heel comes up when the leg would be too short, and rolls with the step
		var side := toe.cross(Vector3.UP)
		var tilt: float = _roll[q[0]]
		var flat: Vector3 = q[2] + Vector3(0, 0.09, 0)
		tilt = maxf(tilt, clampf((hj.distance_to(flat) - 0.85) * 7.0, 0.0, 0.95)) if tilt >= 0.0 else tilt
		var pivot: Vector3 = q[2] + (toe * 0.17 if tilt >= 0.0 else -toe * 0.06)
		var rot := Basis(side, -tilt)
		var ankle := pivot + rot * (flat - pivot)
		var k := ik(hj, ankle, 0.44, 0.44, toe + Vector3(0.10 * q[1], 0.15, 0))
		b["th_" + q[0]].transform = along(hj, hj - k[0], toe)
		b["sn_" + q[0]].transform = along(k[0], k[0] - k[1], toe)
		b["ft_" + q[0]].transform = along(k[1], rot * Vector3.UP, rot * toe)
	tip = global_transform * (w * Vector3(0, blade_len, 0))
	base = global_transform * (w * Vector3(0, blade_len * 0.3, 0))

## Blade swept in the plane of "dir" (x right, y up, seen by this fighter) and forward. th in degrees: 0 = pointing at the foe.
## Hips turn first, then the chest, then the hand; the blade trails the hand and catches up at 0.
func swing(dir: Vector2, th: float, reach := 1.0, lunge := 0.0) -> Dictionary:
	var a := deg_to_rad(th)
	var D := Vector3(dir.x, dir.y, 0)
	var p := stand()
	var s := sin(a)
	var c := cos(a)
	var sh := sin(deg_to_rad(clampf(th * 0.75 + 38.0, -90.0, 90.0)))
	var sc := sin(deg_to_rad(clampf(th * 0.85 + 22.0, -95.0, 95.0)))
	var w := smoothstep(-95.0, 0.0, th) # weight moves from the back foot to the front one
	var after := smoothstep(0.0, 110.0, th)
	var flat := absf(dir.x)
	p.tight = 1.0
	p.hr = Vector3(-0.05 + dir.y * sh * 0.10, -dir.x * sh * 0.60 - 0.12 * (1.0 - w), dir.x * 0.05 * c)
	p.cr = Vector3(-0.08 - 0.10 * w + dir.y * sc * 0.42, -dir.x * sc * 0.92, dir.x * (0.15 * c - 0.10 * s))
	p.nr = Vector3(-0.02 + 0.10 * dir.y * s, -dir.x * s * 0.16, dir.x * 0.07 * c)
	p.hip = Vector3(0.045 * dir.x * sc + 0.03 * (1.0 - w), lerpf(0.905, 0.865 - 0.06 * lunge, w) + 0.02 * after, lerpf(0.07, -0.07 - 0.25 * lunge, w))
	p.g = Vector3(0.05, 1.30, p.hip.z) + F * (0.25 + 0.30 * maxf(c, -0.35)) * reach + D * 0.45 * s
	p.g.y += flat * lerpf(0.17, -0.12, smoothstep(-90.0, 80.0, th))
	p.g.y = maxf(p.g.y, 0.75)
	var lag := 30.0 * smoothstep(-128.0, -70.0, th) * (1.0 - smoothstep(-50.0, 0.0, th)) - 16.0 * after
	var ab := deg_to_rad(th - lag)
	p.d = (F * cos(ab) + D * sin(ab) + Vector3(0, 0.40 * flat * maxf(-s, 0.0) + 0.08 * flat - 0.18 * flat * after, 0)).normalized()
	p.e = (F * -sin(ab) + D * cos(ab))
	p.two = 1.0 if two_handed else 0.0
	p.l = Vector3(-0.32 - 0.08 * dir.x * s, 1.10 + 0.06 * (1.0 - w), p.hip.z - 0.20 + 0.16 * w)
	p.sn = Vector3(-0.8, 0.05, -0.6)
	p.ld = Vector3(-0.35, 0.55, -0.75)
	p.fr = Vector3(0.20, 0, 0.26 - 0.06 * after * lunge)
	p.yr = lerpf(-0.85, -0.25, w)
	p.fl = Vector3(-0.15, 0.11 * sin(PI * w) * lunge, -0.18 - 0.42 * lunge * w)
	p.yl = 0.12
	return p

func thrust(k: float, lunge := 0.0) -> Dictionary:
	var p := swing(Vector2(1, 0), 0.0, 1.0, lunge)
	var w := clampf(k, 0.0, 1.0)
	p.g = Vector3(0.32, 1.10, 0.24).lerp(Vector3(0.05, 1.36, -0.62), k) + Vector3(0, 0, -0.24 * lunge)
	p.d = Vector3(-0.08 * (1.0 - k), 0.06, -1)
	p.hr = Vector3(-0.06 - 0.10 * w, -0.75 + 1.0 * w, 0.0)
	p.cr = Vector3(-0.12 - 0.24 * w, -0.95 + 1.35 * w, 0.06 * (1.0 - w))
	p.nr = Vector3(0.04, 0.05, 0)
	p.hip = Vector3(0.03 * (1.0 - w), lerpf(0.82, 0.76, w), lerpf(0.12, -0.10 - 0.24 * lunge, w))
	p.e = Vector3(1, 0, 0)
	p.yr = lerpf(-1.0, -0.35, w)
	return p
