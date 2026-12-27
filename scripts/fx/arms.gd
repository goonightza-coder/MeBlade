extends RefCounted
## How the skills of the set weapons look: beasts of light and what they leave behind. Draws with the pieces of fx.gd.
## In d.i the parts of a skill are told apart: below 10 the first blow, 10 and more what follows it (then, more).
const SUN := [Color(1.0, 0.80, 0.34), Color(1.0, 0.34, 0.03)]
const MOTH := [Color(0.95, 0.58, 1.0), Color(0.46, 0.05, 1.0)]
const SNOW := [Color(0.80, 0.97, 1.0), Color(0.05, 0.45, 1.0)]
const MAGMA := [Color(1.0, 0.56, 0.12), Color(0.95, 0.06, 0.0)]
const JADE := [Color(0.58, 1.0, 0.80), Color(0.0, 0.62, 0.36)]
const FLAME := [Color(1.0, 0.72, 0.24), Color(1.0, 0.16, 0.0)]
const AZURE := [Color(0.60, 0.88, 1.0), Color(0.02, 0.22, 1.0)]
const WHITE := [Color(0.93, 0.90, 1.0), Color(0.42, 0.26, 1.0)]
const ZEUS := [Color(1.0, 0.92, 0.50), Color(0.95, 0.50, 0.04)]
const SEA := [Color(0.55, 1.0, 0.95), Color(0.0, 0.42, 0.72)]
const NILE := [Color(1.0, 0.86, 0.42), Color(0.02, 0.72, 0.66)]
const RUNE := [Color(0.70, 0.97, 1.0), Color(0.02, 0.40, 0.95)]
const SOUL := [Color(0.62, 1.0, 0.62), Color(0.02, 0.62, 0.22)]
const OF := {"w_lion1": SUN, "w_lion2": SUN, "w_moth1": MOTH, "w_moth2": MOTH, "w_lotus1": SNOW, "w_lotus2": SNOW, "w_magma1": MAGMA, "w_magma2": MAGMA, "w_tort1": JADE, "w_tort2": JADE, "w_bird1": FLAME, "w_bird2": FLAME,
	"w_drag1": AZURE, "w_drag2": AZURE, "w_tiger1": WHITE, "w_tiger2": WHITE, "w_spear": ZEUS, "w_sea": SEA, "w_khop": NILE, "w_wand1": NILE, "w_hamm": RUNE, "w_gung": RUNE, "w_reap": SOUL, "w_fang1": SOUL}
const AURA := {"lion": SUN, "moth": MOTH, "lotus": SNOW, "magma": MAGMA, "tort": JADE, "bird": FLAME, "drag": AZURE, "tiger": WHITE, "zeus": ZEUS, "ra": NILE, "odin": RUNE, "death": SOUL}
const UP := Vector3(0, 1.1, 0)
var fx # the effects node

## A thing of light: a mesh from the sets, the arms or the gods.
func lit(n: String, xf: Transform3D, c: Array, dur: float, k := 1.7, wait := 0.0) -> Dictionary:
	var m := MeshInstance3D.new()
	for d in ["sets", "arms", "gods", "robes"]:
		if ResourceLoader.exists("res://assets/%s/%s.res" % [d, n]):
			m.mesh = load("res://assets/%s/%s.res" % [d, n])
			break
	m.layers = 3
	return fx._add(m, "soul", xf, c, dur, Vector4(k, 0, 0, 0), wait)
static func at_(p: Vector3, yaw: float, s := 1.0, tilt := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(tilt) * Basis.from_scale(Vector3.ONE * s), p)
## A beast that runs from a to b.
func run(n: String, a: Vector3, b: Vector3, s: float, c: Array, dur: float, k := 1.8, wait := 0.0) -> Dictionary:
	var d := b - a
	var e := lit(n, at_(a, atan2(-d.x, -d.z), s, Vector3(atan2(d.y, Vector2(d.x, d.z).length()), 0, 0)), c, dur, k, wait)
	e.v = d / dur
	return e
## A ring of things that stand round a place.
func circle(n: String, at: Vector3, count: int, r: float, s: float, c: Array, dur: float, tilt := Vector3.ZERO, wait := 0.0, rise := 0.0) -> void:
	for i in count:
		var a := TAU * i / count
		var e := lit(n, at_(at + Vector3(sin(a), 0, cos(a)) * r, a + PI, s, tilt), c, dur, 1.8, wait + 0.02 * i)
		e.v = Vector3(0, rise, 0)
