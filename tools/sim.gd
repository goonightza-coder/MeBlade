extends SceneTree
## Plays whole duels without graphics to check balance and rules. godot --headless --script res://tools/sim.gd
const Fight = preload("res://scripts/fight.gd")
func duel(skill: float, react: float, diff: int, pl: int, el: int, sd: int) -> Dictionary:
	var f = Fight.new()
	f.setup(pl, el, diff, sd)
	var r := RandomNumberGenerator.new()
	r.seed = sd * 7 + 1
	var out := {"r": ""}
	var plan := {"go": false, "at": 0.0, "bad": false}
	f.ev.connect(func(n, d):
		if n == "wind":
			plan.go = true
			plan.at = r.randf_range(0.03, react)
			plan.bad = r.randf() > skill
		if n == "win" or n == "lose": out.r = n)
	f.begin()
	var tm := 0.0
	var side := 1
	var next := 0.0
	while out.r == "" and tm < 900.0:
		f.step(1.0 / 60.0)
		tm += 1.0 / 60.0
		if plan.go and f.tti() <= plan.at + 0.05:
			plan.go = false
			if not plan.bad:
				if f.a.has("heavy"): f.dodge(1)
				else: f.slash(-f.a.dir)
		if (f.st == Fight.S.OPEN or f.st == Fight.S.BROKEN) and tm > next and skill > 0.0:
			side = -side
			if f.slash(Vector2(side, 0.3)): next = tm + 0.05 + (1.0 - skill) * 0.3
		if skill > 0.5 and f.super_m >= 100.0 and f.st == Fight.S.IDLE: f.use_super()
		if skill > 0.5 and f.can_cast(): f.cast("heal" if f.p_hp < f.p_max * 0.55 else "fire")
	out.t = tm
	out.hp = f.p_hp / f.p_max
	out.stat = f.stat
	return out
func _init() -> void:
	for row in [["nothing", 0.0, 0.3, 1, 1, 1], ["weak", 0.45, 0.4, 1, 1, 1], ["weak easy", 0.45, 0.4, 0, 1, 1], ["okay", 0.7, 0.38, 1, 1, 1], ["good", 0.85, 0.3, 1, 1, 1], ["expert", 1.0, 0.18, 1, 1, 1], ["good L3 v E3", 0.85, 0.3, 1, 3, 3], ["okay hard", 0.7, 0.28, 2, 1, 1], ["good L6 v E6", 0.85, 0.3, 1, 6, 6]]:
		var w := 0
		var tt := 0.0
		var hp := 0.0
		var pr := 0
		for i in 60:
			var o := duel(row[1], row[2], row[3], row[4], row[5], i + 1)
			if o.r == "win": w += 1; hp += o.hp
			tt += o.t; pr += o.stat.parry
		print("%-14s win %3d%%  avg %5.1fs  hp left %3d%%  parries %.1f" % [row[0], w * 100 / 60, tt / 60, 100 * hp / maxf(w, 1), pr / 60.0])
	# rule checks
	var f = Fight.new(); f.setup(1, 1, 1, 5)
	var log := []
	f.ev.connect(func(n, d): log.append(n))
	f.begin(); f.combo = ["ltr"]; f.ci = 0; f.clean = true; f._attack()
	while f.tti() > 0.3: f.step(0.01)
	assert(f.slash(Vector2(1, 0))); while f.st != Fight.S.IDLE: f.step(0.01)
	print("same-way swipe hurts: ", "hurt" in log and not "parry" in log); log.clear()
	f.ci = 0; f._attack(); while f.tti() > 0.3: f.step(0.01)
	f.hurt_t = 0; f.slash_t = 0; print("counter swipe ok: ", f.slash(Vector2(-1, 0.4))); for i in 60: f.step(0.01)
	print("counter swipe parries: ", "parry" in log and not "hurt" in log); log.clear()
	f.combo = ["thrust"]; f.ci = 0; f._attack(); while f.tti() > 0.2: f.step(0.01)
	f.slash_t = 0; f.dodge(1); for i in 40: f.step(0.01)
	print("dodge avoids thrust: ", "dodged" in log and not "hurt" in log)
	quit()
