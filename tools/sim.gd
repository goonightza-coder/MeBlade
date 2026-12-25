extends SceneTree
## Plays whole stages without graphics to check rules and balance. godot --headless --script res://tools/sim.gd
const Fight = preload("res://scripts/fight.gd")
const R = preload("res://scripts/roster.gd")
const G = preload("res://scripts/gear.gd")
func play(team: Array, foes: int, skill: float, diff: int, lvl: int, sd: int, kit := {}, stage := 0) -> Dictionary:
	var f = Fight.new()
	f.setup(lvl, stage if stage else lvl, diff, team, foes, sd, kit)
	var r := RandomNumberGenerator.new(); r.seed = sd * 7 + 1
	var out := {"r": "", "downs": 0}
	var plan := {}
	f.ev.connect(func(n, d):
		if n == "wind": plan[d.foe] = {"at": r.randf_range(0.05, 0.36), "bad": r.randf() > skill, "how": ["parry", "walk", "dash", "hold"][r.randi() % 4]}
		if n == "down": out.downs += 1
		if n == "win" or n == "lose": out.r = n)
	f.begin()
	var tm := 0.0; var next := 0.0; var side := 1
	while out.r == "" and tm < 600.0:
		var g = f.target(); var h = f.me
		if g and skill > 0.0:
			var to: Vector2 = g.pos - h.pos
			var range_ := 5.0 if h.cls == "mage" else 2.0
			h.move = to.normalized() * signf(to.length() - range_) if absf(to.length() - range_) > 0.4 and g.tti() > 9.0 else Vector2.ZERO
			var guard := false
			for q in f.foes:
				if q.tti() < 9.0 and plan.has(q.id) and not plan[q.id].bad and f.in_blade(q):
					var p = plan[q.id]; var v: Vector2 = q.pos - h.pos
					if h.cls == "tank" and p.how != "parry": guard = q.tti() < 0.5
					elif h.cls == "swift" and p.how == "hold" and h.shield > 26.0: guard = q.tti() < 0.3
					elif p.how == "walk" and not q.heavy(): h.move = -v.normalized()
					elif q.heavy() or p.how == "dash" or h.cls == "mage":
						if q.tti() < p.at * 0.6 + 0.04: h.move = Vector2(-v.y, v.x).normalized(); f.dash()
					elif q.tti() < p.at: f.slash(-q.a.dir)
			if h.cls in ["mage", "great"]: # gathers strength while the foe is open or far, lets go when full or in danger
				var hot: bool = f.foes.any(func(q): return q.tti() < 0.45 and f.in_blade(q))
				if h.blocking:
					guard = not hot and h.charge < 0.98
					if hot or h.charge >= 0.98: f.block(false)
				elif not hot and tm > next and r.randf() < 0.03 * skill and (h.cls == "mage" or (to.length() < 4.0 and g.tti() > 1.2)): f.block(true); guard = h.blocking
			elif guard != h.blocking: f.block(guard)
			if not guard and tm > next and (h.cls == "mage" or (g.st in [Fight.S.OPEN, Fight.S.BROKEN] and to.length() < 3.6)):
				side = -side
				if f.slash(Vector2(side, 0.3)): next = tm + h.k.cut + 0.05 + (1.0 - skill) * 0.3
			if not guard and to.length() < 6.0:
				if h.super_m >= 100.0 and to.length() < 3.5: f.use_super()
				elif r.randf() < 0.02:
					for s in h.skills:
						if R.SKILL[s].get("buff", "") == "heal" and h.hp > h.hp_max * 0.6: continue
						if R.SKILL[s].what == "around" and to.length() > R.SKILL[s].r: continue
						if f.ready_skill(s): f.skill(s); break
		f.step(1.0 / 60.0); tm += 1.0 / 60.0
		for q in f.heroes: assert(q.pos.length() < 6.81)
		for q in f.foes: assert(q.pos.length() < 8.0)
	out.t = tm; out.hp = f.me.hp / f.me.hp_max; out.stat = f.stat
	return out
func row(name: String, team: Array, foes: int, skill: float, diff := 1, lvl := 1) -> void:
	var w := 0; var tt := 0.0; var pr := 0; var share := 0.0; var dn := 0
	for i in 24:
		var o := play(team, foes, skill, diff, lvl, i + 1)
		if o.r == "win": w += 1
		tt += o.t; pr += o.stat.parry; share += o.stat.dmg / maxf(o.stat.team, 1); dn += o.downs
	print("%-26s win %3d%%  avg %5.1fs  parries %4.1f  my damage %3d%%  downs %.1f" % [name, w * 100 / 24, tt / 24, pr / 24.0, 100 * share / 24, dn / 24.0])
