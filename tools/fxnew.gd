extends "res://tools/fx.gd"
## Draft looks of skills that do not exist yet. --only=judge,hole --at=12,20 --shots=/tmp/x
const Fx = preload("res://scripts/fx.gd")
const NEW := {"judge": ["tank", "10,16"], "rock": ["tank", "14"], "rain": ["swift", "9,15"], "disc": ["swift", "10"], "hole": ["mage", "20,30"], "tornado": ["mage", "14"], "ray": ["mage", "8"], "firewall": ["mage", "14"], "erupt": ["great", "13,18"], "spin": ["great", "10"], "chainbolt": ["mage", "6"], "execute": ["great", "9"]}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("="); arg[q[0]] = q[1] if q.size() > 1 else "1"
	seed(7)
	g = load("res://main.tscn").instantiate(); g.save_path = "user://test_fxn.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	for k in ["move", "parry", "red", "open", "super", "skill", "block", "take"]: g.sv.seen[k] = true
	add_child(g)
	for id in arg.get("only", ",".join(NEW.keys())).split(","):
		var c: String = NEW[id][0]
		for sl in ["weapon", "outfit", "shield"]:
			if g.sv.worn[c][sl] != "": g.sv.worn[c][sl] = g.sv.worn[c][sl].substr(0, g.sv.worn[c][sl].length() - 1) + "l"; g.sv.own[g.sv.worn[c][sl]] = 0
		g.sv.cls = c; g.sv.foe = 99; g.sv.stage = int(arg.get("stage", {"tank": "2", "swift": "7", "mage": "8", "great": "12"}[c]))
		g.drill = {"foe": {"tank": "brute", "swift": "frost", "mage": "stalker", "great": "brute"}[c], "n": 3, "calm": true, "free": true}
		for q in kept: q.queue_free()
		kept.clear()
		g.start_stage(); var f: Fight = g.fight; f.me.pos = Vector2(0, 2.5); g.hud.visible = false; g.cam_p = Vector3(0, 3.2, 6.4)
		var P := [Vector2(0.1, -1.6), Vector2(-1.9, -1.9), Vector2(2.1, -2.1)]
		if id in ["rock", "disc", "spin"]: P = [Vector2(0.4, 0.0), Vector2(-1.9, 0.6), Vector2(2.2, 0.8)]
		for i in 3: f.foes[i].pos = P[i]; f.foes[i].yaw = PI
		for i in 24:
			for i2 in 3: f.foes[i2].pos = P[i2]; f.foes[i2].t = -99.0
			await frames(1)
		var fx: Fx = g.fx; var r: Node3D = g.hero; var o := r.global_position; var a = g.men[0]
		var foe: Array = P.map(func(p): return Vector3(p.x, 0, p.y))
		draw(id, fx, r, o, a, foe)
		var n := 0
		for t in arg.get("at", NEW[id][1]).split(","):
			await frames(int(t) - n); n = int(t)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%s_%02d.jpg" % [arg.shots, id, n], 0.94)
	get_tree().quit()
var kept := []
## a band of light that stays as it is
func band(fx: Fx, xf: Transform3D, c: Array, p: Vector4) -> void:
	var n := MeshInstance3D.new(); n.mesh = fx._form("strip"); n.material_override = fx._mat("arc"); n.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80)); n.transform = xf; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [["c1", c[0]], ["c2", c[1]], ["p", p], ["seed", randf()], ["t", -1.0]]: n.set_instance_shader_parameter(q[0], q[1])
	fx.add_child(n); kept.append(n)