func big(at: Vector3, r: float, c: Array, power := 1.0) -> void: # a burst that shakes the ground
	fx.dim(0.55, 0.5)
	fx.shock(at, r * 1.15, c, 0.65, 0.26)
	fx.shock(at, r * 0.7, c, 0.5, 0.3, 0.07)
	fx.crack(at, r * 0.75, c, 2.4)
	fx.flash(at + UP, 2.6 * power, c, 0.4, 11.0)
	fx.rocks(at, int(20 * power), 5.4, 0.15, c[0], 1.2, 1.5)
	fx.sparks(at + Vector3(0, 0.6, 0), "ball", int(32 * power), r * 0.8, c, 0.8, 0.6)
	fx.smoke(at, "ring", 14, r * 0.7, 1.2, c[1].lerp(Color(0.3, 0.27, 0.3), 0.75), 1.1)
	fx.light(at + UP, c[0], 12.0 * power)
	fx.rush(c[1], 0.8 * power, at + UP)
## Light that runs along the ground from a to b.
func lane(a: Vector3, b: Vector3, w: float, c: Array, fire := 0.0, n := 6) -> void:
	for i in n:
		var p := a.lerp(b, (i + 0.6) / n)
		fx.crack(p, w * 0.75, c, 2.0, 0.03 * i)
		fx.beam(p, w * 0.26, 2.0 + 0.5 * sin(i * 2.1), c, 0.6, fire, 0.03 * i)
	fx.streak(a + Vector3(0, 0.5, 0), b + Vector3(0, 0.5, 0), w * 0.9, c, 0.5)
func whirl(at: Vector3, r0: float, r1: float, c: Array, dur: float, spin: float, span := 5.0, tilt := Vector3.ZERO) -> void:
	fx.more.whirl(at, r0, r1, c, dur, spin, span, tilt)

