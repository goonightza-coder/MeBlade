extends RefCounted
## The arms that fly by themselves. At rest they hang round whoever carries them, each kind in a figure of its own; for a skill they set out as a swarm.
## A swarm is one MultiMesh, so it costs one draw. To add a kind: its meshes w_<kind> and k_<kind> (tools/art/wuxia), a figure in rest(), its colours in OF, what it does in cast() and hit().
const Flock = preload("res://scripts/fx/flock.gd")
const REST := Flock.REST
const DIPPER := Flock.DIPPER
const JADE := [Color(0.62, 1.0, 0.74), Color(0.02, 0.62, 0.32)]
const STAR := [Color(0.72, 0.82, 1.0), Color(0.08, 0.14, 1.0)]
const SONG := [Color(1.0, 0.86, 0.62), Color(0.95, 0.22, 0.55)]
const INK := [Color(0.80, 0.56, 1.0), Color(0.26, 0.02, 0.80)]
const BLOOD := [Color(1.0, 0.42, 0.34), Color(0.80, 0.0, 0.04)]
const FROST := [Color(0.82, 0.97, 1.0), Color(0.08, 0.46, 1.0)]
const PLUM := [Color(1.0, 0.72, 0.78), Color(0.92, 0.04, 0.20)]
const PHOEN := [Color(1.0, 0.72, 0.26), Color(1.0, 0.16, 0.0)]
const PEA := [Color(0.62, 1.0, 0.88), Color(0.0, 0.55, 0.52)]
const SUN := [Color(1.0, 0.84, 0.38), Color(1.0, 0.34, 0.02)]
const MOON := [Color(0.86, 0.92, 1.0), Color(0.22, 0.38, 1.0)]
const STORM := [Color(1.0, 0.92, 0.50), Color(0.52, 0.16, 1.0)]
const BELL := [Color(1.0, 0.82, 0.40), Color(0.95, 0.44, 0.02)]
const WASH := [Color(1.0, 0.84, 0.54), Color(0.015, 0.012, 0.035)] # black ink with a rim of gold, or it is lost at night
const SEAL := [Color(1.0, 0.46, 0.32), Color(0.85, 0.03, 0.03)]
const OF := {"w_jade1": JADE, "w_jade2": JADE, "w_star1": STAR, "w_star2": STAR, "w_qin1": SONG, "w_qin2": SONG, "w_ink1": INK, "w_ink2": INK, "w_sickle1": BLOOD, "w_sickle2": BLOOD, "w_ice1": FROST, "w_ice2": FROST, "w_umb1": PLUM, "w_umb2": PLUM,
	"w_flame1": PHOEN, "w_flame2": PHOEN, "w_fan1": PEA, "w_fan2": PEA, "w_sun1": SUN, "w_sun2": SUN, "w_ring1": MOON, "w_ring2": MOON, "w_storm1": STORM, "w_storm2": STORM, "w_bell1": BELL, "w_bell2": BELL, "w_brush1": WASH, "w_brush2": WASH}
const AURA := {"cloud": JADE, "fiend": BLOOD, "lily": FROST, "phoen": PHOEN, "shade": MOON, "roam": BELL}
const POINTS := {"cloud": 7.0, "fiend": 5.0, "lily": 8.0, "phoen": 9.0, "shade": 4.0, "roam": 6.0}
const UP := Vector3(0, 1.1, 0)
var fx # the effects node
static func form(k: String) -> Mesh: return Flock.form(k)
static func herd(k: String, n: int, power := 1.5) -> MultiMeshInstance3D: return Flock.herd(k, n, power)
static func aim(d: Vector3, f: Vector3) -> Basis: return Flock.aim(d, f)
static func put(p: Vector3, d: Vector3, f: Vector3, s: float) -> Transform3D: return Flock.put(p, d, f, s)
var acts := [] # {n, t, dur, wait, f}
var flocks := {} # whose -> Flock
## Called every frame for everybody on the field.
func keep(h, r: Node3D) -> void:
	var kind: String = r.get_meta("swarm", "") if not r.has_meta("blade") else "" # a nano machine is out instead
	var q: Flock = flocks.get(h.id)
	if q and (q.kind != kind or not is_instance_valid(q.n)):
		q.free_()
		flocks.erase(h.id)
		q = null
	if kind == "": return
	if q == null:
		var full: int = REST[kind][0]
		q = Flock.new(kind, fx, full if not fx.lite or full < 5 else (full + 1) / 2)
		flocks[h.id] = q
	q.seen = 2
	q.n.set_meta("on", [r, h])
func _rests(dt: float) -> void:
	for id in flocks.keys():
		var q: Flock = flocks[id]
		q.seen -= 1
		var on: Array = q.n.get_meta("on", [null, null]) if is_instance_valid(q.n) else [null, null]
		if q.seen < 0 or not is_instance_valid(on[0]):
			q.free_()
			flocks.erase(id)
			continue
		var r: Node3D = on[0]
		var h = on[1]
		var f := -r.global_basis.z
		q.tick(dt, r.global_position, atan2(-f.x, -f.z), r.global_basis.y.length(), r.is_visible_in_tree() and h.alive() and h.god_t <= 0.0 and not h.body.riding and not h.has("hide"))

# ---------------------------------------------------------------- a swarm on its way
## f(i, t) gives the place of the i-th, t seconds after it set out.
func act(k: String, n: int, dur: float, f: Callable, power := 1.9, wait := 0.0, tail := 0.5) -> Dictionary:
	if fx.lite: n = maxi(1, int(n * 0.6)) if n > 8 else n
	var m := herd(k, n, power)
	m.visible = false
	fx.add_child(m)
	var e := {"n": m, "glow": Flock.halo(k, m, 1.0, tail), "t": 0.0, "dur": dur, "wait": wait, "f": f}
	acts.append(e)
	return e
func tick(dt: float) -> void:
	_rests(dt)
	var i := acts.size() - 1
	while i >= 0:
		var e: Dictionary = acts[i]
		i -= 1
		if e.wait > 0.0:
			e.wait -= dt
			continue
		e.t += dt
		if e.t >= e.dur:
			e.n.queue_free()
			acts.remove_at(i + 1)
			continue
		e.n.visible = true
		var m: MultiMesh = e.n.multimesh
		var g: MultiMesh = e.glow.multimesh if e.get("glow") else null
		for j in m.instance_count:
			var x: Transform3D = e.f.call(j, e.t)
			m.set_instance_transform(j, x)
			if g: g.set_instance_transform(j, x)
func clear() -> void:
	for e in acts: e.n.queue_free()
	acts.clear()
	for id in flocks: flocks[id].free_()
	flocks.clear()

const GONE := Transform3D(Basis(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001)), Vector3(0, -50, 0))
## They run along a way p(i, t), heads first.
func school(k: String, n: int, s: float, dur: float, p: Callable, power := 1.9, wait := 0.0) -> void:
	act(k, n, dur, func(i: int, t: float) -> Transform3D:
		var a: Vector3 = p.call(i, t)
		var d: Vector3 = p.call(i, t + 0.03) - a
		if d.length() < 0.0005: d = Vector3.UP
		return put(a, d, Vector3(0.2, 1, 0.1), s * smoothstep(0.0, 0.10, t) * smoothstep(dur, dur - 0.18, t)), power, wait, 2.2)
