extends Node3D
const Fight = preload("res://scripts/fight.gd")
const R = preload("res://scripts/roster.gd")
const Kit = preload("res://scripts/kit.gd")
const Armor = preload("res://scripts/armor.gd")
const Figs = preload("res://scripts/figs.gd")
const Gear = preload("res://scripts/gear.gd")
const Goals = preload("res://scripts/goals.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Arena = preload("res://scripts/arena.gd")
const Hud = preload("res://scripts/hud.gd")
const Rig = preload("res://scripts/rig.gd")
enum M { MENU, INTRO, FIGHT, PAUSE, WIN, LOSE }

var mode := M.MENU
var fight: Fight
var arena: Arena
var hero: Rig # the figure the player steers
var pool := {} # kind -> figures, built once and reused
var men: Array = [] # Actors of the heroes, same order as fight.heroes
var foes: Array = [] # Actors of the foes, same order as fight.foes
var shade: Rig # the decoy of the shadow swordsman
var show := {} # Actors on the title and team screens
var marks: Array[MeshInstance3D] = []
var fx := Fx.new()
var gather: MeshInstance3D # light that grows on the weapon while strength is gathered
var key := OmniLight3D.new() # lights the line-up and the equipment page from the front
var fresh_save := {}
var turn := 0.0 # how the player turned the figure on the equipment page
var trial := "" # item tried on but not yet worn
var ghost: StandardMaterial3D
var odd := false
var hud: Hud
var cam := Camera3D.new()
var sv := {"lvl": 1, "xp": 0, "foe": 1, "gen": 1, "wins": 0, "diff": 1, "cls": "tank", "mates": [], "crowd": 2, "arrow": true, "sound": true, "music": true, "vib": true, "hq": true, "seen": {}, "own": {}, "worn": {}, "kit": {}, "fresh": [],
	"gold": Gear.START_GOLD, "stage": 0, "bad": {}, "safe": false, "tally": {}, "day": {}, "prize": {}, "left": false, "bsize": 1, "fxl": true, "cheat": {},
	"heroes": [], "lead": 0, "book": {}, "ver": 6}
## the admin page: values that are not in here are ordinary
const CHEAT := {"god": [false, true], "one": [false, true], "cd": [false, true], "sup": [false, true], "speed": [1.0, 1.5, 2.0, 0.5], "foe_hp": [1.0, 2.0, 4.0, 0.25, 0.5], "foe_dmg": [1.0, 2.0, 0.0, 0.5], "luck": [0, 30, 100], "drop": [0, 1, 2]}
var drill := {} # the training ground: {foe, n, calm, free}; empty in a real fight
var lives := 0 # times stood up again in this stage
var forging := {} # the blow that is on its way: {t, ok, was, now, id}
var forge_on := false # hammers on until told to stop
var save_path := "user://save.cfg"
var mt := 0.0 # real seconds in this mode
var shake := 0.0
var stop_t := 0.0
var slow_t := 0.0
var slow_v := 1.0
var lesson := ""
var lesson_t := 0.0
var touches := {}
var joy := Vector2.ZERO # screen direction, y down, length 0..1
var joy_at := Vector2.ZERO
var joy_on := false
var walked := 0.0
var result := {}
var cam_yaw := 0.0
var cam_p := Vector3(0, 3, 6)
var cam_l := Vector3(0, 1.5, -2)
var foot := 0.0
# fx
var trails := []
var sparks: Array[GPUParticles3D] = []
var si := 0
var embers: GPUParticles3D
var blaze: GPUParticles3D
var motes: GPUParticles3D
var puff: GPUParticles3D
var flash := OmniLight3D.new()
var star: MeshInstance3D
var ring: MeshInstance3D
var bolt: MeshInstance3D
var flying := {} # shot number -> node
var music := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var snd := {}
var songs := {}
var voices: Array[AudioStreamPlayer] = []
var vi := 0

func _ready() -> void:
	fresh_save = sv.duplicate(true)
	load_save()
	arena = Arena.new()
	add_child(arena)
	cam.far = 200.0
	cam.near = 0.08
	cam.fov = 52.0
	add_child(cam)
	cam.current = true
	fx.main = self
	add_child(fx)
	_make_fx()
	_make_audio()
	for i in 5:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		m.mesh = pm
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/reach.gdshader")
		sm.set_shader_parameter("a", 0.0)
		m.material_override = sm
		m.visible = false
		add_child(m)
		marks.append(m)
	_crowd()
	show["guard"] = Actor.new(_figure("guard", 0), "guard")
	_figure("frost", 0)
	key.light_color = Color(1.0, 0.93, 0.85)
	key.omni_range = 11.0
	key.position = Vector3(-1.9, 3.0, 3.6)
	key.visible = false
	add_child(key)
	gather = _sprite("glow")
	gather.mesh.material.no_depth_test = false
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Hud.new()
	hud.main = self
	cl.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_settings()
	to_menu()
	_prepare()

## Draws one of everything behind a dark screen, so the phone has it ready before the first fight.
func _prepare() -> void:
	hud.wait_t = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	fx.warm()
	if fight == null:
		for k in show:
			show[k].rig.visible = true

## One figure on the title and team screens for everyone who exists.
func _crowd() -> void:
	for i in sv.heroes.size():
		dress(i)
	for k in show.keys():
		if k.begins_with("h") and int(k.substr(1)) >= sv.heroes.size():
			show[k].rig.visible = false
			show.erase(k)

## Hero i as a person: {name, who, lvl, st, worn, kit, ...}
func man(i: int) -> Dictionary:
	return sv.heroes[clampi(i, 0, sv.heroes.size() - 1)]

func _figure(kind: String, n: int) -> Rig:
	if not pool.has(kind):
		pool[kind] = []
	while pool[kind].size() <= n:
		var r: Rig = Figs.make(kind)
		add_child(r)
		pool[kind].append(r)
		_add_trail(r, R.FOE[kind].col.lightened(0.12) if R.FOE.has(kind) else Color(0.6, 1.0, 0.7))
	return pool[kind][n]

# ---------------------------------------------------------------- save and settings
func load_save() -> void:
	var c := ConfigFile.new()
	if c.load(save_path) == OK:
		for k in sv:
			sv[k] = c.get_value("s", k, sv[k])
	_mend()

## Fills in what a new player, or a save from an older version, does not have yet.
func _mend() -> void:
	if sv.stage < 1 or sv.stage > sv.foe:
		sv.stage = sv.foe
	for id in Gear.start():
		if not sv.own.has(id):
			sv.own[id] = 0
	for c in R.ORDER:
		for id in R.CLASS[c].pick:
			if not sv.book.has(id):
				sv.book[id] = 1
	# a save from before there were people: every class becomes one
	if sv.heroes.is_empty() and sv.worn is Dictionary and not sv.worn.is_empty():
		var n := 0
		for q in [["tank", "kael", "เคล"], ["swift", "lyra", "ไลรา"], ["mage", "aria", "อาเรีย"], ["great", "dorn", "ดอร์น"]]:
			var p := Gear.person(q[0], q[1], q[2])
			p.lvl = sv.lvl
			p.pts = Gear.ATTR_LVL * (sv.lvl - 1)
			p.worn.merge(sv.worn.get(q[0], {}), true)
			p.kit = sv.kit.get(q[0], p.kit)
			for id in p.kit:
				sv.book[id] = maxi(1, sv.book.get(id, 1))
			if sv.cls == q[0]:
				sv.lead = n
			sv.heroes.append(p)
			n += 1
		sv.mates = []
		sv.worn = {}
	for p in sv.heroes:
		p.merge(Gear.person("tank", "aria", "ไร้นาม"))
		if not Figs.WHO.has(p.who):
			p.who = "aria"
		var base := Gear.start_worn("tank")
		for sl in base:
			if not p.worn.has(sl):
				p.worn[sl] = base[sl]
		for sl in ["weapon", "outfit", "shield", "neck", "ear", "brace"]:
			if p.worn[sl] != "" and not (Gear.ITEM.has(p.worn[sl]) and Gear.ITEM[p.worn[sl]][0] == sl and sv.own.has(p.worn[sl])):
				p.worn[sl] = base[sl]
		p.worn.ring = p.worn.ring.map(func(i): return i if sv.own.has(i) and Gear.ITEM.has(i) else "")
		while p.worn.ring.size() < 2:
			p.worn.ring.append("")
		for k in ["kit", "gkit"]:
			p[k] = p[k].map(func(i): return i if R.SKILL.has(i) and not R.passive(i) else "")
			while p[k].size() < 4:
				p[k].append("")
		p.pas = p.pas.map(func(i): return i if R.SKILL.has(i) and R.passive(i) else "")
		_tidy(p)
	sv.lead = clampi(int(sv.lead), 0, maxi(0, sv.heroes.size() - 1))
	sv.mates = sv.mates.filter(func(c): return (c is int or c is float) and int(c) < sv.heroes.size() and int(c) != sv.lead)

## Skills that nobody lends any more leave their places; new ones find an empty place by themselves.
func _tidy(p: Dictionary) -> void:
	var have := Gear.lent(p.worn)
	for i in 4:
		if p.kit[i].begins_with("g_"):
			p.kit[i] = ""
		if p.gkit[i].begins_with("g_") and not p.gkit[i] in have:
			p.gkit[i] = ""
	for id in have:
		if not id in p.gkit and "" in p.gkit:
			p.gkit[p.gkit.find("")] = id
	for id in p.kit: # what is left over takes the ordinary skills
		if have.is_empty():
			break
		if id != "" and not id in p.gkit and "" in p.gkit:
			p.gkit[p.gkit.find("")] = id

const HAIR := [[Color(0.030, 0.014, 0.012), Color(0.165, 0.075, 0.052)], [Color(0.012, 0.010, 0.013), Color(0.075, 0.062, 0.075)], [Color(0.10, 0.018, 0.014), Color(0.52, 0.12, 0.085)], [Color(0.30, 0.185, 0.085), Color(0.92, 0.74, 0.48)], [Color(0.34, 0.35, 0.42), Color(0.95, 0.97, 1.0)], [Color(0.03, 0.05, 0.16), Color(0.20, 0.34, 0.80)], [Color(0.09, 0.03, 0.15), Color(0.50, 0.24, 0.72)]]
const IRIS := [Color(0.36, 0.19, 0.08), Color(0.12, 0.42, 0.60), Color(0.24, 0.48, 0.18), Color(0.45, 0.25, 0.75), Color(0.62, 0.12, 0.10), Color(0.72, 0.52, 0.12), Color(0.35, 0.38, 0.42)]
const SKIN := [Color(0.79, 0.62, 0.54), Color(0.76, 0.57, 0.48), Color(0.69, 0.50, 0.40), Color(0.57, 0.38, 0.28), Color(0.45, 0.28, 0.20), Color(0.33, 0.20, 0.145)]
const SLIDES := ["eye", "tilt", "brow", "nose", "bridge", "mouth", "jaw", "tall", "wide"]

## How a person looks, in the ordinary shape or in that of a god.
func look_of(p: Dictionary, worn: Dictionary, god := false) -> Dictionary:
	var o := Gear.look(worn)
	o.who = p.who
	o.m = p.m
	if p.hc >= 0:
		o.hc = HAIR[p.hc]
	if p.iris >= 0:
		o.iris = IRIS[p.iris]
	if p.skin >= 0:
		o.skin = SKIN[p.skin]
	o.tall = 1.0 + 0.06 * p.tall
	o.wide = 1.0 + 0.07 * p.wide
	if god:
		o.merge(Gear.shape(worn), true)
	return o

## Puts on what is worn, or the thing being tried.
func dress(i: int) -> void:
	var p: Dictionary = hud.draft if hud and hud.page == "make" and hud.draft_i == i else man(i)
	var k := "h%d" % i
	var worn: Dictionary = p.worn
	var here: bool = hud != null and hud.page == "gear" and hud.who == i
	if trial != "" and here:
		worn = worn.duplicate(true)
		if Gear.ITEM[trial][0] != "ring":
			worn[Gear.ITEM[trial][0]] = trial
		elif not trial in worn.ring:
			worn.ring[0] = trial
	var o := look_of(p, worn, here and hud.g_god)
	if not pool.has(k):
		pool[k] = [Figs.make(k, o)]
		add_child(pool[k][0])
		_add_trail(pool[k][0], R.CLASS[o.cls].col.lightened(0.12))
	var rig: Rig = pool[k][0]
	Figs.dress(rig, o)
	for q in trails:
		if q.rig == rig:
			q.col = Color(1.0, 0.8, 0.45) if o.cls == "tank" else R.CLASS[o.cls].col.lightened(0.12)
	if not show.has(k) or show[k].kind != o.cls:
		show[k] = Actor.new(rig, o.cls)
		show[k].rest = "Idle_Loop"
		show[k].reset()
		rig.carry(Figs.SHOW.get(o.cls, Figs.POSE[o.cls]), true)
	for q in [["weapon", "held"], ["shield", "guard"]]:
		var s: Array = Gear.shine(sv.own.get(worn.get(q[0], ""), 0))
		Figs.shine(rig, q[1], s[0], s[1] * (1.0 if q[1] == "held" else 0.30))

func wear(i: int, id: String) -> void:
	var w: Dictionary = man(i).worn
	var s: String = Gear.ITEM[id][0]
	if s == "ring":
		if id in w.ring:
			w.ring[w.ring.find(id)] = ""
		elif "" in w.ring:
			w.ring[w.ring.find("")] = id
		else:
			w.ring = [w.ring[1], id]
	elif s in ["neck", "ear", "brace"]:
		w[s] = "" if w[s] == id else id
	else:
		w[s] = id
	_tidy(man(i))

func store() -> void:
	var c := ConfigFile.new()
	for k in sv:
		c.set_value("s", k, sv[k])
	c.save(save_path)

func cheat(k: String):
	return sv.cheat.get(k, CHEAT[k][0])

func pay(n: int) -> bool:
	if sv.gold < n:
		hud.toast("เงินไม่พอ ขาดอีก %s" % Gear.money(n - sv.gold))
		play("forge_bad", -8.0, 1.4)
		return false
	sv.gold -= n
	return true

func count(k: String, n := 1) -> void:
	if drill.is_empty():
		Goals.add(sv, k, n)

## The whole save as text, to keep somewhere or to move to another phone.
func code() -> String:
	var b := var_to_bytes(sv)
	var z := b.compress(FileAccess.COMPRESSION_DEFLATE)
	return "MEBLADE1-%d-%s-%s" % [b.size(), Marshalls.raw_to_base64(z), str(b.size() * 31 + hash(z)).md5_text().left(6)]

func take_code(s: String) -> bool:
	var q := s.strip_edges().replace("\n", "").replace(" ", "").split("-")
	if q.size() != 4 or q[0] != "MEBLADE1" or not q[1].is_valid_int() or int(q[1]) < 16 or int(q[1]) > 1000000:
		return false
	var z := Marshalls.base64_to_raw(q[2])
	if z.is_empty() or str(int(q[1]) * 31 + hash(z)).md5_text().left(6) != q[3]:
		return false
	var v = bytes_to_var(z.decompress(int(q[1]), FileAccess.COMPRESSION_DEFLATE))
	if not v is Dictionary:
		return false
	for k in sv:
		if v.has(k) and typeof(v[k]) == typeof(sv[k]):
			sv[k] = v[k]
	for id in sv.own.keys():
		if not Gear.ITEM.has(id):
			sv.own.erase(id)
		else:
			sv.own[id] = clampi(sv.own[id], 0, Gear.MAX_UP)
	sv.lvl = clampi(sv.lvl, 1, 999)
	sv.foe = clampi(sv.foe, 1, 9999)
	if not v.has("heroes"):
		sv.heroes = []
	for id in sv.book.keys():
		if not R.SKILL.has(id):
			sv.book.erase(id)
	for p in sv.heroes:
		p.lvl = clampi(int(p.get("lvl", 1)), 1, 999)
	_mend()
	_crowd()
	return true

func apply_settings() -> void:
	AudioServer.set_bus_mute(0, false)
	music.volume_db = -11.0 if sv.music else -80.0
	wind.volume_db = -20.0 if sv.sound else -80.0
	get_viewport().scaling_3d_scale = 0.9 if sv.hq else 0.62
	get_viewport().mesh_lod_threshold = (1.0 if fight == null else (1.6 if men.size() + foes.size() < 5 else 2.4)) if sv.hq else 4.0
	fx.lite = not sv.fxl
	arena.sun.shadow_enabled = true
	arena.env.glow_enabled = true

func buzz(ms: int) -> void:
	if sv.vib:
		Input.vibrate_handheld(ms)

# ---------------------------------------------------------------- modes
func set_mode(m: int) -> void:
	mode = m
	mt = 0.0
	touches.clear()
	joy = Vector2.ZERO
	joy_on = false

func _clear() -> void:
	Engine.time_scale = 1.0
	for k in pool:
		for r in pool[k]:
			r.visible = false
			_see_through(r, 0.0)
			set_heat(1.0, r)
			Figs.near(r, false)
	if shade:
		shade.visible = false
	fx.clear()
	fx.tick(0.0)
	for m in marks:
		m.visible = false
		m.material_override.set_shader_parameter("a", 0.0)
	for n in flying:
		flying[n].queue_free()
	flying.clear()
	men.clear()
	foes.clear()
	arena.env.ambient_light_energy = arena.amb
	lesson = ""
	stop_t = 0.0
	slow_t = 0.0

func to_menu() -> void:
	_clear()
	fight = null
	drill = {}
	trial = ""
	arena.theme(0)
	fx.base = []
	tune("menu")
	_crowd()
	for k in show:
		show[k].reset()
		if k != "guard":
			show[k].rig.carry(Figs.SHOW.get(show[k].kind, Figs.POSE[show[k].kind]), true)
	apply_settings()
	set_mode(M.MENU)
	if sv.heroes.is_empty():
		hud.make(0)

var crew := [] # which person each hero of the fight is

func kit_of(i: int) -> Dictionary:
	var p := man(i)
	var up := {}
	for id in p.kit + p.gkit + p.pas:
		if id.begins_with("g_"): # as strong as the thing that lends it
			up[id] = 1 + mini(4, int(sv.own.get(Gear.lender(id), 0) * 0.45))
		elif id != "":
			up[id] = sv.book.get(id, 1)
	return {"cls": Gear.cls(p.worn), "name": p.name, "lvl": p.lvl, "gear": Gear.sum(p, sv.own, sv.book), "skills": p.kit, "gods": p.gkit, "trained": up, "relic": not Gear.relics(p.worn).is_empty()}

func start_stage() -> void:
	_clear()
	key.visible = false
	fight = Fight.new()
	crew = [sv.lead]
	for c in sv.mates:
		if not int(c) in crew:
			crew.append(int(c))
	for i in crew:
		dress(i)
		if not Gear.relics(man(i).worn).is_empty():
			Figs.fetch(look_of(man(i), man(i).worn, true))
	if drill.is_empty():
		for k in ["god", "one", "cd", "sup", "foe_hp", "foe_dmg"]:
			fight.rule[k] = cheat(k)
	else:
		var squad := []
		for i in drill.n:
			squad.append(drill.foe)
		fight.rule = {"god": true, "dummy": true, "calm": drill.calm, "cd": drill.free, "sup": drill.free, "squad": squad, "foe_hp": 6.0}
	lives = 0
	fight.setup(sv.stage, sv.diff, crew.map(kit_of), sv.crowd)
	fight.rng.randomize()
	arena.theme(R.place(sv.stage))
	fx.base = []
	tune("boss" if R.boss(sv.stage) and drill.is_empty() else "music")
	fight.ev.connect(_on_ev)
	result = {}
	walked = 0.0
	for h in fight.heroes:
		var r: Rig = pool["h%d" % crew[h.id]][0]
		r.visible = true
		r.position = Vector3(h.pos.x, 0, h.pos.y)
		men.append(Actor.new(r, h.cls))
	var n := {}
	for f in fight.foes:
		n[f.kind] = n.get(f.kind, -1) + 1
		var r := _figure(f.kind, n[f.kind])
		r.visible = true
		r.position = Vector3(f.pos.x, 0, f.pos.y)
		foes.append(Actor.new(r, f.kind))
	hero = men[0].rig
	apply_settings()
	cam_yaw = 0.0
	hud.fresh()
	if not drill.is_empty():
		set_mode(M.FIGHT)
		fight.begin()
		return
	set_mode(M.INTRO)
	play("roar", -4.0, 0.9 if not R.boss(sv.stage) else 0.65)

## Gets the player and the companions back on their feet for gold.
func revive() -> void:
	var n := revive_cost()
	if mode != M.LOSE or not pay(n):
		return
	lives += 1
	sv.gen = maxi(1, sv.gen - 1)
	result = {}
	fight.revive()
	for i in men.size():
		if men[i].dead:
			men[i].rise()
		_poof(men[i].rig.position, Color(1.0, 0.8, 0.4))
		fx.beam(men[i].rig.position, 0.9, 5.0, Fx.GOLD, 0.9)
	play("heal", 0.0)
	play("win", -8.0, 1.3)
	set_mode(M.FIGHT)
	hud.fresh()

func revive_cost() -> int:
	return (3000 + 1000 * (fight.stage if fight else 1)) * int(pow(2, lives))

func pause() -> void:
	if mode == M.FIGHT:
		set_mode(M.PAUSE)
		fight.block(false)
		Engine.time_scale = 1.0

func resume() -> void:
	set_mode(M.FIGHT)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == M.FIGHT:
			pause()
		elif mode == M.PAUSE:
			resume()
		elif mode == M.MENU:
			if hud.page == "":
				store()
				get_tree().quit()
			press("back")
		elif mode != M.INTRO:
			to_menu()
	elif w == NOTIFICATION_APPLICATION_PAUSED and fight:
		pause()

func press(id: String) -> void:
	play("tap", -6.0)
	if id.begins_with("lead_"):
		var c := int(id.trim_prefix("lead_"))
		if sv.lead != c:
			# the old leader stays in the team when the new one was already in it
			if c in sv.mates:
				sv.mates.erase(c)
				sv.mates.append(sv.lead)
			sv.lead = c
			_greet(c)
	elif id.begins_with("mate_"):
		var c := int(id.trim_prefix("mate_"))
		if c in sv.mates:
			sv.mates.erase(c)
		else:
			sv.mates.append(c)
			_greet(c)
	elif id.begins_with("crowd_"):
		sv.crowd = int(id.trim_prefix("crowd_"))
	elif id.begins_with("wh_"):
		_try("")
		hud.who = int(id.trim_prefix("wh_"))
		hud.g_god = false
		if not hud.g_slot in Gear.slots(man(hud.who).worn):
			hud.g_slot = "weapon"
		turn = 0.0
		dress(hud.who)
		if hud.page == "gear":
			_greet(hud.who)
	elif id.begins_with("gs_"):
		_try("")
		hud.g_slot = id.trim_prefix("gs_")
		hud.g_leaf = 0
	elif id.begins_with("gi_"):
		_try(id.trim_prefix("gi_"))
	if hud.folk.press(id):
		apply_settings()
		store()
		return
	if _press_more(id):
		return
	match id:
		"play", "team":
			if mode != M.MENU:
				to_menu()
			hud.page = "team"
		"gear":
			if mode != M.MENU:
				to_menu()
			hud.g_back = hud.page
			hud.page = "gear"
			hud.who = sv.lead
			hud.g_slot = "weapon"
			hud.g_leaf = 0
			hud.g_god = false
			turn = 0.0
			dress(hud.who)
		"skills":
			if mode != M.MENU:
				to_menu()
			if hud.page != "gear":
				hud.who = sv.lead
			hud.k_back = hud.page
			hud.page = "skills"
		"found": # straight from the chest to the item
			var it: Array = Gear.ITEM[result.find]
			to_menu()
			hud.g_back = ""
			hud.page = "gear"
			hud.who = sv.lead
			hud.g_slot = it[0] if it[0] in Gear.slots(man(sv.lead).worn) else "weapon"
			hud.g_god = false
			hud.g_leaf = hud.folk.leaf_of(result.find)
			_try(result.find)
		"wear":
			if trial != "" and sv.own.has(trial):
				wear(hud.who, trial)
				_try(trial)
				if not hud.g_slot in Gear.slots(man(hud.who).worn):
					hud.g_slot = "weapon"
				if hud.g_slot in ["weapon", "outfit", "shield"]:
					_greet(hud.who)
				play("clang2", -9.0, 1.3)
		"go", "again":
			start_stage()
		"resume":
			resume()
		"menu":
			to_menu()
			hud.page = ""
		"settings", "help", "credits":
			hud.page = id
		"back":
			forge_on = false
			_try("")
			if hud.page == "make" and sv.heroes.is_empty():
				hud.toast("สร้างตัวละครก่อน แล้วเริ่มเล่นได้เลย")
			elif hud.page == "make":
				hud.page = "team"
				_crowd()
			elif hud.page == "skills":
				hud.page = hud.k_back
				if hud.page == "gear":
					dress(hud.who)
			elif hud.page == "gear":
				hud.page = hud.g_back if hud.g_back != "skills" else ""
				hud.g_god = false
				_crowd()
			elif hud.page in ["admin", "credits"]:
				hud.page = "settings"
			elif hud.page in ["shop", "forge"] and hud.p_back != "":
				hud.page = hud.p_back
				hud.p_back = ""
				_try(trial)
			else:
				hud.page = ""
		"diff":
			sv.diff = (sv.diff + 1) % 3
		"arrow", "sound", "music", "vib", "hq", "left", "fxl":
			sv[id] = not sv[id]
		"replay":
			sv.seen = {}
			hud.toast("เปิดบทสอนใหม่แล้ว")
	apply_settings()
	store()

## The pages that deal in gold, the training ground, the admin page. True when the tap was theirs.
func _press_more(id: String) -> bool:
	if id.begins_with("sh_"):
		forge_on = false
		hud.s_tab = id.trim_prefix("sh_")
		hud.s_item = ""
	elif id == "s_leaf":
		hud.more.leaf += 1
		if hud.more.leaf * hud.more.full_n >= hud.more.goods().size():
			hud.more.leaf = 0
	elif id.begins_with("si_"):
		forge_on = false
		hud.s_item = id.trim_prefix("si_")
		sv.fresh.erase(hud.s_item)
	elif id.begins_with("goal_"):
		var n := Goals.claim(sv, id[5], id.substr(7))
		if n > 0:
			sv.gold += n
			hud.toast("ได้เงิน %s" % Gear.money(n))
			play("coin", 0.0)
	elif id.begins_with("dr_"):
		match id:
			"dr_foe": drill.foe = R.FOE.keys()[(R.FOE.keys().find(drill.foe) + 1) % R.FOE.size()]
			"dr_n": drill.n = {1: 3, 3: 5, 5: 1}[drill.n]
			"dr_calm": drill.calm = not drill.calm
			"dr_free": drill.free = not drill.free
		start_stage()
	elif id.begins_with("ad_"):
		_admin(id.trim_prefix("ad_"))
	else:
		match id:
			"shop", "forge":
				if mode != M.MENU:
					to_menu()
				hud.p_back = hud.page if hud.page in ["gear", "team"] else ""
				hud.page = id
				if hud.p_back == "gear": # brings along what was being looked at
					var i: String = trial
					if i == "":
						var w = man(hud.who).worn.get(hud.g_slot, "")
						i = w if w is String else str(w[0])
					hud.s_item = i
					if i != "":
						hud.s_tab = hud.more.tab_of(i)
			"to_forge", "to_shop":
				hud.page = id.trim_prefix("to_")
			"goals", "admin":
				hud.page = id
			"buy", "buy_here":
				var i: String = hud.s_item if id == "buy" else trial
				if i != "" and not sv.own.has(i) and pay(Gear.price(i)):
					sv.own[i] = 0
					sv.fresh.erase(i)
					play("coin", 0.0)
					hud.toast("ซื้อ %s แล้ว" % Gear.ITEM[i][3])
			"buy_all":
				var L: Array = hud.missing()
				var sum := 0
				for i in L:
					sum += Gear.price(i)
				if not L.is_empty() and pay(sum):
					for i in L:
						sv.own[i] = 0
					play("coin", 0.0, 0.9)
					hud.toast("ซื้อครบ %d ชิ้นแล้ว" % L.size())
			"buy_lvl":
				var p := man(hud.who)
				if pay(Gear.level_cost(p.lvl)):
					p.lvl += 1
					p.pts += Gear.ATTR_LVL
					play("forge_ok", -4.0, 1.2)
					hud.toast("%s เลเวล %d แล้ว ได้แต้มสถานะ %d" % [p.name, p.lvl, Gear.ATTR_LVL])
			"wear_shop":
				var i: String = hud.s_item
				if sv.own.has(i):
					wear(sv.lead, i)
					dress(sv.lead)
					play("clang2", -9.0, 1.3)
			"forge_go":
				forge_on = false
				_hammer()
			"forge_run":
				forge_on = not forge_on
				if forge_on:
					_hammer()
			"forge_safe":
				sv.safe = not sv.safe
			"stage_dn": sv.stage = maxi(1, sv.stage - 1)
			"stage_up": sv.stage = mini(sv.foe, sv.stage + 1)
			"stage_dn5": sv.stage = maxi(1, sv.stage - 5)
			"stage_up5": sv.stage = mini(sv.foe, sv.stage + 5)
			"revive": revive()
			"drill":
				if mode != M.MENU:
					to_menu()
				hud.page = ""
				drill = {"foe": "frost", "n": 1, "calm": true, "free": true}
				start_stage()
			"bsize": sv.bsize = (sv.bsize + 1) % 3
			"copy":
				DisplayServer.clipboard_set(code())
				hud.toast("คัดลอกรหัสเซฟแล้ว นำไปวางเก็บไว้ที่อื่นได้เลย")
			"paste":
				var was := code()
				if take_code(DisplayServer.clipboard_get()):
					undo = was
					hud.toast("นำเซฟเข้าแล้ว")
					play("win", -6.0, 1.3)
				else:
					hud.toast("ไม่พบรหัสเซฟในคลิปบอร์ด คัดลอกรหัสมาก่อน")
			"unpaste":
				if undo != "" and take_code(undo):
					undo = ""
					hud.toast("กลับไปใช้เซฟเดิมแล้ว")
			_:
				return false
	apply_settings()
	store()
	return true

var undo := "" # the save as it was before another one was brought in
var sure := 0.0 # wiping everything takes two taps

func _admin(id: String) -> void:
	match id:
		"gold1": sv.gold += 1000000
		"gold2": sv.gold += 100000000
		"gold0": sv.gold = 0
		"lv-1", "lv+1", "lv+10":
			for p in sv.heroes:
				var was: int = p.lvl
				p.lvl = clampi(p.lvl + int(id.trim_prefix("lv")), 1, 999)
				p.pts = maxi(0, p.pts + Gear.ATTR_LVL * (p.lvl - was))
		"book":
			for k in R.BOOK:
				for i in R.BOOK[k]:
					sv.book[i] = R.TOP
		"st-1", "st+1", "st+5":
			sv.foe = clampi(sv.foe + int(id.trim_prefix("st")), 1, 9999)
			sv.stage = sv.foe
		"all":
			for i in Gear.ITEM:
				if not sv.own.has(i):
					sv.own[i] = 0
		"max":
			for i in Gear.ITEM:
				sv.own[i] = Gear.MAX_UP
		"plain":
			for i in sv.own:
				sv.own[i] = 0
			sv.bad = {}
		"goals":
			sv.day = {}
			sv.prize = {}
			sv.tally = {}
		"off":
			sv.cheat = {}
		"wipe":
			if Time.get_ticks_msec() - sure > 4000.0:
				sure = Time.get_ticks_msec()
				hud.toast("แตะอีกครั้งเพื่อล้างเซฟทั้งหมด")
				return
			sure = -9999.0
			undo = code()
			for k in fresh_save:
				sv[k] = fresh_save[k].duplicate(true) if fresh_save[k] is Dictionary or fresh_save[k] is Array else fresh_save[k]
			_mend()
			_crowd()
			to_menu()
			hud.toast("ล้างเซฟแล้ว เริ่มใหม่ทั้งหมด")
			return
		_:
			if CHEAT.has(id):
				var L: Array = CHEAT[id]
				sv.cheat[id] = L[(L.find(cheat(id)) + 1) % L.size()]
				return
	_crowd()

func _hammer() -> void:
	var id: String = hud.s_item
	if not forging.is_empty():
		return
	if id == "" or not sv.own.has(id) or sv.own[id] >= Gear.MAX_UP:
		forge_on = false
		return
	var up: int = sv.own[id]
	var safe: bool = sv.safe and up >= Gear.FALL
	if not pay(Gear.forge_cost(id, up, safe)):
		forge_on = false
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var ok := Gear.forge(rng, sv.own, id, safe, cheat("luck"), sv.bad.get(id, 0) * 10)
	if ok:
		sv.bad.erase(id)
	else:
		sv.bad[id] = sv.bad.get(id, 0) + 1
	forging = {"t": 0.0, "ok": ok, "was": up, "now": sv.own[id], "id": id, "rung": false}
	count("forge")
	sv.tally["best"] = maxi(sv.tally.get("best", 0), sv.own[id])
	play("forge", 0.0, randf_range(0.95, 1.05))
	store()

## The blow falls, then the result shows.
func _forge_tick(real: float) -> void:
	if forging.is_empty():
		return
	forging.t += real
	if forging.t > 0.5 and not forging.rung:
		forging.rung = true
		play("forge_ok" if forging.ok else "forge_bad", 0.0, 1.0 + 0.04 * forging.now)
		buzz(60 if forging.ok else 25)
		_crowd()
	if forging.t > (0.85 if forge_on else 1.25):
		var on: bool = forge_on and sv.own[forging.id] < Gear.MAX_UP and hud.page == "forge"
		forging = {}
		forge_on = on
		if on:
			_hammer()

func _try(id: String) -> void:
	trial = id
	sv.fresh.erase(id)
	if hud.page == "gear" and not sv.heroes.is_empty():
		dress(hud.who)

func _greet(c: int) -> void:
	var a: Actor = show["h%d" % c]
	match a.kind:
		"tank": a.act("Shield_OneShot", 0.8, 1.0, 0.0, 14.0)
		"swift": a.twirl(1.0, 0.45)
		"mage": a.cast(0.5, 1.0)
		"great": a.cut("ltr", 0.45, 0.8)

# ---------------------------------------------------------------- frame
func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	mt += real
	if mode == M.PAUSE:
		hud.queue_redraw()
		return
	stop_t -= real
	slow_t -= real
	var ts := 1.0
	if slow_t > 0.0:
		ts = slow_v
	if stop_t > 0.0:
		ts = 0.05
	if mode == M.FIGHT:
		ts = minf(ts, _lesson_scale(real))
		fight.me.move = joy.rotated(-cam_yaw)
		for q in touches.values():
			if q.role == "attack":
				_plain(q)
		if fight.me.cls in ["tank", "swift"] and not fight.me.blocking and touches.values().any(func(q): return q.role == "block"):
			fight.block(true)
		var p0 := fight.me.pos
		fight.step(dt)
		if mode == M.FIGHT:
			walked += minf(fight.me.pos.distance_to(p0), 0.3)
			if walked > 1.2:
				learned("move")
	elif mode == M.INTRO and mt > 2.6:
		set_mode(M.FIGHT)
		fight.begin()
		teach("move")
	Engine.time_scale = ts * (cheat("speed") if mode == M.FIGHT else 1.0)
	_forge_tick(real)
	if fight:
		_sync(dt)
	else:
		_stage_menu(dt)
	_trail(dt)
	_camera(dt, real)
	fx.tick(dt)
	flash.light_energy = maxf(0.0, flash.light_energy - dt * 34.0)
	for q in [star, ring]:
		if q.visible:
			var k: float = q.get_meta("t") + dt / q.get_meta("d")
			q.set_meta("t", k)
			q.scale = Vector3.ONE * lerpf(q.get_meta("a"), q.get_meta("b"), sqrt(k))
			q.mesh.material.albedo_color.a = (1.0 - k)
			q.visible = k < 1.0
	if bolt.visible:
		bolt.set_meta("t", bolt.get_meta("t") - dt)
		bolt.visible = bolt.get_meta("t") > 0.0 and int(bolt.get_meta("t") * 30.0) % 3 != 1
	# the panels are costly to draw: every other frame is enough unless a finger is swiping
	odd = not odd
	if odd or mode != M.FIGHT or not hud.streaks.is_empty() or real > 0.025:
		hud.queue_redraw()

func _stage_menu(dt: float) -> void:
	var team := hud.page == "team"
	var gear := hud.page == "gear"
	var make := hud.page == "make"
	key.visible = team or gear or make
	key.light_color = Color(1.0, 0.93, 0.85)
	key.position = Vector3(-1.9, 3.0, 3.6)
	key.light_energy = 5.0 if gear else (1.7 if make else 3.0)
	var lead := "h%d" % sv.lead
	for k in show:
		var a: Actor = show[k]
		var i := int(k.substr(1)) if k != "guard" else -1
		a.rig.visible = (k != "guard") if team else (i == hud.who if gear else (i == hud.draft_i if make else k in ["guard", lead] and hud.page != "skills"))
		if not a.rig.visible:
			continue
		var y := PI
		if team:
			var x: float = hud.folk.card_x(i)
			var z := 0.9 if i == sv.lead else (0.75 if i in sv.mates else -0.1)
			a.rig.position.x = _under(x, z)
			a.rig.position.z = lerpf(a.rig.position.z, z, 1.0 - exp(-dt * 7.0))
			y = PI + a.rig.position.x * -0.05 + (-0.30 if a.kind == "tank" else 0.0)
		elif gear or make:
			a.rig.position = Vector3.ZERO
			y = PI + turn + ({"tank": 0.12, "great": 0.55}.get(a.kind, 0.0) if gear else 0.0)
		else:
			a.rig.position = Vector3(-0.42, 0, 0.95) if k != "guard" else Vector3(0.12, 0, -1.55)
			y = 0.0 if k != "guard" else PI
		a.tick(dt, Vector2.ZERO, y)

## Floor x under a screen column, for the team line-up camera.
func _under(px: float, z: float) -> float:
	var d := cam.project_ray_normal(Vector2(px, hud.size.y * 0.5))
	var o := cam.global_position
	return o.x + d.x * (z - o.z) / d.z if absf(d.z) > 0.01 else 0.0

func _see_through(r: Rig, on: bool) -> void:
	if ghost == null:
		ghost = StandardMaterial3D.new()
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.albedo_color = Color(0.34, 0.16, 0.62, 0.34)
		ghost.emission_enabled = true
		ghost.emission = Color(0.42, 0.20, 0.80)
		ghost.emission_energy_multiplier = 0.12
	if (r.get_meta("body").material_override != null) == on:
		return
	Figs.cover(r, ghost if on else null)
	for m in r.cloths:
		if is_instance_valid(m):
			m.visible = not on

## Copies places from the rules to the figures.
func _sync(dt: float) -> void:
	var over := mode == M.WIN or mode == M.LOSE
	hero = men[fight.me.id].rig
	for i in men.size():
		var h: Fight.Hero = fight.heroes[i]
		var a: Actor = men[i]
		a.rig.position.x = h.pos.x
		a.rig.position.z = h.pos.y
		var v := Vector2.ZERO if over or h.dash_t >= 0.0 or h.rush or not h.alive() else h.vel
		a.tick(dt, _local(v, h.yaw), lerp_angle(a.rig.rotation.y - a.spin, h.yaw, 1.0 - exp(-dt * 20.0)))
		_see_through(a.rig, h.has("hide") and not over)
		Figs.near(a.rig, a.rig.position.distance_to(cam_p) < 4.2 and h != fight.me)
		if h.blocking != a.guard and h.cls != "tank": # let go, struck or out of breath
			a.brace(h.blocking)
		fx.keep(h, a.rig)
		if h == fight.me and v.length() > 1.5 and a.lock <= 0.0:
			foot += v.length() * dt
			if foot > 1.35:
				foot = 0.0
				play("step", -17.0, 1.7)
	for i in foes.size():
		var f: Fight.Foe = fight.foes[i]
		var a: Actor = foes[i]
		a.rig.position.x = f.pos.x
		a.rig.position.z = f.pos.y
		var still := over or not f.alive() or f.st in [Fight.S.BROKEN, Fight.S.ROAR, Fight.S.OPEN]
		a.tick(dt, Vector2.ZERO if still else _local(f.vel, f.yaw), f.yaw)
		Figs.near(a.rig, a.rig.position.distance_to(cam_p) < 4.6)
		var m := marks[i]
		var up := f.st in [Fight.S.WIND, Fight.S.STRIKE] and not over
		var sm: ShaderMaterial = m.material_override
		var al := move_toward(sm.get_shader_parameter("a"), (0.9 if f.tgt == fight.me else 0.45) if up else 0.0, dt * 6.0)
		sm.set_shader_parameter("a", al)
		m.visible = al > 0.01
		if up:
			m.position = Vector3(f.pos.x, 0.03 + 0.004 * i, f.pos.y)
			m.rotation.y = f.yaw
			m.scale = Vector3.ONE * fight.reach(f)
			sm.set_shader_parameter("arc", fight.arc(f))
			sm.set_shader_parameter("col", Color(1.0, 0.12, 0.06) if f.heavy() else Color(1.0, 0.66, 0.25))
			sm.set_shader_parameter("fill", clampf(1.0 - f.tti() / maxf(f.dur + Fight.STRIKE_T, 0.1), 0.0, 1.0) if f.st == Fight.S.WIND else 1.0)
	# whoever is in the shape of a god is lit from the side of the player's eyes
	var gl := fight.me.god_t > 0.0 and not over
	key.visible = gl
	if gl:
		key.light_color = Fx.More.OF[hero.get_meta("god", "zeus")][0].lerp(Color.WHITE, 0.45)
		key.light_energy = 3.2 * minf(1.0, fight.me.god_t)
		key.position = hero.position + Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * 2.6 + Vector3(0, 3.0, 0)
	_shots(dt)
	_dead(dt)
	_decoy(dt)
	_gather(dt)

func _gather(dt: float) -> void:
	var me := fight.me
	var on := me.blocking and me.cls in ["mage", "great"] and me.charge > 0.05 and mode == M.FIGHT
	gather.visible = on
	if not on:
		return
	gather.position = hero.tip if me.cls == "mage" else hero.tip.lerp(hero.base, 0.35)
	var full := me.charge >= 1.0
	gather.scale = Vector3.ONE * (0.25 + 1.25 * me.charge + (0.18 * sin(mt * 26.0) if full else 0.0))
	gather.mesh.material.albedo_color = Color(me.k.col.lightened(0.35 if full else 0.0), 0.35 + 0.6 * me.charge)
	if full and me.charge - dt / 0.85 < 1.0 and not gather.get_meta("rang", false):
		gather.set_meta("rang", true)
		play("charge", -9.0, 2.1)
		buzz(30)

func _shots(dt: float) -> void:
	var seen := {}
	for w in fight.shots:
		seen[w.n] = true
		if not flying.has(w.n):
			flying[w.n] = fx.shot(w.id, w.k)
			flying[w.n].set_meta("last", 0.0)
		var n: Node3D = flying[w.n]
		n.position = Vector3(w.pos.x, 0.0 if w.id in ["wave", "sunwave"] else 1.25, w.pos.y)
		n.rotation.y = Fight.yaw_to(w.dir)
		for c in n.get_children():
			if c.has_meta("spin"):
				c.rotate_y(c.get_meta("spin") * dt)
		if w.id in ["wave", "sunwave"]:
			n.scale = Vector3.ONE * (0.75 + w.t * 0.7)
		if w.t - n.get_meta("last") > (0.05 if w.id != "wave" else 0.075):
			n.set_meta("last", w.t)
			fx.trace(w.id, n.position, n.get_meta("was", n.position))
			n.set_meta("was", n.position)
	for w in fight.bolts:
		seen[w.n] = true
		if not flying.has(w.n):
			flying[w.n] = fx.shot("foe", 1.0, Fx.of(w.by.kind))
		var n: Node3D = flying[w.n]
		n.position = Vector3(w.pos.x, 1.2, w.pos.y)
		n.rotation.y = Fight.yaw_to(w.dir)
	for k in flying.keys():
		if not seen.has(k):
			flying[k].queue_free()
			flying.erase(k)

## The raised dead walk with figures of their own.
func _dead(dt: float) -> void:
	if fight.minions.is_empty() and not pool.has("skel"):
		return
	var n := 0
	for m in fight.minions:
		var r := _figure("skel", n)
		if not r.visible:
			r.visible = true
			r.position = Vector3(m.pos.x, -1.7, m.pos.y)
			r.rotation.y = m.yaw
			r.play_clip("Sword_Idle", true)
		var was := r.position
		r.position = r.position.lerp(Vector3(m.pos.x, 0, m.pos.y), 1.0 - exp(-dt * 7.0))
		r.rotation.y = lerp_angle(r.rotation.y, m.yaw, 1.0 - exp(-dt * 10.0))
		if m.bite > 0.45 and r.get_meta("bit", 0) != m.n + int(m.t):
			r.set_meta("bit", m.n + int(m.t))
			r.cut_clip(R.ATK[["rtl", "ltr", "down"][randi() % 3]], 0.12, 18.0, 1.0)
			r.set_meta("lock", 0.5)
		r.set_meta("lock", maxf(0.0, r.get_meta("lock", 0.0) - dt))
		if r.get_meta("lock") <= 0.0:
			r.loco(Vector2(0, was.distance_to(r.position) / maxf(dt, 0.001)) if r.position.y > -0.2 else Vector2.ZERO, "Sword_Idle", dt)
		r.advance(dt)
		n += 1
	for i in range(n, pool.get("skel", []).size()):
		pool.skel[i].visible = false

func _decoy(dt: float) -> void:
	if fight.decoys.is_empty():
		if shade:
			shade.visible = false
		return
	if shade == null:
		shade = Figs.make("shade", look_of(man(crew[fight.decoys[0][2].id]), man(crew[fight.decoys[0][2].id]).worn))
		add_child(shade)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.5, 0.18, 0.9, 0.30)
		Figs.cover(shade, m)
		shade.play_clip("Sword_Idle", true)
	var d: Array = fight.decoys[0]
	if not shade.visible:
		var c := man(crew[d[2].id])
		var m: Material = shade.get_meta("body").material_override
		Figs.dress(shade, look_of(c, c.worn, d[2].god_t > 0.0))
		Figs.cover(shade, m)
	shade.visible = true
	shade.position = Vector3(d[0].x, 0, d[0].y)
	var f := fight.target(d[2])
	if f:
		shade.rotation.y = Fight.yaw_to(f.pos - d[0])
	shade.advance(dt)

