extends "res://scripts/fx/arms.gd"
## How the servants come and go, bite, spit and use their skills.
const Pets = preload("res://scripts/play/pets.gd")
## what the beast does with its body: move, seconds, sound, how loud, pitch
const MOVE := {"sv_wolf1": ["leap", 0.42, "roar", -4, 1.5], "sv_wolf2": ["roar", 1.1, "roar", 0, 1.7], "sv_tiger1": ["bite", 0.20, "charge", -5, 2.0], "sv_tiger2": ["roar", 1.0, "roar", 0, 1.1], "sv_horse1": ["roar", 0.6, "shadow", 0, 0.7], "sv_horse2": ["roar", 0.8, "poison", 0, 0.7],
	"sv_qilin1": ["roar", 0.9, "heal", 0, 0.9], "sv_qilin2": ["roar", 0.7, "light", 0, 0.7], "sv_pega1": ["roar", 0.6, "light", 0, 1.4], "sv_pega2": ["roar", 0.9, "charge", 0, 1.2], "sv_sphinx1": ["bite", 0.30, "charge", 0, 1.4], "sv_sphinx2": ["roar", 0.8, "storm", 0, 0.6],
	"sv_bird1": ["leap", 0.46, "fire", 0, 1.3], "sv_bird2": ["roar", 1.0, "heal", 0, 1.3], "sv_drag1": ["bite", 0.34, "roar", 0, 0.75], "sv_drag2": ["roar", 1.1, "storm", 0, 0.65], "sv_lava1": ["bite", 0.36, "roar", 0, 0.6], "sv_lava2": ["roar", 1.2, "meteor", 0, 0.7]}
## what is heard and felt when it lands: sound, how loud, pitch, how much the picture shakes
const LAND := {"sv_wolf1": ["ice", 0, 1.0, 0.6], "sv_wolf2": ["ice", -2, 0.7, 0.5], "sv_tiger1": ["zap", -2, 1.0, 0.3], "sv_tiger2": ["thunder", -2, 1.2, 0.8], "sv_horse1": ["slam", -2, 0.8, 0.8], "sv_horse2": ["shadow", -4, 1.2, 0.2], "sv_qilin1": ["light", -4, 1.2, 0.1], "sv_qilin2": ["bash", -1, 0.8, 0.5],
	"sv_pega1": ["swing_big", 0, 1.2, 0.6], "sv_pega2": ["thunder", -5, 1.5, 0.35], "sv_sphinx1": ["burn", -2, 1.2, 0.5], "sv_sphinx2": ["slam", -4, 0.6, 0.6], "sv_bird1": ["burn", 0, 0.9, 0.7], "sv_bird2": ["burn", 1, 0.7, 0.8], "sv_drag1": ["zap", -1, 0.8, 0.6], "sv_drag2": ["thunder", -4, 0.8, 0.6], "sv_lava1": ["burn", 1, 0.6, 0.7], "sv_lava2": ["slam", 0, 0.8, 0.9]}
## what it throws: mesh, size
const SPIT := {"wolf": ["f_petal", 1.1], "tiger": ["f_claw", 0.42], "horse": ["f_skull", 0.46], "qilin": ["f_petal", 1.2], "pega": ["f_feather", 0.9], "sphinx": ["f_feather", 0.9], "bird": ["f_feather", 1.1], "drag": ["f_drop", 0.9], "lava": ["f_drop", 1.2]}

static func kind_of(id: String) -> String: return id.substr(3, id.length() - 4)
static func col_of(id: String) -> Array: return Pets.PET[kind_of(id)].col

## The beast itself, made of light.
func soul(k: String, xf: Transform3D, c: Array, dur: float, bright := 1.4, wait := 0.0) -> Dictionary:
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/beasts/%s_soul.res" % k)
	m.layers = 3
	m.lod_bias = 0.35
	return fx._add(m, "soul", xf, c, dur, Vector4(bright, 0, 0, 0), wait)
func soul_run(k: String, a: Vector3, b: Vector3, s: float, c: Array, dur: float, wait := 0.0) -> void:
	var d := b - a
	var e := soul(k, at_(a, atan2(-d.x, -d.z), s), c, dur, 2.3, wait)
	e.v = d / dur

