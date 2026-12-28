extends "res://scripts/fx/arms.gd"
## Light and noise of the nano weapons: how the suit closes and opens, how the wings come out, and the skills.
const Nano = preload("res://scripts/play/nano.gd")
const Suit = preload("res://scripts/body/suit.gd")
## what the body does, sound, how loud, pitch (whirl: turns, seconds), as in show.gd
const ACT := {"n_demon1": ["charge", "shadow", 0, 1.3], "n_demon2": ["cast", "blades", 0, 1.5], "n_demon3": ["whirl", "shadow", 0, 0.8, 1.0, 0.45], "n_demon4": ["charge", "roar", -3, 1.3],
	"n_rose1": ["call", "light", 0, 1.4], "n_rose2": ["cast", "charge", 0, 1.2], "n_rose3": ["call", "heal", 0, 1.0], "n_rose4": ["big", "light", 0, 0.7],
	"n_flare1": ["shield", "roar", -2, 0.7], "n_flare2": ["cast", "charge", -4, 0.6], "n_flare3": ["big", "charge", 0, 0.5], "n_flare4": ["smash", "roar", 0, 0.6],
	"n_volt1": ["charge", "zap", 0, 1.6], "n_volt2": ["cast", "zap", 0, 0.8], "n_volt3": ["whirl", "storm", 0, 1.3, 3.0, 1.2], "n_volt4": ["rise", "thunder", 0, 1.3]}
## what is heard and felt when it lands
const FALL := {"n_demon1": ["crit", -3, 1.2, 0.4], "n_demon2": ["zap", -8, 1.6, 0.15], "n_demon3": ["swing2", -4, 0.8, 0.3], "n_demon4": ["crit", 1, 0.7, 1.0],
	"n_rose1": ["light", -8, 1.8, 0.15], "n_rose2": ["thunder", 0, 1.5, 1.0], "n_rose3": ["light", -2, 1.0, 0.4], "n_rose4": ["light", -4, 0.8, 0.5], "n_flare1": ["slam", 1, 0.7, 1.1], "n_flare2": ["bash", -8, 1.6, 0.15], "n_flare3": ["burn", -2, 0.7, 0.6], "n_flare4": ["slam", 2, 0.5, 1.4],
	"n_volt1": ["zap", -1, 1.3, 0.6], "n_volt2": ["zap", -3, 1.0, 0.35], "n_volt3": ["swing1", -6, 1.4, 0.15], "n_volt4": ["thunder", 0, 1.1, 1.3]}
static func col_of(id: String) -> Array: return Nano.NANO[Nano.kind_of(id)].col

# ---------------------------------------------------------------- putting on, taking off
func close(k: String, r: Node3D) -> void:
	var c: Array = Nano.NANO[k].col
	var o := r.global_position
	fx.sigil(o, 2.2, c, 1.5, 6.0)
	fx.dim(0.45, 0.9)
	fx.sparks(o + UP, "up", 30, 3.0, c, 1.2, 0.2)
	for i in 5: # rings that climb while the plates come in
		fx.later(0.05 + 0.17 * i, func():
			if not is_instance_valid(r): return
			var p := r.global_position + Vector3(0, 0.15 + 0.48 * i, 0)
			whirl(p, 0.75, 1.25, c, 0.5, 13.0 if i % 2 == 0 else -13.0, 5.6)
			fx.sparks(p, "ball", 9, 1.3, c, 0.35, 0.14))
func shut(k: String, r: Node3D) -> void:
	var c: Array = Nano.NANO[k].col
	var o := r.global_position
	fx.flash(o + UP, 3.2, c, 0.35, 11.0)
	fx.shock(o, 5.4, c, 0.6, 0.24)
	fx.shock(o, 3.0, c, 0.45, 0.3, 0.06)
	fx.crack(o, 2.0, c, 1.8)
	fx.sparks(o + UP, "ball", 36, 3.4, c, 0.7, 0.45)
	fx.smoke(o, "ring", 12, 2.8, 1.1, Color(0.45, 0.46, 0.52), 0.9)
	fx.light(o + UP, c[0], 12.0)
	fx.rush(c[1], 0.8, o + UP)