static func _local(v: Vector2, y: float) -> Vector2:
	var f := Vector2(-sin(y), -cos(y))
	var r := Vector2(cos(y), -sin(y))
	return Vector2(v.dot(r), v.dot(f))

func _camera(_dt: float, real: float) -> void:
	var p: Vector3
	var l: Vector3
	var sp := 9.0
	var fov := 52.0
	if fight == null and hud.page == "team":
		p = Vector3(0, 1.45, 6.1)
		l = Vector3(0, 0.74, 0)
		fov = 38.0
		sp = 5.0 if mt > 0.1 else 1000.0
	elif fight == null and hud.page == "make":
		p = Vector3(0, 1.66, 1.45) if not hud.m_body else Vector3(0, 1.15, 5.0)
		l = Vector3(0, 1.60, 0) if not hud.m_body else Vector3(0, 0.98, 0)
		var tall: float = 1.0 + 0.06 * hud.draft.get("tall", 0.0)
		if not hud.m_body:
			p.y *= tall
			l.y *= tall
		fov = 30.0
		sp = 7.0 if mt > 0.1 else 1000.0
	elif fight == null and hud.page == "gear":
		var near: float = {"weapon": 0.0, "shield": 0.0, "outfit": 0.2, "ring": 0.25, "brace": 0.25}.get(hud.g_slot, 1.0) if not hud.g_god else -0.25
		var side := 0.86 * hud.size.x / 1280.0 * lerpf(1.0, 0.62, near)
		p = Vector3(side, lerpf(1.25, 1.55, near), lerpf(5.2, 3.1, near))
		l = Vector3(side, lerpf(1.08, 1.42, near), 0)
		fov = 34.0
		sp = 6.0 if mt > 0.1 else 1000.0
	elif fight == null:
		var a := 0.42 + sin(mt * 0.13) * 0.30
		p = Vector3(sin(a) * 4.6, 1.15 + 0.25 * sin(mt * 0.17), -0.6 + cos(a) * 4.6)
		l = Vector3(-1.75, 1.75, -1.4)
		sp = 3.0 if mt > 0.1 else 1000.0
	else:
		# one distance all the time; it only turns so that the foe stays ahead
		var me := fight.me
		var h := Vector3(me.pos.x, 0, me.pos.y)
		var t := fight.target(me, 9.5)
		if t and mode == M.FIGHT:
			var to := t.pos - me.pos
			cam_yaw = lerp_angle(cam_yaw, Fight.yaw_to(to), 1.0 - exp(-real * (3.2 if to.length() < 5.0 else 1.8) * clampf(to.length() / 1.6, 0.3, 1.0)))
		var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		p = h - f * 4.0 + r * 1.65 + Vector3(0, 3.2, 0)
		l = h + f * 2.3 + r * 0.55 + Vector3(0, 1.05, 0)
		if mode == M.INTRO:
			var k := smoothstep(0.0, 2.4, mt)
			p = Vector3(-2.6, 1.0, 1.6).lerp(p, k)
			l = Vector3(0.4, 1.9, -3.4).lerp(l, k)
			sp = 9.0 if mt > 0.1 else 1000.0
		elif mode == M.WIN or mode == M.LOSE:
			var a := cam_yaw + 0.5 + mt * 0.18
			p = h + Vector3(sin(a) * 3.8, 1.25, cos(a) * 3.8)
			l = h + Vector3(0, 1.1, 0)
			sp = 1.8
	var k2 := 1.0 - exp(-real * sp)
	cam_p = cam_p.lerp(p, k2)
	cam_l = cam_l.lerp(l, k2)
	cam.fov = lerpf(cam.fov, fov, k2)
	shake = maxf(0.0, shake - real * 1.9)
	var s := shake * shake
	var n := Time.get_ticks_msec() * 0.001
	cam.look_at_from_position(cam_p, cam_l + Vector3(sin(n * 61.0), sin(n * 73.0 + 1.0), 0) * 0.16 * s)
	cam.rotate_object_local(Vector3(0, 0, 1), sin(n * 57.0) * 0.045 * s)
	arena.clear_view(cam_p, hero.position if fight else Vector3(0, 1, 0))

