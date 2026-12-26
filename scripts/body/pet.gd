extends Node3D
## The body of a servant: a beast with bones that are moved by rules. Three builds: four legs ("quad", "horse"), a long body that swims through the air ("snake") and a bird.
## Model space: -z is ahead. Every bone rests without a turn at its place. Answers to the same calls as actor.gd and rig.gd, so the show need not know the difference.
const People = preload("res://scripts/body/people.gd")
static var info := {} # bones and places of all kinds, see tools/art/beasts
## What shines at the tips of their hair; how smooth the skin is and how strongly the light in it burns.
const LIGHT := {
	"wolf": [Color(0.10, 0.45, 1.0), 0.0, 0.0], "tiger": [Color(0.42, 0.10, 1.0), 0.0, 0.0], "horse": [Color(0.04, 0.85, 0.42), 0.8, 2.6],
	"qilin": [Color(0.10, 0.75, 0.48), 0.55, 0.0], "pega": [Color(0.95, 0.62, 0.22), 0.12, 0.0], "sphinx": [Color(1.0, 0.50, 0.12), 0.0, 0.0],
	"bird": [Color(1.0, 0.26, 0.03), 0.0, 0.0], "drag": [Color(0.10, 0.48, 1.0), 0.7, 0.0], "lava": [Color(1.0, 0.22, 0.02), 0.25, 2.2],
}
var name_ := ""
var kind := "quad"
var skel := Skeleton3D.new()
var parent := PackedInt32Array()
var at := PackedVector3Array()
var ix := {}
var q := {} # what the maker says about it: saddle, feet, wings
var turn_ := []
var shift := []
var g: Array[Transform3D] = [] # where every bone is now
# what it is doing
var lock := 0.0
var speed := Vector2.ZERO # sideways, ahead
var fly := 0.0 # 0 on the ground .. 1 in the air
var up := 0.0 # climbing -1..1
var bank := 0.0
var phase := 0.0
var t := 0.0
var beat := 0.0
var bite_t := -1.0
var bite_T := 0.3
var bite_way := 0
var roar_t := 0.0
var leap_t := 0.0
var rear := 0.0 # up on the hind legs
var _rear := 0.0
var spin := 0.0
var _trail: Array = [] # where a long body has been
var tip := Vector3.ZERO
var blade_len := 0.6
var b := {}
var armed := false
var dead := false
var guard := false
var air := Vector3.ZERO
var _hop := 0.0 # seconds left of a leap
var _hop_T := 1.0
var rig: Node3D # itself: what the show moves

static func make(n: String) -> Node3D:
	if info.is_empty(): info = bytes_to_var(FileAccess.get_file_as_bytes("res://assets/beasts/beasts.bin"))
	var r = load("res://scripts/body/pet.gd").new()
	r._build(n)
	return r

func _build(n: String) -> void:
	People._ready_info()
	name_ = n
	rig = self
	var h: Dictionary = info[n]
	q = h.beast
	kind = q.kind
	for i in h.bones.size():
		skel.add_bone(h.bones[i])
		ix[h.bones[i]] = i
		parent.append(int(q.parent[i]))
		at.append(Vector3(q.at[i][0], q.at[i][1], q.at[i][2]))
	for i in h.bones.size():
		if parent[i] >= 0: skel.set_bone_parent(i, parent[i])
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[parent[i]] if parent[i] >= 0 else Vector3.ZERO)))
	add_child(skel)
	_dress(n)

## Skin, cards of fur and eyes, each with a material of its own; all servants of a kind share them.
static var _coat := {}
func _dress(n: String) -> void:
	if not _coat.has(n):
		var fur := load("res://assets/beasts/fur.png")
		var c: Color = LIGHT[n][0]
		_coat[n] = [People._mat("pelt", {"skin": load("res://assets/beasts/%s.png" % n), "gloss": LIGHT[n][1], "burn": LIGHT[n][2]}), People._mat("tuft", {"locks": fur, "fire": Vector3(c.r, c.g, c.b)}), People._mat("gleam", {})]
	var x: MeshInstance3D = People._part("res://assets/beasts/%s.res" % n, _coat[n])
	var s := Skin.new()
	for i in at.size(): s.add_bind(i, Transform3D(Basis(), -at[i]))
	x.skin = s
	skel.add_child(x)
	x.skeleton = NodePath("..")
	x.custom_aabb = AABB(Vector3(-4, -1, -5), Vector3(8, 6, 12))
	set_meta("parts", [x])
	set_meta("arms", [])
	set_meta("size", Vector3.ONE)
	rest()
	solve(0.0)