## They fall from the sky one after the other and stay in the ground for a while.
func rain(k: String, at: Vector3, r: float, n: int, s: float, every: float, dur: float, slant := 0.0, wait := 0.0) -> void:
	var spots := []
	for i in n:
		var a := randf() * TAU
		spots.append([at + Vector3(sin(a), 0, cos(a)) * r * sqrt((i + 0.6) / n), Vector3(randf_range(-0.14, 0.14) + slant, -1, randf_range(-0.14, 0.14))])
	act(k, n, dur, func(i: int, t: float) -> Transform3D:
		var u: float = t - i * every
		if u < 0.0: return GONE
		var d: Vector3 = spots[i][1].normalized()
		var tip: float = form(k).get_aabb().end.y * s
		var p: Vector3 = spots[i][0] - d * tip * 0.72 - d * maxf(0.0, 0.16 - u) * 42.0
		return put(p, d, Vector3(sin(i * 1.7), 0, cos(i * 1.7)), s * smoothstep(dur, dur - 0.22, t)), 1.9, wait, 1.6)
static func ahead(yaw: float) -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))

# ---------------------------------------------------------------- when the key is pressed
func cast(id: String, r: Node3D, yaw: float, at: Vector3) -> bool:
	if not OF.has(id): return false
	var c: Array = OF[id]
	var o := r.global_position
	var f := ahead(yaw)
	var side := Vector3(-f.z, 0, f.x)
	for q in flocks.values(): # the arms leave their rest
		if is_instance_valid(q.n) and q.n.get_meta("on", [null])[0] == r: q.away = {"w_jade2": 2.0, "w_ring2": 1.9, "w_umb1": 1.5, "w_bell1": 2.8, "w_sickle2": 1.4}.get(id, 1.3)
	var hand: Vector3 = fx.ahead(r, 0.5, 1.4)
	fx.dim(0.5, 0.7)
	match id:
		"w_jade1":
			fx.more.glyphs(o, 2.2, c, 1.0, 2)
			for i in 3: fx.more.whirl(o + Vector3(0, 0.5 + 0.5 * i, 0), 1.0, 1.5, c, 0.55, 10.0, 4.6, Vector3(0.1, 0, 0.1 * i))
			school("jade", 36, 0.95, 1.85, func(i: int, t: float) -> Vector3:
				var ph := i * 2.399
				var a := ph + t * 9.0
				var near := o + Vector3(sin(a) * 1.25, 0.5 + 1.6 * fposmod(i * 0.618, 1.0), cos(a) * 1.25)
				var w := 5.2 + 1.6 * fposmod(i * 0.381, 1.0)
				var far := at + Vector3(sin(t * w + ph) * (1.4 + 1.3 * fposmod(i * 0.27, 1.0)), 1.15 + 0.85 * sin(t * w * 0.8 + ph * 1.3), cos(t * w * 1.25 + ph * 0.7) * 2.1)
				var u := smoothstep(0.22 + 0.006 * i, 0.50 + 0.006 * i, t)
				return near.lerp(far, u) + Vector3(0, sin(u * PI) * 1.1, 0) + Vector3(0, 9.0, 0) * pow(maxf(0.0, t - 1.45), 2.0))
		"w_jade2":
			fx.sigil(o, 3.6, c, 2.2, 8.0)
			act("jade", 26, 2.3, func(i: int, t: float) -> Transform3D:
				var p: Vector3 = r.global_position if is_instance_valid(r) else o
				var low := i % 2
				var a := TAU * i / 26.0 + t * (4.4 if low == 0 else -3.4)
				var R := lerpf(0.4, 2.5 if low == 0 else 1.7, smoothstep(0.0, 0.30, t)) + 0.9 * smoothstep(1.9, 2.3, t)
				var d := Vector3(sin(a), 0, cos(a))
				return put(p + d * R + Vector3(0, 0.75 + 0.75 * low, 0), (d + Vector3(0, 0.12, 0)) if low == 0 else Vector3(cos(a), 0.9, -sin(a)), Vector3.UP if low == 0 else d, 1.05 * smoothstep(0.0, 0.2, t) * smoothstep(2.3, 2.0, t)))
		"w_star1":
			fx.more.glyphs(at, 4.4, c, 2.2)
			fx.sigil(at + Vector3(0, 7.2, 0), 4.2, c, 2.0, 7.0)
			for i in 6: fx.bolt(at + side * DIPPER[i].x * 4.0 + Vector3(0, 7.0 + DIPPER[i].y * 2.0, 0), at + side * DIPPER[i + 1].x * 4.0 + Vector3(0, 7.0 + DIPPER[i + 1].y * 2.0, 0), 0.16, c, 0.8, 0.05 * i)
			act("star", 7, 2.4, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 7.0 + 0.4
				var to := at + Vector3(sin(a), 0, cos(a)) * (2.5 if i > 0 else 0.0)
				var from: Vector3 = at + side * DIPPER[i].x * 4.0 + Vector3(0, 6.4 + DIPPER[i].y * 2.0, 0)
				var u := clampf((t - 0.33 - 0.15 * i) / 0.14, 0.0, 1.0)
				return put(from.lerp(to + Vector3(0, 2.5, 0), u * u), Vector3(0.05 * sin(i), -1, 0.05 * cos(i)), side.cross(Vector3.UP), 1.75 * smoothstep(0.0, 0.22, t) * smoothstep(2.4, 2.15, t)))
		"w_star2":
			fx.more.glyphs(at, 5.0, c, 2.2)
			act("star", 7, 2.3, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 7.0
				var u := smoothstep(0.0, 0.32, t)
				var d := Vector3(sin(a), 0, cos(a))
				return put(at + d * (6.5 - 2.6 * u) + Vector3(0, lerpf(5.5, 2.1, u), 0), (-d * 0.24 + Vector3(0, -1, 0)), d, 1.45 * u * smoothstep(2.3, 2.05, t)))
			fx.later(0.34, func():
				for i in 7:
					var a := TAU * i / 7.0
					var b := TAU * (i + 3) / 7.0
					fx.bolt(at + Vector3(sin(a), 0, cos(a)) * 3.9 + UP * 1.4, at + Vector3(sin(b), 0, cos(b)) * 3.9 + UP * 1.4, 0.22, c, 1.5))
		"w_qin1", "w_qin2":
			fx.sigil(o, 2.4, c, 1.2, 7.0)
			var dur := 1.5 if id == "w_qin1" else 2.0
			act("qin", 1, dur, func(_i: int, t: float) -> Transform3D:
				var p: Vector3 = r.global_position if is_instance_valid(r) else o
				var u := smoothstep(0.0, 0.18, t)
				return put(p - f * 0.2 + Vector3(0, 1.2 + 1.7 * u + 0.03 * sin(t * 9.0), 0), side + Vector3(0, 0.12, 0), -f + Vector3(0, 0.75, 0), 2.9 * u * smoothstep(dur, dur - 0.25, t)), 2.4)
			for i in 7:
				var w := side * (-1.5 + 0.5 * i)
				fx.streak(o + w - f * 0.3 + Vector3(0, 2.3, 0), o + w * 1.7 + f * 1.4 + Vector3(0, 2.9 + 0.2 * (i % 2), 0), 0.12, c, 0.45, 0.06 * i)
		"w_ink1":
			fx.more.glyphs(o, 2.8, c, 1.1)
			fx.smoke(o, "ring", 14, 2.4, 1.2, Color(0.16, 0.10, 0.26), 1.2)
			var L := 13.0
			var n := 104
			act("ink", n, 1.75, func(i: int, t: float) -> Transform3D:
				var way := func(x: float) -> Vector3: return o + f * x + side * sin(x * 0.75 + 0.6) * 1.35 * smoothstep(-2.0, 3.0, x) + Vector3(0, 1.95 + 0.80 * sin(x * 0.62) - 1.4 * smoothstep(1.0, -3.0, x), 0)
				var x: float = -3.0 + (L + 9.0) * smoothstep(-0.25, 1.0, t / 1.6)
				if i < 9: # the head: jaws, brow and horns
					var h: Vector3 = way.call(x)
					var d: Vector3 = (way.call(x + 0.3) - h).normalized()
					var q: Vector3 = side * [0.0, 0.24, -0.24, 0.16, -0.16, 0.30, -0.30, 0.18, -0.18][i] + Vector3(0, [0.34, 0.24, 0.24, -0.24, -0.24, 0.42, 0.42, 0.10, 0.10][i], 0)
					var way2: Vector3 = [d, d, d, d + Vector3(0, -0.35, 0), d + Vector3(0, -0.35, 0), -d + Vector3(0, 0.7, 0) + side * 0.3, -d + Vector3(0, 0.7, 0) - side * 0.3, -d + side * 0.8, -d - side * 0.8][i]
					return put(h + q, way2, Vector3.UP if i < 5 else d, (1.05 if i < 5 else 0.85) * smoothstep(1.75, 1.55, t))
				var j := i - 9
				var v := float(j / 5) / ((n - 9) / 5.0)
				var y: float = x - 0.35 - v * 7.4
				if y < -3.4: return GONE
				var p: Vector3 = way.call(y)
				var d: Vector3 = (way.call(y + 0.2) - p).normalized()
				var a := TAU * (j % 5) / 5.0 + 0.6 * (j / 5)
				var u := d.cross(Vector3.UP).normalized()
				var w := u * cos(a) + u.cross(d) * sin(a)
				return put(p + w * (0.40 - 0.30 * v), -d + w * 0.42, w, (0.92 - 0.52 * v) * smoothstep(1.75, 1.5, t)), 2.6, 0.0, 0.05)
		"w_ink2":
			fx.sigil(o, 2.4, c, 1.0, 5.0)
			school("ink", 40, 0.50, 0.75, func(i: int, t: float) -> Vector3:
				var a := t * 11.0 - i * 0.24
				return o + Vector3(sin(a) * (1.0 + 0.012 * i), 2.7 - 0.055 * i + t * 0.8, cos(a) * (1.0 + 0.012 * i)), 2.3)
		"w_sickle1": _chains(r, o, yaw, c)
		"w_sickle2":
			fx.sigil(o, 2.8, c, 1.5, 6.0)
			act("sickle", 8, 1.55, func(i: int, t: float) -> Transform3D:
				var p: Vector3 = r.global_position if is_instance_valid(r) else o
				var a := TAU * i / 8.0 + t * 11.0
				var d := Vector3(sin(a), 0, cos(a))
				return put(p + d * (0.8 + 1.5 * smoothstep(0.0, 0.3, t)) + Vector3(0, 0.75 + 0.5 * (i % 2), 0), d, Vector3.UP, 1.5 * smoothstep(0.0, 0.15, t) * smoothstep(1.55, 1.35, t)))
			for i in 4: fx.more.whirl(o + Vector3(0, 0.6 + 0.4 * i, 0), 2.7 - 0.2 * i, 3.4 - 0.2 * i, [c[0].lerp(c[1], 0.5), c[1]], 1.4, 12.0 - i, 2.6, Vector3(0.10 * i - 0.12, 0, 0.10 - 0.06 * i))
		"w_ice1":
			fx.more.glyphs(at, 4.4, c, 1.9)
			fx.smoke(at, "ring", 14, 3.4, 1.1, Color(0.66, 0.82, 0.96), 1.4)
			act("ice", 42, 2.0, func(i: int, t: float) -> Transform3D:
				var l := 0 if i < 9 else (1 if i < 23 else 2) # three rings of petals, one after the other
				var n: int = [9, 14, 19][l]
				var j: int = i - [0, 9, 23][l]
				var u := smoothstep(0.24 + 0.32 * l, 0.62 + 0.32 * l, t)
				var a := TAU * (j + 0.5 * l) / n
				var b: float = lerpf(0.08, [0.45, 0.88, 1.24][l], u) + 0.25 * smoothstep(1.4, 1.9, t)
				var d := Vector3(sin(a) * sin(b), cos(b), cos(a) * sin(b))
				return put(at + Vector3(sin(a), 0, cos(a)) * (0.25 + 0.34 * l) * u + Vector3(0, 0.05, 0), d, -Vector3(sin(a) * cos(b), -sin(b), cos(a) * cos(b)), (2.1 + 0.55 * l) * u * smoothstep(1.62, 1.45, t)), 2.2, 0.0, 0.05)
		"w_ice2":
			fx.sigil(o, 2.2, c, 0.9, 8.0)
			act("ice", 8, 0.42, func(i: int, t: float) -> Transform3D:
				var a := lerpf(-1.3, 1.3, i / 7.0)
				var d := side * sin(a) + Vector3(0, cos(a), 0)
				return put(o - f * 0.3 + UP + d * (0.5 + 0.7 * smoothstep(0.0, 0.25, t)), d, f, 0.8 * smoothstep(0.0, 0.2, t)), 2.2)
		"w_umb1":
			fx.sigil(o, 3.6, c, 1.6, 5.0)
			act("umbo", 6, 1.7, func(i: int, t: float) -> Transform3D:
				var p: Vector3 = r.global_position if is_instance_valid(r) else o
				var a := TAU * i / 6.0 + t * 4.2
				var d := Vector3(sin(a), 0, cos(a))
				var u := smoothstep(0.0, 0.35, t)
				return Transform3D(aim(d + Vector3(0, 0.55, 0), Vector3.UP) * Basis(Vector3.UP, t * 16.0) * Basis.from_scale(Vector3.ONE * maxf(0.001, 1.9 * u * smoothstep(1.7, 1.45, t))), p + d * (0.5 + 2.0 * u) + Vector3(0, 0.95, 0)))
			fx.sparks(o + UP, "ring", 22, 3.4, c, 1.0, 0.16)
		"w_umb2":
			fx.sigil(at, 4.0, c, 2.2, 5.0)
			act("umbo", 5, 2.1, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 5.0 + t * 0.9
				var u := smoothstep(0.0, 0.35, t)
				return Transform3D(aim(Vector3(sin(a) * 0.35, 1, cos(a) * 0.35), Vector3.RIGHT) * Basis(Vector3.UP, t * 5.0) * Basis.from_scale(Vector3.ONE * maxf(0.001, 1.8 * u * smoothstep(2.1, 1.85, t))), at + Vector3(sin(a) * 1.9, lerpf(2.6, 5.2, u), cos(a) * 1.9)))
		"w_flame1":
			fx.sigil(o, 2.4, c, 0.8, 8.0)
			fx.fire(o, "ring", 14, 2.0, 0.9, 0.7)
			act("flame", 26, 0.86, func(i: int, t: float) -> Transform3D:
				var x: Transform3D = r.global_transform if is_instance_valid(r) else Transform3D(Basis(Vector3.UP, yaw), o)
				var sg := 1.0 if i % 2 == 0 else -1.0
				var j := (i / 2) / 12.0
				var b := 0.30 + 1.95 * j + 0.55 * sin(t * 13.0 - j * 1.4) * (1.0 - 0.4 * j)
				var d := Vector3(sg * sin(b), cos(b), 0.25)
				var p := Vector3(sg * (0.16 + 0.5 * sin(j * 2.4)), 1.45 + 0.25 * sin(j * 3.0) - 0.35 * j, 0.25)
				var q := put(p, d, Vector3(0, 0, 1), (1.75 - 0.75 * j) * smoothstep(0.0, 0.12, t) * smoothstep(0.86, 0.72, t))
				return x * q, 2.3)
			for i in 5: fx.later(0.05 + i * 0.07, func(): if is_instance_valid(r): fx.ghost(r, c, 0.4, 0.9))
		"w_flame2":
			fx.sigil(at + Vector3(0, 5.4, 0), 3.4, c, 1.8, 8.0)
			fx.sigil(at, 3.8, c, 1.8, 8.0)
			school("flame", 14, 0.9, 1.6, func(i: int, t: float) -> Vector3:
				var a := t * 5.0 + i * 0.449
				return at + Vector3(sin(a) * 2.6, 5.2 + 0.3 * sin(a * 2.0), cos(a) * 2.6), 2.3)
		"w_fan1":
			fx.more.glyphs(o, 2.6, c, 1.3)
			act("fan", 21, 1.15, func(i: int, t: float) -> Transform3D:
				var l := 0 if i < 5 else (1 if i < 12 else 2)
				var n: int = [5, 7, 9][l]
				var j: int = i - [0, 5, 12][l]
				var u := smoothstep(0.05 * l, 0.26 + 0.05 * l, t)
				var a: float = lerpf(-1.0, 1.0, j / (n - 1.0)) * [1.15, 1.35, 1.5][l] * u
				var d := side * sin(a) + Vector3(0, cos(a), 0)
				return put(o - f * (0.45 + 0.12 * l + 0.02 * (j % 2)) + Vector3(0, 1.0, 0) + d * [0.18, 0.62, 1.1][l] * u, d, f, [1.1, 1.45, 1.85][l] * u * smoothstep(1.15, 0.92, t)), 2.2)
		"w_fan2":
			fx.sigil(at, 4.2, c, 1.9, 6.0)
			fx.smoke(at, "ring", 14, 3.2, 1.2, Color(0.50, 0.66, 0.66), 1.5)
			act("fan", 24, 2.0, func(i: int, t: float) -> Transform3D:
				var q := fposmod(i / 24.0 + t * 0.45, 1.0)
				var a := i * 2.399 + t * 9.0
				var R := 0.6 + 2.2 * q
				var d := Vector3(sin(a), 0, cos(a))
				return put(at + d * R + Vector3(0, 0.2 + 4.4 * q, 0), Vector3(cos(a), 0.35, -sin(a)), d + Vector3(0, 0.6, 0), (0.9 + 0.7 * q) * sin(clampf(q, 0.02, 0.98) * PI) * smoothstep(0.0, 0.25, t) * smoothstep(2.0, 1.7, t)))
			for i in 4: fx.more.whirl(at + Vector3(0, 0.3 + 1.0 * i, 0), 0.6 + 0.5 * i, 1.4 + 0.7 * i, c, 1.8, 10.0 - i, 4.8)
		"w_sun1":
			fx.sigil(o, 2.2, c, 0.9, 12.0)
			fx.fire(o, "ring", 12, 1.6, 0.9, 0.6)
		"w_sun2":
			fx.more.glyphs(at, 5.0, c, 1.8)
			fx.sigil(at + Vector3(0, 6.0, 0), 4.2, c, 1.3, 12.0)
			act("sun", 12, 1.75, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 12.0 + 1.4 * smoothstep(0.0, 0.7, t)
				var d := Vector3(sin(a), 0, cos(a))
				var u := clampf((t - 0.70) / 0.13, 0.0, 1.0)
				var p := at + d * lerpf(0.6, 3.1, smoothstep(0.0, 0.4, t)) + Vector3(0, lerpf(5.4, 1.15, u * u), 0)
				return put(p, d.lerp(Vector3(0, -1, 0), smoothstep(0.35, 0.62, t)), Vector3.UP + d * 0.3, 1.6 * smoothstep(0.0, 0.25, t) * smoothstep(1.75, 1.5, t)), 2.2)
		"w_ring1":
			fx.sigil(o, 1.9, c, 0.8, 4.0)
			for i in 2: fx.more.whirl(o + UP, 0.8, 1.6, c, 0.4, 15.0 * (1 - 2 * i), 4.6, Vector3(0.6, 0, 0.5 - i))
		"w_ring2":
			fx.sigil(o, 3.2, c, 1.8, 4.0)
			act("ring", 15, 1.95, func(i: int, t: float) -> Transform3D:
				var p: Vector3 = r.global_position if is_instance_valid(r) else o
				var l := i % 3
				var a: float = TAU * (i / 3) / 5.0 + t * [6.5, -5.4, 7.6][l] + l
				var tilt: Basis = Basis.from_euler([Vector3(0.38, 0, 0.12), Vector3(-0.30, 0, 0.34), Vector3(0.05, 0, -0.42)][l])
				var d := tilt * Vector3(sin(a), 0, cos(a))
				var b := aim(tilt * Vector3(cos(a), 0, -sin(a)), tilt.y) * Basis(Vector3.BACK, t * 14.0)
				var s := 1.05 * smoothstep(0.0, 0.2, t) * smoothstep(1.95, 1.7, t)
				return Transform3D(b * Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), p + UP + d * ([1.7, 2.3, 2.9][l]) * smoothstep(0.0, 0.3, t) - b * Vector3(0, 0.27, 0) * s))
			for l in 3: fx.more.whirl(o + UP, [1.5, 2.1, 2.7][l], [1.9, 2.5, 3.1][l], c, 1.8, [6.5, -5.4, 7.6][l], 5.4, [Vector3(0.38, 0, 0.12), Vector3(-0.30, 0, 0.34), Vector3(0.05, 0, -0.42)][l])
		"w_storm1":
			fx.more.glyphs(at, 4.8, c, 2.2)
			fx.smoke(at + Vector3(0, 6.4, 0), "ring", 16, 4.0, 2.0, Color(0.24, 0.18, 0.38), 2.2)
			rain("storm", at, 4.2, 26, 1.05, 0.045, 2.3, 0.12, 0.22)
		"w_storm2":
			fx.sigil(o, 2.0, c, 0.8, 6.0)
			for i in 4: fx.bolt(o + Vector3(sin(i * 1.6) * 1.8, 5.0, cos(i * 1.6) * 1.8), hand, 0.34, c, 0.35, 0.04 * i)
		"w_bell1", "w_bell2":
			fx.more.glyphs(o, 3.0, c, 2.6 if id == "w_bell1" else 1.6)
			var dur := 2.85 if id == "w_bell1" else 1.6
			var e: Dictionary = fx.arms.lit("k_bell", fx.arms.at_(o + Vector3(0, 3.35 if id == "w_bell1" else 5.6, 0), yaw, 3.6 if id == "w_bell1" else 3.0, Vector3(PI, 0, 0)), c, dur, 0.95 if id == "w_bell1" else 1.5)
			e.still = id == "w_bell2"
			fx.shock(o, 3.6, c, 0.5)
			act("bell", 8, dur, func(i: int, t: float) -> Transform3D:
				var p: Vector3 = r.global_position if is_instance_valid(r) else o
				var a := TAU * i / 8.0 + t * 1.6
				return put(p + Vector3(sin(a) * 2.6, 1.9 + 0.2 * sin(t * 3.0 + i), cos(a) * 2.6), Vector3(0.35 * sin(t * 8.0 + i), -1, 0.35 * cos(t * 7.0 + i)), Vector3(sin(a), 0, cos(a)), 0.75 * smoothstep(0.0, 0.3, t) * smoothstep(dur, dur - 0.25, t)))
		"w_brush1", "w_brush2":
			fx.more.glyphs(o, 2.6, [Color(1.0, 0.90, 0.70), Color(0.42, 0.30, 0.14)], 1.2)
			fx.smoke(o, "ring", 12, 2.2, 1.1, Color(0.03, 0.03, 0.05), 1.1)
			act("brush", 1, 1.05, func(_i: int, t: float) -> Transform3D:
				var u := smoothstep(0.08, 0.80, t)
				var a := lerpf(-1.35, 1.35, u)
				var tip := o + f * (1.4 + 0.8 * cos(a)) + side * sin(a) * 2.4 + Vector3(0, 1.7 + 0.8 * sin(u * TAU), 0)
				var d := (f * 0.55 + Vector3(0, -0.75, 0) + side * cos(u * PI) * 0.55).normalized()
				return put(tip - d * 2.6, d, side, 2.6 * smoothstep(0.0, 0.12, t) * smoothstep(1.05, 0.88, t)))
			for i in 4: _stroke(o + f * 0.4 + Vector3(0, 0.7 + 0.45 * i, 0), yaw, 2.5 + 0.35 * i, 0.95, 3.6, Vector3(0.35 - 0.2 * i, 0, 0.45 - 0.3 * i), 0.09 * i, i % 2 == 1)
			fx.sparks(o + UP, "ring", 18, 3.0, WASH, 0.8, 0.3)
			if id == "w_brush2":
				fx.sigil(at, 2.2, SEAL, 1.5, 4.0)
				for i in 6: # birds that rise out of the ink and circle above
					var a := TAU * i / 6.0
					var e: Dictionary = fx.arms.lit("f_bird", fx.arms.at_(o + Vector3(sin(a), 0.2, cos(a)) * 1.2, a + PI, 0.20), WASH, 0.95, 2.0, 0.05 * i)
					e.v = Vector3(sin(a) * 1.6, 3.4, cos(a) * 1.6)
	return true

