extends RefCounted
## How the newer skills look: the second half of every line, the skills of the gods, and the change of shape. Draws with the pieces of fx.gd.
const Figs = preload("res://scripts/figs.gd")
const GOLD := [Color(1.0, 0.74, 0.26), Color(0.92, 0.36, 0.03)]
const ZEUS := [Color(1.0, 0.86, 0.45), Color(1.0, 0.42, 0.04)]
const SAND := [Color(1.0, 0.72, 0.30), Color(0.80, 0.26, 0.02)]
const RUNE := [Color(0.60, 0.96, 1.0), Color(0.0, 0.42, 0.80)]
const SOUL := [Color(0.50, 1.0, 0.60), Color(0.0, 0.50, 0.20)]
const SEA := [Color(0.55, 1.0, 0.95), Color(0.0, 0.42, 0.62)]
const OF := {"zeus": ZEUS, "ra": SAND, "odin": RUNE, "necro": SOUL}
var fx # the effects node
var birds := [] # {n, c, r, a, h, sp, t, dur, dive}

func things(n: String, xf: Transform3D, c: Array, dur: float, k := 1.6) -> Dictionary:
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/fig/%s.res" % n)
	return fx._add(m, "soul", xf, c, dur, Vector4(k, 0, 0, 0), 0.0)

## A blade of light that goes round and round.
func whirl(at: Vector3, r0: float, r1: float, c: Array, dur: float, spin: float, span := 5.4, tilt := Vector3.ZERO, wait := 0.0) -> void:
	var e: Dictionary = fx.put("strip", "arc", Transform3D(Basis.from_euler(tilt + Vector3(0, randf() * TAU, 0)), at), c, dur, Vector4(r0, r1, span, 0), wait)
	e.turn = spin
	e.still = true

## A pillar of light laid down: seen well from behind, where a flat line would be on edge.
func lance(a: Vector3, b: Vector3, r: float, c: Array, dur: float, wait := 0.0) -> void:
	var d := b - a
	fx.put("tube", "beam", Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(r, d.length(), r)), a), c, dur, Vector4(3, 0.6, 0, 0), wait)

func glyphs(at: Vector3, r: float, c: Array, dur := 1.8, n := 3) -> void:
	for i in n:
		fx.sigil(at + Vector3(0, 0.02 * i, 0), r * [1.0, 0.66, 0.36][i], c, dur, [8.0, 6.0, 4.0][i])

func flock(kind: String, n: int, c: Vector3, r: float, h: float, col: Array, dur: float, size := 1.0, sp := 3.2) -> void:
	if fx.lite:
		n = int(n * 0.5)
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = load("res://assets/fig/w_%s.res" % kind)
		m.material_override = fx._mat("soul")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
		for q in [["c1", col[0]], ["c2", col[1]], ["p", Vector4(1.5, 0, 0, 0)], ["seed", randf()], ["t", 0.0]]:
			m.set_instance_shader_parameter(q[0], q[1])
		m.scale = Vector3.ONE * size * randf_range(0.75, 1.25)
		fx.add_child(m)
		birds.append({"n": m, "c": c, "r": r * randf_range(0.45, 1.0), "a": randf() * TAU, "h": randf_range(0.4, h), "sp": sp * randf_range(0.8, 1.3), "t": 0.0, "dur": dur * randf_range(0.85, 1.0), "size": m.scale.x})

func tick(dt: float) -> void:
	for b in birds.duplicate():
		b.t += dt
		if b.t >= b.dur:
			b.n.queue_free()
			birds.erase(b)
			continue
		b.a += b.sp * dt
		var k: float = smoothstep(0.0, 0.3, b.t) * smoothstep(b.dur, b.dur - 0.4, b.t)
		var p: Vector3 = b.c + Vector3(sin(b.a) * b.r, b.h + 0.35 * sin(b.a * 1.7 + b.r * 5.0), cos(b.a) * b.r * 0.9)
		b.n.transform = Transform3D(Basis(Vector3.UP, b.a + PI / 2 + PI) * Basis.from_euler(Vector3(0.18 * sin(b.a * 2.3), 0, 0.5)) * Basis.from_scale(Vector3.ONE * b.size * maxf(k, 0.02)), p)

func clear() -> void:
	for b in birds:
		b.n.queue_free()
	birds.clear()