# ---------------------------------------------------------------- lessons: time slows until the player answers
func _lesson_scale(real: float) -> float:
	if lesson == "":
		return 1.0
	lesson_t += real
	if lesson_t > (9.0 if lesson == "move" else 6.0):
		lesson = ""
	return 0.04 if lesson in ["parry", "red"] else 1.0

func teach(id: String) -> void:
	if sv.seen.has(id) or lesson == id or lesson in ["parry", "red"]:
		return
	lesson = id
	lesson_t = 0.0

func learned(id: String) -> void:
	if lesson == id:
		lesson = ""
	elif id in ["parry", "red", "open"]:
		return
	if not sv.seen.has(id):
		sv.seen[id] = true
		store()

func _teach_attack(d: Dictionary) -> void:
	var id := "red" if d.heavy or fight.me.cls == "mage" else "parry"
	if sv.seen.has(id) or d.hero != fight.me.id:
		return
	var f := fight
	var g: Fight.Foe = f.foes[d.foe]
	var wait: float = maxf(0.05, d.time + Fight.STRIKE_T - 0.26)
	get_tree().create_timer(wait, false).timeout.connect(func():
		if fight == f and mode == M.FIGHT and g.tti() < 9.0 and g.parry_q == 0 and f.me.dash_t < 0.0 and not f.me.blocking and f.in_blade(g):
			teach(id))