func open(k: String, r: Node3D) -> void:
	var c: Array = Nano.NANO[k].col
	var o := r.global_position
	fx.sparks(o + UP, "ball", 34, 2.4, c, 0.8, 0.16)
	fx.shock(o, 2.2, c, 0.4)
	whirl(o + Vector3(0, 0.6, 0), 0.6, 1.5, c, 0.5, 8.0)
	whirl(o + Vector3(0, 1.4, 0), 0.6, 1.4, c, 0.5, -8.0)
## the wings alone
func wings_out(k: String, r: Node3D) -> void:
	var c: Array = Nano.NANO[k].col
	var o := r.global_position
	fx.sigil(o, 1.7, c, 0.9, 6.0)
	fx.sparks(o + UP, "ball", 26, 1.7, c, 0.7, 0.14)
	fx.flash(o + UP, 1.8, c, 0.3, 8.0)

# ---------------------------------------------------------------- what flies
func shot(id: String) -> Node3D:
	if not id.begins_with("n_"): return null
	var k := Nano.kind_of(id)
	var c: Array = Nano.NANO[k].col
	var o := Node3D.new()
	fx.add_child(o)
	var big_: float = {"n_flare2": 0.75, "n_demon2": 1.1}.get(id, 0.95)
	for q in [["line", "streak", Vector3(0.9, 1, 1.7 * big_), 1.7 * big_, Vector4(1, 0.30 * big_, 0, 0), c], ["line", "streak", Vector3(0.9, 1, 0.9 * big_), 0.9 * big_, Vector4(1, 0.15 * big_, 0, 0), [Color.WHITE, c[0]]], ["card", "orb", Vector3.ONE * 0.17 * big_, 0.0, Vector4(2, 0, 0, 0), c]]:
		var n := MeshInstance3D.new()
		n.mesh = fx._form(q[0])
		n.material_override = fx._mat(q[1])
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
		n.transform = Transform3D(Basis.from_scale(q[2]), Vector3(0, 0, q[3]))
		for x in [["c1", q[5][0]], ["c2", q[5][1]], ["p", q[4]], ["seed", randf()], ["t", 0.25]]: n.set_instance_shader_parameter(x[0], x[1])
		o.add_child(n)
	return o
func trace(id: String, at: Vector3, was: Vector3) -> void:
	if fx.lite or was.distance_to(at) > 3.0: return
	if id in ["n_demon2", "n_rose1", "n_flare2"]: fx.streak(at, was, 0.16, col_of(id), 0.28)

func feathers(at: Vector3, rad: float, c: Array, n: int) -> void: # of light alone, nothing burns
	for k in n:
		var u := randf() * TAU
		var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(0.2, rad)
		var e := lit("f_feather", at_(p + Vector3(0, 4.6, 0), randf() * TAU, 1.1, Vector3(-PI / 2, 0, 0)), c, 0.8, 2.1, 0.02 * k)
		e.v = Vector3(0, -17.0, 0)
		e.cut = 0.26

# ---------------------------------------------------------------- skills
## A thick ray: a wide coloured one, a white one inside, light that runs along the ground.
func ray(a: Vector3, b: Vector3, w: float, c: Array, dur := 0.4) -> void:
	fx.streak(a, b, w * 1.5, c, dur)
	fx.streak(a, b, w * 0.6, [Color.WHITE, c[0]], dur * 1.1)
	fx.flash(a, w * 1.5, c, dur * 0.7, 9.0)
	fx.flash(b, w * 1.3, c, dur * 0.6, 7.0)
func pillar(p: Vector3, w: float, h: float, c: Array, wait := 0.0) -> void:
	fx.beam(p, w, h, c, 0.55, 0.0, wait)
	fx.beam(p, w * 0.4, h, [Color.WHITE, c[0]], 0.45, 0.0, wait)
	fx.shock(p, w * 3.4, c, 0.45, 0.24, wait)