## The shape of a god is put on.
func ascend(god: String, r: Node3D) -> void:
	var c: Array = OF[god]
	var o := r.global_position
	fx.dim(0.85, 1.6)
	glyphs(o, 3.2, c, 2.0)
	fx.beam(o, 1.3, 7.5, c, 1.0)
	fx.flash(o + Vector3(0, 1.4, 0), 3.4, c, 0.6, 12.0)
	fx.sparks(o + Vector3(0, 0.4, 0), "up", 40, 4.2, c, 1.1, 0.6)
	match god:
		"zeus":
			for i in 5:
				var u := i * TAU / 5
				var at := o + Vector3(sin(u) * 1.7, 0, cos(u) * 1.7)
				fx.bolt(at + Vector3(0, 6.5, 0), at, 0.34, c, 0.5, 0.05 + 0.07 * i)
				fx.crack(at, 0.9, c, 1.6, 0.05 + 0.07 * i)
		"ra":
			for i in 6:
				whirl(o + Vector3(0, 0.15 + i * 0.36, 0), 1.3 + 0.12 * i, 1.7 + 0.15 * i, c, 1.1, 7.0, 3.4, Vector3(0.08 * sin(i * 1.7), 0, 0.08 * cos(i * 1.3)))
			fx.smoke(o, "ring", 14, 3.0, 1.1, Color(0.62, 0.42, 0.20), 1.4)
		"odin":
			flock("ravenfly", 14, o, 2.4, 3.2, c, 1.8, 1.0, 4.4)
		"necro":
			flock("souling", 10, o, 2.0, 3.0, c, 1.8, 0.9, 3.0)
			fx.smoke(o, "ring", 14, 3.0, 1.1, Color(0.10, 0.30, 0.18), 1.6)
	fx.later(0.42, func():
		fx.shock(o, 5.2, c, 0.8, 0.26)
		fx.flash(o + Vector3(0, 1.4, 0), 5.0, c, 0.45, 16.0)
		fx.crack(o, 3.2, c, 2.4)
		fx.rocks(o, 22, 6.4, 0.13, c[0], 1.0, 1.6)
		fx.sparks(o + Vector3(0, 1.2, 0), "ball", 46, 4.6, c, 0.9, 0.6)
		fx.light(o + Vector3(0, 1.8, 0), c[0], 15.0)
		fx.rush(c[1], 1.0, o + Vector3(0, 1.1, 0)))

## Light that stays on somebody. Called every frame with what is on.
func auras(h, r: Node3D) -> void:
	var k := str(h.id)
	var want := {"god": h.god_t > 0.0, "stone": h.has("stone"), "thorn": h.has("thorn"), "might": h.has("might"), "drain": h.has("drain"), "fury": h.has("fury"), "wings": h.has("wings"), "scarab": h.has("scarab")}
	for n in want:
		if not want[n]:
			fx.drop(n + k)
			continue
		fx.hold(n + k, r, func():
			var ring := func(c: Array, s: float, pts: float) -> Dictionary: return fx.put("floor", "sigil", fx.T(Vector3(0, 0.05, 0), 0, s), c, 1.0, Vector4(pts, 1, 0, 0))
			var veil := func(c: Array, w: float, hh: float, a: float) -> Dictionary: return fx.put("tube", "aura", Transform3D(Basis.from_scale(Vector3(w, hh, w)), Vector3.ZERO), c, 1.0, Vector4(a, 0, 0, 0))
			match n:
				"god": return [ring.call(OF.get(r.get_meta("god", "zeus"), ZEUS), 1.5, 8.0)]
				"stone": return [ring.call(GOLD, 1.6, 4.0), fx.put("ball", "dome", Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(0, 1.0, 0)), [Color(1.0, 0.75, 0.35), Color(0.30, 0.20, 0.12)], 1.6, Vector4(0.55, 0.45, 0, 0))]
				"thorn": return [ring.call([Color(1.0, 0.55, 0.45), Color(0.6, 0.05, 0.10)], 1.35, 12.0)]
				"might": return [ring.call(GOLD, 1.25, 5.0)]
				"drain": return [veil.call(fx.RED, 0.62, 1.9, 0.5)]
				"fury": return [veil.call(fx.LAVA, 0.80, 2.9, 0.95), ring.call(fx.RED, 1.4, 3.0)]
				"wings": return [veil.call(ZEUS, 0.66, 1.6, 0.5)]
			return [ring.call(SAND, 1.2, 6.0)])