# ---------------------------------------------------------------- input: left thumb walks; on the rest one finger cuts, two fingers dash, buttons take taps
const PAIR_MS := 180 # a second finger this soon after the first makes a pair, even if the first already moved
const PAIR_GAP := 330.0 # a first finger that woke the stick by mistake is taken back only by a neighbour
const DASH_PX := 42.0

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index, e.position)
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position)

func _down(i: int, p: Vector2) -> void:
	var id: String = hud.hit(p)
	if mode in [M.MENU, M.PAUSE, M.WIN, M.LOSE]:
		if id.begins_with("sl_"):
			touches[i] = {"role": "slide", "k": id.trim_prefix("sl_")}
			hud.folk.slide(id.trim_prefix("sl_"), p.x, false)
		elif id != "":
			press(id)
		elif mode == M.MENU and hud.page in ["gear", "make"]:
			touches[i] = {"role": "turn", "c": p}
		return
	if mode == M.INTRO:
		if mt > 0.3:
			mt = maxf(mt, 2.0)
		return
	if id == "pause":
		pause()
		return
	if id == "attack":
		touches[i] = {"role": "attack", "t": 0.0, "side": 1.0}
		_plain(touches[i])
		return
	if id == "dodge":
		touches[i] = {"role": "done"}
		if not do_dash(Vector2.ZERO) and fight.me.dash_n < 1:
			hud.toast("ยังหลบไม่ได้ รอสักครู่")
		return
	if id == "god":
		touches[i] = {"role": "done"}
		do_skill("god")
		return
	if id == "block":
		touches[i] = {"role": "block"}
		fight.block(true)
		learned("block")
		return
	if id.begins_with("dr_"):
		press(id)
		return
	if id.begins_with("take_"):
		if fight.take(int(id.trim_prefix("take_"))):
			learned("take")
		return
	if id == "" and _pair(i, p):
		return
	if id == "" and (p.x if not sv.left else hud.size.x - p.x) < hud.size.x * 0.40 and p.y > hud.size.y * 0.30 and not joy_on:
		joy_on = true
		joy_at = hud.joy_clamp(p)
		touches[i] = {"role": "joy", "p0": p, "t0": Time.get_ticks_msec()}
		_drag(i, p)
		return
	# a skill fires when the finger lifts, so a swipe may also begin on a button
	touches[i] = {"role": "swipe", "p": p, "t": Time.get_ticks_msec(), "last": Vector2.ZERO, "id": id, "c": p, "t0": Time.get_ticks_msec()}
	if id != "":
		_pair(i, p)