## A lighter mesh for the one that only follows: the second or third step the importer made of it, about half the triangles.
static var _light := {}
static func light(n: String) -> Mesh:
	if not _light.has(n):
		var m: Mesh = load("res://assets/beasts/%s.res" % n)
		var o := ArrayMesh.new()
		var raw: Array = m.get("_surfaces")
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var whole: int = a[Mesh.ARRAY_INDEX].size()
			var wide: int = 4 if a[Mesh.ARRAY_VERTEX].size() > 65535 else 2
			var best := PackedInt32Array()
			for d in raw[i].get("lods", []): # how far, the corners, how far, the corners ...
				if not d is PackedByteArray: continue
				if d.size() / wide < whole * 0.42: break
				best.resize(d.size() / wide)
				for k in best.size(): best[k] = d.decode_u16(k * 2) if wide == 2 else d.decode_u32(k * 4)
				if best.size() < whole * 0.56: break
			if not best.is_empty(): a[Mesh.ARRAY_INDEX] = best
			o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_light[n] = o
	return _light[n]

func rest() -> void:
	turn_.resize(at.size())
	shift.resize(at.size())
	for i in at.size():
		turn_[i] = Basis()
		shift[i] = Vector3.ZERO
func tw(n: String, x: float, y := 0.0, z := 0.0) -> void:
	if ix.has(n): turn_[ix[n]] = turn_[ix[n]] * Basis.from_euler(Vector3(x, y, z))
func mv(n: String, d: Vector3) -> void:
	if ix.has(n): shift[ix[n]] += d

# ---------------------------------------------------------------- what the show asks for
func arm(_on: bool, _now := false) -> void: pass
func act(clip: String, secs: float, _speed := 1.0, _start := 0.0, _flow := 15.0, _cancel := 0.0) -> void:
	if clip.contains("Jump") or clip.contains("Roll"): leap_t = secs
	else: cast(secs)
func cut(_move: String, T: float, tail := 0.34, _flow := 16.0) -> void:
	bite_t = 0.0
	bite_T = maxf(T, 0.08)
	bite_way = (bite_way + 1) % 2
	lock = T + tail
func cast(secs := 0.6, _speed := 1.25) -> void:
	rear = 1.0
	roar_t = maxf(roar_t, secs)
	lock = secs
func twirl(turns: float, _secs: float) -> void: spin = TAU * turns
func hop(secs: float, high := 1.5) -> void:
	leap_t = secs
	_hop = secs
	_hop_T = secs
	_high = high
var _high := 1.5
func brace(_on: bool) -> void: pass
func ride(_on: bool, _how := {}) -> void: pass
func roar(secs: float) -> void: cast(secs)
func die() -> void: pass
func rise() -> void: pass
func advance(_dt: float) -> void: pass
## The point on which somebody sits, and how the back lies, in the space of the beast.
func seat() -> Transform3D:
	var r: int = ix[q.get("ride", "body")]
	return Transform3D(Basis(), skel.position) * g[r] * Transform3D(Basis(), Vector3(q.saddle[0], q.saddle[1], q.saddle[2]) - at[r])