# ---------------------------------------------------------------- coming and going
func come(k: String, o: Vector3, yaw: float) -> void:
	var c: Array = Pets.PET[k].col
	fx.more.glyphs(o, 2.6, c, 1.3)
	fx.sigil(o, 3.0, c, 1.4, 8.0)
	fx.beam(o, 1.3, 7.0, c, 0.9, 1.0 if k in ["bird", "lava", "horse"] else 0.0)
	fx.shock(o, 4.0, c, 0.7)
	for i in 3: whirl(o + Vector3(0, 0.4 + 0.7 * i, 0), 1.2, 2.2 - 0.3 * i, c, 0.8, 9.0 - 2.0 * i, 4.8, Vector3(0.12 * i, 0, 0.08))
	fx.sparks(o + UP, "up", 26, 3.4, c, 1.1, 0.35)
	fx.flash(o + UP, 3.0, c, 0.45, 9.0)
	fx.light(o + UP, c[0], 10.0)
	match k:
		"wolf": fx.many("spike", "spike", "crown", 16, fx.T(o, 0.0, 1.8), fx.ICE, 1.3, Vector4(1.0, 0, 0, 0))
		"tiger", "pega", "drag":
			for i in 5: fx.bolt(o + Vector3(sin(i * 1.26) * 2.4, 7.0, cos(i * 1.26) * 2.4), o + Vector3(sin(i * 1.26) * 1.4, 0, cos(i * 1.26) * 1.4), 0.4, c, 0.45, 0.04 * i)
		"horse": circle("f_hand", o + Vector3(0, -0.5, 0), 6, 2.0, 0.6, c, 1.0, Vector3.ZERO, 0.0, 0.7)
		"qilin": lit("f_lotus", at_(o, yaw, 2.2), c, 0.9, 1.3).grow = 0.5
		"sphinx": fx.smoke(o, "ring", 18, 3.0, 1.3, Color(0.62, 0.42, 0.20), 1.3)
		"bird", "lava": fx.fire(o, "ring", 20, 2.8, 1.2, 1.0)
func leave(k: String, o: Vector3, yaw: float) -> void:
	var c: Array = Pets.PET[k].col
	fx.sigil(o, 2.4, c, 0.9, 8.0)
	fx.shock(o, 2.8, c, 0.5)
	fx.sparks(o + UP, "up", 26, 3.4, c, 1.0, 0.3)
	fx.beam(o, 0.8, 5.0, c, 0.6)
	soul(k, at_(o, yaw, 1.0), c, 0.55, 1.3).v = Vector3(0, 2.6, 0)

## What it leaves behind while it carries somebody fast.
func wake(k: String, r: Node3D, v: Vector3, low: bool) -> void:
	var c: Array = Pets.PET[k].col
	var o := r.global_position
	var n := v.normalized()
	var side := n.cross(Vector3.UP).normalized()
	if low:
		fx.crack(o - n * 0.6 + side * randf_range(-0.3, 0.3), 0.42, c, 0.7)
		if k in ["bird", "lava", "horse"]: fx.fire(o - n * 0.8, "up", 2, 0.4, 0.5, 0.5, [c[0], c[1]], 0.6)
		return
	for s in [-1.0, 1.0]:
		var p: Vector3 = o + side * s * (0.34 if k in ["wolf", "tiger", "qilin", "horse", "drag"] else 1.5) + Vector3(0, 0.25 if k in ["wolf", "tiger", "qilin", "horse", "drag"] else 1.2, 0)
		fx.streak(p, p - v * 0.15, 0.26, c, 0.55)
	if k in ["wolf", "tiger", "qilin", "horse"]: fx.put("floor", "shock", fx.T(o + Vector3(0, 0.02, 0), 0.0, 0.8), c, 0.4, Vector4(0.3, 1, 0, 0)) # a step on the air
	elif k in ["bird", "lava"]: fx.fire(o + UP, "ball", 2, 0.8, 0.6, 0.6, [c[0], c[1]], 0.2)

## A bite or a blow with the paw; from a distance it spits.
func bite(k: String, r: Node3D, yaw: float, last: bool, far: bool) -> void:
	var c: Array = Pets.PET[k].col
	var p: Vector3 = r.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 1.0, -1.9)
	if far:
		fx.flash(p, 1.2, c, 0.25, 8.0)
		return
	lit("f_claw", at_(p, yaw, 0.95 if not last else 1.45, Vector3(-0.2, 0, 0.6 if randf() < 0.5 else -0.6)), c, 0.30, 2.2)
	if last: fx.shock(p - Vector3(0, 0.95, 0), 2.2, c, 0.4)
	fx.sparks(p, "ball", 10, 1.4, c, 0.4, 0.4)
func spit(k: String, at: Vector3) -> void:
	fx.flash(at, 1.3, Pets.PET[k].col, 0.22, 8.0)