## Joins a new finger to one that is already on the screen. True when the two are now one gesture.
func _pair(i: int, p: Vector2) -> bool:
	var now := Time.get_ticks_msec()
	for j in touches:
		var q: Dictionary = touches[j]
		if j == i:
			continue
		if q.role == "joy":
			if now - q.t0 > PAIR_MS or p.distance_to(q.p0) > PAIR_GAP or (joy_at + joy * hud.JOY_R).distance_to(q.p0) > 160.0:
				continue
			joy_on = false
			joy = Vector2.ZERO
			q.merge({"id": "", "c": q.p0})
		elif q.role != "swipe" or (now - q.t0 > PAIR_MS and q.last != Vector2.ZERO):
			continue # a finger in the middle of a cut stays a cut
		q.merge({"role": "two", "mate": i, "s": q.c}, true)
		touches[i] = {"role": "two", "mate": j, "s": p, "c": p, "id": touches[i].id if touches.has(i) else ""}
		return true
	return false

func _two(i: int, p: Vector2, need: float) -> void:
	var q: Dictionary = touches[i]
	var o: Dictionary = touches[q.mate]
	q.c = p
	var a: Vector2 = q.c - q.s
	var b: Vector2 = o.c - o.s
	var v := (a + b) * 0.5
	if v.length() > need and a.dot(v) > 0.0 and b.dot(v) > 0.0 and minf(a.length(), b.length()) > 10.0:
		q.role = "done"
		o.role = "done"
		hud.dash_mark((q.c + o.c) * 0.5, v.normalized(), do_dash(v.normalized().rotated(-cam_yaw)))
	elif a.length() > 90.0 and b.length() < 10.0: # the other finger only rests on the glass: this one cuts
		o.role = "done" if o.id == "" else "swipe"
		o.merge({"p": o.c, "t": Time.get_ticks_msec(), "last": Vector2.ZERO, "t0": 0}, true)
		q.merge({"role": "swipe", "p": q.s, "t": Time.get_ticks_msec(), "last": Vector2.ZERO, "t0": 0, "id": ""}, true)
		_drag(i, p)

## The attack button: every tap one cut, held down it goes on. A cut answers a blade that is about to land by itself.
func _plain(q: Dictionary) -> void:
	var me := fight.me
	if me.slash_t > 0.0 or not me.can_act():
		return
	q.side = -q.side
	var v := Vector2(q.side, [0.35, -0.5, 0.1, -0.2][randi() % 4])
	if lesson == "red":
		hud.toast("ท่านี้ปัดป้องไม่ได้ กดปุ่มหลบ")
		return
	for f in fight.foes: # the button parries late blows only: the swipe stays the better answer
		if f.alive() and f.tgt == me and not f.heavy() and me.cls != "mage" and f.tti() <= Fight.R.DIFF[fight.diff][0] * 0.62 and f.pos.distance_to(me.pos) < fight.reach(f) + 0.6:
			v = -f.a.dir
	if fight.slash(v):
		learned("parry")
		learned("open")

func do_dash(dir := Vector2.ZERO) -> bool:
	if lesson == "parry" or not fight.dash(null, dir):
		return false
	learned("red")
	return true

func do_skill(id: String) -> void:
	if lesson in ["parry", "red"]:
		return
	var me := fight.me
	if id == "god":
		if fight.ascend():
			learned("god")
		elif me.god_t > 0.0:
			hud.toast("อยู่ในร่างเทพอีก %d วินาที" % ceili(me.god_t))
		elif me.god_m < 100.0:
			hud.toast("พลังเทพยังไม่เต็ม สู้ต่อเพื่อเพิ่ม")
	elif id == "super":
		if fight.use_super():
			learned("super")
		elif me.super_m < 100.0:
			hud.toast("ไม้ตายยังไม่เต็ม ปัดป้อง หลบ และโจมตีเพื่อเพิ่ม")
	elif fight.skill(id):
		learned("skill")
	elif me.cd.get(id, 0.0) > 0.0:
		hud.toast("รออีก %d วินาที" % ceili(me.cd[id]))
	elif me.can_act():
		hud.toast("ศัตรูอยู่ไกลเกินไป")

func _drag(i: int, p: Vector2) -> void:
	if not touches.has(i):
		return
	var q: Dictionary = touches[i]
	if q.role == "turn":
		turn += (p.x - q.c.x) * 0.009
		q.c = p
		return
	if q.role == "slide":
		hud.folk.slide(q.k, p.x, false)
		return
	if q.role == "joy":
		var v: Vector2 = (p - joy_at) / hud.JOY_R
		if v.length() > 1.6: # the stick follows a thumb that slides away
			joy_at = hud.joy_clamp(p - v.normalized() * hud.JOY_R * 1.6)
		joy = Vector2.ZERO if v.length() < 0.14 else v.limit_length(1.0)
		return
	if mode != M.FIGHT or not q.role in ["swipe", "two"]:
		return
	hud.swipe(i, p)
	q.c = p
	if q.role == "two":
		_two(i, p, DASH_PX)
		return
	var now := Time.get_ticks_msec()
	var v: Vector2 = p - q.p
	if v.length() > 62.0:
		q.id = ""
		var n := v.normalized()
		if q.last == Vector2.ZERO or n.dot(q.last) < 0.55:
			do_slash(Vector2(n.x, -n.y))
			q.last = n
		q.p = p
		q.t = now
	elif now - q.t > 260 and v.length() > 14.0:
		q.p = p
		q.t = now
		q.last = Vector2.ZERO

func do_slash(v: Vector2) -> void:
	if lesson == "red":
		hud.toast("ท่านี้ปัดป้องไม่ได้ ลาก 2 นิ้วเพื่อหลบ")
		return
	if lesson == "parry":
		var g := fight.target()
		if g and v.dot(g.a.get("dir", Vector2.ZERO)) > -0.5:
			hud.toast("ปัดตามลูกศร")
			return
	if fight.slash(v):
		learned("parry")
		var g := fight.target()
		if g and g.st in [Fight.S.OPEN, Fight.S.BROKEN]:
			learned("open")

func _up(i: int, p: Vector2) -> void:
	hud.swipe_end(i)
	if not touches.has(i):
		return
	var q: Dictionary = touches[i]
	if q.role == "two":
		if mode == M.FIGHT:
			_two(i, p, DASH_PX * 0.6) # a short quick flick counts when it ends
		if q.role == "two": # no dash came of it: a tap on a button still works, the other finger waits for its own lift
			var o: Dictionary = touches[q.mate]
			o.role = "done" if o.id == "" else "swipe"
			o.merge({"p": o.c, "t": Time.get_ticks_msec(), "last": Vector2.ZERO, "t0": 0}, true)
			q.role = "swipe"
		elif q.role == "done":
			q.id = ""
	touches.erase(i)
	if q.role == "slide":
		hud.folk.slide(q.k, p.x, true)
	elif q.role == "joy":
		joy_on = false
		joy = Vector2.ZERO
	elif q.role == "block":
		if fight:
			fight.block(false)
	elif q.role == "swipe" and q.id != "" and mode == M.FIGHT:
		do_skill(q.id)