# ---------------------------------------------------------------- moving
func tick(dt: float, v: Vector2, yaw: float) -> void:
	lock -= dt
	t += dt
	speed = speed.lerp(v, 1.0 - exp(-dt * 8.0))
	spin = move_toward(spin, 0.0, dt * 14.0)
	rotation.y = yaw + spin
	leap_t = maxf(0.0, leap_t - dt)
	_hop = maxf(0.0, _hop - dt)
	skel.position.y = sin(PI * _hop / _hop_T) * _high * (1.0 - fly)
	roar_t = maxf(0.0, roar_t - dt)
	if roar_t <= 0.0: rear = 0.0
	_rear = lerpf(_rear, rear, 1.0 - exp(-dt * 11.0))
	rest()
	var w := 0.0
	var go := 0.0
	if bite_t >= 0.0:
		bite_t += dt
		w = smoothstep(0.0, bite_T * 0.7, bite_t) * (1.0 - smoothstep(bite_T * 0.8, bite_T, bite_t))
		go = smoothstep(bite_T * 0.75, bite_T, bite_t) * (1.0 - smoothstep(bite_T, bite_T + 0.32, bite_t))
		if bite_t > bite_T + 0.34: bite_t = -1.0
	var fast := clampf(speed.length() / 9.0, 0.0, 1.35)
	beat = fposmod(beat + dt * (lerpf(1.1, 1.7, fast) + 0.9 * maxf(up, 0.0) - 0.75 * float(up < -0.2)) * fly + dt * 0.25 * (1.0 - fly), 1.0)
	match kind:
		"snake": _swim(dt, fast, w, go)
		"bird": _bird(dt, fast, w, go)
		_: _legs(dt, fast, w, go)
	if q.has("wings"): _wings(fast, go)
	if ix.has("jaw"): tw("jaw", -(0.42 * w + 0.10 * (0.5 + 0.5 * sin(t * 1.3)) + 0.45 * _rear * (0.8 + 0.2 * sin(t * 31.0)) + (0.12 if up < -0.3 else 0.0)))
	solve(dt)
	var hd: Transform3D = g[ix.head]
	if is_inside_tree(): tip = global_transform * (hd * Vector3(q.tip[0], q.tip[1], q.tip[2]))

func _legs(dt: float, fast: float, w: float, go: float) -> void:
	var run := smoothstep(0.35, 0.75, fast)
	var move := smoothstep(0.02, 0.12, fast)
	var long := lerpf(0.55, 1.9, clampf(fast, 0.0, 1.0)) # metres of ground one foot covers
	var stay := lerpf(0.62, 0.34, run) # part of a stride a foot is on the ground
	phase = fposmod(phase + dt * maxf(speed.length(), 5.0 * fly * 1.2) * stay / long, 1.0)
	var br := sin(t * 1.9)
	var u := phase * TAU
	var horse := kind == "horse"
	# the trunk: rises and pitches in a gallop, folds and stretches
	var pit := 0.10 * sin(u - 0.6) * run * (1.0 - 0.45 * fly)
	mv("body", Vector3(0, 0.012 * br + (0.09 * sin(u + 0.9) * run + 0.018 * sin(u * 2.0) * (1.0 - run)) * move * (1.0 - 0.6 * fly) - 0.05 * run - 0.10 * w + 0.12 * _rear, 0.10 * w - 0.30 * go + 0.12 * _rear))
	tw("body", pit + 0.42 * _rear + 0.10 * w - 0.10 * go + 0.10 * up * fly, 0, 0)
	tw("hip", 0.15 * sin(u + 0.3) * run, 0.05 * sin(u) * move * (1.0 - run))
	tw("chest", -0.10 * sin(u + 0.3) * run + 0.10 * _rear, -0.05 * sin(u) * move * (1.0 - run))
	# neck and head keep their eyes ahead
	var nod := (-0.12 if horse else -0.18) * run + 0.05 * sin(u * 2.0) * move * (1.0 - run) + 0.02 * br - pit * 0.8
	var look := 0.16 * sin(t * 0.55) * (1.0 - move)
	tw("n1", nod * 0.8 - 0.30 * w + 0.50 * go * float(not horse) + 0.10 * _rear, look * 0.4)
	tw("n2", nod * 0.5 - 0.20 * w + 0.12 * go - 0.14 * _rear, look * 0.4)
	tw("n3", nod * 0.2 - 0.18 * _rear, look * 0.3)
	tw("head", -nod * 1.1 + 0.18 * w - 0.35 * go - 0.12 * _rear + (0.10 * sin(t * 24.0) * 0.25 if roar_t > 0.0 else 0.0), look * 0.5, 0.18 * go * (1.0 if bite_way == 0 else -1.0))
	for i in 5:
		var k := i + 1.0
		tw("t%d" % (i + 1), (0.05 * sin(t * 2.0 - k * 0.7) * (1.0 - run) - (0.10 if i < 2 else 0.02) * run * 0.25 + 0.055 * sin(u - k * 0.8) * run) + 0.10 * _rear, 0.13 * sin(t * 1.7 - k * 0.8) * (1.0 - 0.6 * run) - bank * 0.10)
	# feet
	_feet.clear()
	for i in q.feet.size():
		var L: Array = q.feet[i]
		var n: String = L[0]
		var front := n[0] == "f"
		var right := n[1] == "r"
		var off: float = lerpf([0.0, 0.5, 0.75, 0.25][i], [0.0, 0.12, 0.52, 0.66][i], run) # a walk of four beats becomes a gallop
		var c := fposmod(phase + off, 1.0)
		var home := Vector3(L[1][0], L[1][1], L[1][2])
		var p := home
		var ahead := Vector3(speed.x, 0, -speed.y).normalized() if speed.length() > 0.2 else Vector3.FORWARD
		var tilt := 0.0
		if c < stay:
			p += ahead * long * move * (0.5 - c / stay)
			tilt = 0.35 * move * (c / stay)
		else:
			var s := (c - stay) / (1.0 - stay)
			p += ahead * long * move * (smoothstep(0.0, 1.0, s) - 0.5) + Vector3(0, sin(s * PI) * lerpf(0.13, 0.36, run) * move, 0)
			tilt = lerpf(0.35, -0.25, s) * move + (0.9 if horse else 0.7) * sin(s * PI) * move
		if fly > 0.0: # treads the clouds, or lets the legs trail behind the wings
			var d := p + Vector3(0, 0.10, 0)
			if q.has("wings"):
				d = home + (Vector3(0, 0.44, 0.10 + 0.05 * sin(t * 2.0 + i)) if front else Vector3(0, 0.34, 0.50 + 0.06 * sin(t * 1.7 + i)))
				tilt = lerpf(tilt, 1.0 if front else 0.75, fly)
			p = p.lerp(d, fly)
		if _rear > 0.01 and front:
			p = p.lerp(home + Vector3(0, 0.80 + 0.16 * sin(t * 13.0 + i * PI), -0.42), _rear)
			tilt = lerpf(tilt, 0.9, _rear)
		if go + w > 0.01 and front and right == (bite_way == 0) and not horse: # a paw goes with the bite
			p += Vector3(0, 0.45 * w + 0.35 * go, 0.05 * w - 0.62 * go)
		if horse and front: p += Vector3(0, 0.7 * w + 0.25 * go, -0.15 * w - 0.5 * go)
		if leap_t > 0.0: p = p.lerp(home + Vector3(0, 0.42, -0.30 if front else 0.45), 0.8)
		_feet.append([n, p, tilt, front])