# ---------------------------------------------------------------- when the key is pressed
func cast(id: String, r: Node3D, yaw: float, at: Vector3) -> bool:
	if not OF.has(id): return false
	var c: Array = OF[id]
	var o := r.global_position
	var hand: Vector3 = fx.ahead(r, 0.5, 1.4)
	var side := Basis(Vector3.UP, yaw)
	fx.dim(0.55, 0.7)
	match id:
		"w_lion1":
			fx.more.glyphs(o, 2.0, c, 1.0, 2)
			lit("f_lion", at_(o + Vector3(0, 1.75, 0) + side.z * 0.9, yaw, 0.95), c, 0.42, 1.3)
			fx.fire(o, "ring", 12, 1.6, 0.8, 0.6, fx.FIRE, 0.8)
		"w_lion2":
			fx.sigil(o, 3.4, c, 1.5, 12.0)
			for i in 3: whirl(o + Vector3(0, 0.5 + 0.5 * i, 0), 1.0, 1.9 + 0.3 * i, c, 0.9, 8.0, 4.6, Vector3(0.12 * i, 0, 0.1))
		"w_moth1", "w_moth2":
			lit("f_moth", at_(o + Vector3(0, 1.5, 0), yaw, 1.6, Vector3(PI / 2, 0, 0)), c, 0.6, 1.5)
			fx.sigil(o, 1.9, c, 1.0, 4.0)
			fx.sparks(o + UP, "star", 18, 2.0, c, 0.7, 0.16)
			if id == "w_moth2": fx.sigil(at, 4.0, c, 2.4, 6.0)
		"w_lotus1":
			fx.more.glyphs(at, 4.2, c, 1.9)
			fx.smoke(at, "ring", 14, 3.4, 1.1, Color(0.66, 0.82, 0.96), 1.4)
		"w_lotus2":
			lit("f_lotus", at_(o + Vector3(0, 0.05, 0), yaw, 1.5), c, 0.8, 1.2)
			fx.flash(hand, 1.4, c, 0.3)
		"w_magma1":
			fx.sigil(o, 2.4, c, 0.9, 5.0)
			fx.fire(o, "up", 16, 1.4, 0.9, 0.8, fx.FIRE, 1.4)
			lit("w_magma", at_(o + Vector3(0, 1.7, 0) + side.x * 0.3, yaw, 1.9, Vector3(0.35, 0, 0)), c, 0.5, 1.6)
		"w_magma2":
			fx.fire(o, "ring", 12, 1.6, 0.9, 0.6)
			for sg in [-1.0, 1.0]: fx.arc(o + Vector3(0, 1.3, 0) + side.x * 0.5 * sg, yaw + sg * 0.5, 1.7, c, 0.5, 2.6, Vector3(0.5, 0, 1.2 * sg), 0.4)
			for i in 5: fx.later(0.03 + i * 0.05, func(): if is_instance_valid(r): fx.ghost(r, c, 0.4, 0.9))
		"w_tort1":
			var e := lit("f_shell", at_(o + Vector3(0, -0.35, 0), yaw, 2.5), c, 2.7, 0.75)
			e.turn = 0.5
			fx.more.glyphs(o, 3.4, c, 2.6)
			fx.shock(o, 4.4, c, 0.6)
			for i in 6:
				var a := TAU * i / 6
				fx.beam(o + Vector3(sin(a), 0, cos(a)) * 2.6, 0.14, 2.6, c, 1.2, 0.0, 0.05 * i)
		"w_tort2":
			fx.sigil(at, 4.4, c, 1.6, 6.0)
			fx.smoke(at, "ring", 14, 3.4, 1.1, Color(0.10, 0.24, 0.18), 1.5)
		"w_bird1":
			fx.sigil(o, 2.4, c, 0.8, 8.0)
			fx.fire(o, "ring", 14, 2.0, 0.9, 0.7)
			run("f_bird", o + Vector3(0, 0.9, 0), o + Vector3(0, 3.0, 0) - side.z * 2.2, 0.85, c, 0.30, 2.0)
			run("f_bird", o + Vector3(0, 3.0, 0) - side.z * 2.2, at + Vector3(0, 0.7, 0), 0.95, c, 0.28, 2.1, 0.28)
		"w_bird2":
			fx.sigil(at + Vector3(0, 5.4, 0), 3.4, c, 1.8, 8.0)
			fx.sigil(at, 3.8, c, 1.8, 8.0)
			lit("f_bird", at_(at + Vector3(0, 4.7, 0), yaw, 0.9), c, 1.5, 1.4)
		"w_drag1":
			fx.more.glyphs(o, 2.6, c, 1.1)
			whirl(o + Vector3(0, 0.6, 0), 1.0, 1.7, c, 0.6, 10.0, 4.6, Vector3(0.2, 0, 0.1))
			whirl(o + Vector3(0, 1.5, 0), 0.7, 1.3, c, 0.6, -12.0, 4.0, Vector3(-0.2, 0, 0.2))
			fx.flash(hand, 1.7, c, 0.4)
		"w_drag2":
			fx.sigil(at, 4.6, c, 2.4, 6.0)
			var e: Dictionary = fx.put("card", "orb", fx.T(at + Vector3(0, 3.4, 0), 0, 0.95), c, 2.6, Vector4(3, 1, 0, 0))
			e.v = Vector3.ZERO
			for i in 3: whirl(at + Vector3(0, 0.6 + 1.1 * i, 0), 1.2 + 0.7 * i, 1.7 + 0.9 * i, c, 2.1, 7.0 - i, 5.0, Vector3(0.1 * i, 0, 0.06))
			fx.smoke(at + Vector3(0, 4.2, 0), "ring", 16, 3.4, 1.8, Color(0.24, 0.30, 0.46), 2.2)
		"w_tiger1":
			lit("f_tiger", at_(o + Vector3(0, 1.8, 0) + side.z * 0.8, yaw, 1.25), c, 0.5, 1.4)
			fx.sigil(o, 1.8, c, 0.7, 4.0)
		"w_tiger2":
			run("f_tiger", o + Vector3(0, 1.2, 0), at + Vector3(0, 1.1, 0), 1.3, c, 0.48, 1.9)
			fx.shock(o, 2.4, c, 0.4)
			for i in 5: fx.later(0.03 + i * 0.07, func(): if is_instance_valid(r): fx.ghost(r, c, 0.4, 0.9))
		"w_spear":
			fx.more.glyphs(o, 4.2, c, 1.5)
			fx.sigil(o + Vector3(0, 6.5, 0), 5.0, c, 1.6, 8.0)
			for i in 5: fx.bolt(o + Vector3(sin(i * 1.3) * 4.0, 6.4, cos(i * 1.3) * 4.0), hand + Vector3(0, 0.8, 0), 0.4, c, 0.4, 0.04 * i)
		"w_sea":
			fx.sigil(o, 2.6, c, 1.0, 6.0)
			for i in 3: whirl(o + Vector3(0, 0.3 + 0.5 * i, 0), 1.0, 1.7, c, 0.6, 9.0, 4.4, Vector3(0.1, 0, 0.1 * i))
			lit("w_great_g", at_(o + Vector3(0, 2.9, 0), yaw, 1.7), c, 0.6, 1.7)
		"w_khop":
			fx.sigil(o, 2.2, c, 1.0, 8.0)
			fx.smoke(o, "ring", 14, 2.4, 1.1, Color(0.62, 0.42, 0.20), 1.2)
		"w_wand1":
			fx.more.glyphs(o, 2.6, c, 1.6)
			fx.sigil(hand + Vector3(0, 1.3, 0), 0.1, c, 0.1, 4.0)
			fx.put("card", "orb", fx.T(o + Vector3(0, 3.0, 0), 0, 0.85), ZEUS, 1.3, Vector4(3, 1, 0, 0))
			fx.flash(o + Vector3(0, 3.0, 0), 2.6, ZEUS, 1.0, 14.0)
		"w_hamm":
			fx.sigil(o, 2.2, c, 0.9, 8.0)
			for i in 4: fx.bolt(o + Vector3(sin(i * 1.6) * 1.8, 5.0, cos(i * 1.6) * 1.8), hand, 0.34, c, 0.35, 0.04 * i)
		"w_gung":
			fx.more.glyphs(at, 4.4, c, 2.0)
			fx.sigil(at + Vector3(0, 7.0, 0), 3.8, c, 2.0, 8.0)
			circle("f_rune", at + Vector3(0, 0.9, 0), 5, 4.0, 0.42, c, 1.7)
		"w_reap":
			fx.sigil(o, 3.0, c, 1.0, 6.0)
			whirl(o + Vector3(0, 1.0, 0), 2.6, 5.4, c, 0.5, -13.0, 4.4, Vector3(0.05, 0, 0.05))
			var e := lit("w_staff_g", at_(o + Vector3(0, 1.1, 0), yaw + 1.6, 2.7, Vector3(0, 0, -PI / 2)), c, 0.5, 1.8)
			e.off = e.n.transform
			fx.smoke(o, "ring", 14, 4.0, 1.2, Color(0.10, 0.28, 0.16), 1.4)
		"w_fang1":
			fx.shock(o, 1.8, c, 0.4)
			for i in 6: fx.later(0.015 + i * 0.035, func(): if is_instance_valid(r): fx.ghost(r, c, 0.42, 0.9))
			var d := at - o
			fx.streak(o + UP, at + UP + d.normalized() * 1.8, 1.0, c, 0.5)
	return true