# ---------------------------------------------------------------- what happens on screen for each rule event
func _on_ev(n: String, d: Dictionary) -> void:
	hud.on_ev(n, d)
	var h: Fight.Hero = fight.heroes[d.hero] if d.hero >= 0 else null
	var f: Fight.Foe = fight.foes[d.foe] if d.foe >= 0 else null
	var a: Actor = men[d.hero] if h else null
	var b: Actor = foes[d.foe] if f else null
	fx.quiet = h != null and h != fight.me
	var mine := h == fight.me # shaking and slow motion only for the player's own moves
	match n:
		"wind":
			b.cut(d.name, d.time + Fight.STRIKE_T, 0.55, 11.0)
			if d.heavy:
				play("charge" if f.a.has("shot") else "roar", -9.0 if mine else -16.0, 1.5 if f.k.has("big") else 1.9)
				fx.warn(b.rig, f.a, Fx.of(f.kind), d.time)
			_teach_attack(d)
		"strike":
			play("swing_big", -2.0 if mine else -9.0, randf_range(0.9, 1.05) * (1.0 if f.k.has("big") else 1.2))
			if f.a.has("shot"):
				play("fire", -6.0, 1.6)
			else:
				fx.foe_cut(b.rig, f.yaw, d.name, d.dir, Fx.of(f.kind), fight.reach(f))
		"slam":
			fx.slam(b.rig.position, d.r, Fx.of(f.kind), f.k.has("big"))
			play("slam", 0.0, 0.9 if f.k.has("big") else 1.15)
			shake = maxf(shake, 0.9 if f.k.has("big") else 0.5)
			buzz(70)
		"blink":
			var at := Vector3(d.from.x, 0, d.from.y)
			fx.ghost(b.rig, Fx.of(f.kind), 0.7, 1.3)
			fx.smoke(at + Vector3(0, 0.9, 0), "ball", 8, 0.9, 1.1, Color(0.16, 0.02, 0.03), 0.8)
			b.rig.position = Vector3(f.pos.x, 0, f.pos.y)
			fx.smoke(b.rig.position + Vector3(0, 0.9, 0), "ball", 8, 0.9, 1.1, Color(0.16, 0.02, 0.03), 0.8)
			fx.streak(at + Vector3(0, 1.1, 0), b.rig.position + Vector3(0, 1.1, 0), 0.7, Fx.of(f.kind), 0.5)
			play("shadow", -3.0, 1.2)
		"deflect":
			var c := Vector3(d.at.x, 1.25, d.at.y)
			burst(c, 1.0, h.k.col)
			fx.clash(c, Fx.GOLD, 1.3)
			play("clang%d" % randi_range(1, 3), 0.0 if mine else -9.0, 1.3)
			if mine:
				shake = maxf(shake, 0.3)
				buzz(20)
		"idle":
			b.lock = minf(b.lock, 0.12)
		"slash":
			if h.cls == "mage":
				a.cast(0.42, 1.3)
				play("fire", -14.0 if mine else -22.0, 1.9)
			else:
				a.swipe(d.dir, maxf(d.time, 0.06), 0.30 if h.cls != "great" else 0.42)
				fx.later(maxf(d.time - 0.09, 0.0), func(): fx.cut(a.rig, h.yaw, d.dir, h.cls, d.parry))
				play("swing%d" % randi_range(1, 2) if h.cls != "great" else "swing_big", -5.0 if mine else -13.0, randf_range(0.92, 1.12))
		"dash":
			if h.cls == "mage":
				_poof(Vector3(d.from.x, 0, d.from.y), Color(0.4, 0.8, 1.0))
				_poof(Vector3(h.pos.x, 0, h.pos.y), Color(0.4, 0.8, 1.0))
				play("warp", -3.0 if mine else -14.0)
			else:
				a.act("Roll", 0.46, 2.5, 0.12, 20.0, 0.10)
				play("swing1", -5.0 if mine else -14.0, 0.65)
				_dust(a.rig.position)
			if mine:
				buzz(12)
		"guard":
			if h.cls == "tank":
				a.shield(d.on)
			elif d.on:
				gather.set_meta("rang", false)
				a.brace(true)
				play("swing1", -14.0 if mine else -22.0, 0.6)
		"release":
			a.brace(false)
			if h.cls == "mage":
				a.act("Spell_Simple_Shoot", 0.4, 1.3, 0.0, 22.0, 0.2)
				play("fire", 0.0 if mine else -9.0, 1.5)
				play("charge", -7.0 if mine else -16.0, 1.6)
			else:
				a.cut("ltr" if h.side > 0.0 else "rtl", 0.14, 0.55, 22.0)
				play("swing_big", 0.0 if mine else -9.0, 0.8)
			if mine:
				shake = maxf(shake, 0.25 + 0.35 * d.charge)
				buzz(20 + int(35 * d.charge))
		"riposte":
			_poof(a.rig.position, h.k.col)
			a.rig.rotation.y = h.yaw
			fx.ghost(a.rig, Fx.VIOLET, 0.6)
			fx.hit("riposte", a.rig, h.yaw, b.rig.position, 1.5)
			a.cut("rtl", 0.06, 0.4, 24.0)
			play("swing2", -2.0 if mine else -10.0, 1.2)
			if mine:
				slow(0.35, 0.2)
				buzz(45)
		"rose":
			_poof(a.rig.position, Color(0.45, 0.75, 1.0))
			_pop(ring, a.rig.position + Vector3(0, 1.0, 0), 0.3, 6.0, 0.7, Color(0.5, 0.8, 1.0))
			play("heal", 2.0)
			play("win", -8.0, 1.4)
		"parry":
			var c := _clash(a, b)
			burst(c, 1.6 if d.perfect else 1.0, Color(1.0, 0.72, 0.42))
			fx.clash(c, Fx.GOLD, 1.7 if d.perfect else 1.1)
			if d.perfect and mine:
				fx.dim(0.5, 0.25)
			play("parry" if d.perfect else "clang%d" % randi_range(1, 3), 0.0 if mine else -8.0, randf_range(0.95, 1.05))
			b.act("Hit_Chest", 0.42, 0.9, 0.0, 24.0)
			b.rig.jolt(Vector3(7.0, 9.0 * signf(d.dir.x + 0.01), 0))
			if mine:
				shake = 0.75 if d.perfect else 0.5
				stop_t = 0.07 if d.perfect else 0.04
				if d.perfect:
					slow(0.35, 0.22)
					_pop(ring, c, 0.2, 2.6, 0.35, Color(1.0, 0.8, 0.45))
				buzz(35 if d.perfect else 20)
		"missed":
			if mine:
				play("swing2", -6.0)
				if f.heavy():
					slow(0.45, 0.14)
					sv.seen["red"] = true
		"blocked":
			var c: Vector3 = a.rig.b.shield.global_position if h.cls == "tank" and not d.has("aegis") else a.rig.position.lerp(b.rig.position, 0.35) + Vector3(0, 1.35, 0)
			burst(c, 1.0, Color(1.0, 0.85, 0.55))
			fx.clash(c, Fx.BLUE if h.cls == "tank" else Fx.ICE, 1.6)
			fx.shock(a.rig.position, 2.4, Fx.BLUE if h.cls == "tank" else Fx.ICE, 0.5)
			if h.cls == "tank":
				fx.put("ball", "dome", Transform3D(Basis.from_scale(Vector3(1.25, 1.35, 1.25)), a.rig.position + Vector3(0, 1.05, 0)), Fx.BLUE, 0.5, Vector4(0.95, 0.9, 0, 0))
			play("block", 0.0 if mine else -8.0, randf_range(0.92, 1.05))
			a.rig.jolt(Vector3(5.0, 0, 0))
			if h.vel.length() < 0.6 and h.cls == "tank":
				a.act("Shield_OneShot", 0.45, 1.3, 0.0, 22.0, 0.3)
			if mine:
				shake = 0.45
				buzz(30)
			if d.get("broke", false):
				a.shield(false)
				play("break", -3.0, 1.2)
		"hurt" when d.get("firm", false):
			a.rig.jolt(Vector3(4.0, -5.0 * signf(d.dir.x + 0.01), 0))
			play("block", -4.0 if mine else -13.0, 0.8)
			if mine:
				shake = 0.4
				buzz(35)
		"hurt":
			a.act("Hit_Head" if randf() < 0.5 else "Hit_Chest", 0.36, 1.0, 0.0, 24.0, 0.05)
			a.rig.jolt(Vector3(6.0, -8.0 * signf(d.dir.x + 0.01), 0))
			play("hurt", 0.0 if mine else -10.0)
			if mine:
				play("hit1", -4.0, 0.7)
				shake = 0.95
				stop_t = 0.05
				buzz(90)
		"clink":
			burst(b.rig.position + _to(b, a) * 0.7 + Vector3(0, 1.32 * b.rig.scale.x, 0), 0.5, Color(1.0, 0.75, 0.4))
			play("clang%d" % randi_range(1, 3), -5.0 if mine else -13.0, 1.25)
			b.act("Sword_Block", 0.5, 1.6, 0.12, 20.0)
			if mine:
				shake = maxf(shake, 0.25)
				hud.toast("ศัตรูตั้งการ์ด ปัดป้องก่อน หรืออ้อมไปฟันด้านหลัง")
		"open":
			b.act("Idle_Shield_Break", d.time, 0.85, 0.0, 15.0)
			if mine or f.tgt == fight.me:
				teach("open")
		"broken":
			b.act("Crouch_Idle_Loop", d.time, 1.0, 0.0, 9.0)
			b.rig.c_loop = true
			b.rig.jolt(Vector3(9.0, 4.0, 0))
			play("break", -2.0 if mine else -9.0, 1.0 if f.k.has("big") else 1.2)
			burst(b.rig.position + Vector3(0, 1.45 * b.rig.scale.x, 0), 1.5, Color(1.0, 0.6, 0.25))
			set_heat(0.25 if f.phase == 1 else 1.0, b.rig)
			if mine:
				slow(0.35, 0.25)
				shake = maxf(shake, 0.7)
				fx.shock(b.rig.position, 2.6, Fx.GOLD, 0.5)
				fx.clash(b.rig.position + Vector3(0, 1.35 * b.rig.scale.x, 0), Fx.GOLD, 1.8)
				buzz(60)
				teach("open")
		"ehit":
			_foe_hit(h, a, f, b, d)
		"roar":
			b.act("Chest_Open", 1.45, 0.95, 0.0, 10.0)
			set_heat(2.2, b.rig)
			play("roar", 3.0, 0.8)
			shake = 1.1
			buzz(300)
			_pop(ring, b.rig.position + Vector3(0, 1.6, 0), 0.5, 9.0, 0.9, f.k.col)
			fx.rage(b.rig, Fx.of(f.kind))
			create_tween().tween_property(arena.env, "ambient_light_energy", arena.amb * 0.72, 1.2)
		"super":
			if h.cls == "mage":
				a.act("Spell_Simple_Enter", 0.7, 1.4, 0.0, 16.0)
			else:
				a.cut("down", 0.12, 0.5, 20.0)
			play("charge", 0.0 if mine else -8.0, 1.4)
			play({"tank": "light", "swift": "storm", "mage": "meteor", "great": "rage"}[h.cls], 0.0 if mine else -8.0, 1.0 if h.cls != "mage" else 1.4)
			fx.later(R.SUPER_T[h.cls], func(): play("slam", 1.0 if mine else -8.0, 0.85))
			fx.finale(h.cls, a.rig, h.yaw, fight.alive().map(func(q): return Vector3(q.pos.x, 0, q.pos.y)))
			if mine:
				shake = 1.0
		"god":
			var ix: int = crew[h.id]
			var p := man(ix)
			Figs.dress(a.rig, look_of(p, p.worn, d.on))
			if d.on:
				a.act("Chest_Open", 0.95, 1.5, 0.0, 14.0, 0.2)
				fx.ascend(Gear.RELIC[Gear.relics(p.worn)[0]][0], a.rig)
				play("meteor", 0.0 if mine else -10.0, 1.3)
				play("charge", 0.0 if mine else -10.0, 0.8)
				fx.later(0.42, func():
					play("thunder", 0.0 if mine else -10.0)
					play("roar", -3.0 if mine else -14.0, 0.8))
				if mine:
					shake = 1.0
					slow(0.45, 0.5)
					buzz(180)
			else:
				_poof(a.rig.position, Color(1.0, 0.9, 0.6))
				play("light", -6.0 if mine else -14.0, 0.8)
		"spark":
			var at := Vector3(d.at.x, 1.1, d.at.y)
			match d.kind:
				"foxstep":
					fx.fire(at - Vector3(0, 1.0, 0), "ring", 10, 1.6, 0.8, 0.8)
					play("burn", -8.0, 1.5)
				"thorn":
					fx.streak(Vector3(d.from.x, 1.1, d.from.y), at, 0.5, Fx.GOLD, 0.35)
				_:
					fx.bolt(Vector3(d.from.x, 1.2, d.from.y) if d.has("from") else at + Vector3(0, 3.0, 0), at, 0.22, Fx.BOLT, 0.4)
					play("zap", -10.0 if mine else -18.0, 1.5)
		"crumble":
			var at := Vector3(d.at.x, 0, d.at.y)
			fx.smoke(at, "ring", 7, 0.9, 0.7, Color(0.16, 0.34, 0.24), 0.9)
			fx.rocks(at + Vector3(0, 0.5, 0), 8, 2.6, 0.08, Color(0.5, 1.0, 0.6), 1.0, 1.0)
		"skill":
			_skill(d.id, h, a, Vector3(d.at.x, 0, d.at.y), mine)
			fx.cast(d.id, a.rig, h.yaw, Vector3(d.at.x, 0, d.at.y))
		"area":
			_area(d.id, h, a, Vector3(d.at.x, 0, d.at.y), d.r, mine)
			fx.hit(d.id, a.rig, h.yaw, Vector3(d.at.x, 0, d.at.y), d.r, d)
		"healed":
			motes.global_position = a.rig.position + Vector3(0, 0.9, 0)
			motes.restart()
			_light(a.rig.position + Vector3(0, 1.5, 0.3), Color(0.5, 1.0, 0.6), 5.0)
		"take":
			_pop(ring, a.rig.position + Vector3(0, 1.0, 0), 0.3, 2.6, 0.4, h.k.col)
			play("charge", -8.0, 1.9)
		"down":
			a.shield(false)
			a.die()
			play("lose", -12.0, 1.5)
		"up":
			a.rise()
			play("heal", -6.0)
		"kill":
			play("break", 0.0, 0.8)
			play("crit", 0.0, 0.8)
			if mine:
				slow(0.3, 0.45)
			shake = maxf(shake, 0.7)
			buzz(100)
			count("kill")
			fx.fall(b.rig, Fx.of(f.kind))
			_die(b)
		"win":
			fx.fall(b.rig, Fx.of(f.kind), true)
			_win(b)
		"lose":
			_lose(a)
	fx.quiet = false
	if mine and n in ["parry", "skill"]:
		count(n)

