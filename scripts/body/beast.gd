extends Node3D
## The body of a creature with four, six or eight legs, or none: bones that are moved by rules instead of recorded clips.
## model space: forward is -z. Every bone rests without a turn at its place, so its pose is only an offset and a turn.
var kind := "wolf"
var skel := Skeleton3D.new()
var parent := PackedInt32Array()
var at := PackedVector3Array()
var legs: Array = []
var ix := {}
var tip := Vector3.ZERO # where the blow lands, in the world
var blade_len := 0.6
var b := {} # as in rig.gd, nothing hangs here
var turn_ := [] # what every bone turns by, set anew for each frame
var shift := [] # and how far it is moved
var phase := 0.0
var t := 0.0
var speed := Vector2.ZERO # smoothed
var foot: Array[Vector3] = []

func setup(h: Dictionary) -> void:
	var q: Dictionary = h.beast
	kind = q.kind
	for i in h.bones.size():
		skel.add_bone(h.bones[i])
		ix[h.bones[i]] = i
		parent.append(int(q.parent[i]))
		at.append(Vector3(q.at[i][0], q.at[i][1], q.at[i][2]))
	for i in h.bones.size():
		if parent[i] >= 0:
			skel.set_bone_parent(i, parent[i])
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[parent[i]] if parent[i] >= 0 else Vector3.ZERO)))
	for l in q.legs:
		legs.append([int(l[0]), int(l[1]), Vector3(l[2][0], l[2][1], l[2][2])])
		foot.append(legs[-1][2])
	add_child(skel)
	t = randf() * 9.0
	rest()
	solve(0.0)

func rest() -> void:
	turn_ = []
	shift = []
	for i in at.size():
		turn_.append(Basis())
		shift.append(Vector3.ZERO)

func tw(n: String, x: float, y := 0.0, z := 0.0) -> void:
	if ix.has(n):
		turn_[ix[n]] = turn_[ix[n]] * Basis.from_euler(Vector3(x, y, z))
func mv(n: String, d: Vector3) -> void:
	shift[ix[n]] += d

## Puts the bones where turn_ and shift say, then the feet on the ground.
func solve(dt: float, dead := 0.0) -> void:
	var g: Array[Transform3D] = []
	g.resize(at.size())
	for i in at.size():
		var p := parent[i]
		var l := Transform3D(turn_[i], at[i] - (at[p] if p >= 0 else Vector3.ZERO) + shift[i])
		g[i] = g[p] * l if p >= 0 else l
	var v := speed
	var fast := v.length()
	var long := 0.95 if kind == "wolf" else 0.42 # how far one step carries
	phase = fposmod(phase + fast * dt / (long * 2.0), 1.0)
	var go := Vector3(v.x, 0, -v.y).normalized() if fast > 0.05 else Vector3.ZERO
	var k := clampf(fast / 1.2, 0.0, 1.0)
	for i in legs.size():
		var L: Array = legs[i]
		var off := (0.0 if i in [0, 3] else 0.5) if legs.size() == 4 else 0.5 * float((i / 2 + i) % 2)
		var u := fposmod(phase + off, 1.0)
		var to: Vector3 = L[2]
		if u < 0.5: # on the ground, left behind
			to += go * long * k * (0.5 - u * 2.0) * 0.5
		else:
			var s := (u - 0.5) * 2.0
			to += go * long * k * (s - 0.5) * 0.5 + Vector3(0, sin(s * PI) * (0.20 if legs.size() == 4 else 0.14) * k, 0)
		if dead > 0.0: # the legs curl up
			var c: Vector3 = g[0] * (Vector3(L[2].x * 0.55, at[0].y - 0.12, L[2].z * 0.8) - at[0])
			to = to.lerp(c, dead)
		foot[i] = to
		var a: int = L[0]
		var c2: int = L[1]
		var h: Vector3 = g[a].origin
		var l1 := at[a].distance_to(at[c2])
		var l2 := at[c2].distance_to(L[2])
		var d := to - h
		var dl := clampf(d.length(), 0.05, (l1 + l2) * 0.999)
		var dn := d.normalized()
		var x := (l1 * l1 - l2 * l2 + dl * dl) / (2.0 * dl)
		var out: Vector3 = g[parent[a]].basis * (at[c2] - at[a].lerp(L[2], 0.5)) # the knee keeps to the side it rests on
		out = (out - dn * out.dot(dn)).normalized()
		var kn := h + dn * x + out * sqrt(maxf(l1 * l1 - x * x, 0.0))
		var q1 := Quaternion((at[c2] - at[a]).normalized(), (kn - h).normalized())
		var q2 := Quaternion((L[2] - at[c2]).normalized(), (h + dn * dl - kn).normalized())
		g[a] = Transform3D(Basis(q1), h)
		g[c2] = Transform3D(Basis(q2), kn)
	for i in at.size():
		var p := parent[i]
		var l: Transform3D = g[p].affine_inverse() * g[i] if p >= 0 else g[i]
		skel.set_bone_pose_position(i, l.origin)
		skel.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())
	var e: String = {"wolf": "head", "scorp": "t4", "crab": "cbr", "jelly": "body"}.get(kind, "body")
	var pt: Vector3 = g[ix[e]] * {"wolf": Vector3(0, -0.05, -0.24), "scorp": Vector3(0, 0, -0.45), "crab": Vector3(0, 0, -0.6), "jelly": Vector3(0, 0, -0.2)}.get(kind, Vector3.ZERO)
	if is_inside_tree():
		tip = global_transform * pt

# what Rig can do and a beast does not need
func advance(_dt: float) -> void: pass