## Seven chains that shoot out like snakes and come home with their catch.
func _chains(r: Node3D, o: Vector3, yaw: float, c: Array) -> void:
	fx.more.glyphs(o, 3.0, c, 1.3)
	var way := func(i: int, x: float, t: float) -> Vector3: # x: how far along the chain
		var a := yaw + TAU * i / 7.0 + 0.45 * sin(x * 0.9 - t * 9.0 + i) * smoothstep(0.0, 3.0, x) * 0.35
		return o + Vector3(sin(a) * x, 1.15 + 0.35 * sin(x * 1.1 + t * 8.0 + i * 1.3) * smoothstep(0.0, 2.0, x), cos(a) * x)
	var far := func(t: float) -> float: return 6.8 * smoothstep(0.02, 0.36, t) * smoothstep(1.02, 0.52, t) + 0.3
	act("sickle", 7, 1.1, func(i: int, t: float) -> Transform3D:
		var x: float = far.call(t)
		var p: Vector3 = way.call(i, x, t)
		return put(p, p - way.call(i, maxf(0.0, x - 0.5), t), Vector3.UP, 2.3 * smoothstep(1.1, 1.0, t)), 2.3)
	var m := herd("sickle", 7 * 40, 1.0)
	m.multimesh.instance_count = 0
	var ring := TorusMesh.new()
	ring.inner_radius = 0.028
	ring.outer_radius = 0.062
	ring.rings = 8
	ring.ring_segments = 5
	m.multimesh.mesh = ring
	m.multimesh.instance_count = 7 * 40
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.42, 0.40, 0.46)
	steel.emission_enabled = true
	steel.emission = Color(0.55, 0.03, 0.05)
	steel.metallic = 0.3
	steel.roughness = 0.4
	m.material_override = steel
	m.visible = false
	fx.add_child(m)
	acts.append({"n": m, "t": 0.0, "dur": 1.1, "wait": 0.0, "f": func(i: int, t: float) -> Transform3D:
		var x: float = far.call(t) * (i % 40) / 40.0
		var p: Vector3 = way.call(i / 40, x, t)
		var d: Vector3 = (way.call(i / 40, x + 0.1, t) - p).normalized()
		var b := aim(d, Vector3.UP) * Basis(Vector3.UP, PI / 2 * (i % 2)) * Basis(Vector3.RIGHT, PI / 2)
		return Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, 1.9)), p)})

