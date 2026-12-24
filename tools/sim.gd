extends SceneTree
## Plays whole stages without graphics to check rules and balance. godot --headless --script res://tools/sim.gd
const Fight = preload("res://scripts/fight.gd")
## how: parry, walk (only walks out of range), dash, mixed
func play(how: String, skill: float, diff: int, pl: int, stage: int, sd: int, skills := true) -> Dictionary:
	var f = Fight.new()
	f.setup(pl, stage, diff, sd)
	var r := RandomNumberGenerator.new(); r.seed = sd * 7 + 1
	var out := {"r": ""}
	var plan := {}
	f.ev.connect(func(n, d):
		if n == "wind": plan[d.foe] = {"at": r.randf_range(0.05, 0.36), "bad": r.randf() > skill, "how": how if how != "mixed" else ["parry", "walk", "dash"][r.randi() % 3]}
		if n == "win" or n == "lose": out.r = n)
	f.begin()
	var tm := 0.0
	var next := 0.0
	var side := 1
	while out.r == "" and tm < 600.0:
		var g = f.target()
		if g:
			var to: Vector2 = g.pos - f.pos
			f.move = to.normalized() if to.length() > 2.0 and g.tti() > 9.0 else Vector2.ZERO
			if g.tti() < 9.0 and plan.has(g.id) and not plan[g.id].bad:
				var q = plan[g.id]
				if q.how == "walk": f.move = -to.normalized() if to.length() < f.reach(g) + 0.5 else Vector2.ZERO
				elif g.heavy() or q.how == "dash":
					if g.tti() < q.at * 0.6: f.move = Vector2(-to.y, to.x).normalized(); f.dash()
				elif g.tti() < q.at: f.slash(-g.a.dir)
			if how != "none" and g.st in [Fight.S.OPEN, Fight.S.BROKEN] and tm > next and to.length() < 3.6:
				side = -side
				if f.slash(Vector2(side, 0.3)): next = tm + 0.06 + (1.0 - skill) * 0.3
			if skills and how != "none" and g.st == Fight.S.IDLE and to.length() < 6.0:
				if f.super_m >= 100.0 and to.length() < 3.5: f.use_super()
				elif f.p_hp < f.p_max * 0.55 and f.ready_skill("heal"): f.skill("heal")
				else:
					for s in ["bolt", "fire", "wave", "thrust"]:
						if f.ready_skill(s) and r.randf() < 0.01: f.skill(s); break
		f.step(1.0 / 60.0)
		tm += 1.0 / 60.0
		assert(f.pos.length() < 6.81)
	out.t = tm; out.hp = f.p_hp / f.p_max; out.stat = f.stat
	return out
func check(s: String, ok: bool) -> void:
	print("%s: %s" % [s, ok])
func lab(atk_name: String, dist := 2.0) -> Array:
	var f = Fight.new(); f.setup(1, 1, 1, 5); f.foes.pop_back(); f.begin()
	var g = f.foes[0]; g.pos = Vector2.ZERO; f.pos = Vector2(0, dist); g.yaw = PI; f.token = 0
	var log := []
	f.ev.connect(func(n, _d): log.append(n))
	f._start_combo(g, [atk_name])
	return [f, g, log]
func until(f, g, x: float) -> void:
	while g.tti() > x: f.step(0.01)
func _init() -> void:
	for row in [["stands still", "none", 0.0, 1, 1, 1], ["walks only", "walk", 0.9, 1, 1, 1], ["dashes only", "dash", 0.9, 1, 1, 1], ["parry weak easy", "parry", 0.45, 0, 1, 1], ["mixed weak", "mixed", 0.5, 1, 1, 1], ["mixed okay", "mixed", 0.7, 1, 1, 1], ["mixed good", "mixed", 0.85, 1, 1, 1], ["parry expert", "parry", 1.0, 1, 1, 1], ["good hard", "mixed", 0.85, 2, 1, 1], ["good stage 3", "mixed", 0.85, 1, 3, 3], ["good stage 6", "mixed", 0.85, 1, 6, 6]]:
		var w := 0; var tt := 0.0; var hp := 0.0; var pr := 0; var dg := 0; var sk := 0
		for i in 40:
			var o := play(row[1], row[2], row[3], row[4], row[5], i + 1)
			if o.r == "win": w += 1; hp += o.hp
			tt += o.t; pr += o.stat.parry; dg += o.stat.dodge; sk += o.stat.skill
		print("%-16s win %3d%%  avg %5.1fs  hp left %3d%%  parries %4.1f dodges %4.1f skills %4.1f" % [row[0], w * 100 / 40, tt / 40, 100 * hp / maxf(w, 1), pr / 40.0, dg / 40.0, sk / 40.0])
	var q := lab("ltr"); var f = q[0]; var g = q[1]; var log: Array = q[2]
	until(f, g, 0.3); f.slash(Vector2(-1, 0.3)); for i in 45: f.step(0.01)
	check("counter swipe parries", "parry" in log and not "hurt" in log)
	q = lab("ltr"); f = q[0]; g = q[1]; log = q[2]; until(f, g, 0.3); f.slash(Vector2(1, 0)); for i in 45: f.step(0.01)
	check("same-way swipe gets hit", "hurt" in log)
	q = lab("down"); f = q[0]; g = q[1]; log = q[2]; f.move = Vector2(0, 1); for i in 140: f.step(0.01)
	check("walking away dodges", "missed" in log and not "hurt" in log)
	q = lab("thrust"); f = q[0]; g = q[1]; log = q[2]; until(f, g, 0.12); f.move = Vector2(1, 0); f.dash(); for i in 30: f.step(0.01)
	check("dash dodges the red attack", "missed" in log and not "hurt" in log and f.pos.x > 2.0)
	q = lab("thrust"); f = q[0]; g = q[1]; log = q[2]; until(f, g, 0.2); f.slash(Vector2(-1, 0)); for i in 30: f.step(0.01)
	check("red attack cannot be parried", "hurt" in log)
	q = lab("ltr", 5.0); f = q[0]; g = q[1]; log = q[2]; for i in 130: f.step(0.01)
	check("far away is safe", not "hurt" in log)
	q = lab("ltr"); f = q[0]; g = q[1]; log = q[2]; f.skill("bolt"); check("skill has cooldown", not f.skill("bolt") and f.cd.bolt > 11.0)
	for i in 1250: f.p_hp = 100.0; f.step(0.01)
	check("cooldown ends", f.cd.bolt == 0.0)
	quit()