var _feet := []

func _bird(dt: float, fast: float, w: float, go: float) -> void:
	var k := smoothstep(0.02, 0.15, fast)
	phase = fposmod(phase + dt * speed.length() * 0.5 / 0.85, 1.0)
	var u := phase * TAU
	var br := sin(t * 1.8)
	var flap := sin(beat * TAU)
	mv("body", Vector3(0, 0.012 * br + 0.05 * absf(sin(u)) * k * (1.0 - fly) - 0.10 * flap * fly + 0.10 * _rear - 0.10 * w, 0.12 * w - 0.35 * go))
	tw("body", (-0.10 - 0.22 * up) * -fly * 0.6 + 0.30 * _rear - 0.16 * k * (1.0 - fly) + 0.12 * w - 0.25 * go, 0, 0.05 * sin(u) * k * (1.0 - fly))
	tw("n1", -0.35 * fly * fast + 0.03 * br - 0.35 * w + 0.45 * go + 0.10 * sin(u * 2.0) * k * (1.0 - fly), 0.12 * sin(t * 0.6))
	tw("n2", -0.30 * fly * fast + 0.03 * sin(t * 1.8 - 0.5), 0.12 * sin(t * 0.6 - 0.4))
	tw("head", 0.52 * fly * fast + 0.2 * w - 0.35 * go, 0.16 * sin(t * 0.6 - 0.8) * (1.0 - k))
	for i in 5:
		var sg: float = [0.0, 1.0, -1.0, 1.0, -1.0][i]
		for j in 3: tw("q%d%d" % [i, j], (0.10 if j == 0 else 0.04) * (1.0 - fly) * -1.0 + 0.10 * sin(t * 2.6 - j * 0.9 + i * 0.4) * (0.4 + 0.6 * fast) - 0.10 * _rear, sg * (0.03 + 0.05 * _rear) + 0.06 * sin(t * 1.5 - j * 0.8 + i) - bank * 0.12)
	_feet.clear()
	for i in q.feet.size():
		var L: Array = q.feet[i]
		var home := Vector3(L[1][0], L[1][1], L[1][2])
		var c := fposmod(phase + 0.5 * i, 1.0)
		var p := home
		var tilt := 0.0
		if c < 0.55: p += Vector3(0, 0, -0.85 * k * (0.5 - c / 0.55))
		else:
			var s := (c - 0.55) / 0.45
			p += Vector3(0, sin(s * PI) * 0.26 * k, -0.85 * k * (s - 0.5))
			tilt = sin(s * PI) * k
		p = p.lerp(home + Vector3(0, 0.42, 0.62), fly)
		tilt = lerpf(tilt, 1.3, fly)
		if go + w > 0.01: p = p.lerp(home + Vector3(0, 0.55, -0.70), maxf(w, go) * float(i == bite_way))
		_feet.append(["h" + ("r" if i == 0 else "l"), p, tilt, false])