# ---------------------------------------------------------------- when it lands
func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d: Dictionary) -> bool:
	if not OF.has(id): return false
	var c: Array = OF[id]
	var o := r.global_position
	var i: int = d.get("i", 0)
	var a: Vector3 = d.get("from", o)
	var b: Vector3 = d.get("to", at)
	var way: String = d.get("what", "")
	var A = fx.arms
	if way == "chain":
		if id.begins_with("w_ring"): # the ring itself goes from one to the next
			var s: Vector3 = at + UP
			act("ring", 1, 0.20, func(_i: int, t: float) -> Transform3D:
				var x := Basis(Vector3.UP, t * 40.0) * Basis(Vector3.RIGHT, PI / 2)
				return Transform3D(x * Basis.from_scale(Vector3.ONE * 1.35), (a + UP).lerp(s, t / 0.16) - x * Vector3(0, 0.36, 0)), 2.3)
			fx.streak(a + UP, s, 0.7, c, 0.42)
			fx.more.whirl(s, 0.5, 1.5, c, 0.35, 18.0, 4.6, Vector3(randf() - 0.5, 0, randf() - 0.5))
			fx.sparks(s, "star", 14, 1.8, c, 0.45, 0.35)
		else:
			fx.bolt(a + UP, at + UP, 0.8, c, 0.45)
			fx.bolt(a + UP, at + Vector3(0, 0.4, 0), 0.4, c, 0.35, 0.05)
		fx.flash(at + UP, 1.8, c, 0.3, 8.0)
		fx.shock(at, 1.6, c, 0.4)
		return true
	if way == "shot":
		if id.begins_with("w_brush"):
			fx.smoke(at + UP, "ball", 7, 1.4, 0.8, Color(0.02, 0.02, 0.04), 0.8)
			fx.sparks(at + UP, "star", 10, 2.0, SEAL, 0.5, 0.4)
		fx.flash(at + Vector3(0, 1.4, 0), 2.2, c, 0.35, 10.0)
		fx.shock(at, 2.0, c, 0.4)
		return true
	var f := ahead(yaw) if way != "line" else (b - a).normalized()
	match id:
		"w_jade1":
			fx.sparks(at + UP, "star", 10, 2.0, c, 0.45, 0.5)
			fx.streak(at + UP + _any() * 2.6, at + UP + _any() * 2.6, 0.36, c, 0.30)
			if i % 3 == 0: fx.shock(at, rad * 0.8, c, 0.4, 0.14)
			if i >= 10 and d.get("n", 1) <= 1 or i == 7: A.big(at, 3.4, c, 0.8)
			if i == 10: school("jade", 24, 0.8, 0.9, func(j: int, t: float) -> Vector3: return at + Vector3(sin(j * 0.262) * (4.5 - 9.0 * t), 1.2 + 0.4 * sin(j * 2.0), cos(j * 0.262) * (4.5 - 9.0 * t)))
		"w_jade2":
			fx.more.whirl(o + Vector3(0, 0.8, 0), 3.0, 3.5, c, 0.32, 13.0, 3.6)
			fx.sparks(o + UP, "ring", 10, 3.4, c, 0.4, 0.4)
		"w_star1":
			if i < 10:
				var u := TAU * i / 7.0 + 0.4
				var p := at + Vector3(sin(u), 0, cos(u)) * (2.5 if i > 0 else 0.0)
				fx.crack(p, 1.3, c, 1.8)
				fx.shock(p, 2.0, c, 0.4, 0.2)
				fx.beam(p, 0.34, 5.0, c, 0.5)
				fx.flash(p + Vector3(0, 0.6, 0), 1.6, c, 0.28, 8.0)
			else:
				A.big(at, rad, c, 1.4)
				for k in 7:
					var u := TAU * k / 7.0 + 0.4
					fx.beam(at + Vector3(sin(u), 0, cos(u)) * 2.5, 0.45, 7.0, c, 0.8, 0.0, 0.02 * k)
		"w_star2":
			fx.shock(at, rad - 0.5 * i, c, 0.45, 0.2)
			fx.more.whirl(at + Vector3(0, 0.4, 0), 1.6, 3.4, c, 0.5, -9.0, 5.0)
			fx.sparks(at + Vector3(0, 0.6, 0), "ring", 10, 2.6, c, 0.5, 0.3)
			if i == 4: A.big(at, 3.6, c, 1.0)
		"w_qin1":
			if way == "line":
				var w := 1.0 if i != 12 else 1.9
				var side := Vector3(-f.z, 0, f.x)
				for k in 5: # waves of sound, one behind the other
					var e: Dictionary = fx.arc(a - f * 1.2 + Vector3(0, 0.7 + 0.22 * k, 0), atan2(-f.x, -f.z), 2.3 * w, c, 0.62, 2.0, Vector3(0.10, 0, 0.36 * (k % 3 - 1)), 0.26, 0.07 * k)
					e.v = f * 14.0
				for k in 7: # and the seven strings as lances of light
					fx.more.lance(a + Vector3(0, 2.3, 0) + side * (0.34 * (k - 3)), b + Vector3(0, 0.5, 0) + side * (0.62 * (k - 3)) * w, 0.055 * w, [c[0], c[1]] if k % 2 else [Color(1.0, 0.95, 0.8), Color(1.0, 0.6, 0.12)], 0.42, 0.03 * k)
				fx.sparks(a.lerp(b, 0.5) + UP, "ball", 16, 3.0, c, 0.6, 0.3)
				if i == 12: A.lane(a, b, rad * 0.8, c, 0.0, 6)
			else: A.big(o, rad, c, 1.0)
		"w_qin2":
			for k in 3:
				fx.shock(o + Vector3(0, 0.3 * k, 0), rad * (0.6 + 0.2 * k), c, 0.8, 0.10, 0.08 * k)
				fx.more.whirl(o + Vector3(0, 0.5 + 0.35 * k, 0), rad * (0.40 + 0.08 * k), rad * (0.43 + 0.08 * k), c, 0.5, 5.0 - 3.0 * k, 5.6, Vector3(0.06 * (k - 1), 0, 0.05), 0.05 * k)
			fx.sparks(o + UP, "ring", 18, rad * 0.7, c, 0.9, 0.18)
		"w_ink1":
			if way == "line":
				A.lane(a, b, rad, c, 0.0, 7)
				fx.smoke(a.lerp(b, 0.5), "ring", 16, 3.4, 1.3, Color(0.14, 0.09, 0.24), 1.2)
				fx.rush(c[1], 0.9, a.lerp(b, 0.4) + UP)
				fx.light(a.lerp(b, 0.4) + UP, c[0], 13.0)
			else:
				A.big(at, rad, c, 1.4)
				act("ink", 22, 0.7, func(j: int, t: float) -> Transform3D: # it bursts into blades
					var q := Vector3(sin(j * 2.399), 0.35 + 0.5 * fposmod(j * 0.618, 1.0), cos(j * 2.399)).normalized()
					return put(at + UP + q * (0.6 + 9.0 * t), q, Vector3.UP, 1.0 * smoothstep(0.7, 0.4, t)), 2.4)
		"w_sickle1":
			if i < 10:
				fx.shock(o, rad, c, 0.45, 0.2)
				fx.sparks(o + UP, "ring", 26, 5.4, c, 0.6, 0.7)
			else:
				A.big(o, rad, c, 1.0)
				for k in 5: fx.arc(o + Vector3(0, 0.6 + 0.25 * k, 0), yaw + 1.3 * k, 2.6, c, 0.45, 3.4, Vector3(0.3 - 0.15 * k, 0, 0.4 - 0.2 * k), 0.4, 0.03 * k)
		"w_sickle2":
			fx.arc(o + Vector3(0, 0.6 + 0.12 * (i % 5), 0), yaw + i * 1.9, 3.3, c, 0.34, 2.8, Vector3(0.12 * sin(i), 0, 0.12 * cos(i)), 0.20)
			fx.sparks(o + UP, "ring", 9, 3.4, c, 0.4, 0.5)
		"w_ice1":
			if i < 10:
				fx.shock(at, 2.0 + 1.1 * i, c, 0.6)
				fx.sparks(at + Vector3(0, 0.5, 0), "ring", 14, 2.0 + 1.2 * i, c, 0.6, 0.3)
				fx.light(at + UP, c[0], 5.0 + 2.0 * i)
			else:
				A.big(at, rad, c, 1.2)
				act("ice", 34, 0.75, func(j: int, t: float) -> Transform3D: # it bursts, every petal flies its own way
					var q := Vector3(sin(j * 2.399), 0.15 + 0.8 * fposmod(j * 0.618, 1.0), cos(j * 2.399)).normalized()
					return put(at + UP * 0.5 + q * (0.8 + 10.0 * t), q, Vector3.UP, 1.2 * smoothstep(0.75, 0.4, t)), 2.2)
				fx.beam(at, 1.1, 7.0, c, 0.9)
				rain("ice", at, rad * 0.85, 16, 1.2, 0.012, 1.0)
		"w_umb1":
			fx.more.whirl(o + Vector3(0, 0.55, 0), 3.0, 3.9, [c[0].lerp(c[1], 0.6), c[1]], 0.34, 14.0, 3.4, Vector3(0.05, 0, 0.05))
			fx.sparks(o + UP, "ring", 12, 3.8, c, 0.6, 0.16)
			if i >= 10: A.big(o, rad, c, 1.0)
		"w_umb2":
			fx.shock(at, 3.4, c, 0.4, 0.14)
			for k in 5:
				var u := randf() * TAU
				var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(0.2, rad)
				var e: Dictionary = A.lit("f_petal", A.at_(p + Vector3(0, 4.6, 0), randf() * TAU, 0.8, Vector3(-PI / 2, 0, 0)), c, 0.8, 2.1, 0.02 * k)
				e.v = Vector3(0, -17.0, 0)
				e.cut = 0.26
			fx.sparks(at + UP, "ball", 9, 2.6, c, 0.8, 0.14)
		"w_flame1":
			if i < 10:
				A.big(at, 3.4, c, 1.1)
				fx.fire(at, "ring", 18, 3.0, 1.3, 1.0)
			elif way == "at" or d.get("n", 1) > 1 or i > 10:
				rain("flame", at, rad, 6, 1.1, 0.02, 0.6)
				fx.fire(at, "ring", 8, rad * 0.8, 1.0, 0.7)
			else:
				fx.shock(at, rad, c, 0.6)
				fx.fire(at, "ring", 22, rad * 0.9, 1.2, 0.9)
				for k in 9:
					var u := TAU * k / 9 + 0.3
					fx.beam(at + Vector3(sin(u), 0, cos(u)) * rad * 0.75, 0.4, 3.2, c, 0.8, 1.0, 0.015 * k)
				fx.light(at + UP, c[0], 11.0)
		"w_flame2":
			rain("flame", at, rad, 5, 1.25, 0.018, 0.75)
			fx.shock(at, 2.6, c, 0.4)
			fx.fire(at, "ball", 6, 2.2, 0.8, 0.6)
			fx.light(at + UP, c[0], 7.0)
		"w_fan1":
			if way == "line":
				var w := 1.0 if i < 11 else 1.9
				for k in (3 if i < 11 else 5):
					var side := Vector3(-f.z, 0, f.x) * (k - (1 if i < 11 else 2)) * 0.55
					fx.more.lance(a + Vector3(0, 2.1 + 0.3 * (k % 2), 0) + side - f * 0.4, b + Vector3(0, 0.3, 0) + side * 1.6, 0.26 * w, c, 0.42, 0.02 * k)
				fx.more.lance(a + Vector3(0, 2.0, 0), b + Vector3(0, 0.3, 0), 0.14 * w, [Color(1.0, 0.95, 0.7), Color(0.9, 0.6, 0.1)], 0.5)
				A.lane(a, b, rad, c, 0.0, 5)
				fx.light(a.lerp(b, 0.5) + UP, c[0], 10.0)
			else: A.big(o, rad, c, 1.1)
		"w_fan2":
			fx.shock(at, rad, c, 0.4, 0.14)
			fx.sparks(at + Vector3(0, 0.6, 0), "up", 10, 2.4, c, 0.6, 0.4)
			if i == 6: A.big(at, 3.4, c, 0.8)
		"w_sun1":
			if way == "line":
				var back := i >= 10
				var p := (a if not back else b) + Vector3(0, 1.45, 0)
				var q := (b if not back else a) + Vector3(0, 1.45, 0)
				var g := (q - p).normalized()
				act("sun", 12, 0.60, func(j: int, t: float) -> Transform3D:
					var u := TAU * j / 12.0 - t * 15.0
					var e := g * sin(u) + Vector3(0, cos(u), 0)
					return put(p.lerp(q, t / 0.58) + e * 0.42, e, g.cross(Vector3.UP), 1.35 * smoothstep(0.0, 0.08, t) * smoothstep(0.60, 0.52, t)), 2.4)
				for k in 6: fx.later(0.08 * k, func(): fx.more.whirl(p.lerp(q, (k + 0.5) / 6.0), 1.35, 1.62, [c[0].lerp(c[1], 0.5), c[1]], 0.26, 16.0, 3.2, Vector3(PI / 2, 0, atan2(g.x, g.z))))
				A.lane(a, b, rad * 0.9, c, 1.0, 6)
				fx.fire(a.lerp(b, 0.5), "ball", 12, 3.0, 1.0, 0.8)
			else: A.big(o, rad, c, 1.2)
		"w_sun2":
			A.big(at, rad, c, 1.5)
			for k in 12:
				var u := TAU * k / 12.0 + 1.4
				var p := at + Vector3(sin(u), 0, cos(u)) * 3.1
				if not fx.in_face(p, o): fx.beam(p, 0.36, 5.0, c, 0.8, 1.0, 0.01 * k)
			fx.beam(at, 1.6, 9.0, c, 0.9, 0.6)
			fx.fire(at, "ring", 22, rad * 0.9, 1.2, 1.0)
		"w_ring2":
			fx.sparks(o + UP, "ring", 8, 3.4, c, 0.4, 0.45)
			if i % 3 == 0: fx.shock(o, rad, c, 0.45, 0.12)
		"w_storm1":
			if i < 10:
				for k in 2:
					var u := randf() * TAU
					var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(0.6, 4.0)
					fx.bolt(p + Vector3(0, 7.0, 0), p, 0.45, c, 0.32, 0.04 * k)
					fx.bolt(p + UP, at + _any() * 3.0 + UP, 0.24, c, 0.35, 0.05)
					fx.crack(p, 0.8, c, 1.4, 0.04 * k)
				fx.light(at + UP, c[0], 8.0)
			else:
				A.big(at, rad, c, 1.5)
				rain("storm", at, 0.05, 1, 3.4, 0.0, 1.1)
				for k in 3: fx.bolt(at + Vector3(k - 1.0, 10.0, 0.4), at, 1.3, c, 0.5, 0.05 * k)
				fx.beam(at, 1.2, 9.0, c, 0.8)
		"w_storm2":
			act("storm", 1, 0.55, func(_j: int, t: float) -> Transform3D: return put(a + Vector3(0, 1.25, 0) + f * (t / 0.42 * a.distance_to(b) - 1.0), f, Vector3.UP, 2.5 * smoothstep(0.0, 0.05, t) * smoothstep(0.55, 0.42, t)), 2.6)
			act("storm", 6, 0.55, func(j: int, t: float) -> Transform3D:
				var u := TAU * j / 6.0 + t * 12.0
				var q := (f.cross(Vector3.UP) * cos(u) + Vector3(0, sin(u), 0)) * 0.95
				return put(a + Vector3(0, 1.3, 0) + q + f * (t / 0.46 * a.distance_to(b) - 2.0), f, q, 1.1 * smoothstep(0.0, 0.05, t) * smoothstep(0.55, 0.42, t)), 2.3)
			for k in 6: fx.bolt(a.lerp(b, k / 6.0) + UP, a.lerp(b, (k + 1) / 6.0) + UP * (0.4 + randf()), 0.6, c, 0.4, 0.05 * k)
			A.lane(a, b, rad, c, 0.0, 6)
			fx.streak(a + UP, b + UP, 1.3, c, 0.5)
			fx.rush(c[1], 0.9, a.lerp(b, 0.5) + UP)
		"w_bell1":
			A.big(o, rad, c, 1.5)
			A.lit("k_bell", A.at_(o + Vector3(0, 3.6, 0), yaw, 3.8, Vector3(PI, 0, 0)), c, 0.5, 1.9).grow = 1.6
			for k in 4: fx.shock(o + Vector3(0, 0.4 * k, 0), rad * (0.8 + 0.15 * k), c, 0.7, 0.14, 0.05 * k)
		"w_bell2":
			for k in 3:
				fx.shock(o + Vector3(0, 0.45 * k, 0), rad * (0.75 + 0.12 * k), c, 0.7, 0.16, 0.05 * k)
				fx.more.whirl(o + Vector3(0, 0.6 + 0.8 * k, 0), rad * 0.60, rad * 0.72, c, 0.45, 4.0, 6.0)
			fx.flash(o + Vector3(0, 3.6, 0), 2.6, c, 0.4, 12.0)
			fx.rush(c[1], 0.6, o + UP)
		"w_brush1":
			if way == "line":
				var turn := atan2(-f.x, -f.z)
				var sg := 1.0 if i < 10 else -1.0
				for k in 7: # one long stroke, written into the air
					_stroke(a.lerp(b, (k + 0.3) / 7.0) + Vector3(0, 1.1 + 0.3 * sin(k * 1.7), 0), turn, rad * 1.7, 0.95, 3.2, Vector3(0.7, 0, sg * (0.9 - 0.12 * k)), 0.045 * k, k % 2 == 1)
					fx.smoke(a.lerp(b, (k + 0.5) / 7.0), "ring", 5, 1.5, 0.9, Color(0.02, 0.02, 0.04), 1.1, 0.045 * k)
				fx.streak(a + Vector3(0, 0.5, 0), b + Vector3(0, 0.5, 0), rad * 2.0, WASH, 0.9)
				fx.sparks(a.lerp(b, 0.5) + UP, "ball", 30, 4.0, WASH, 0.9, 0.3)
				fx.light(a.lerp(b, 0.5) + UP, WASH[0], 6.0)
			else: # signed with a red seal
				fx.shock(at, rad, WASH, 0.8, 0.4)
				fx.more.glyphs(at, rad * 0.8, SEAL, 1.4)
				fx.beam(at, 1.2, 6.0, SEAL, 0.7)
				fx.flash(at + UP, 3.6, SEAL, 0.5, 10.0)
				fx.smoke(at, "ring", 20, rad * 0.8, 1.5, Color(0.02, 0.02, 0.04), 1.4)
				fx.sparks(at + UP, "ring", 30, rad, SEAL, 0.9, 0.5)
				fx.crack(at, rad * 0.8, WASH, 2.2)
	return true