func cast(id: String, r: Node3D, yaw: float, at: Vector3) -> bool:
	if not id.begins_with("n_"): return false
	var c := col_of(id)
	var o := r.global_position
	var side := Basis(Vector3.UP, yaw)
	fx.dim(0.45, 0.5)
	fx.sigil(o, 1.9, c, 0.8, 6.0)
	match id:
		"n_rose2":
			var m := o + side * Vector3(0.2, 1.4, -1.0)
			for i in 4: fx.put("card", "flash", fx.T(m, 0, 0.7 + 0.5 * i), c, 0.35, Vector4(10, 0.6, 0, 0), 0.07 * i)
			for i in 3: whirl(m + side * Vector3(0, 0, -0.45 * i), 0.35 + 0.22 * i, 0.65 + 0.3 * i, c, 0.55, 12.0, 5.4, Vector3(PI / 2, 0, 0))
		"n_rose3":
			fx.more.glyphs(o, 4.5, c, 1.7)
			for i in 6: pillar(o + Vector3(sin(i * TAU / 6), 0, cos(i * TAU / 6)) * 2.6, 0.18, 3.0, c, 0.04 * i)
			if id == "n_rose3": feathers(o, 3.0, c, 9)
		"n_rose4", "n_flare3":
			fx.sigil(at + Vector3(0, 8.0, 0), 5.0, c, 2.0, 8.0)
			fx.sigil(at, 4.6, c, 2.0, 8.0)
			for i in 3: whirl(at + Vector3(0, 8.0 - 0.3 * i, 0), 2.0 + i, 3.0 + i, c, 1.6, 5.0 - 2.5 * i, 5.6)
			if id == "n_flare3": for i in 8: fx.streak(o + UP, o + Vector3(randf_range(-2, 2), 8.0, randf_range(-2, 2)), 0.4, c, 0.5, 0.05 * i)
		"n_demon1", "n_demon4", "n_volt1", "n_volt4", "n_flare1", "n_flare4":
			for i in 4: fx.later(0.03 + i * 0.07, func(): if is_instance_valid(r): fx.ghost(r, c, 0.35, 0.8))
			fx.shock(o, 2.6, c, 0.4)
			fx.fire(o + side * Vector3(0, 0.4, 0.5), "ball", 8, 0.8, 0.8, 0.5, [c[0], c[1]], 0.5)
			if id in ["n_flare4", "n_volt4"]: fx.beam(o, 0.7, 7.0, c, 0.5)
		_:
			fx.flash(o + UP, 1.8, c, 0.3, 8.0)
			fx.sparks(o + UP, "ball", 14, 1.6, c, 0.5, 0.25)
	return true