func _to(from: Actor, at: Actor) -> Vector3:
	if from == null or at == null:
		return Vector3.ZERO
	var v := at.rig.position - from.rig.position
	v.y = 0.0
	return v.normalized()

func _clash(a: Actor, b: Actor) -> Vector3:
	return a.rig.tip.lerp(a.rig.base, 0.5).lerp(b.rig.tip.lerp(b.rig.base, 0.5), 0.5).lerp(a.rig.position + _to(a, b) * 0.9 + Vector3(0, 1.4, 0), 0.5)

func _dust(at: Vector3) -> void:
	puff.process_material.color = Color(0.8, 0.65, 0.5, 0.35)
	puff.position = Vector3(at.x, 0.12, at.z)
	puff.restart()

func _poof(at: Vector3, col: Color) -> void:
	motes.global_position = at + Vector3(0, 0.8, 0)
	motes.restart()
	_light(at + Vector3(0, 1.3, 0), col, 7.0)
	_pop(star, at + Vector3(0, 1.0, 0), 0.6, 2.4, 0.22, col)

func slow(v: float, tm: float) -> void:
	slow_v = v
	slow_t = tm

func _foe_hit(h: Fight.Hero, a: Actor, f: Fight.Foe, b: Actor, d: Dictionary) -> void:
	if d.kind in ["burn", "venom"]:
		return
	var mine := h == fight.me
	var up := b.rig.scale.x
	var at := b.rig.position + _to(b, a) * 0.36 + Vector3(randf_range(-0.2, 0.2), (0.85 if f.st == Fight.S.BROKEN else 1.28) * up, 0)
	var crit: bool = d.kind in ["crit", "back"] or not d.kind in ["slash", "orb", "shard"]
	var col := Color(1.0, 0.55, 0.22)
	if h and h.cls in ["mage", "swift"]:
		col = h.k.col
	play("crit" if crit else "hit%d" % randi_range(1, 2), -1.0 if mine else -10.0, randf_range(0.92, 1.1))
	burst(at, 1.2 if crit else 0.75, col)
	if crit and h:
		fx.clash(at, {"tank": Fx.GOLD, "swift": Fx.VIOLET, "mage": Fx.ICE}.get(h.cls, Fx.FIRE), (1.7 if d.kind in ["disk", "knives", "wave"] else 1.0) * (1.0 if mine else 0.6))
	var side := signf(d.dir.x + 0.01)
	b.rig.jolt(Vector3(3.0, -5.0 * side, 2.5 * side) * (1.7 if crit else 1.0))
	if mine:
		embers.global_position = at
		embers.restart()
		shake = maxf(shake, 0.6 if crit else 0.33)
		stop_t = (0.06 if crit else 0.03) * (1.5 if h.cls == "great" else 1.0)
		buzz(25 if crit else 12)

func _skill(id: String, h: Fight.Hero, a: Actor, at: Vector3, mine: bool) -> void:
	var db := 0.0 if mine else -10.0
	var w: float = R.SKILL[id].get("wait", 0.2)
	match id:
		"bash": a.act("Shield_OneShot", 0.5, 1.4, 0.0, 20.0, 0.15)
		"charge":
			a.act("Shield_Dash_RM", 0.55, 1.0, 0.03, 18.0, 0.1)
			play("swing_big", db, 0.9)
		"disk", "knives":
			a.cut("down", w, 0.35, 16.0)
			play("blades" if id == "knives" else "wave", db, 1.0 if id == "knives" else 1.3)
		"quake": a.cut("down", w, 0.5, 12.0)
		"split": a.cut("ltr", w, 0.5, 11.0)
		"pierce":
			a.cut("charge", 0.22, 0.45, 18.0)
			play("shadow", db, 1.25)
		"storm":
			a.cut("rtl", 0.12, 0.7, 18.0)
			a.twirl(2.0, 0.72)
			play("storm", db)
		"sweep":
			a.cut("rtl", w, 0.55, 14.0)
			a.twirl(1.0, 0.42)
			play("storm", db, 0.72)
		"wave":
			a.cut("rtl", w, 0.45, 16.0)
			play("wave", db)
		"leap":
			a.act("NinjaJump_Start", 0.55, 1.5, 0.28, 16.0)
			a.hop(0.5)
			_dust(a.rig.position)
			play("swing1", db, 0.6)
		"fire":
			a.cast(0.5, 1.2)
			play("fire", db)
		"bolt", "ice": a.cast(0.55, 1.1)
		"meteor":
			a.act("Spell_Simple_Enter", 0.95, 0.9, 0.0, 12.0, 0.4)
			play("meteor", db)
		"shout":
			a.act("Chest_Open", 0.85, 1.7, 0.0, 14.0, 0.2)
			play("roar", db, 1.35)
		"vanish":
			_poof(a.rig.position, Color(0.6, 0.25, 0.9))
			play("shadow", db, 0.9)
		"clone":
			_poof(a.rig.position, Color(0.6, 0.25, 0.9))
			play("shadow", db, 1.1)
		"poison":
			a.act("Sword_Block", 0.4, 2.0, 0.1, 18.0, 0.3)
			_light(a.rig.position + Vector3(0, 1.4, 0), Color(0.5, 1.0, 0.3), 6.0)
			play("poison", db)
		"rage":
			a.act("Chest_Open", 0.6, 2.2, 0.0, 14.0, 0.3)
			_light(a.rig.position + Vector3(0, 1.4, 0), Color(1.0, 0.3, 0.1), 10.0)
			play("rage", db)
		"wall", "barrier":
			a.cast(0.5, 1.2) if h.cls == "mage" else a.act("Shield_OneShot", 0.45, 1.3, 0.0, 18.0, 0.3)
			play("light", db)
			_light(a.rig.position + Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.5), 6.0)
		"heal":
			a.cast(0.6, 0.9)
			play("heal", db)

	if NEW.has(id):
		var q: Array = NEW[id]
		match q[0]:
			"cast": a.cast(maxf(0.55, w + 0.25), 1.1)
			"big": a.act("Spell_Simple_Enter", maxf(0.8, w + 0.4), 1.0, 0.0, 12.0, 0.35)
			"call": a.act("Chest_Open", 0.85, 1.7, 0.0, 14.0, 0.3)
			"shield": a.act("Shield_OneShot", 0.5, 1.4, 0.0, 20.0, 0.15)
			"smash":
				a.cut("down", w, 0.5, 14.0)
				a.hop(w + 0.05)
			"whirl":
				a.cut("rtl", 0.12, 0.9, 18.0)
				a.twirl(q[4], q[5])
			_: a.cut(q[0], w, 0.45, 16.0)
		play(q[1], db + q[2], q[3])

## the newer skills: move, sound, how loud, pitch
const NEW := {"judge": ["down", "charge", -4, 1.3], "rock": ["smash", "swing_big", -4, 0.7], "chain": ["rtl", "wave", -2, 1.2], "taunt": ["call", "roar", 0, 1.15], "thorn": ["call", "light", 0, 0.8], "banner": ["call", "win", -6, 1.3],
	"rain": ["rise", "blades", 0, 0.9], "disc": ["whirl", "storm", -3, 1.2, 1.0, 0.45], "step": ["charge", "shadow", 0, 1.35], "smoke": ["down", "burn", -4, 0.7], "drain": ["call", "poison", 0, 0.8], "mark": ["ltr", "blades", -2, 1.4],
	"hole": ["big", "shadow", 0, 0.6], "tornado": ["cast", "storm", 0, 0.75], "ray": ["cast", "charge", -1, 1.6], "chainbolt": ["cast", "charge", -5, 2.0], "firewall": ["cast", "fire", 0, 0.7], "slow": ["big", "warp", 0, 0.6],
	"erupt": ["down", "swing_big", 0, 0.7], "spin": ["whirl", "storm", 0, 0.8, 3.0, 1.25], "stab": ["charge", "swing_big", 0, 1.1], "blood": ["call", "rage", 0, 0.85], "execute": ["down", "swing_big", 0, 0.75], "pull": ["whirl", "storm", 0, 0.65, 1.0, 0.5],
	"g_storm": ["call", "charge", 0, 0.8], "g_spear": ["ltr", "swing_big", 0, 1.0], "g_tide": ["rtl", "wave", 0, 0.6], "g_whirl": ["cast", "wave", 0, 0.5], "g_dash": ["call", "light", 0, 1.4], "g_sand": ["cast", "storm", 0, 0.6], "g_scale": ["down", "light", 0, 0.7], "g_sun": ["big", "meteor", 0, 0.8], "g_scarab": ["call", "heal", 0, 0.8],
	"g_gung": ["call", "charge", 0, 0.6], "g_rune": ["smash", "charge", 0, 1.2], "g_smash": ["smash", "charge", 0, 0.7], "g_roar": ["call", "roar", 0, 0.7], "g_raven": ["cast", "shadow", 0, 1.6], "g_dead": ["big", "roar", 0, 0.55], "g_reap": ["whirl", "swing_big", 0, 0.7, 1.0, 0.45], "g_fear": ["call", "roar", 1, 1.6], "g_ghost": ["cast", "shadow", 0, 1.3]}
## and what is heard and felt when they land: sound, how loud, pitch, how much the picture shakes
const LAND := {"judge": ["light", 0, 1.0, 0.8], "rock": ["slam", 0, 0.8, 0.6], "chain": ["clang2", 0, 0.7, 0.4], "rain": ["blades", -6, 1.1, 0.25], "disc": ["swing1", -7, 1.4, 0.15], "spin": ["swing_big", -5, 1.2, 0.3], "step": ["swing2", -1, 1.3, 0.4], "smoke": ["bash", -3, 0.6, 0.4], "mark": ["zap", -8, 0.7, 0.2],
	"hole": ["zap", -10, 0.5, 0.3], "tornado": ["storm", -9, 0.9, 0.2], "ray": ["thunder", -2, 1.5, 0.8], "chainbolt": ["zap", -2, 1.2, 0.35], "firewall": ["burn", -8, 0.9, 0.12], "slow": ["ice", -2, 0.6, 0.3], "erupt": ["slam", 1, 0.7, 1.0], "stab": ["crit", 0, 0.8, 0.6], "execute": ["slam", 0, 1.1, 0.9], "pull": ["bash", 0, 0.8, 0.7],
	"g_storm": ["thunder", 2, 1.0, 1.2], "g_spear": ["thunder", 0, 1.3, 1.0], "g_tide": ["slam", 0, 0.55, 0.9], "g_whirl": ["wave", -9, 0.7, 0.2], "g_sand": ["storm", -9, 0.7, 0.2], "g_scale": ["slam", 0, 1.0, 0.9], "g_sun": ["burn", -2, 0.7, 0.5], "g_gung": ["meteor", 2, 1.0, 1.3], "g_rune": ["ice", 1, 0.8, 0.8], "g_smash": ["thunder", 2, 0.8, 1.3], "g_roar": ["zap", -3, 0.9, 0.4], "g_raven": ["hit1", -10, 1.5, 0.1], "g_dead": ["slam", -2, 0.6, 0.6], "g_reap": ["crit", 0, 0.7, 0.8], "g_fear": ["shadow", 0, 0.5, 0.9],
	"strike": ["zap", -5, 1.3, 0.2], "star": ["ice", -7, 1.6, 0.2], "scales": ["ice", -8, 1.3, 0.1]}