## A stroke of the brush: a broad band of black with a thread of gold on its edge.
func _stroke(at: Vector3, yaw: float, r: float, dur: float, span: float, tilt: Vector3, wait: float, flip: bool) -> void:
	fx.arc(at, yaw, r, [Color(0.03, 0.025, 0.05), Color(0.0, 0.0, 0.01)], dur, span, tilt, 0.46, wait, flip)
	fx.arc(at + Vector3(0, 0.02, 0), yaw, r * 1.03, [Color(1.0, 0.88, 0.60), Color(0.80, 0.46, 0.10)], dur * 0.8, span, tilt, 0.09, wait, flip)
func _any() -> Vector3:
	return Vector3(randf() * 2.0 - 1.0, randf() * 0.8 - 0.2, randf() * 2.0 - 1.0)

# ---------------------------------------------------------------- what flies
const FLY := {"w_ink2": ["ink", 0.95], "w_ink1": ["ink", 0.85], "w_ice2": ["ice", 0.95], "w_brush2": ["bird", 0.40], "w_brush1": ["bird", 0.34]}
func shot(id: String) -> Node3D:
	if not FLY.has(id): return null
	var o := Node3D.new()
	fx.add_child(o)
	var m := MeshInstance3D.new()
	m.layers = 3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if FLY[id][0] == "bird":
		m.mesh = load("res://assets/sets/f_bird.res")
		m.material_override = fx._mat("soul")
		for q in [["c1", Color(1.0, 0.86, 0.58)], ["c2", Color(0.02, 0.015, 0.04)], ["p", Vector4(2.2, 0, 0, 0)], ["t", 0.0]]: m.set_instance_shader_parameter(q[0], q[1])
		m.transform = Transform3D(Basis.from_scale(Vector3.ONE * FLY[id][1]), Vector3.ZERO)
	else:
		m.mesh = form(FLY[id][0])
		m.material_override = Flock.paint(FLY[id][0], 2.4)
		m.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3.ONE * FLY[id][1]), Vector3.ZERO)
	o.add_child(m)
	return o

## The light on the ground round somebody who wears a whole set of the schools.
func ring(whole: String) -> Array:
	return [fx.put("floor", "sigil", fx.T(Vector3(0, 0.05, 0), 0, 1.05), AURA[whole], 1.0, Vector4(POINTS[whole], 1, 0, 0))]