func _wings(fast: float, go: float) -> void:
	var bat: bool = q.wings == "bat"
	var open := maxf(fly, maxf(_rear, 0.75 * go))
	var a := beat * TAU
	var glide := smoothstep(0.75, 1.1, fast) * smoothstep(-0.1, -0.35, up) # held still while it dives
	var amp := (0.62 - 0.12 * fast + 0.22 * maxf(up, 0.0)) * (1.0 - glide) * fly + 0.12 * _rear * (1.0 - fly)
	for k in ["r", "l"]:
		var sg := 1.0 if k == "r" else -1.0
		# folded: turned back along the flank and tucked together
		var f1 := Basis(Vector3.UP, -sg * 1.18) * Basis(Vector3.RIGHT, 0.0) * Basis(Vector3.BACK, sg * 0.30)
		var f2 := Basis(Vector3.UP, sg * 2.05) if not bat else Basis(Vector3.UP, sg * 0.5) * Basis(Vector3.BACK, sg * 0.4)
		var f3 := Basis(Vector3.UP, -sg * 2.35) if not bat else Basis(Vector3.UP, -sg * 1.55)
		var up1 := 0.16 + amp * sin(a) + 0.35 * _rear * (1.0 - fly) + 0.10 * glide
		var o1 := Basis(Vector3.BACK, sg * up1) * Basis(Vector3.UP, -sg * (0.10 * fast * fly + 0.10 * sin(a - 0.6) * fly))
		var o2 := Basis(Vector3.BACK, sg * (amp * 0.75 * sin(a - 0.85) - 0.06)) * Basis(Vector3.RIGHT, 0.14 * sin(a - 0.4) * fly)
		var o3 := Basis(Vector3.BACK, sg * (amp * 0.85 * sin(a - 1.6) - 0.04)) * Basis(Vector3.RIGHT, 0.20 * sin(a - 1.2) * fly)
		var u := smoothstep(0.0, 1.0, open)
		var i1: int = ix["w%s1" % k]
		turn_[i1] = Basis(Quaternion(f1).slerp(Quaternion(o1), u))
		turn_[ix["w%s2" % k]] = Basis(Quaternion(f2).slerp(Quaternion(o2), u))
		turn_[ix["w%s3" % k]] = Basis(Quaternion(f3).slerp(Quaternion(o3), u))