# ---------------------------------------------------------------- when it lands
func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d: Dictionary) -> bool:
	if not OF.has(id): return false
	var c: Array = OF[id]
	var o := r.global_position
	var i: int = d.get("i", 0)
	var a: Vector3 = d.get("from", o)
	var b: Vector3 = d.get("to", at)
	var way: String = d.get("what", "")
	if way == "chain": # lightning from one to the next, whatever the skill
		fx.bolt(a + UP, at + UP, 0.8, c, 0.45)
		fx.bolt(a + UP, at + Vector3(0, 0.4, 0), 0.4, c, 0.35, 0.05)
		fx.flash(at + UP, 1.8, c, 0.3, 8.0)
		fx.shock(at, 1.6, c, 0.4)
		return true
	if way == "shot":
		fx.flash(at + Vector3(0, 1.4, 0), 2.2, c, 0.35, 10.0)
		fx.shock(at, 2.0, c, 0.4)
		return true
	if way == "summon":
		fx.sigil(at, 2.6, c, 1.4, 6.0)
		fx.smoke(at, "ring", 12, 2.2, 1.0, c[1].lerp(Color(0.3, 0.25, 0.2), 0.7), 1.3)
		circle("f_hand", at + Vector3(0, -0.6, 0), 4, 1.8, 0.7, c, 0.9, Vector3.ZERO, 0.0, 0.7)
		return true
	match id:
		"w_lion1":
			if way == "line":
				run("f_lion", a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), 1.15 if i < 10 else 0.85, c, 0.40, 2.0)
				lane(a, b, rad, c, 1.0, 5)
				fx.fire(a.lerp(b, 0.4), "ball", 10, 2.2, 0.9, 0.7)
			else:
				big(at, 3.6, c, 1.2)
				lit("f_lion", at_(at + Vector3(0, 1.6, 0), yaw + PI, 1.5), c, 0.55, 1.7)
				fx.beam(at, 1.2, 6.0, c, 0.8, 1.0)
		"w_lion2":
			big(o, 5.0, c, 0.9)
			for k in 10:
				var u := TAU * k / 10
				fx.beam(o + Vector3(sin(u), 0, cos(u)) * 3.4, 0.36, 3.0, c, 0.8, 1.0, 0.015 * k)
			fx.fire(o + Vector3(0, 0.4, 0), "ring", 20, 4.2, 1.1, 0.9)
		"w_moth1":
			if i < 10:
				fx.streak(a + UP, at + UP, 0.8, c, 0.42)
				fx.arc(at + UP, yaw, 1.7, c, 0.4, 3.4, Vector3(0.4, 0, 0.5 if randf() < 0.5 else -0.5))
				fx.sparks(at + UP, "star", 12, 1.6, c, 0.5, 0.3)
				fx.flash(at + UP, 1.5, c, 0.25, 6.0)
			else:
				big(o, 4.4, c, 0.8)
				lit("f_moth", at_(o + Vector3(0, 0.6, 0), yaw, 4.2), c, 0.9, 1.2)
				fx.sparks(o + UP, "ball", 40, 4.0, c, 1.3, 0.14)
		"w_moth2":
			fx.sparks(at + Vector3(0, 0.5, 0), "ball", 14, 3.2, c, 1.0, 0.12)
			fx.smoke(at, "ring", 9, 3.0, 1.3, Color(0.34, 0.14, 0.46), 1.2)
			fx.shock(at, 3.6, c, 0.7, 0.14)
			for k in 2:
				var u := randf() * TAU
				run("f_moth", at + Vector3(sin(u) * 3.0, 0.8, cos(u) * 3.0), at + Vector3(sin(u + 2.4) * 3.0, 1.7, cos(u + 2.4) * 3.0), 0.55, c, 0.75, 1.9)
		"w_lotus1":
			if i < 10:
				var e := lit("f_lotus", at_(at, i * 0.5, 1.5 + 1.1 * i), c, 1.5 - 0.3 * i, 1.5)
				e.grow = 0.5
				fx.shock(at, 2.0 + 1.1 * i, c, 0.6)
				fx.many("spike", "spike", "crown", 12 + 6 * i, fx.T(at, randf() * 6.0, 1.2 + 0.5 * i), fx.ICE, 1.5, Vector4(1.0, 0, 0, 0))
			else:
				big(at, rad, c, 1.2)
				lit("f_lotus", at_(at, 0.3, rad * 0.75), c, 0.75, 1.5).grow = 0.4
				fx.many("spike", "spike", "crown", 26, fx.T(at, randf() * 6.0, rad * 0.55), fx.ICE, 2.2, Vector4(1.0, 0, 0, 0))
				fx.beam(at, 1.1, 7.0, c, 0.9)
		"w_magma1":
			lane(a, b, rad, c, 1.0, 7)
			fx.many("spike", "spike", "row", 20, Transform3D(Basis(Vector3.UP, atan2(a.x - b.x, a.z - b.z)) * Basis.from_scale(Vector3(rad * 0.7, 1.4 + 0.3 * (i - 9 if i >= 10 else 0), a.distance_to(b))), a), fx.FIRE, 1.9, Vector4(1.5, 1, 0, 0))
			for k in 4: fx.fire(a.lerp(b, 0.2 + 0.22 * k), "up", 8, 1.6, 1.2, 1.0, fx.FIRE, 1.8, 0.05 * k)
			fx.rocks(a.lerp(b, 0.5), 34, 6.6, 0.19, c[0], 1.7, 1.7)
			fx.rush(c[1], 1.0, a.lerp(b, 0.5) + UP)
			fx.light(a.lerp(b, 0.4) + UP, c[0], 14.0)
		"w_magma2":
			big(at, 3.0, c, 1.1)
			for sg in [-1.0, 1.0]: fx.arc(at + Vector3(0, 1.2, 0) + r.global_basis.x.normalized() * 0.7 * sg, yaw + 0.6 * sg, 2.3, c, 0.5, 3.0, Vector3(0.9, 0, 1.3 * sg), 0.5)
			fx.fire(at, "up", 16, 1.8, 1.2, 1.0, fx.FIRE, 2.4)
		"w_tort1":
			big(o, 6.5, c, 1.4)
			lit("f_shell", at_(o + Vector3(0, -0.3, 0), yaw, 2.7), c, 0.45, 1.7).grow = 2.6
			for k in 8:
				var u := TAU * k / 8
				var p := o + Vector3(sin(u), 0, cos(u)) * 4.2
				if not fx.in_face(p, o): fx.beam(p, 0.5, 4.0, c, 0.8, 0.0, 0.02 * k)
		"w_tort2":
			if i == 0:
				var e := lit("f_snake", at_(at, 0.0, 1.55), c, 1.6, 1.5)
				e.turn = -4.0
				whirl(at + Vector3(0, 0.3, 0), 2.0, 3.6, c, 1.4, -8.0, 5.2)
			fx.shock(at, 3.8 - 0.4 * (i % 10), c, 0.4, 0.2)
			fx.sparks(at + Vector3(0, 0.6, 0), "ring", 10, 2.4, c, 0.5, 0.3)
			if i == 4: big(at, 3.4, c, 0.8)
		"w_bird1":
			if i < 10:
				big(at, 3.4, c, 1.1)
				lit("f_bird", at_(at + Vector3(0, 0.9, 0), yaw, 1.15), c, 0.7, 1.9)
				fx.fire(at, "ring", 18, 3.0, 1.3, 1.0)
			else:
				fx.fire(at, "ring", 22, rad * 0.9, 1.2, 0.9)
				fx.shock(at, rad, c, 0.6)
				if d.get("n", 1) == 1:
					for k in 9:
						var u := TAU * k / 9 + 0.3
						fx.beam(at + Vector3(sin(u), 0, cos(u)) * rad * 0.75, 0.4, 3.2, c, 0.8, 1.0, 0.015 * k)
					fx.rush(c[1], 0.8, at + UP)
				else: feathers(at, rad, c, 5)
				fx.light(at + UP, c[0], 11.0)
		"w_bird2":
			feathers(at, rad, c, 5)
			fx.shock(at, 2.6, c, 0.4)
			fx.fire(at, "ball", 6, 2.2, 0.8, 0.6)
			fx.light(at + UP, c[0], 7.0)
		"w_drag1":
			if way == "line":
				var u := (b - a).normalized()
				for q in 2: run("f_dragon", a + Vector3(0, 2.0, 0) - u * 0.5, a + Vector3(0, 1.7, 0) + u * a.distance_to(b) * 0.95, (1.65 if i < 10 else 1.95) * (1.0 - 0.06 * q), [c[0], c[1].lerp(c[0], 0.45 * q)], 0.80, 2.6) # one inside the other, so that it stands out
				lane(a, b, rad, c, 0.0, 7)
				for k in 5: fx.bolt(a.lerp(b, 0.2 * k) + Vector3(0, 2.6, 0), a.lerp(b, 0.2 * k + 0.16), 0.35, c, 0.4, 0.05 * k)
				fx.smoke(a.lerp(b, 0.5), "ring", 14, 3.0, 1.2, Color(0.46, 0.58, 0.78), 1.1)
				fx.rush(c[1], 0.9, a.lerp(b, 0.4) + UP)
				fx.light(a.lerp(b, 0.4) + UP, c[0], 14.0)
			else:
				big(at, rad, c, 1.0)
				var e := lit("f_dragon", at_(at + Vector3(0, 1.7, 0), yaw, 1.35), c, 0.9, 2.4)
				e.turn = 7.0
		"w_drag2":
			for k in 2:
				var u := randf() * TAU
				var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(0.6, 3.6)
				fx.bolt(at + Vector3(0, 3.4, 0), p, 0.5, c, 0.35, 0.06 * k)
				fx.crack(p, 0.8, c, 1.4, 0.06 * k)
			fx.sparks(at + Vector3(0, 0.3, 0), "ring", 12, 3.2, SEA, 0.5, 0.4)
			fx.shock(at, 4.0, c, 0.5, 0.14)
			fx.light(at + Vector3(0, 2.4, 0), c[0], 7.0)
		"w_tiger1":
			if way == "line":
				var m := a.lerp(b, 0.42) + Vector3(0, 1.2, 0)
				var last := i == 11
				for q in 2: lit("f_claw", at_(m + (b - a).normalized() * (0.5 * q), atan2(a.x - b.x, a.z - b.z), 1.7 if not last else 2.4, Vector3(-0.25, 0, 0.9 if i == 10 else (-0.25 if not last else 0.35))), c, 0.40 + 0.08 * q, 2.4)
				fx.streak(a + UP, b + UP, 1.1, c, 0.4)
				lane(a, b, rad * 0.8, c, 0.0, 4)
				fx.sparks(m, "star", 22, 3.0, c, 0.5, 0.7)
				if last:
					big(a.lerp(b, 0.45), 3.4, c, 1.2)
					lit("f_tiger", at_(a.lerp(b, 0.35) + Vector3(0, 1.7, 0), atan2(a.x - b.x, a.z - b.z), 2.0), c, 0.6, 1.5)
		"w_tiger2":
			if i < 10: big(at, 3.4, c, 1.1)
			else:
				fx.shock(at, rad, c, 0.5)
				for k in 5:
					var u := TAU * k / 5 + i
					var p := at + Vector3(sin(u), 0, cos(u)) * rad * 0.72
					fx.bolt(p + Vector3(0, 6.0, 0), p, 0.55, c, 0.4, 0.03 * k)
					fx.crack(p, 0.9, c, 1.6, 0.03 * k)
				fx.light(at + UP, c[0], 10.0)
		"w_spear":
			if i < 10 or rad > 6.0:
				big(o, rad, c, 1.1)
				for k in 10:
					var u := TAU * k / 10 + 0.2
					var p := o + Vector3(sin(u), 0, cos(u)) * rad * (0.75 if k % 2 == 0 else 0.45)
					if fx.in_face(p, o): continue
					fx.bolt(p + Vector3(randf() - 0.5, 8.0, randf() - 0.5), p, 0.8, c, 0.45, 0.025 * k)
					fx.crack(p, 1.2, c, 1.8, 0.025 * k)
			else:
				big(at, 3.4, c, 1.4)
				var e := lit("w_spear_z", at_(at + Vector3(0, 7.0, 0), yaw, 3.0, Vector3(PI, 0, 0)), c, 0.8, 2.0)
				e.v = Vector3(0, -26.0, 0)
				e.cut = 0.22
				fx.beam(at, 1.3, 9.0, c, 0.8)
				for k in 3: fx.bolt(at + Vector3(k - 1.0, 10.0, 0.4), at, 1.3, c, 0.5, 0.05 * k)
		"w_sea":
			if way == "line":
				for k in 6:
					var p := a.lerp(b, (k + 0.5) / 6.0)
					var e: Dictionary = fx.arc(p + Vector3(0, 0.7, 0), atan2(a.x - b.x, a.z - b.z), rad * 1.15, c, 0.6, 3.0, Vector3(0.9, 0, 0), 0.5, 0.05 * k)
					e.v = (b - a).normalized() * 6.0
					fx.smoke(p, "ring", 6, rad * 0.7, 1.2, Color(0.60, 0.82, 0.88), 0.9, 0.05 * k)
				fx.sparks(a.lerp(b, 0.5) + UP, "ball", 34, 4.0, c, 0.9, 0.3)
				fx.streak(a + UP, b + UP, rad, c, 0.55)
				fx.rush(c[1], 0.9, a.lerp(b, 0.4) + UP)
			else:
				for k in 4: whirl(at + Vector3(0, 0.15 + 0.35 * k, 0), 1.0 + 0.7 * k, 1.7 + 0.9 * k, c, 0.7, 9.0 - k, 5.0)
				fx.shock(at, 4.8, c, 0.5)
		"w_khop":
			if i < 10:
				fx.streak(a + UP, at + UP, 0.8, ZEUS, 0.42)
				fx.arc(at + UP, yaw, 1.8, ZEUS, 0.4, 3.6, Vector3(0.3, 0, 0.6 if randf() < 0.5 else -0.4))
				fx.smoke(at, "ring", 6, 1.4, 0.8, Color(0.62, 0.42, 0.20), 0.8)
			else:
				big(at, rad, ZEUS, 1.3)
				var e := lit("w_dagger_g", at_(at + Vector3(0, 5.0, 0), yaw + 0.5, 6.0, Vector3(PI, 0, 0.12)), c, 0.8, 1.9)
				e.v = Vector3(0, -16.0, 0)
				e.cut = 0.24
				fx.sigil(at, rad * 1.1, c, 1.6, 8.0)
				fx.beam(at, 1.2, 7.0, c, 0.8)
		"w_wand1":
			if way == "line":
				fx.more.lance(o + Vector3(0, 2.9, 0), b + Vector3(0, 0.3, 0), 0.40, ZEUS, 0.45)
				fx.more.lance(o + Vector3(0, 2.9, 0), b + Vector3(0, 0.3, 0), 0.75, c, 0.32)
				lane(a, b, rad, ZEUS, 1.0, 5)
				fx.fire(b, "ball", 10, 1.8, 1.0, 0.7)
				fx.light(a.lerp(b, 0.6) + UP, ZEUS[0], 10.0)
			else:
				big(at, rad, ZEUS, 1.2)
				fx.beam(at, 1.7, 9.0, ZEUS, 0.8, 0.4)
				fx.sigil(at, rad, c, 1.4, 12.0)
		"w_hamm":
			if way == "line":
				var back := i >= 10
				var p := a if not back else b
				var q := b if not back else a
				var e := run("w_sword_g", p + Vector3(0, 1.2, 0), q + Vector3(0, 1.2, 0), 2.6, c, 0.42, 2.2)
				e.turn = 0.0
				for k in 6: fx.later(0.06 * k, func(): whirl(p.lerp(q, (k + 0.5) / 6.0) + Vector3(0, 1.2, 0), 0.7, 1.5, c, 0.3, 16.0, 4.6, Vector3(PI / 2, 0, 0)))
				for k in 5: fx.bolt(p.lerp(q, k / 5.0) + UP, p.lerp(q, (k + 1) / 5.0) + UP * (0.4 + randf()), 0.6, c, 0.4, 0.06 * k)
				lane(a, b, rad, c, 0.0, 5)
			else:
				big(at, rad, c, 1.4)
				for k in 7:
					var u := TAU * k / 7
					var p := at + Vector3(sin(u), 0, cos(u)) * rad * 0.7
					if not fx.in_face(p, o): fx.bolt(p + Vector3(0, 7.0, 0), p, 0.7, c, 0.45, 0.02 * k)
		"w_gung":
			if i < 10:
				for k in 2:
					var u := randf() * TAU
					var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(0.3, 3.8)
					spear(p, 1.5, c, 0.28, 0.04 * k)
			elif rad < 5.0:
				var e := lit("w_gungnir", at_(at + Vector3(0, 9.5, 0), yaw, 5.0, Vector3(PI, 0, 0)), c, 1.0, 2.1)
				e.v = Vector3(0, -40.0, 0)
				e.cut = 0.19
				big(at, rad, c, 1.5)
				fx.beam(at, 1.5, 9.0, c, 0.9)
				fx.many("spike", "spike", "crown", 22, fx.T(at, 0.0, 2.2), fx.ICE, 2.2, Vector4(1.0, 0, 0, 0))
			else:
				big(at, rad, c, 1.0)
				circle("f_rune", at + Vector3(0, 1.0, 0), 7, 4.4, 0.6, c, 1.0)
		"w_reap":
			if i < 10:
				fx.shock(o, 5.8, c, 0.6)
				fx.sparks(o + UP, "ring", 34, 5.0, c, 0.7, 0.7)
				fx.light(o + UP, c[0], 11.0)
				fx.rush(c[1], 0.8, o + UP)
			else:
				big(o, 6.2, c, 1.0)
				circle("f_skull", o + Vector3(0, 0.4, 0), 8, 3.6, 0.55, c, 0.9, Vector3.ZERO, 0.0, 1.4)
		"w_fang1":
			if i < 10:
				var m := at + UP
				lit("f_claw", at_(m, yaw, 1.5, Vector3(0, 0, 0.8)), c, 0.4, 2.3)
				lit("f_claw", at_(m, yaw, 1.5, Vector3(0, 0, -0.8)), c, 0.45, 2.3, 0.05)
				fx.flash(m, 2.4, c, 0.4, 8.0)
				fx.sparks(m, "star", 24, 3.0, c, 0.6, 0.6)
			else:
				circle("f_hand", at + Vector3(0, -1.0, 0), 3 + (i - 10) * 2, 0.8 + 0.8 * (i - 10), 1.0 + 0.25 * (i - 10), c, 0.75, Vector3(-0.2, 0, 0), 0.0, 1.5)
				fx.shock(at, rad, c, 0.5)
				fx.crack(at, rad * 0.6, c, 1.8)
				fx.smoke(at, "ring", 10, rad * 0.8, 1.1, Color(0.10, 0.28, 0.16), 1.1)
				if i == 12: big(at, rad, c, 1.0)
	return true