func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d := {}) -> bool:
	if not id.begins_with("n_"): return false
	var c := col_of(id)
	var i: int = d.get("i", 0)
	var last := i >= 10
	var o := r.global_position
	var a: Vector3 = d.get("from", o)
	var b: Vector3 = d.get("to", at)
	var any := func(k: float) -> Vector3: return at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * rad * k
	match id:
		"n_rose2":
			var m := a + (b - a).normalized() * 1.0 + Vector3(0, 1.4, 0)
			ray(m, b + Vector3(0, 0.9, 0), 2.0, c, 0.6)
			lane(a, b, rad, c, 0.0, 9)
			for q in 4: whirl(m.lerp(b, 0.10 + 0.24 * q) + Vector3(0, 0.4, 0), 0.6, 1.5, c, 0.6, 7.0, 5.6, Vector3(PI / 2, yaw, 0))
			feathers(a.lerp(b, 0.4), 3.0, c, 8)
			fx.rush(c[0], 0.9, a.lerp(b, 0.4) + UP)
		"n_rose3":
			big(at, rad, c, 0.9)
			for q in 8: pillar(at + Vector3(sin(q * TAU / 8), 0, cos(q * TAU / 8)) * rad * 0.7, 0.28, 4.0, c, 0.015 * q)
		"n_rose4":
			if last:
				big(at, rad, c, 1.4)
				pillar(at, 2.2, 14.0, c)
				if id == "n_rose4": feathers(at, rad, c, 12)
			else:
				var p: Vector3 = any.call(0.75)
				pillar(p, 0.55, 12.0, c)
				fx.crack(p, 1.4, c, 1.4)
				fx.sparks(p, "up", 8, 2.0, c, 0.5, 0.3)
		"n_demon1":
			fx.streak(a + UP, at + UP, 0.8, c, 0.35)
			for q in 2: fx.arc(at + UP, yaw + q * 1.6, 1.7, c, 0.30, 4.0, Vector3(0, 0, 0.8 - 1.6 * q), 0.45, 0.03 * q)
			fx.flash(at + UP, 1.8, c, 0.22, 8.0)
		"n_demon3":
			for q in 3: fx.arc(o + Vector3(0, 0.6 + 0.5 * q, 0), randf() * TAU, rad * (0.55 + 0.18 * q), c, 0.35, 3.0, Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), 0.4, 0.02 * q)
			whirl(o + Vector3(0, 0.3, 0), rad * 0.95, rad * 0.45, c, 0.35, -9.0, 5.2)
		"n_demon4", "n_volt1":
			if not last:
				fx.arc(at + UP, yaw, rad * 0.9, c, 0.45, 5.4, Vector3(0, 0, 0.5), 0.5)
				fx.streak(a + UP, at + UP, 1.5, c, 0.5)
				fx.flash(at + UP, 2.6, c, 0.3, 10.0)
				fx.crack(at, 1.8, c, 1.6)
				if id == "n_volt1": for q in 4: fx.bolt(at + Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2)), at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.4, c, 0.35, 0.02 * q)
			else:
				big(at, rad, c, 1.0)
				for q in 5: fx.arc(at + Vector3(0, 0.5 + 0.35 * q, 0), q * 1.3, rad * 0.8, c, 0.4, 3.6, Vector3(0.3 * sin(q * 2.0), 0, 0.5 * cos(q * 2.0)), 0.4, 0.04 * q)
		"n_flare1":
			big(at, rad, c, 1.0)
			fx.put("ball", "dome", Transform3D(Basis.from_scale(Vector3.ONE * 1.8), at + UP), c, 0.35, Vector4(0.9, 0.8, 0, 0))
		"n_flare3":
			var p: Vector3 = any.call(0.75)
			fx.streak(p + Vector3(randf_range(-3, 3), 9.0, randf_range(-3, 3)), p, 0.7, c, 0.3)
			fx.fire(p, "ring", 9, 1.6, 1.0, 0.7)
			fx.shock(p, 2.4, c, 0.4)
			fx.rocks(p, 7, 3.6, 0.12, c[0], 1.2, 1.1)
			fx.smoke(p, "ball", 5, 1.2, 1.0, Color(0.28, 0.28, 0.30), 0.9)
		"n_flare4", "n_volt4":
			big(at, rad, c, 1.5 if not last else 0.9)
			if id == "n_flare4": fx.fire(at, "ring", 20, rad * 0.8, 1.3, 0.9)
			else: for q in 6: fx.bolt(at + Vector3(sin(q * TAU / 6) * rad * 0.7, 9.0, cos(q * TAU / 6) * rad * 0.7), at + Vector3(sin(q * TAU / 6), 0, cos(q * TAU / 6)) * rad * 0.6, 0.7, c, 0.45, 0.03 * q)
			if id == "n_flare4": fx.many("spike", "spike", "crown", 18, fx.T(at, 0.0, rad * 0.45), c, 1.1, Vector4(1.0, 0, 0, 0))
			else: fx.streak(at + Vector3(0, 13.0, 0) - r.global_basis.z * -4.0, at, 2.6, c, 0.5)
		"n_volt2":
			fx.bolt(a + UP, at + UP, 0.7, c, 0.4)
			fx.bolt(a + UP * 1.2, at + UP * 0.8, 0.4, [Color.WHITE, c[0]], 0.3)
			fx.bolt(at + Vector3(randf_range(-1, 1), 7.0, randf_range(-1, 1)), at, 0.5, c, 0.35, 0.03)
			fx.flash(at + UP, 1.6, c, 0.25, 8.0)
		"n_volt3":
			for q in 4: fx.arc(o + Vector3(0, 0.7 + 0.3 * (q % 2), 0), yaw + q * PI / 2 + i * 0.7, rad * 0.75, c, 0.30, 1.5, Vector3(0, 0, 0.15), 0.42)
			fx.bolt(o + Vector3(0, 1.0, 0), o + Vector3(sin(i * 1.7), 0.4, cos(i * 1.7)) * rad * 0.9, 0.3, c, 0.3)
		_: return false
	return true