func draw(id: String, fx: Fx, r: Node3D, o: Vector3, a, foe: Array) -> void:
	match id:
		"judge":
			a.cast(0.8, 1.0); fx.dim(0.85, 2.0); fx.sigil(foe[0], 3.6, Fx.GOLD, 2.2, 8.0)
			for i in 9:
				var at: Vector3 = foe[i % 3] + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-0.8, 0.6)) if i > 2 else foe[i]
				fx.later(0.03 * i, func():
					var n := MeshInstance3D.new(); n.mesh = load("res://assets/fig/w_sword_l.res")
					var e: Dictionary = fx._add(n, "soul", Transform3D(Basis(Vector3.UP, randf() * 3.0) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * 2.3), at + Vector3(0, 6.2, 0)), [Color(1.0, 0.90, 0.55), Fx.GOLD[0]], 1.8, Vector4(2.0, 0, 0, 0), 0.0)
					e.v = Vector3(0, -24.0, 0)
					fx.later(0.17, func(): e.v = Vector3.ZERO; n.position = at + Vector3(0, 2.0, 0); fx.shock(at, 1.6, Fx.GOLD, 0.6); fx.beam(at, 0.5, 5.0, Fx.GOLD, 0.8); fx.sparks(at + Vector3(0, 0.3, 0), "ball", 14, 2.4, Fx.GOLD, 0.7, 0.5); fx.crack(at, 1.1, Fx.GOLD, 2.0)))
			fx.light(foe[0] + Vector3(0, 2, 1), Fx.GOLD[0], 14.0)
		"rock":
			a.act("Shield_OneShot", 0.8, 1.0, 0.0, 14.0); fx.dim(0.45, 1.6); fx.sigil(o, 2.6, Fx.GOLD, 2.0, 6.0); fx.crack(o, 2.9, Fx.GOLD, 2.4)
			fx.many("spike", "spike", "wall", 20, Transform3D(Basis.from_scale(Vector3(1.75, 1.05, 1.75)), o + Vector3(0, 0, -0.25)), [Color(1.0, 0.75, 0.35), Color(0.30, 0.20, 0.12)], 2.2, Vector4(1.4, 1, 0, 0))
			fx.rocks(o, 26, 5.4, 0.16, Fx.GOLD[0], 1.1, 1.8); fx.smoke(o, "ring", 14, 2.6, 1.3, Color(0.42, 0.34, 0.28), 1.4)
		"rain":
			a.cast(0.8, 1.0); fx.dim(0.8, 2.0); fx.sigil(foe[0], 3.7, Fx.VIOLET, 2.0, 6.0); fx.sigil(foe[0] + Vector3(0, 5.2, 0), 3.0, Fx.VIOLET, 2.0, 6.0)
			for i in 42:
				var at: Vector3 = foe[0] + Vector3(randf_range(-2.8, 2.8), 0, randf_range(-1.8, 1.5))
				fx.later(0.012 * i, func():
					var n := MeshInstance3D.new(); n.mesh = load("res://assets/fig/w_dagger_l.res")
					var e: Dictionary = fx._add(n, "soul", Transform3D(Basis(Vector3.UP, randf() * 3.0) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * 1.5), at + Vector3(0.5, 5.4, 0)), [Fx.VIOLET[0], Fx.VIOLET[1]], 0.55, Vector4(2.2, 0, 0, 0), 0.0)
					e.v = Vector3(-1.4, -15.0, 0)
					fx.streak(at + Vector3(0.6, 6.4, 0), at + Vector3(0.12, 1.2, 0), 0.22, Fx.VIOLET, 0.42)
					if i % 3 == 0: fx.later(0.30, func(): fx.shock(at, 0.8, Fx.VIOLET, 0.4); fx.sparks(at, "ball", 7, 1.5, Fx.VIOLET, 0.5, 0.4)))
			fx.light(foe[0] + Vector3(0, 2, 1), Fx.VIOLET[0], 12.0)
		"disc":
			a.cut("rtl", 0.12, 0.7, 18.0); a.twirl(2.0, 0.72); fx.dim(0.6, 1.4); fx.sigil(o, 2.7, Fx.VIOLET, 1.6, 3.0)
			for i in 4:
				var w := i * PI / 2 + 0.6; var at := o + Vector3(sin(w) * 2.1, 1.0, cos(w) * 2.1)
				band(fx, Transform3D(Basis(Vector3.UP, w), at), Fx.VIOLET, Vector4(0.12, 0.70, 6.2, 0.0)); band(fx, Transform3D(Basis(Vector3.UP, w + 2.0), at + Vector3(0, 0.05, 0)), Fx.BLUE, Vector4(0.30, 0.52, 5.0, 0.0))
				band(fx, Transform3D(Basis(Vector3.UP, w - 0.75), o + Vector3(0, 0.95, 0)), Fx.VIOLET, Vector4(1.75, 2.35, 1.25, 0.0))
			fx.sparks(o + Vector3(0, 0.9, 0), "ring", 34, 3.2, Fx.VIOLET, 0.8, 0.7); fx.light(o + Vector3(0, 2, 0), Fx.VIOLET[0], 9.0)
		"hole":
			a.act("Spell_Simple_Enter", 1.2, 0.9, 0.0, 12.0); fx.dim(1.0, 2.6); var c: Vector3 = foe[0] + Vector3(0, 1.5, 0); fx.sigil(foe[0], 4.0, Fx.VIOLET, 2.6, 8.0)
			var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.72; sp.height = 1.44; s.mesh = sp; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.004, 0.0, 0.012); s.material_override = m; s.position = c; fx.add_child(s); kept.append(s)
			for i in 5:
				band(fx, Transform3D(Basis.from_euler(Vector3(0.36, 0, 0.12)) * Basis(Vector3.UP, i * 1.35), c), Fx.VIOLET if i % 2 == 0 else Fx.BLUE, Vector4(0.80 + 0.12 * i, 1.25 + 0.30 * i, 5.2, 0.0))
			for i in 26:
				var u := randf() * TAU; var v := Vector3(cos(u), randf_range(-0.35, 0.7), sin(u)) * randf_range(2.0, 3.6); fx.streak(c + v, c + v * 0.28, randf_range(0.10, 0.26), Fx.VIOLET, 0.9, 0.03 * i)
			fx.put("card", "flash", Fx.T(c, 0, 2.7), Fx.VIOLET, 2.2, Vector4(3.0, 0.55, 0, 0)); fx.rocks(foe[0], 20, 3.0, 0.12, Fx.VIOLET[0], 0.15, 2.4); fx.light(c, Fx.VIOLET[0], 12.0)
			for f in g.fight.foes: f.pos = f.pos.lerp(Vector2(foe[0].x, foe[0].z), 0.42)
		"tornado":
			a.cast(0.8, 1.0); fx.dim(0.7, 2.0); var c: Vector3 = foe[0]; fx.sigil(c, 3.0, Fx.ICE, 2.0, 5.0)
			for i in 13:
				var h := i * 0.36; var q := 0.40 + 0.115 * i
				band(fx, Transform3D(Basis.from_euler(Vector3(0.16 * sin(i * 1.7), i * 2.1, 0.16 * cos(i * 1.3))), c + Vector3(0.18 * sin(i * 0.8), 0.15 + h, 0.12 * cos(i * 0.8))), Fx.ICE if i % 3 else Fx.BLUE, Vector4(q * 0.60, q * 1.45, 5.6, 0.0))
			fx.smoke(c, "ring", 18, 2.6, 1.4, Color(0.55, 0.68, 0.80), 1.7); fx.rocks(c, 26, 6.6, 0.12, Fx.ICE[0], 0.5, 2.0); fx.sparks(c + Vector3(0, 1.4, 0), "ring", 30, 2.8, Fx.ICE, 1.4, 0.7); fx.light(c + Vector3(0, 2, 1), Fx.ICE[0], 11.0)
		"ray":
			a.act("Spell_Simple_Shoot", 0.9, 1.0, 0.0, 20.0); fx.dim(0.9, 1.6); var s: Vector3 = o + Vector3(0.25, 1.35, -1.0); var t: Vector3 = foe[0] + Vector3(0, 1.0, -2.6)
			for i in 4: fx.streak(s, t + Vector3(0, 0, -1.0), [3.0, 1.9, 1.1, 0.5][i], [Fx.BLUE, Fx.ICE, Fx.ICE, Fx.ICE][i], 1.1)
			for i in 6: fx.put("floor", "sigil", Transform3D(Basis.looking_at(t - s, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (0.55 + 0.16 * i)), s.lerp(t, 0.06 + 0.13 * i)), Fx.BLUE, 1.4, Vector4(6, 1, 0, 0))
			fx.flash(s, 0.9, Fx.ICE, 0.9, 8.0); fx.flash(foe[0] + Vector3(0, 1.1, 0), 3.2, Fx.BLUE, 0.9, 9.0); fx.sparks(foe[0] + Vector3(0, 1.1, 0), "ball", 40, 4.0, Fx.ICE, 1.0, 0.7); fx.shock(foe[0], 3.0, Fx.BLUE, 0.8); fx.light(foe[0] + Vector3(0, 1.6, 1), Fx.ICE[0], 16.0)
		"firewall":
			a.cast(0.8, 1.0); fx.dim(0.7, 2.0); fx.crack(foe[0] + Vector3(0, 0, 1.2), 3.4, Fx.FIRE, 2.4)
			for i in 11:
				var at := Vector3(-3.4 + i * 0.68, 0, -0.7 + 0.35 * cos(i * 0.62)); fx.beam(at, 0.52, 2.6 + 0.5 * sin(i * 2.0), Fx.FIRE, 1.7, 1.0, 0.018 * absf(i - 5)); fx.fire(at, "up", 4, 2.0, 0.95, 1.3, Fx.FIRE, 1.3, 0.02 * absf(i - 5))
			fx.sparks(Vector3(0, 0.6, -0.6), "ball", 40, 4.4, Fx.FIRE, 1.4, 0.5); fx.light(Vector3(0, 1.8, 0.4), Fx.FIRE[0], 16.0)
		"erupt":
			a.cut("down", 0.16, 0.6, 16.0); fx.dim(0.75, 2.0); fx.crack(o + Vector3(0, 0, -1.8), 4.2, Fx.LAVA, 3.0)
			for i in 5:
				for k in [-1, 0, 1]:
					var at := o + Vector3(k * (0.35 + 0.42 * i) * (1.0 if i > 0 else 0.0), 0, -1.2 - 0.95 * i); fx.beam(at, 0.62, 3.4 + 0.4 * i, Fx.LAVA, 1.3, 1.0, 0.045 * i); fx.fire(at, "up", 4, 2.4, 1.0, 1.1, Fx.LAVA, 1.4, 0.045 * i)
			fx.rocks(foe[0], 50, 7.4, 0.24, Fx.LAVA[0], 1.4, 2.0); fx.shock(foe[0], 4.6, Fx.LAVA, 1.0); fx.light(foe[0] + Vector3(0, 2, 1), Fx.LAVA[0], 18.0)
		"spin":
			a.cut("rtl", 0.12, 0.7, 16.0); a.twirl(3.0, 0.9); fx.dim(0.55, 1.4)
			for i in 3: band(fx, Transform3D(Basis.from_euler(Vector3(0.06 * sin(i * 2.0), i * 2.1, 0.08 * cos(i * 2.0))), o + Vector3(0, 0.5 + 0.36 * i, 0)), Fx.FIRE if i % 2 == 0 else Fx.RED, Vector4(1.55 + 0.12 * i, 2.75 + 0.1 * i, 3.6, 0.0))
			fx.shock(o, 3.4, Fx.FIRE, 0.9); fx.sparks(o + Vector3(0, 0.8, 0), "ring", 44, 4.0, Fx.FIRE, 0.9, 0.7); fx.crack(o, 3.0, Fx.FIRE, 2.0); fx.light(o + Vector3(0, 1.8, 0), Fx.FIRE[0], 13.0)
		"chainbolt":
			a.cast(0.8, 1.0); fx.dim(0.95, 1.4); var pts := [o + Vector3(0.1, 1.5, -0.5), foe[0] + Vector3(0, 1.2, 0), foe[1] + Vector3(0, 1.2, 0), foe[2] + Vector3(0, 1.2, 0)]
			for q in [[0, 1], [1, 2], [2, 3], [1, 3]]:
				for k in 3: fx.bolt(pts[q[0]], pts[q[1]], [0.42, 0.24, 0.14][k], Fx.BOLT, 0.8)
			for p in pts.slice(1): fx.flash(p, 1.9, Fx.BOLT, 0.6, 7.0); fx.sparks(p, "star", 22, 2.4, Fx.BOLT, 0.8, 0.5); fx.crack(Vector3(p.x, 0, p.z), 1.4, Fx.BOLT, 1.6)
			fx.light(foe[0] + Vector3(0, 2, 1), Fx.BOLT[0], 15.0)
		"execute":
			a.cut("down", 0.18, 0.6, 16.0); fx.dim(0.95, 1.5); var c: Vector3 = foe[0] + Vector3(0, 1.3, 0)
			fx.streak(c + Vector3(1.6, 3.8, 0.2), c + Vector3(-1.2, -1.6, 0.2), 2.6, Fx.RED, 0.9); fx.streak(c + Vector3(1.3, 3.2, 0.3), c + Vector3(-1.0, -1.4, 0.3), 1.0, Fx.FIRE, 0.9); fx.flash(c, 3.6, Fx.RED, 0.8, 5.0); fx.crack(foe[0], 2.8, Fx.RED, 2.4); fx.sparks(c, "ball", 46, 4.4, Fx.RED, 1.0, 0.8); fx.rocks(foe[0], 26, 6.0, 0.18, Fx.RED[0], 1.3, 1.6); fx.light(c + Vector3(0, 0.6, 1), Fx.RED[0], 15.0)