func _area(id: String, h: Fight.Hero, a: Actor, at: Vector3, r: float, mine: bool) -> void:
	var db := 0.0 if mine else -10.0
	var col: Color = h.k.col
	match id:
		"bash", "charge":
			play("bash", db)
			burst(a.rig.position - a.rig.basis.z.normalized() * 1.1 + Vector3(0, 1.2, 0), 1.4, Color(1.0, 0.8, 0.45))
		"quake", "split", "leap":
			if id == "leap":
				a.cut("ltr", 0.05, 0.45, 22.0)
			play("slam", db)
			_dust(at)
			_light(at + Vector3(0, 0.8, 0), Color(1.0, 0.6, 0.3), 8.0)
		"fire":
			_boom(at, 0.9, mine)
		"meteor":
			_boom(at, 1.5, mine)
			shake = maxf(shake, 1.1 if mine else 0.5)
		"bolt":
			play("zap", db)
			if mine:
				shake = 0.9
				buzz(110)
		"ice":
			play("ice", db)
			_light(at + Vector3(0, 1.3, 0), Color(0.5, 0.85, 1.0), 9.0)
	if LAND.has(id):
		var q: Array = LAND[id]
		play(q[0], db + q[1], q[2] * randf_range(0.95, 1.05))
		if mine and q[3] > 0.0:
			shake = maxf(shake, q[3])
			buzz(int(20 + 60 * q[3]))
	if id == "cleave":
		play("block", db - 5.0, 0.6)
		_light(a.rig.position - a.rig.basis.z.normalized() * 1.4 + Vector3(0, 1.1, 0), Color(1.0, 0.55, 0.25), 8.0)
	elif id == "nova":
		_boom(at, 0.6, mine)
	if mine and id in ["bash", "quake", "split", "leap", "charge", "shout", "sweep"]:
		shake = maxf(shake, 0.8)
		buzz(60)

func _boom(at: Vector3, s: float, mine: bool) -> void:
	play("burn", 0.0 if mine else -9.0, 1.15 - 0.2 * s)
	_light(at + Vector3(0, 1.4, 0), Color(1.0, 0.45, 0.12), 12.0 * s)
	if mine:
		shake = maxf(shake, 0.7 * s)
		buzz(80)

func _die(b: Actor) -> void:
	b.die()
	create_tween().tween_method(set_heat.bind(b.rig), 1.5, 0.0, 1.6)
	burst(b.rig.position + Vector3(0, 1.8, 0), 2.0, Color(1.0, 0.6, 0.25))
	get_tree().create_timer(0.75, false).timeout.connect(func(): play("block", -2.0, 0.6))

func _win(b: Actor) -> void:
	set_mode(M.WIN)
	slow(0.25, 1.4)
	play("crit", 2.0, 0.8)
	play("break", 0.0, 0.8)
	_die(b)
	for i in men.size():
		if fight.heroes[i].alive():
			var a: Actor = men[i]
			a.shield(false)
			get_tree().create_timer(0.6).timeout.connect(func():
				if mode == M.WIN:
					a.act({"tank": "Idle_Shield_Loop", "mage": "Idle_Loop"}.get(a.kind, "Idle_FoldArms_Loop"), 99.0, 1.0, 0.0, 6.0)
					a.rig.c_loop = true)
	arena.env.ambient_light_energy = arena.amb
	get_tree().create_timer(0.55).timeout.connect(func(): play("win"))
	buzz(200)
	var st: Dictionary = fight.stat
	var gain := int((60 + 35 * fight.stage + st.perfect * 5 + st.parry * 2 + st.dodge + (40 if st.hurt == 0 else 0)) * (0.7 + 0.3 * fight.foes.size()) * (1.0 - 0.1 * (men.size() - 1)))
	_xp(gain, true)

func _lose(a: Actor) -> void:
	set_mode(M.LOSE)
	slow(0.3, 0.9)
	a.shield(false)
	a.die()
	arena.env.ambient_light_energy = arena.amb
	get_tree().create_timer(0.4).timeout.connect(func(): play("lose"))
	var left := 0.0
	var all := 0.0
	for f in fight.foes:
		left += f.hp
		all += f.hp_max
	_xp(int(20 + 70.0 * (1.0 - left / all)), false)

func _xp(gain: int, won: bool) -> void:
	var rise := 0
	for i in crew:
		var p := man(i)
		p.xp += gain
		while p.xp >= need(p.lvl):
			p.xp -= need(p.lvl)
			p.lvl += 1
			p.pts += Gear.ATTR_LVL
			if i == sv.lead:
				rise += 1
	var find := ""
	var up := 0
	if won:
		sv.wins += 1
		count("win")
		count("kill")
		if R.boss(fight.stage):
			count("boss")
		if fight.stage >= sv.foe:
			sv.foe = fight.stage + 1
		sv.stage = mini(fight.stage + 1, sv.foe)
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		find = Gear.roll(rng, sv.own, crew.map(func(i): return Gear.cls(man(i).worn)), fight.stage, sv.diff + 3 * cheat("drop"), fight.foes.size())
		if cheat("drop") == 2:
			var L := Gear.ITEM.keys().filter(func(i): return Gear.tier(i) in ["n", "g"])
			L.sort_custom(func(p, q): return int(sv.own.has(p)) < int(sv.own.has(q)))
			find = L[rng.randi() % maxi(1, L.filter(func(i): return not sv.own.has(i)).size())]
		if find != "":
			up = Gear.take(sv.own, find)
			sv.gold += up
			if up == 0:
				sv.fresh.append(find)
	else:
		sv.gen += 1
	var gold := int(Gear.reward(fight.stage, fight.foes.size(), sv.diff, won) * (1.0 + Gear.sum(man(sv.lead), sv.own, sv.book).gold * 0.01) / 10.0) * 10
	var page := ""
	if won and R.boss(fight.stage): # a lord leaves a page of the book
		var L := []
		for k in R.BOOK:
			for i in R.BOOK[k]:
				if sv.book.get(i, 0) < R.TOP:
					L.append(i)
		if not L.is_empty():
			page = L[randi() % L.size()]
			sv.book[page] = sv.book.get(page, 0) + 1
	sv.gold += gold
	result = {"won": won, "xp": gain, "up": rise, "page": page, "stat": fight.stat, "foe": fight.stage, "find": find, "spare": up, "gold": gold}
	store()

func need(lvl: int) -> int:
	return 100 + 50 * (lvl - 1)

# ---------------------------------------------------------------- effects
func set_heat(v: float, r: Rig) -> void:
	Figs.heat(r, v)

func _make_fx() -> void:
	for i in 4:
		var g := Arena.particles(34, 0.55, "glow", Color(1.0, 0.75, 0.4), 0.05, true)
		var pm: ParticleProcessMaterial = g.process_material
		pm.direction = Vector3(0, 0.6, 1)
		pm.spread = 75.0
		pm.initial_velocity_min = 1.5
		pm.initial_velocity_max = 6.5
		pm.gravity = Vector3(0, -9, 0)
		pm.damping_min = 1.0
		pm.damping_max = 3.0
		add_child(g)
		sparks.append(g)
	embers = Arena.particles(16, 1.1, "glow", Color(1.0, 0.35, 0.10), 0.07, true)
	embers.process_material.spread = 60.0
	embers.process_material.initial_velocity_max = 2.4
	embers.process_material.gravity = Vector3(0, 0.8, 0)
	add_child(embers)
	blaze = Arena.particles(70, 1.1, "puff", Color(1.0, 0.42, 0.10, 0.9), 1.1, true)
	blaze.explosiveness = 0.55
	blaze.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	blaze.process_material.emission_sphere_radius = 0.6
	blaze.process_material.direction = Vector3.UP
	blaze.process_material.spread = 25.0
	blaze.process_material.initial_velocity_min = 1.0
	blaze.process_material.initial_velocity_max = 4.0
	blaze.process_material.gravity = Vector3(0, 1.5, 0)
	add_child(blaze)
	motes = Arena.particles(50, 1.5, "glow", Color(0.5, 1.0, 0.55), 0.09, true)
	motes.explosiveness = 0.4
	motes.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motes.process_material.emission_sphere_radius = 0.6
	motes.process_material.direction = Vector3.UP
	motes.process_material.spread = 10.0
	motes.process_material.initial_velocity_max = 1.4
	motes.process_material.gravity = Vector3(0, 0.6, 0)
	add_child(motes)
	puff = Arena.particles(12, 0.6, "puff", Color(0.8, 0.65, 0.5, 0.35), 0.7, true, false)
	puff.process_material.spread = 80.0
	puff.process_material.initial_velocity_max = 1.6
	puff.process_material.gravity = Vector3(0, 0.4, 0)
	add_child(puff)
	flash.omni_range = 7.0
	flash.light_energy = 0.0
	add_child(flash)
	star = _sprite("glow")
	ring = _sprite("ring")
	bolt = MeshInstance3D.new()
	bolt.visible = false
	add_child(bolt)

func _keep_mesh(k) -> ArrayMesh:
	var n := Node3D.new()
	var m: ArrayMesh = k.commit(n).mesh
	n.free()
	return m

func _glow_mat() -> StandardMaterial3D:
	var m := Arena.sprite_mat("glow", Color.WHITE)
	m.albedo_texture = null
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _add_trail(r: Rig, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -9, -12), Vector3(24, 18, 24))
	mi.material_override = _glow_mat()
	add_child(mi)
	trails.append({"rig": r, "col": col, "node": mi, "pts": []})

func _sprite(tex: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.material = Arena.sprite_mat("glow" if tex == "glow" else "ring", Color.WHITE)
	q.material.no_depth_test = true
	mi.mesh = q
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _pop(s: MeshInstance3D, at: Vector3, a: float, b: float, d: float, col: Color) -> void:
	s.position = at
	s.set_meta("t", 0.0)
	s.set_meta("d", d)
	s.set_meta("a", a)
	s.set_meta("b", b)
	s.mesh.material.albedo_color = col
	s.scale = Vector3.ONE * a
	s.visible = true

func _light(at: Vector3, col: Color, e: float) -> void:
	flash.position = at
	flash.light_color = col
	flash.light_energy = e

func burst(at: Vector3, s: float, col: Color) -> void:
	var g := sparks[si]
	si = (si + 1) % sparks.size()
	g.position = at
	g.process_material.initial_velocity_max = 6.5 * sqrt(s)
	g.process_material.color = col
	g.restart()
	_light(at + Vector3(0, 0.1, 0.35), col, 4.5 * s)
	_pop(star, at, 0.5 * s, 1.7 * s, 0.13, col)

func _trail(_dt: float) -> void:
	for q in trails:
		var r: Rig = q.rig
		if not r.visible:
			q.node.mesh.clear_surfaces()
			q.pts.clear()
			continue
		var pts: Array = q.pts
		var now := r.clock
		# fill in between frames so a fast swing stays round
		if not pts.is_empty():
			var l: Array = pts[-1]
			var sp: float = l[0].distance_to(r.tip) / maxf(now - l[2], 0.001)
			var c := r.global_position + Vector3(0, 1.4 * r.scale.x, 0)
			for i in range(1, 4):
				var u := i / 4.0
				var a: Vector3 = (l[0] - c).slerp(r.tip - c, u) + c if (l[0] - c).normalized().dot((r.tip - c).normalized()) > -0.95 else l[0].lerp(r.tip, u)
				pts.append([a, l[1].lerp(r.base, u), lerpf(l[2], now, u), smoothstep(4.0, 12.0, sp)])
			pts.append([r.tip, r.base, now, smoothstep(4.0, 12.0, sp)])
		else:
			pts.append([r.tip, r.base, now, 0.0])
		while pts.size() > 2 and now - pts[0][2] > 0.13:
			pts.pop_front()
		var im: ImmediateMesh = q.node.mesh
		if im.get_surface_count() > 0:
			im.clear_surfaces()
		if pts.size() < 3 or not pts.any(func(p: Array) -> bool: return p[3] > 0.01):
			continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in pts:
			var k: float = clampf(1.0 - (now - p[2]) / 0.13, 0.0, 1.0) * p[3]
			var col: Color = q.col
			im.surface_set_color(Color(col.r, col.g, col.b, (0.42 if r.scale.x < 1.02 else 0.20) * k * k))
			im.surface_add_vertex(p[0])
			im.surface_set_color(Color(col.r, col.g, col.b, 0.0))
			im.surface_add_vertex(p[0].lerp(p[1], 0.62))
		im.surface_end()

# ---------------------------------------------------------------- audio
func _make_audio() -> void:
	for n in ["swing1", "swing2", "swing_big", "clang1", "clang2", "clang3", "parry", "block", "hit1", "hit2", "crit", "hurt", "step", "roar", "break", "thunder", "fire", "heal", "charge", "tap", "win", "lose", "coin", "forge", "forge_ok", "forge_bad", "slam", "shadow", "ice", "meteor", "blades", "poison", "rage", "light", "wave", "bash", "storm", "zap", "burn", "warp"]:
		snd[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for n in ["music", "menu", "boss", "wind"]:
		var s: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % n)
		s.loop = true
		songs[n] = s
	add_child(music)
	add_child(wind)
	wind.stream = songs.wind
	wind.play()

## Changes the tune: menu, music (a fight) or boss.
func tune(n: String) -> void:
	if music.stream == songs[n]:
		return
	music.stream = songs[n]
	music.play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not sv.sound:
		return
	var v := voices[vi]
	vi = (vi + 1) % voices.size()
	v.stream = snd[n]
	v.volume_db = db - 3.0
	v.pitch_scale = pitch
	v.play()