func spear(p: Vector3, s: float, c: Array, dur: float, wait := 0.0) -> void:
	var e := lit("w_gungnir", at_(p + Vector3(0, 7.0, 0), randf() * TAU, s, Vector3(PI, 0, 0)), c, 0.8, 2.0, wait)
	e.v = Vector3(0, -7.0 / dur, 0)
	e.cut = dur
	fx.crack(p, 0.9, c, 1.5, wait + dur)
	fx.shock(p, 1.5, c, 0.4, 0.2, wait + dur)
	fx.flash(p + Vector3(0, 0.4, 0), 1.2, c, 0.25, 7.0, wait + dur)

func feathers(at: Vector3, rad: float, c: Array, n: int) -> void:
	for k in n:
		var u := randf() * TAU
		var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(0.2, rad)
		var e := lit("f_feather", at_(p + Vector3(0, 4.6, 0), randf() * TAU, 1.1, Vector3(-PI / 2, 0, 0)), c, 0.8, 2.1, 0.02 * k)
		e.v = Vector3(0, -17.0, 0)
		e.cut = 0.26
		fx.fire(p, "up", 3, 0.5, 0.8, 0.6, fx.FIRE, 0.9, 0.02 * k + 0.26)

# ---------------------------------------------------------------- what flies
const FLY := {"w_moth1": ["f_moth", 0.34], "w_lotus2": ["f_petal", 0.95], "w_bird1": ["f_feather", 0.80], "w_tiger1": ["f_sword", 1.45], "w_reap": ["w_souling", 1.2], "w_fang1": ["f_skull", 0.42]}
func shot(id: String) -> Node3D:
	if not FLY.has(id): return null
	var o := Node3D.new()
	fx.add_child(o)
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/%s/%s.res" % ["gods" if FLY[id][0] == "w_souling" else "sets", FLY[id][0]])
	m.material_override = fx._mat("soul")
	m.layers = 3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3.ONE * FLY[id][1]
	for q in [["c1", OF[id][0]], ["c2", OF[id][1]], ["p", Vector4(2.1, 0, 0, 0)], ["t", 0.0]]:
		m.set_instance_shader_parameter(q[0], q[1])
	o.add_child(m)
	return o

## The light round somebody who wears a whole set. Called every frame.
func aura(h, r: Node3D) -> void:
	var k := "set%d" % h.id
	if h.whole == "" or h.god_t > 0.0:
		fx.drop(k)
		return
	if r.get_meta("aura", "") != h.whole:
		fx.drop(k)
		r.set_meta("aura", h.whole)
	fx.hold(k, r, func():
		if fx.swarm.AURA.has(h.whole): return fx.swarm.ring(h.whole)
		var c: Array = AURA[h.whole]
		return [fx.put("floor", "sigil", fx.T(Vector3(0, 0.05, 0), 0, 1.05), c, 1.0, Vector4({"lion": 12.0, "moth": 4.0, "lotus": 8.0, "magma": 5.0, "tort": 6.0, "bird": 8.0, "drag": 6.0, "tiger": 4.0, "zeus": 12.0, "ra": 8.0, "odin": 3.0, "death": 6.0}[h.whole], 1, 0, 0))])