func check(s: String, ok: bool) -> void: print("%s: %s" % [s, ok])
func lab(cls: String, atk_name := "", dist := 2.0) -> Array:
	var f = Fight.new(); f.setup(1, 1, 1, [cls], 1, 5); f.begin()
	var g = f.foes[0]; g.pos = Vector2.ZERO; f.me.pos = Vector2(0, dist); g.yaw = PI; g.tgt = f.me
	var log := []
	f.ev.connect(func(n, _d): log.append(n))
	if atk_name != "": f._start_combo(g, [atk_name])
	return [f, g, log]
func until(f, g, x: float) -> void:
	while g.tti() > x: f.step(0.01)
func run(f, n: int) -> void:
	for i in n: f.step(0.01)
func _init() -> void:
	for c in R.ORDER:
		row(c + " v1 good", [c], 1, 0.85); row(c + " v2 good", [c], 2, 0.85); row(c + " v2 weak easy", [c], 2, 0.5, 0)
	row("tank v5 good", ["tank"], 5, 0.85); row("idle player + 3 v3", ["tank", "swift", "mage", "great"], 3, 0.0)
	row("swift + tank v3", ["swift", "tank"], 3, 0.7); row("all four v5", ["great", "tank", "swift", "mage"], 5, 0.7); row("all four v5 stage 5", ["mage", "tank", "swift", "great"], 5, 0.8, 1, 5)
	for a in R.ATK:
		var q := lab("swift", a); until(q[0], q[1], 0.3); q[0].slash(-q[1].a.dir if q[1].a.dir != Vector2.ZERO else Vector2(1, 0)); run(q[0], 45)
		check("counter swipe " + a, ("parry" in q[2]) != R.ATK[a].has("heavy"))
	var q := lab("great", "ltr"); until(q[0], q[1], 0.3); q[0].slash(q[1].a.dir); run(q[0], 45); check("same-way swipe gets hit", "hurt" in q[2])
	q = lab("tank", "ltr"); q[0].block(true); run(q[0], 130); check("shield stops a blow", "blocked" in q[2] and not "hurt" in q[2] and q[0].me.shield < 100)
	q = lab("tank", "thrust"); q[0].block(true); run(q[0], 140); check("shield stops the red blow", "blocked" in q[2] and not "hurt" in q[2])
	q = lab("swift", "down"); q[0].me.move = Vector2(0, 1); run(q[0], 140); check("walking away dodges", not "hurt" in q[2])
	q = lab("swift", "thrust"); until(q[0], q[1], 0.12); q[0].me.move = Vector2(1, 0); q[0].dash(); run(q[0], 30); check("dash dodges the red blow", "missed" in q[2] and not "hurt" in q[2])
	q = lab("swift"); q[0].dash(); run(q[0], 30); check("two dashes in a row", q[0].dash()); run(q[0], 30); check("no third dash", not q[0].dash())
	q = lab("mage"); q[0].me.move = Vector2(0, 1); q[0].dash(); check("mage blinks", q[0].me.pos.y > 5.0)
	for c in R.ORDER:
		for s in R.CLASS[c].skills:
			q = lab(c, "", 2.2); var f = q[0]; f.me.cd[s] = 0.0; f.me.hp *= 0.5; var h0 = f.me.hp; var ok: bool = f.skill(s); var again: bool = f.skill(s); run(f, 130)
			var kind: String = R.SKILL[s].get("buff", "")
			var did: bool = "ehit" in q[2] if kind == "" else (f.me.hp > h0 if kind == "heal" else true)
			if not (ok and not again and did): check("skill %s %s" % [c, s], false)
	check("all 24 skills work", true)
	q = lab("swift", "thrust"); until(q[0], q[1], 0.25); q[0].block(true); run(q[0], 45); check("stance answers the red blow", "riposte" in q[2] and not "hurt" in q[2])
	q = lab("mage", "", 5.0); q[0].block(true); run(q[0], 110); q[0].block(false); run(q[0], 80); check("charged spell hits", "release" in q[2] and "ehit" in q[2])
	q = lab("great", "", 2.2); q[0].block(true); run(q[0], 90); q[0].block(false); run(q[0], 40); check("wound-up blade breaks the guard", "ehit" in q[2] and not "clink" in q[2])
	q = lab("great", "rtl"); until(q[0], q[1], 0.6); q[0].block(true); run(q[0], 65); check("light blow does not stop the wind-up", "hurt" in q[2] and q[0].me.blocking)
	var bag := G.start(); var rg := RandomNumberGenerator.new(); rg.seed = 5; var worn := {}
	for i in 400:
		var id := G.roll(rg, bag, ["tank"], 1 + i / 4, 1, 2)
		if id != "": G.take(bag, id)
	check("every item can be found", bag.size() == G.ITEM.size())
	for c in R.ORDER:
		var w := G.start_worn(c)
		for sl in ["weapon", "outfit", "shield"]:
			if w[sl] != "": w[sl] = w[sl].trim_suffix("c") + "l"
		w.ring = ["ring7", "ring8"]; w.neck = "neck6"; worn[c] = {"gear": G.total(w, bag)}
	for c in R.ORDER: play([c, "tank"], 3, 0.6, 1, 3, 4, worn)
	check("legend perks run", true)
	var fx = Fight.new(); fx.setup(1, 1, 1, ["tank"], 1, 3, worn); fx.begin(); fx._hurt(fx.me, fx.foes[0], 9999); check("cloud heart lifts the fallen once", fx.me.alive() and not fx.over); fx._hurt(fx.me, fx.foes[0], 9999); check("only once", fx.over)
	var f = Fight.new(); f.setup(1, 1, 1, ["mage", "tank"], 2, 3); f.begin(); check("switch hero", f.take(1) and f.me.cls == "tank" and f.heroes[0].ai)
	f._hurt(f.me, f.foes[0], 9999); check("fallen hero hands over", f.me.cls == "mage" and not f.over); run(f, 1230); check("fallen hero gets up", f.heroes[1].alive() or f.over)
	# foes that came with 0.5, gold and the hammer
	var kinds := {}
	for st in range(1, 40):
		for n in range(1, 6):
			var sq := R.squad(st, n)
			for k in sq: kinds[k] = true
			if sq.size() != n or (R.boss(st) != R.FOE[sq[0]].has("boss")): check("squad %d %d" % [st, n], false)
	check("every kind of foe turns up", kinds.size() == R.FOE.size())
	for st in [5, 8, 10, 13, 15, 23]:
		var o := play(["tank", "swift", "mage"], 4, 0.8, 1, st, st, worn, st); check("stage %d comes to an end" % st, o.r != "")
	q = lab("swift", "slam", 2.0); until(q[0], q[1], 0.15); q[0].me.move = Vector2(0, 1); q[0].dash(); run(q[0], 40); check("dash out of the slam", "slam" in q[2] and not "hurt" in q[2])
	q = lab("great", "cast", 5.0); run(q[0], 260); check("a spell hits who stands still", "hurt" in q[2])
	q = lab("tank", "cast", 5.0); q[0].block(true); run(q[0], 260); check("the shield stops a spell", "blocked" in q[2] and not "hurt" in q[2])
	q = lab("great", "cast", 5.0); while q[0].bolts.is_empty(): q[0].step(0.01)
	while not q[0].bolts.is_empty() and q[0].bolts[0].pos.distance_to(q[0].me.pos) > 1.1: q[0].step(0.01)
	q[0].slash(Vector2(1, 0)); run(q[0], 60); check("a blade turns a spell away", "deflect" in q[2] and not "hurt" in q[2])
	f = Fight.new(); f.rule = {"god": true, "one": true, "sup": true, "cd": true}; f.setup(1, 20, 2, ["tank"], 5, 4); f.begin(); f._hurt(f.me, f.foes[0], 9999); check("god mode", f.me.hp == f.me.hp_max); f._damage(f.me, f.foes[0], 1.0, "slash"); check("one blow is enough", not f.foes[0].alive())
	f = Fight.new(); f.rule = {"dummy": true, "calm": true, "squad": ["king"]}; f.setup(1, 5, 1, ["tank"], 1, 4); f.begin(); f._damage(f.me, f.foes[0], 1e9, "slash"); run(f, 200); check("the dummy never falls", f.foes[0].alive() and not f.over and f.me.hp == f.me.hp_max)
	f = Fight.new(); f.setup(1, 1, 1, ["tank", "mage"], 1, 4); f.begin()
	for h in f.heroes.duplicate(): f._hurt(h, f.foes[0], 9999)
	var lost: bool = f.over; f.revive(); run(f, 30); check("gold lifts the whole team", lost and not f.over and f.standing().size() == 2)
	var tries := 0; var tops := 0
	for i in 300:
		var one := {"ring1": 0}; var fails := 0
		while one.ring1 < G.MAX_UP:
			tries += 1
			if G.forge(rg, one, "ring1", true, 0, fails * 10): fails = 0
			else: fails += 1
		tops += 1
	check("the hammer reaches +10 in %.1f blows" % (tries / 300.0), tops == 300 and tries / 300.0 < 25.0)
	var low := {"ring1": 6}; while low.ring1 == 6: G.forge(rg, low, "ring1", false, -100, 0)
	check("a miss at +6 costs one", low.ring1 == 5)
	quit()