func shot(id: String) -> Node3D:
	var q: Array = SPIT[kind_of(id)]
	var c := col_of(id)
	var o := Node3D.new()
	fx.add_child(o)
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/sets/%s.res" % q[0])
	m.material_override = fx._mat("soul")
	m.layers = 3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3.ONE * q[1]
	for x in [["c1", c[0]], ["c2", c[1]], ["p", Vector4(2.1, 0, 0, 0)], ["t", 0.0]]: m.set_instance_shader_parameter(x[0], x[1])
	o.add_child(m)
	return o
func trace(id: String, at: Vector3, was: Vector3) -> void:
	if was.distance_to(at) < 3.4: fx.streak(at, was + (was - at) * 0.3, 0.42, col_of(id), 0.38)

# ---------------------------------------------------------------- skills
func cast(id: String, r: Node3D, yaw: float, at: Vector3) -> bool:
	var c := col_of(id)
	var k := kind_of(id)
	var o := r.global_position
	var side := Basis(Vector3.UP, yaw)
	var head := o + side * Vector3(0, 1.4, -1.6)
	fx.dim(0.5, 0.6)
	fx.sigil(o, 2.6, c, 1.0, 7.0)
	match id:
		"sv_wolf1":
			fx.shock(o, 2.4, c, 0.4)
			for i in 3: fx.later(0.06 + i * 0.10, func(): if is_instance_valid(r): fx.ghost(r, c, 0.4, 0.8))
		"sv_wolf2":
			var e: Dictionary = fx.put("card", "orb", fx.T(o + Vector3(0, 5.6, 0), 0, 1.15), c, 1.6, Vector4(3, 1, 0, 0)) # the moon
			e.v = Vector3(0, 0.3, 0)
			fx.more.glyphs(o, 5.0, c, 1.6)
			for i in 3: fx.put("card", "flash", fx.T(head, 0, 1.6 + i), c, 0.5, Vector4(12, 0.6, 0, 0), 0.12 * i)
		"sv_tiger1":
			fx.flash(head, 2.0, c, 0.35, 10.0)
			for i in 4: fx.bolt(o + Vector3(sin(i * 1.6) * 2.4, 5.0, cos(i * 1.6) * 2.4), head, 0.36, c, 0.35, 0.04 * i)
		"sv_tiger2":
			lit("f_tiger", at_(o + Vector3(0, 3.0, 0) + side.z * 0.4, yaw, 1.25), c, 0.9, 1.5)
			fx.more.glyphs(o, 4.4, c, 1.5)
		"sv_horse1":
			fx.fire(o, "ring", 14, 2.0, 0.9, 0.7, [c[0], c[1]], 0.8)
			circle("f_skull", o + Vector3(0, 0.8, 0), 5, 2.2, 0.4, c, 0.6, Vector3.ZERO, 0.0, 1.4)
		"sv_horse2":
			fx.more.glyphs(o, 3.0, c, 1.6)
			whirl(o + Vector3(0, 2.4, 0), 0.8, 2.0, c, 1.0, -9.0, 5.0, Vector3(1.3, 0, 0))
			fx.smoke(o, "ring", 14, 3.0, 1.2, Color(0.08, 0.28, 0.12), 1.4)
		"sv_qilin1":
			fx.more.glyphs(o, 5.0, c, 1.8)
			lit("f_lotus", at_(o + Vector3(0, 0.05, 0), yaw, 2.0), c, 1.2, 1.2).grow = 0.5
			fx.shock(o, 9.0, c, 1.0, 0.18)
			fx.sparks(o + UP, "up", 40, 6.0, c, 1.6, 0.22)
			for i in 8:
				var a := TAU * i / 8
				fx.beam(o + Vector3(sin(a), 0, cos(a)) * 3.6, 0.16, 3.6, c, 1.2, 0.0, 0.05 * i)
		"sv_qilin2": fx.more.glyphs(at, 4.4, c, 1.9)
		"sv_pega1":
			fx.shock(o, 3.4, c, 0.5)
			fx.sparks(o + UP, "ball", 26, 3.0, c, 0.8, 0.3)
			circle("f_feather", o + Vector3(0, 1.6, 0), 8, 2.0, 0.8, c, 0.7, Vector3(0.6, 0, 0), 0.0, 1.2)
		"sv_pega2":
			fx.sigil(at + Vector3(0, 7.0, 0), 4.2, c, 1.8, 8.0)
			fx.sigil(at, 3.8, c, 1.8, 8.0)
			fx.crack(o - side.z * 1.2, 1.6, c, 1.4)
		"sv_sphinx1":
			var e: Dictionary = fx.put("card", "orb", fx.T(o + Vector3(0, 3.6, 0), 0, 0.9), c, 1.1, Vector4(3, 1, 0, 0))
			e.v = Vector3(0, 0.2, 0)
			fx.flash(head, 2.4, c, 0.8, 14.0)
		"sv_sphinx2":
			fx.more.glyphs(at, 5.0, c, 2.0)
			fx.smoke(at, "ring", 16, 4.4, 1.5, Color(0.62, 0.42, 0.20), 1.6)
		"sv_bird1":
			fx.fire(o, "ring", 14, 2.4, 1.0, 0.8)
			run("f_bird", o + Vector3(0, 0.9, 0), at + Vector3(0, 0.9, 0), 1.2, c, 0.44, 2.0)
			for i in 3: fx.later(0.05 + i * 0.10, func(): if is_instance_valid(r): fx.ghost(r, c, 0.4, 0.9))
		"sv_bird2":
			lit("f_bird", at_(o + Vector3(0, 3.4, 0), yaw, 1.6), c, 1.3, 1.6).v = Vector3(0, 1.4, 0)
			fx.more.glyphs(o, 5.0, c, 1.8)
			for i in 3: whirl(o + Vector3(0, 0.5 + 0.8 * i, 0), 1.4, 2.6, c, 1.1, 8.0 - i, 5.0, Vector3(0.1 * i, 0, 0.1))
		"sv_drag1", "sv_lava1":
			fx.flash(head, 2.4, c, 0.5, 12.0)
			for i in 3: whirl(head + side * Vector3(0, 0, -0.5 * i), 0.3 + 0.2 * i, 0.7 + 0.3 * i, c, 0.5, 14.0, 4.6, Vector3(PI / 2, 0, 0))
		"sv_drag2":
			fx.smoke(o + Vector3(0, 5.0, 0), "ring", 18, 5.0, 2.0, Color(0.24, 0.30, 0.46), 2.2)
			var e := lit("f_dragon", at_(o + Vector3(0, 3.2, 0), yaw, 1.45), c, 1.9, 1.9)
			e.turn = 5.0
			for i in 2: whirl(o + Vector3(0, 0.35 + 2.3 * i, 0), 2.3 + 1.4 * i, 2.9 + 1.7 * i, c, 1.6, 7.0 - i, 4.4, Vector3(0.10 * i, 0, 0.05))
		"sv_lava2":
			fx.sigil(at + Vector3(0, 9.0, 0), 6.0, c, 2.4, 8.0)
			fx.sigil(at, 5.0, c, 2.4, 8.0)
			fx.fire(o, "ring", 18, 3.0, 1.3, 1.0)
	return true