## When the key is pressed. True when it was one of ours.
func cast(id: String, r: Node3D, yaw: float, at: Vector3) -> bool:
	var o := r.global_position
	var hand: Vector3 = fx.ahead(r, 0.5, 1.4)
	match id:
		"judge":
			fx.dim(0.7, 1.1)
			glyphs(at, 3.0, GOLD, 1.3, 2)
			fx.sigil(at + Vector3(0, 5.6, 0), 2.2, GOLD, 1.0, 8.0)
		"rock", "taunt":
			fx.dim(0.4, 0.7)
			fx.sigil(o, 2.6, GOLD, 1.0, 6.0)
			if id == "taunt":
				fx.shock(o, 7.0, fx.RED, 0.8, 0.12)
				fx.flash(o + Vector3(0, 1.9, 0), 1.8, fx.RED, 0.35, 6.0)
		"chain":
			fx.dim(0.45, 0.7)
			fx.sigil(o, 1.6, GOLD, 0.8, 4.0)
			var e := at + Vector3(0, 1.15, 0)
			lance(hand, e, 0.16, GOLD, 0.8)
			for k in 12:
				fx.put("floor", "shock", Transform3D(Basis((e - hand).normalized(), PI / 2 * (k % 2)) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * 0.30), hand.lerp(e, (k + 0.5) / 12.0)), GOLD, 0.8, Vector4(0.35, 1, 0, 0), 0.015 * k)
			fx.flash(e, 2.0, GOLD, 0.4, 8.0, 0.18)
		"thorn", "banner", "blood", "drain":
			var c: Array = {"thorn": [Color(1.0, 0.55, 0.45), Color(0.6, 0.05, 0.10)], "banner": GOLD}.get(id, fx.RED)
			fx.dim(0.5, 0.7)
			fx.sigil(o, 2.4 if id != "banner" else 5.5, c, 1.2, 8.0)
			fx.beam(o, 0.9, 4.6, c, 0.7)
			fx.sparks(o, "up", 26, 3.4, c, 0.9, 0.5)
			fx.flash(o + Vector3(0, 1.2, 0), 1.9, c, 0.35, 8.0)
			fx.light(o + Vector3(0, 1.8, 0), c[0], 8.0)
			if id == "thorn":
				fx.many("spike", "spike", "crown", 12, fx.T(o, 0.0, 0.7), c, 0.9, Vector4(0.8, 0, 0, 0))
		"rain":
			fx.dim(0.65, 1.2)
			fx.sigil(at, 3.2, fx.VIOLET, 1.4, 6.0)
			fx.sigil(at + Vector3(0, 5.0, 0), 2.6, fx.VIOLET, 1.2, 6.0)
			for i in (24 if not fx.lite else 12):
				var p := at + Vector3(randf_range(-2.6, 2.6), 0, randf_range(-2.4, 2.4))
				fx.later(0.16 + 0.03 * i, func():
					var e := things("w_dagger_l", Transform3D(Basis(Vector3.UP, randf() * 3.0) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * 1.5), p + Vector3(0.4, 5.2, 0)), fx.VIOLET, 0.30, 2.2)
					e.v = Vector3(-1.2, -16.0, 0)
					fx.streak(p + Vector3(0.5, 5.8, 0), p + Vector3(0.1, 1.0, 0), 0.20, fx.VIOLET, 0.34)
					if i % 3 == 0:
						fx.shock(p, 0.8, fx.VIOLET, 0.4, 0.22, 0.28))
		"disc":
			fx.dim(0.45, 1.4)
			fx.sigil(o, 2.6, fx.VIOLET, 1.5, 3.0)
			fx.hold("disc" + str(r.get_instance_id()), r, func():
				var L := []
				for i in 3:
					var e: Dictionary = fx.put("strip", "arc", Transform3D(Basis(Vector3.UP, i * 2.1), Vector3(0, 0.95 + 0.06 * i, 0)), fx.VIOLET if i % 2 == 0 else fx.BLUE, 1.5, Vector4(1.9, 2.7, 1.5, 0))
					e.turn = 14.0
					e.still = true
					L.append(e)
				return L)
			fx.later(1.45, func(): fx.drop("disc" + str(r.get_instance_id())))
		"spin":
			fx.dim(0.45, 1.3)
			fx.hold("spin" + str(r.get_instance_id()), r, func():
				var L := []
				for i in 3:
					var e: Dictionary = fx.put("strip", "arc", Transform3D(Basis.from_euler(Vector3(0.08 * sin(i * 2.0), i * 2.1, 0.08 * cos(i * 2.0))), Vector3(0, 0.55 + 0.35 * i, 0)), fx.FIRE if i % 2 == 0 else fx.RED, 1.4, Vector4(1.6 + 0.1 * i, 2.9 + 0.1 * i, 3.4, 0))
					e.turn = 17.0
					e.still = true
					L.append(e)
				return L)
			fx.later(1.35, func(): fx.drop("spin" + str(r.get_instance_id())))
		"step":
			fx.dim(0.85, 1.0)
			fx.smoke(o + Vector3(0, 0.8, 0), "ball", 8, 1.0, 1.0, Color(0.16, 0.06, 0.28), 0.9)
			fx.ghost(r, fx.VIOLET, 0.6, 1.0)
		"smoke":
			fx.smoke(o + Vector3(0, 0.3, 0), "ring", 26, 3.4, 1.9, Color(0.20, 0.17, 0.24), 1.8)
			fx.smoke(o + Vector3(0, 1.0, 0), "ball", 14, 2.0, 1.7, Color(0.24, 0.20, 0.30), 1.6)
			fx.flash(o + Vector3(0, 0.8, 0), 1.8, fx.VIOLET, 0.25)
		"mark":
			fx.dim(0.5, 0.7)
			for k in 2:
				fx.streak(hand, at + Vector3(0, 1.2, 0), [0.7, 0.25][k], fx.RED, 0.45)
			fx.sigil(at, 1.8, fx.RED, 1.4, 4.0)
		"hole":
			fx.dim(1.0, 2.0)
			glyphs(at, 3.8, fx.VIOLET, 2.0)
			var c := at + Vector3(0, 1.4, 0)
			fx.later(0.30, func():
				var s := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.7
				sp.height = 1.4
				s.mesh = sp
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(0.004, 0.0, 0.012)
				var e: Dictionary = fx._add(s, "soul", Transform3D(Basis(), c), fx.VIOLET, 1.35, Vector4.ZERO, 0.0)
				s.material_override = m
				e.grow = 0.15
				for i in 5:
					whirl(c, 0.78 + 0.12 * i, 1.2 + 0.30 * i, fx.VIOLET if i % 2 == 0 else fx.BLUE, 1.35, 9.0 - i, 5.2, Vector3(0.36, 0, 0.12))
				for i in 18:
					var u := randf() * TAU
					var v := Vector3(cos(u), randf_range(-0.35, 0.7), sin(u)) * randf_range(2.0, 3.4)
					fx.streak(c + v, c + v * 0.28, randf_range(0.10, 0.24), fx.VIOLET, 0.6, 0.05 * i))
		"tornado", "g_sand":
			var c: Array = fx.ICE if id == "tornado" else SAND
			var big := 1.0 if id == "tornado" else 1.35
			var secs := 1.5 if id == "tornado" else 1.8
			fx.dim(0.6, secs)
			glyphs(at, 3.0 * big, c, secs + 0.3, 2)
			for i in 12:
				var q := (0.45 + 0.12 * i) * big
				whirl(at + Vector3(0.16 * sin(i * 0.8), 0.12 + i * 0.34, 0.12 * cos(i * 0.8)), q * 0.64, q * 1.42, c if i % 3 else (fx.BLUE if id == "tornado" else GOLD), secs, 13.0 - 0.5 * i, 5.6, Vector3(0.14 * sin(i * 1.7), 0, 0.14 * cos(i * 1.3)), 0.012 * i)
			var dust := Color(0.55, 0.68, 0.80) if id == "tornado" else Color(0.66, 0.44, 0.20)
			for i in 3:
				fx.smoke(at + Vector3(0, 0.5 * i, 0), "ring", 10 if id == "tornado" else 16, 2.6 * big, 1.3 * big, dust, 1.1, 0.35 * i)
			fx.rocks(at, 22, 6.6, 0.12, c[0], 0.5, 1.8)
			fx.light(at + Vector3(0, 2, 0), c[0], 10.0)
		"ray", "g_spear":
			var c: Array = fx.ICE if id == "ray" else ZEUS
			fx.dim(0.8, 0.9)
			var f := -r.global_basis.z.normalized()
			for i in 4:
				fx.put("floor", "sigil", Transform3D(Basis.looking_at(f, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (0.5 + 0.22 * i)), hand + f * (0.4 + 0.8 * i)), fx.BLUE if id == "ray" else c, 0.9, Vector4(8, 1, 0, 0), 0.04 * i)
			fx.flash(hand, 0.9, c, 0.3)
		"chainbolt": fx.dim(0.75, 0.9); fx.flash(hand, 1.0, fx.BOLT, 0.3)
		"firewall":
			fx.dim(0.5, 1.2)
			fx.crack(at, 2.8, fx.FIRE, 5.2)
			var side := r.global_basis.x.normalized()
			for i in 9:
				var p := at + side * (i - 4) * 0.62
				for w in 5:
					fx.beam(p, 0.50, 2.3 + 0.5 * sin(i * 2.0 + w), fx.FIRE, 1.35, 1.0, 0.2 + 0.03 * absf(i - 4) + w * 1.0)
				fx.fire(p, "up", 4, 1.8, 0.9, 1.2, fx.FIRE, 1.2, 0.2 + 0.03 * absf(i - 4))
				fx.fire(p, "up", 3, 1.8, 0.9, 1.4, fx.FIRE, 1.2, 2.2 + 0.03 * absf(i - 4))
		"slow":
			fx.dim(0.9, 1.4)
			glyphs(o, 6.4, fx.BLUE, 2.4)
			fx.put("floor", "sigil", Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * 2.2), o + Vector3(0, 2.6, 0)), fx.ICE, 1.6, Vector4(12, 1, 0, 0))
			fx.shock(o, 7.0, fx.ICE, 1.2, 0.10)
		"erupt":
			fx.dim(0.65, 1.3)
			fx.crack(fx.ahead(r, 1.8), 2.6, fx.LAVA, 2.4)
		"stab": fx.flash(hand, 0.8, fx.FIRE, 0.25)
		"execute", "g_scale":
			var c: Array = fx.RED if id == "execute" else SAND
			fx.dim(0.85, 0.9)
			fx.sigil(at, 1.9, c, 1.0, 3.0 if id == "execute" else 8.0)
			if id == "g_scale": # two pans of light weigh the heart
				fx.sigil(at + Vector3(-1.1, 2.4, 0), 0.8, c, 0.9, 6.0)
				fx.sigil(at + Vector3(1.1, 2.7, 0), 0.8, c, 0.9, 6.0)
		"pull", "g_whirl":
			var c: Array = fx.FIRE if id == "pull" else SEA
			var q := o if id == "pull" else at
			fx.dim(0.55, 1.0 if id == "pull" else 1.8)
			glyphs(q, 4.0, c, 1.0 if id == "pull" else 2.0, 2)
			for i in 5:
				whirl(q + Vector3(0, 0.25 + 0.12 * i, 0), 1.0 + 0.55 * i, 1.7 + 0.62 * i, c, 0.6 if id == "pull" else 1.7, -11.0 + i, 4.6)
			if id == "g_whirl":
				fx.smoke(q, "ring", 18, 3.4, 1.1, Color(0.35, 0.66, 0.72), 1.5)
				fx.sparks(q, "up", 30, 3.0, c, 1.4, 0.4)
		"g_storm", "g_roar":
			fx.dim(0.95 if id == "g_storm" else 0.7, 1.6)
			glyphs(o, 5.4 if id == "g_storm" else 4.4, ZEUS if id == "g_storm" else fx.BOLT, 1.8)
			fx.sigil(o + Vector3(0, 6.6, 0), 5.0, ZEUS if id == "g_storm" else fx.BOLT, 1.8, 8.0)
		"g_tide":
			fx.dim(0.5, 1.0)
			fx.sigil(o, 2.4, SEA, 1.0, 6.0)
		"g_dash", "g_scarab":
			var c: Array = ZEUS if id == "g_dash" else SAND
			fx.dim(0.5, 0.7)
			fx.sigil(o, 2.0, c, 1.2, 8.0)
			fx.beam(o, 0.8, 4.2, c, 0.7)
			fx.flash(o + Vector3(0, 1.3, 0), 2.4, c, 0.4, 10.0)
			fx.sparks(o, "up", 26, 3.4, c, 0.9, 0.5)
		"g_sun":
			fx.dim(1.0, 2.4)
			var c := at + Vector3(0, 5.2, 0)
			fx.later(0.25, func():
				var s := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.9
				sp.height = 1.8
				s.mesh = sp
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(2.6, 1.35, 0.30)
				fx._add(s, "soul", Transform3D(Basis(), c), SAND, 1.9, Vector4.ZERO, 0.0)
				s.material_override = m
				for i in 3:
					fx.put("floor", "sigil", Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (1.6 + 0.75 * i)), c), SAND, 1.9, Vector4([12, 8, 16][i], 1, 0, 0))
				fx.flash(c, 6.5, SAND, 1.9, 16.0))
			glyphs(at, 5.0, SAND, 2.4)
		"g_gung":
			fx.dim(0.95, 1.6)
			glyphs(at, 4.2, RUNE, 1.9)
			for i in 3:
				fx.sigil(at + Vector3(0, 2.4 + 1.4 * i, 0), 2.2 - 0.5 * i, RUNE, 1.6, [9.0, 7.0, 5.0][i])
			fx.later(0.36, func():
				var e := things("w_gungnir", Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(6.0, 2.9, 6.0)), at + Vector3(0, 12.0, 0)), [Color(0.85, 0.98, 1.0), RUNE[0]], 1.5, 2.2)
				e.v = Vector3(0, -33.0, 0)
				fx.later(0.24, func():
					e.v = Vector3.ZERO
					e.n.position = at + Vector3(0, 4.0, 0)))
		"g_rune":
			fx.dim(0.8, 1.2)
			glyphs(o, 5.2, RUNE, 2.0)
		"g_smash": fx.dim(0.7, 1.1); fx.flash(o + Vector3(0, 2.4, 0), 1.6, fx.BOLT, 0.35)
		"g_raven":
			fx.dim(0.5, 1.4)
			glyphs(at, 3.2, RUNE, 5.0, 2)
			flock("ravenfly", 22, at, 2.8, 3.0, RUNE, 5.2, 1.0, 4.6)
		"g_dead": fx.dim(0.8, 1.5); glyphs(o, 3.8, SOUL, 2.2)
		"g_reap": fx.dim(0.75, 0.9)
		"g_fear":
			fx.dim(0.95, 1.4)
			glyphs(o, 6.0, SOUL, 1.8, 2)
			flock("souling", 10, o, 4.0, 2.4, SOUL, 1.8, 1.2, 4.0)
		"g_ghost":
			fx.dim(0.5, 0.9)
			fx.sigil(o, 1.8, SOUL, 1.2, 6.0)
			flock("souling", 5, o, 1.2, 1.8, SOUL, 1.0, 0.7, 5.0)
		_:
			return false
	return true