## The long one: every joint goes where the head went before.
func _swim(dt: float, fast: float, w: float, go: float) -> void:
	phase = fposmod(phase + dt * (0.28 + 0.75 * fast), 1.0)
	var n := int(q.chain)
	var sit := float(str(q.ride).trim_prefix("s"))
	var hover := 0.24 * sin(t * 1.1) + 0.55 * fly * 0.0
	var pts := PackedVector3Array()
	for i in n + 1:
		var s := float(i) / n
		var z := at[ix.s0].z + 0.33 * i
		var amp := smoothstep(0.02, 0.45, s) * lerpf(0.52, 0.40, clampf(fast, 0.0, 1.0))
		var hold := 1.0 - 0.85 * exp(-pow((i - sit) / 1.6, 2.0)) # the place of the rider stays calm
		var a := (s * 1.55 - phase) * TAU
		var p := Vector3(sin(a) * amp * hold, at[ix.s0].y + 0.10 * hover + cos(a * 1.0 + 0.7) * amp * 0.55 * hold, z)
		if i < 3: p += Vector3(0.05 * sin(t * 0.9), 0.30 * (3 - i) / 3.0 * (1.0 + 0.9 * _rear) - 0.22 * w * (3 - i) / 3.0, (0.30 * w - 0.75 * go) * (3 - i) / 3.0)
		var beh := maxf(0.0, i - 4.0) * 16.0 / n
		p.x += bank * 0.055 * beh * beh * 0.35 # the tail swings out in a curve
		p.y -= up * fly * 0.035 * beh * 2.0
		if fly < 1.0: p.y = maxf(p.y, 0.32 + 0.0 * s)
		pts.append(p)
	for i in n:
		var d := (pts[i + 1] - pts[i]).normalized()
		var x := Vector3.UP.cross(d).normalized()
		var j: int = ix["s%d" % i]
		turn_[j] = Basis(x, d.cross(x), d)
		shift[j] = pts[i] - at[j]
	tw("head", -0.10 - 0.30 * w + 0.15 * go + 0.25 * _rear, 0.10 * sin(t * 0.9), 0.10 * sin(t * 0.7) - bank * 0.3)
	for j in 2:
		for k in ["r", "l"]: tw("l%d%s" % [j, k], 0.45 + 0.35 * sin(t * 2.2 + j * 2.0 + (0.0 if k == "r" else 1.4)) * (0.5 + fast) + 0.6 * fly * fast - (1.1 * go if j == 0 else 0.0), 0, 0)
	_feet.clear()

func solve(_dt: float) -> void:
	g.resize(at.size())
	for i in at.size():
		var p := parent[i]
		var l := Transform3D(turn_[i], at[i] - (at[p] if p >= 0 else Vector3.ZERO) + shift[i])
		g[i] = g[p] * l if p >= 0 else l
	for f in _feet: _leg(f[0], f[1], f[2], f[3])
	for i in at.size():
		var p := parent[i]
		var l: Transform3D = g[p].affine_inverse() * g[i] if p >= 0 else g[i]
		skel.set_bone_pose_position(i, l.origin)
		skel.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())

## A leg of three bones: the foot stands where it is told, its bone leans by "tilt", the two above bend to reach it.
func _leg(n: String, foot: Vector3, tilt: float, front: bool) -> void:
	var a: int = ix[n + "a"]
	var k: int = ix[n + "b"]
	var c: int = ix[n + "c"]
	var home := Vector3.ZERO
	for L in q.feet: if L[0] == n: home = Vector3(L[1][0], L[1][1], L[1][2])
	var cr := at[c] - home # from the foot up
	var hock := foot + Basis(Vector3.RIGHT, -tilt * (0.75 if front else 0.65)) * cr * 1.0
	if front: hock = foot + Basis(Vector3.RIGHT, -tilt * 0.9) * cr
	var h: Vector3 = g[a].origin
	var l1 := at[a].distance_to(at[k])
	var l2 := at[k].distance_to(at[c])
	var d := hock - h
	var dl := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	var dn := d.normalized()
	hock = h + dn * dl
	var x := (l1 * l1 - l2 * l2 + dl * dl) / (2.0 * dl)
	var out: Vector3 = g[parent[a]].basis * (at[k] - at[a].lerp(at[c], 0.5))
	out = (out - dn * out.dot(dn)).normalized()
	var kn := h + dn * x + out * sqrt(maxf(l1 * l1 - x * x, 0.0))
	g[a] = Transform3D(Basis(Quaternion((at[k] - at[a]).normalized(), (kn - h).normalized())), h)
	g[k] = Transform3D(Basis(Quaternion((at[c] - at[k]).normalized(), (hock - kn).normalized())), kn)
	g[c] = Transform3D(Basis(Quaternion((home - at[c]).normalized(), (foot - hock).normalized())), hock)