func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d: Dictionary) -> bool:
	var c := col_of(id)
	var i: int = d.get("i", 0)
	var a: Vector3 = d.get("from", r.global_position)
	var b: Vector3 = d.get("to", at)
	var way: String = d.get("what", "")
	if way == "chain":
		fx.bolt(a + UP, at + UP, 0.9, c, 0.5)
		fx.bolt(a + UP, at + Vector3(0, 0.4, 0), 0.4, c, 0.35, 0.05)
		lit("f_claw", at_(at + UP, yaw + randf(), 0.9, Vector3(0, 0, randf_range(-0.8, 0.8))), c, 0.35, 2.2)
		fx.flash(at + UP, 2.0, c, 0.3, 9.0)
		fx.shock(at, 1.9, c, 0.4)
		return true
	if way == "shot":
		fx.flash(at + Vector3(0, 1.6, 0), 2.2, c, 0.35, 10.0)
		fx.shock(at, 2.4, c, 0.4)
		return true
	var mouth: Vector3 = r.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 1.35, -1.7) # breath begins at the head, even from the sky
	match id:
		"sv_wolf1":
			fx.many("spike", "spike", "crown", 16 + 8 * int(i >= 10), fx.T(at, randf() * 6.0, rad * 0.62), fx.ICE, 1.7, Vector4(1.0, 0, 0, 0))
			fx.shock(at, rad * 1.15, c, 0.6)
			fx.smoke(at, "ring", 12, rad * 0.8, 1.1, Color(0.66, 0.82, 0.96), 1.2)
			if i < 10: big(at, 3.0, c, 0.9)
		"sv_wolf2":
			fx.shock(at, rad, c, 0.9, 0.16)
			fx.shock(at, rad * 0.7, c, 0.7, 0.2, 0.12)
			fx.smoke(at, "ring", 18, rad * 0.75, 1.6, Color(0.66, 0.82, 0.96), 1.6)
			for q in 9:
				var u := TAU * q / 9
				fx.many("spike", "spike", "crown", 5, fx.T(at + Vector3(sin(u), 0, cos(u)) * rad * 0.7, u, 0.8), fx.ICE, 1.5, Vector4(1.0, 0, 0, 0), 0.02 * q)
		"sv_tiger2":
			fx.shock(at, rad * 1.1, c, 0.5)
			if i == 0: big(at, 4.4, c, 0.8)
			for q in 6:
				var u := TAU * q / 6 + i * 0.7
				var p := at + Vector3(sin(u), 0, cos(u)) * rad * (0.45 + 0.12 * (i % 10))
				fx.bolt(p + Vector3(0, 8.0, 0), p, 0.6, c, 0.4, 0.03 * q)
				fx.crack(p, 0.8, c, 1.2, 0.03 * q)
			fx.light(at + UP, c[0], 10.0)
		"sv_horse1":
			var n := (b - a).normalized()
			var s := n.cross(Vector3.UP)
			for q in 3: soul_run("horse", a + s * (q - 1) * 1.3 - n * (1.0 + 0.8 * absf(q - 1)), b + s * (q - 1) * 1.3, 1.15, c, 0.80, 0.05 * absf(q - 1))
			lane(a, b, rad, c, 1.0, 6)
			fx.smoke(a.lerp(b, 0.5), "ring", 14, 3.4, 1.3, Color(0.08, 0.28, 0.12), 1.3)
			fx.rush(c[1], 0.7, a.lerp(b, 0.4) + UP)
		"sv_qilin2":
			if i < 10:
				for q in 5:
					var u := TAU * q / 5 + i * 0.6
					var p := at + Vector3(sin(u), 0, cos(u)) * rad * (0.8 - 0.22 * i)
					fx.beam(p, 0.42, 4.2, c, 0.9)
					fx.many("spike", "spike", "crown", 4, fx.T(p, u, 0.7), c, 1.3, Vector4(1.0, 0, 0, 0))
				fx.shock(at, rad, c, 0.45)
			else:
				big(at, rad, c, 1.0)
				lit("f_lotus", at_(at, 0.4, 2.8), c, 0.8, 1.5).grow = 0.6
		"sv_pega1":
			var n := (b - a).normalized()
			soul_run("pega", a - n * 1.0, b, 1.25, c, 0.75)
			lane(a, b, rad, c, 0.0, 6)
			feathers(a.lerp(b, 0.5), 3.0, c, 7)
			for q in 4: fx.bolt(a.lerp(b, 0.25 * q) + Vector3(0, 5.0, 0), a.lerp(b, 0.25 * q + 0.1), 0.4, c, 0.4, 0.06 * q)
			fx.rush(c[1], 0.7, a.lerp(b, 0.4) + UP)
		"sv_pega2":
			for q in 2:
				var p := at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * rad * 0.55
				fx.bolt(p + Vector3(randf_range(-1, 1), 8.0, randf_range(-1, 1)), p, 0.8, c, 0.4, 0.04 * q)
				fx.crack(p, 1.0, c, 1.4)
				fx.flash(p + Vector3(0, 0.6, 0), 1.8, c, 0.25, 9.0)
			fx.shock(at, rad * 0.8, c, 0.4)
			if i == 5: big(at, 3.6, c, 0.9)
		"sv_sphinx1":
			var to := Vector3(b.x, b.y + 0.3, b.z)
			fx.streak(mouth, to, 1.5, c, 0.45)
			fx.streak(mouth, to, 0.6, SUN, 0.5)
			lane(a.lerp(b, 0.12), b, rad, SUN, 1.0, 6)
			fx.flash(mouth, 1.8, c, 0.3, 12.0)
			if i == 11: fx.rush(c[0], 0.6, a.lerp(b, 0.4) + UP)
		"sv_sphinx2":
			if i < 10:
				whirl(at + Vector3(0, 0.3, 0), rad * 0.5, rad * 0.9, SUN, 0.6, -8.0, 5.0)
				fx.smoke(at, "ring", 10, rad * 0.8, 1.3, Color(0.62, 0.42, 0.20), 0.9)
			else:
				big(at, rad, c, 1.2)
				for q in 4: # the four edges of a pyramid
					var u := TAU * q / 4 + PI / 4
					var p := at + Vector3(sin(u), 0, cos(u)) * rad * 0.9
					var v := at + Vector3(sin(u + PI / 2), 0, cos(u + PI / 2)) * rad * 0.9
					fx.streak(p, at + Vector3(0, 5.2, 0), 0.8, c, 0.9)
					fx.streak(p + Vector3(0, 0.1, 0), v + Vector3(0, 0.1, 0), 0.8, c, 0.9)
				fx.beam(at, 1.2, 8.0, SUN, 0.9)
		"sv_bird1":
			if i < 10:
				big(at, 3.4, c, 1.0)
				lit("f_bird", at_(at + Vector3(0, 0.9, 0), yaw, 1.3), c, 0.6, 1.9)
			fx.fire(at, "ring", 18, rad * 0.9, 1.2, 0.9)
			fx.shock(at, rad, c, 0.55)
			if i >= 10:
				for q in 8:
					var u := TAU * q / 8 + i
					fx.beam(at + Vector3(sin(u), 0, cos(u)) * rad * 0.75, 0.4, 3.0, c, 0.7, 1.0, 0.012 * q)
		"sv_bird2":
			big(at, rad, c, 1.1)
			fx.fire(at, "ring", 24, rad * 0.85, 1.4, 1.1)
			feathers(at, rad, c, 9)
			fx.beam(at, 1.6, 9.0, c, 1.0, 1.0)
		"sv_drag1":
			var to := b + Vector3(0, 0.5, 0)
			fx.streak(mouth, to, 1.7 + 0.5 * int(i == 12), c, 0.36)
			fx.streak(mouth, to, 0.7, [Color(1, 1, 1), c[0]], 0.40)
			for q in 4: fx.bolt(mouth.lerp(to, 0.22 * q), mouth.lerp(to, 0.22 * q + 0.24) + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.8), randf_range(-1, 1)), 0.5, c, 0.35)
			lane(a.lerp(b, 0.15), b, rad * 0.9, c, 0.0, 6)
			if i == 12:
				run("f_dragon", mouth, to, 1.5, c, 0.55, 2.4)
				fx.rush(c[1], 0.8, a.lerp(b, 0.4) + UP)
			fx.light(a.lerp(b, 0.4) + UP, c[0], 10.0)
		"sv_drag2":
			if i < 10:
				for q in 2:
					var u := randf() * TAU
					var p := at + Vector3(sin(u), 0, cos(u)) * randf_range(1.5, rad * 0.85)
					fx.bolt(p + Vector3(0, 6.5, 0), p, 0.55, c, 0.38, 0.05 * q)
					fx.crack(p, 0.8, c, 1.2)
				fx.shock(at, rad, c, 0.5, 0.12)
			else:
				big(at, rad * 0.8, c, 1.3)
				for q in 8:
					var u := TAU * q / 8
					fx.beam(at + Vector3(sin(u), 0, cos(u)) * rad * 0.7, 0.5, 6.0, c, 0.8, 0.0, 0.02 * q)
		"sv_lava1":
			var to := b + Vector3(0, 0.3, 0)
			fx.streak(mouth, to, 1.5, c, 0.42)
			for q in 5:
				var p := mouth.lerp(to, 0.10 + 0.2 * q)
				fx.fire(p, "ball", 7, 0.8 + 0.45 * q, 1.1 + 0.2 * q, 0.7, fx.FIRE, 0.7, 0.03 * q)
			lane(a.lerp(b, 0.15), b, rad, c, 1.0, 6)
			fx.light(a.lerp(b, 0.4) + UP, c[0], 13.0)
			if i == 11:
				fx.rocks(a.lerp(b, 0.6), 24, 6.0, 0.18, c[0], 1.6, 1.6)
				fx.rush(c[1], 0.8, a.lerp(b, 0.4) + UP)
		"sv_lava2":
			var last := i >= 10
			var p := at if last else at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * rad * 0.5
			var from := p + Vector3(randf_range(-3, 3), 13.0, randf_range(-3, 3))
			fx.streak(from, p, 2.6 if last else 1.0, c, 0.45)
			fx.fire(p, "ring", 18 if last else 8, rad * 0.8 if last else 1.8, 1.4 if last else 0.9, 0.9)
			if last: big(p, rad, c, 1.6)
			else:
				fx.shock(p, 2.4, c, 0.4)
				fx.crack(p, 1.6, c, 1.8)
				fx.rocks(p, 8, 4.0, 0.12, c[0], 1.2, 1.2)
	return true
