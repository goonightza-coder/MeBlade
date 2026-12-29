extends RefCounted
## Heavy blows open the houses of the city and bring them down; light ones only scratch the road. When it has long been quiet all is built up again.
## The world knows how a house falls (scripts/world/havoc.gd). Here stands only what a blow is worth: 1 is a hole, 2 a fallen front.
const S := preload("res://scripts/play/skills.gd")
const PER := 0.11 # for every 1.0 of a skill's strength
const NANO := 1.35 # in a suit of nano
const FOLK := 0.35 # other hunters are careful with their city
const CALM := 40.0 # seconds without a blow until the masons come
const BURNT := ["fire", "meteor", "firewall", "n_flare"]
const QUIETLY := ["heal", "shout", "taunt", "smoke", "slow", "mark", "banner"] # these push no walls
var main: Node
var t := 0.0
var used := false # is anything broken or scratched
var _mark := 0.0

func w(): return main.place.world
func here() -> bool: return main.story.here == "metro"

func setup() -> void:
	main.battle.happened.connect(_on)
	w().crumbled.connect(_fell)

func tick(dt: float) -> void:
	_mark = maxf(0.0, _mark - dt)
	w().people_at([main.me.position] + main.battle.folk.map(func(h): return h.body.position))
	if not used: return
	t += dt
	if t > CALM and main.story.breach.state == 0 and not main.battle.foes.any(func(f): return f.alive() and not f.still):
		used = false
		w().mend_houses()

## A break is closed: the masons come sooner.
func over() -> void: t = maxf(t, CALM - 14.0)

func blow(p: Vector3, power: float, reach: float) -> bool:
	if not w().house_by(p, reach): return false
	used = true
	t = 0.0
	w().smash(p, power, reach)
	return true

func scar(p: Vector3, size: float, kind := 0, yaw := 0.0) -> void:
	if _mark > 0.0 or p.y > 0.6: return
	_mark = 0.22
	used = true
	t = 0.0
	w().scar(p, size, kind, yaw)

func _on(what: String, d: Dictionary) -> void:
	if not what in ["area", "burst", "wall", "cut", "shut", "super", "boom"] or not here(): return
	if what == "boom": # monsters
		var lord: bool = d.foe.boss
		blow(d.at, 1.0 if lord else 0.5 if d.big else 0.22, d.r + (3.0 if lord else 1.0))
		if lord or d.big: scar(d.at, clampf(d.r * 2.0, 3.0, 11.0))
		return
	var h = d.by
	var id: String = d.get("id", "")
	if id in QUIETLY: return
	var k: float = (NANO if h.suit else 1.5 if h.god_t > 0.0 else 1.0) * (FOLK if h.ai else 1.0)
	var kind := 1 if BURNT.any(func(q): return id.begins_with(q)) else 0
	match what:
		"area":
			var hard: float = d.get("dmg", S.SKILL.get(id, {}).get("dmg", 1.0))
			var p := clampf(hard * PER, 0.03, 1.1) * k
			if d.get("what", "") == "line": # the first house in the way takes it
				var n := ceili(d.from.distance_to(d.to) / 1.5)
				for i in n + 1:
					if blow(d.from.lerp(d.to, float(i) / n), p, d.r + 0.4): break
				var v: Vector3 = d.to - d.from
				if d.i == 0 and hard > 2.0: scar(d.at, minf(v.length(), 12.0), 2, atan2(v.x, v.z))
				return
			blow(d.at, p, d.r + 0.6)
			if d.i == 0 and hard * d.get("n", 1) >= 3.0 and d.r > 2.0: scar(d.at, clampf(d.r * 1.8, 3.0, 11.0), kind)
		"burst":
			blow(d.at, clampf(S.SKILL.get(id, {}).get("dmg", 1.0) * PER, 0.05, 0.6) * k, d.r + 0.6)
			if id in ["fire", "meteor"]: scar(d.at, d.r * 1.6, 1)
		"wall": blow(d.at, clampf(S.SKILL.get(id, {}).get("dmg", 0.6) * PER, 0.04, 0.5) * k, 1.6)
		"shut": blow(h.body.position, 0.4, 5.0)
		"super": blow(h.body.position, 0.7 * k, 5.0)
		"cut":
			if d.last and h.cls != "mage" and not h.ai: # the last cut of a chain, right before a wall
				blow(h.body.position + main.battle.fwd(h.body.yaw) * (h.k.reach * 0.8), (0.20 if h.cls in ["great", "fist"] else 0.12) * k, 0.8)

func _fell(at: Vector3, stage: int) -> void:
	var near := clampf(1.0 - at.distance_to(main.me.position) / 45.0, 0.0, 1.0)
	main.show_.shake((1.5 if stage == 2 else 0.8) * near)