## When it lands; d = {i: which hit, n: of how many, from, to}
func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d: Dictionary) -> bool:
	var o := r.global_position
	var i: int = d.get("i", 0)
	var last: bool = i >= d.get("n", 1) - 1
	var up := Vector3(0, 1.1, 0)
	var from := Vector3(d.from.x, 0, d.from.y) if d.has("from") else o
	var to := Vector3(d.to.x, 0, d.to.y) if d.has("to") else at
	match id:
		"judge":
			for k in 7:
				var p := at if k == 0 else at + Vector3(sin(k * 1.05), 0, cos(k * 1.05)) * randf_range(1.2, 2.3)
				fx.later(0.04 * k, func():
					var e := things("w_sword_l", Transform3D(Basis(Vector3.UP, randf() * 3.0) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * (2.6 if k == 0 else 1.8)), p + Vector3(0, 2.2 if k == 0 else 1.6, 0)), [Color(1.0, 0.90, 0.55), GOLD[0]], 1.1, 2.0)
					e.keep = false
					fx.beam(p, 0.45, 5.0, GOLD, 0.6)
					fx.shock(p, 1.5, GOLD, 0.5)
					fx.crack(p, 1.0, GOLD, 1.8))
			fx.sparks(at + Vector3(0, 0.4, 0), "ball", 34, 3.4, GOLD, 0.8, 0.6)
			fx.light(at + Vector3(0, 2, 0), GOLD[0], 13.0)
		"rock", "taunt":
			if id == "rock":
				fx.many("spike", "spike", "wall", 16, Transform3D(Basis.from_scale(Vector3(1.6, 0.9, 1.6)), o), [Color(1.0, 0.75, 0.35), Color(0.30, 0.20, 0.12)], 1.5, Vector4(1.2, 1, 0, 0))
				fx.rocks(o, 22, 5.2, 0.15, GOLD[0], 1.1, 1.6)
				fx.crack(o, 2.6, GOLD, 2.0)
				fx.smoke(o, "ring", 10, 2.4, 1.1, Color(0.42, 0.34, 0.28), 1.1)
		"chain":
			for k in 7:
				fx.put("floor", "shock", Transform3D(Basis(Vector3.RIGHT, PI / 2 * (k % 2)) * Basis.from_scale(Vector3.ONE * 0.24), (o + up).lerp(from + up, (k + 1) / 8.0)), GOLD, 0.45, Vector4(0.3, 1, 0, 0))
			fx.shock(at, 1.8, GOLD, 0.45)
			fx.sparks(at + up, "ball", 16, 2.0, GOLD, 0.5, 0.4)
		"rain", "disc", "spin", "tornado", "g_sand", "g_whirl", "g_raven":
			var c: Array = {"rain": fx.VIOLET, "disc": fx.VIOLET, "spin": fx.FIRE, "tornado": fx.ICE, "g_sand": SAND, "g_whirl": SEA, "g_raven": RUNE}[id]
			if i % 2 == 0:
				fx.shock(at, rad, c, 0.45, 0.14)
			fx.sparks(at + up, "ring", 12, rad, c, 0.5, 0.5)
			if last and id != "disc":
				fx.flash(at + up, 2.4, c, 0.4, 8.0)
				fx.shock(at, rad * 1.2, c, 0.6)
				fx.light(at + Vector3(0, 1.8, 0), c[0], 9.0)
		"step":
			fx.ghost(r, fx.VIOLET, 0.5, 0.9)
			fx.streak(from + up, at + up + (at - from).normalized() * 1.4, 0.7, fx.VIOLET, 0.45)
			var s: Vector3 = fx.main.cam.global_basis.x
			fx.streak(at + up - s * 1.6 + Vector3(0, randf_range(-0.9, 0.9), 0), at + up + s * 1.6 + Vector3(0, randf_range(-0.9, 0.9), 0), 0.5, fx.VIOLET, 0.4)
			fx.flash(at + up, 1.6, fx.VIOLET, 0.3)
		"smoke": fx.shock(o, 3.6, fx.VIOLET, 0.6, 0.12)
		"mark":
			fx.sigil(at, 1.1, fx.RED, 7.8, 4.0)
			fx.flash(at + Vector3(0, 1.3, 0), 1.7, fx.RED, 0.4, 4.0)
			for k in 3:
				fx.put("floor", "sigil", Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (0.55 + 0.35 * k)), at + Vector3(0, 1.4, 0.6)), fx.RED, 1.2, Vector4([4, 3, 8][k], 1, 0, 0))
		"hole":
			fx.sparks(at + Vector3(0, 1.4, 0), "ball", 10, 2.4, fx.VIOLET, 0.5, 0.4)
			if last:
				fx.flash(at + Vector3(0, 1.4, 0), 4.6, fx.VIOLET, 0.6, 12.0)
				fx.shock(at, 4.4, fx.VIOLET, 0.8)
				fx.crack(at, 2.8, fx.VIOLET, 2.2)
				fx.rocks(at, 24, 6.0, 0.13, fx.VIOLET[0], 1.0, 1.4)
				fx.light(at + Vector3(0, 1.6, 0), fx.VIOLET[0], 14.0)
		"ray", "g_spear":
			var c: Array = fx.ICE if id == "ray" else ZEUS
			var a := from + Vector3(0, 1.35, 0) + (to - from).normalized() * 0.8
			var b := to + Vector3(0, 1.1, 0)
			for k in 3:
				lance(a, b, [0.95, 0.55, 0.26][k], fx.BLUE if k == 0 and id == "ray" else c, [0.75, 0.85, 0.95][k])
			for k in 4:
				var q := a.lerp(b, 0.15 + 0.25 * k)
				fx.put("floor", "shock", Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3.ONE * (1.3 + 0.2 * k)), q), c, 0.6, Vector4(0.22, 1, 0, 0), 0.05 * k)
			fx.flash(b, 3.0, c, 0.5, 9.0)
			for k in 6:
				var q := from.lerp(to, (k + 1.2) / 6.6)
				fx.crack(q, 0.9 + 0.1 * k, c, 1.8, 0.04 * k)
				fx.beam(q, 0.42 + 0.05 * k, 2.4 + 0.35 * k, c, 0.7, 0.0, 0.04 * k)
				if id == "g_spear":
					fx.bolt(q + Vector3(randf_range(-0.7, 0.7), 6.0, 0), q, 0.34, fx.BOLT, 0.45, 0.04 * k)
			if id == "g_spear":
				var e := things("w_spear_z", Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3.ONE * 1.6), a), [Color(1.0, 0.95, 0.7), ZEUS[0]], 0.42, 2.4)
				e.v = (b - a) / 0.34
				for k in 5:
					fx.bolt(a, b + Vector3(randf_range(-0.8, 0.8), randf_range(-0.6, 0.9), 0), 0.24, fx.BOLT, 0.5)
			fx.crack(from.lerp(to, 0.6), 1.8, c, 1.6)
			for k in 4:
				fx.sparks(a.lerp(b, 0.2 + 0.22 * k), "ball", 10, 1.8, c, 0.6, 0.5)
			fx.light(a.lerp(b, 0.5), c[0], 14.0)
		"chainbolt":
			var a := from + (Vector3(0, 1.4, 0) if i == 0 else Vector3(0, 1.1, 0))
			for k in 3:
				fx.bolt(a, at + up, [0.42, 0.24, 0.14][k], fx.BOLT, 0.5, 0.07 * i)
			fx.flash(at + up, 1.8, fx.BOLT, 0.35, 7.0, 0.07 * i)
			fx.sparks(at + up, "star", 16, 2.0, fx.BOLT, 0.6, 0.4, 0.0, 0.07 * i)
			fx.crack(at, 1.1, fx.BOLT, 1.4, 0.07 * i)
		"firewall":
			if i == 0:
				fx.light(at + Vector3(0, 1.6, 0), fx.FIRE[0], 12.0)
			fx.sparks(at + Vector3(0, 0.5, 0), "up", 8, 2.6, fx.FIRE, 0.8, 0.4)
		"slow": fx.sparks(o + up, "ring", 30, 6.0, fx.ICE, 1.0, 0.4)
		"erupt", "g_tide":
			var f := (to - from).normalized()
			var s := Vector3(-f.z, 0, f.x)
			var c: Array = fx.LAVA if id == "erupt" else SEA
			var len := from.distance_to(to)
			for k in 6:
				var w := 0.05 * k
				var p := from + f * (1.0 + (len - 1.0) * k / 5.0)
				if id == "erupt":
					for j in [-1, 0, 1]:
						var q: Vector3 = p + s * j * (0.35 + 0.18 * k)
						fx.beam(q, 0.55, 2.8 + 0.3 * k, c, 0.9, 1.0, w)
						fx.fire(q, "up", 3, 2.2, 0.9, 0.9, c, 1.3, w)
				else:
					fx.put("strip", "arc", Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.9), p + Vector3(0, 0.5, 0)), c, 0.65, Vector4(1.6 + 0.2 * k, 2.7 + 0.25 * k, 2.5, 0.0), w * 1.4)
					fx.smoke(p, "ring", 6, 2.4, 1.1, Color(0.45, 0.78, 0.84), 0.8, w * 1.4)
			fx.shock(from + f * len * 0.6, len * 0.5, c, 0.8)
			fx.rocks(from + f * len * 0.5, 30, 6.8, 0.16, c[0], 1.3, 1.6)
			fx.light(from + f * len * 0.5 + Vector3(0, 1.8, 0), c[0], 15.0)
		"stab":
			for k in 2:
				lance(from + up, to + up, [0.55, 0.22][k], fx.FIRE, 0.55)
			for k in 3:
				fx.put("floor", "shock", Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())) * Basis.from_scale(Vector3.ONE * (1.5 - 0.3 * k)), (from + up).lerp(to + up, 0.35 + 0.25 * k)), fx.FIRE, 0.5, Vector4(0.25, 1, 0, 0), 0.04 * k)
			fx.flash(to + up, 1.7, fx.FIRE, 0.3, 6.0)
			fx.sparks(to + up, "ball", 20, 2.6, fx.FIRE, 0.5, 0.6)
		"execute", "g_scale":
			var c: Array = fx.RED if id == "execute" else SAND
			var m := at + Vector3(0, 1.3, 0)
			var s: Vector3 = fx.main.cam.global_basis.x
			fx.streak(m + s * 1.6 + Vector3(0, 2.6, 0), m - s * 1.2 - Vector3(0, 1.4, 0), 2.2, c, 0.55)
			fx.streak(m + s * 1.3 + Vector3(0, 2.1, 0), m - s * 1.0 - Vector3(0, 1.2, 0), 0.9, fx.FIRE, 0.55)
			fx.flash(m, 3.0, c, 0.45, 5.0)
			fx.crack(at, 2.2, c, 2.0)
			fx.sparks(m, "ball", 34, 3.8, c, 0.8, 0.8)
			fx.light(m, c[0], 13.0)
		"pull":
			fx.shock(o, 4.6, fx.FIRE, 0.5)
			fx.arc(o + up, yaw, 3.4, fx.FIRE, 0.5, 6.0)
			fx.sparks(o + up, "ring", 30, 3.6, fx.FIRE, 0.7, 0.6)
		"g_storm", "g_roar", "strike", "star":
			var c: Array = ZEUS if id == "g_storm" else (fx.BOLT if id != "star" else fx.BLUE)
			var L := []
			if id == "g_storm":
				for f in fx.main.fight.alive():
					L.append(Vector3(f.pos.x, 0, f.pos.y))
				for k in 6:
					L.append(o + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
			elif id == "g_roar":
				for k in 3:
					var u := randf() * TAU
					L.append(o + Vector3(sin(u), 0, cos(u)) * randf_range(1.6, 5.0))
			else:
				L.append(at)
			for k in L.size():
				var p: Vector3 = L[k]
				var w := 0.03 * k
				if id == "star":
					fx.streak(p + Vector3(1.2, 7.0, -1.6), p, 0.9, c, 0.45)
				else:
					fx.bolt(p + Vector3(randf_range(-0.8, 0.8), 6.8, randf_range(-0.8, 0.4)), p, 0.55, c, 0.5, w)
					fx.bolt(p + Vector3(randf_range(-0.8, 0.8), 6.8, randf_range(-0.8, 0.4)), p, 0.30, fx.BOLT, 0.5, w)
				fx.flash(p + Vector3(0, 0.4, 0), 1.9, c, 0.4, 8.0, w)
				fx.shock(p, 1.5, c, 0.5, 0.22, w)
				fx.crack(p, 1.3, c, 1.8, w)
			if id == "g_storm":
				fx.sparks(o + Vector3(0, 0.5, 0), "ball", 44, 5.6, c, 0.9, 0.6)
				fx.light(o + Vector3(0, 2.4, 0), c[0], 17.0)
				fx.rush(c[1], 0.8, o + up)
			else:
				fx.light(at + Vector3(0, 1.6, 0), c[0], 8.0)
		"g_sun":
			fx.beam(at, 1.7 if i % 2 == 0 else 1.2, 5.4, SAND, 0.6)
			fx.beam(at, 0.9, 5.4, ZEUS, 0.6)
			fx.shock(at, 5.0, SAND, 0.6, 0.16)
			fx.fire(at, "ring", 9, 3.6, 1.0, 0.9, fx.FIRE, 1.1)
			if i == 0:
				fx.crack(at, 4.4, fx.LAVA, 2.6)
				fx.light(at + Vector3(0, 2.6, 0), SAND[0], 17.0)
			fx.sparks(at + Vector3(0, 0.4, 0), "up", 14, 4.4, SAND, 0.9, 0.5)
		"g_gung":
			fx.beam(at, 1.6, 8.5, RUNE, 1.0)
			fx._impact(at, RUNE, 4.4, false)
			fx.many("spike", "spike", "crown", 16, fx.T(at, 0.3, 1.2), fx.ICE, 1.6, Vector4(1.3, 0, 0, 0))
			fx.rocks(at, 26, 7.4, 0.13, RUNE[0], 1.2, 1.8)
			fx.rush(RUNE[1], 1.0, at + up)
		"g_rune":
			fx.shock(o, 5.4, RUNE, 0.8, 0.2)
			fx.many("spike", "spike", "wall", 20, Transform3D(Basis.from_scale(Vector3(3.6, 0.8, 3.6)), o), fx.ICE, 2.4, Vector4(1.1, 0, 0, 0))
			for f in fx.main.fight.alive():
				if Vector2(f.pos.x - o.x, f.pos.y - o.z).length() < rad + 0.5:
					fx.many("spike", "spike", "crown", 10, fx.T(Vector3(f.pos.x, 0, f.pos.y), randf() * 6.0, 0.9), fx.ICE, 2.8, Vector4(1.2, 0, 0, 0))
			fx.sparks(o + up, "ring", 34, 5.0, RUNE, 0.9, 0.5)
			fx.light(o + Vector3(0, 1.8, 0), RUNE[0], 13.0)
		"g_smash":
			fx._impact(o, fx.BOLT, 5.0)
			for k in 7:
				var u := k * TAU / 7
				var p := o + Vector3(sin(u), 0, cos(u)) * 3.0
				fx.bolt(p + Vector3(0, 5.5, 0), p, 0.36, fx.BOLT, 0.45, 0.03 * k)
				fx.crack(p, 1.0, fx.BOLT, 1.6, 0.03 * k)
			fx.rocks(o, 40, 7.4, 0.20, fx.BOLT[0], 1.3, 1.8)
			fx.rush(fx.BOLT[1], 0.9, o + up)
		"g_dead":
			for m in fx.main.fight.minions:
				var p := Vector3(m.pos.x, 0, m.pos.y)
				fx.crack(p, 1.1, SOUL, 2.2)
				fx.sigil(p, 1.0, SOUL, 1.6, 6.0)
				fx.beam(p, 0.5, 2.6, SOUL, 0.7)
				fx.rocks(p, 9, 3.6, 0.10, SOUL[0], 1.0, 1.4)
				fx.smoke(p, "ring", 5, 1.0, 0.7, Color(0.10, 0.34, 0.20), 1.1)
			fx.light(o + Vector3(0, 1.8, 0), SOUL[0], 10.0)
		"g_reap":
			for k in 3:
				fx.arc(o + Vector3(0, 0.95 + 0.14 * k, 0), yaw, 4.6 + 0.15 * k, SOUL if k != 1 else fx.LIFE, 0.6, 3.2, Vector3(0.08, 0, 0.20 - 0.08 * k), 0.36, 0.03 * k)
			for f in fx.main.fight.alive():
				var p := Vector3(f.pos.x, 0, f.pos.y)
				if p.distance_to(o) < rad + 0.6:
					fx.streak(p + up, o + up, 0.4, SOUL, 0.7, 0.1)
					fx.flash(p + up, 1.5, SOUL, 0.4, 7.0)
			fx.light(at + Vector3(0, 1.8, 0), SOUL[0], 11.0)
		"g_fear":
			for k in 4:
				fx.shock(o, 8.0, SOUL, 0.9, 0.10, 0.09 * k)
			fx.flash(o + Vector3(0, 1.6, 0), 3.4, SOUL, 0.6, 8.0)
			fx.rush(SOUL[1], 0.9, o + up)
		"scales":
			fx.shock(o, 2.8, fx.LIFE, 0.5)
			fx.sparks(o + up, "ring", 22, 2.8, fx.LIFE, 0.6, 0.4)
		_:
			return false
	return true
