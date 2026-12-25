extends Node3D
const Fight = preload("res://scripts/fight.gd")
const R = preload("res://scripts/roster.gd")
const Kit = preload("res://scripts/kit.gd")
const Armor = preload("res://scripts/armor.gd")
const Figs = preload("res://scripts/figs.gd")
const Gear = preload("res://scripts/gear.gd")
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
var domes: Array[MeshInstance3D] = []
var gather: MeshInstance3D # light that grows on the weapon while strength is gathered
var key := OmniLight3D.new() # lights the line-up and the equipment page from the front
var turn := 0.0 # how the player turned the figure on the equipment page
var trial := "" # item tried on but not yet worn
var ghost: StandardMaterial3D
var odd := false
var hud: Hud
var cam := Camera3D.new()
var sv := {"lvl": 1, "xp": 0, "foe": 1, "gen": 1, "wins": 0, "diff": 1, "cls": "tank", "mates": [], "crowd": 2, "arrow": true, "sound": true, "music": true, "vib": true, "hq": true, "seen": {}, "own": {}, "worn": {}, "kit": {}, "fresh": []}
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
var crescent: ArrayMesh
var disc_mesh: ArrayMesh
var ice_mesh: ArrayMesh
var knife_mesh: ArrayMesh
var flying := {} # shot number -> node
var music := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var snd := {}
var voices: Array[AudioStreamPlayer] = []
var vi := 0

func _ready() -> void:
	load_save()
	arena = Arena.new()
	add_child(arena)
	cam.far = 200.0
	cam.near = 0.08
	cam.fov = 52.0
	add_child(cam)
	cam.current = true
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
	for i in 4:
		domes.append(_dome())
	for k in R.ORDER:
		show[k] = Actor.new(_figure(k, 0), k)
		show[k].rest = "Idle_Loop"
		dress(k)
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

func _figure(kind: String, n: int) -> Rig:
	if not pool.has(kind):
		pool[kind] = []
	while pool[kind].size() <= n:
		var r: Rig = Figs.make(kind, look(kind))
		add_child(r)
		pool[kind].append(r)
		_add_trail(r, {"guard": Color(1.0, 0.45, 0.16), "frost": Color(0.35, 0.65, 1.0), "tank": Color(1.0, 0.8, 0.45)}.get(kind, R.CLASS.get(kind, {"col": Color.WHITE}).col))
	return pool[kind][n]

# ---------------------------------------------------------------- save and settings
func load_save() -> void:
	var c := ConfigFile.new()
	if c.load(save_path) == OK:
		for k in sv:
			sv[k] = c.get_value("s", k, sv[k])
	# a new player, or one coming from an older version
	for id in Gear.start():
		if not sv.own.has(id):
			sv.own[id] = 0
	for k in R.ORDER:
		if not sv.worn.has(k):
			sv.worn[k] = Gear.start_worn(k)
		if not sv.kit.has(k) or sv.kit[k].size() != 4 or not sv.kit[k].all(func(i): return i in R.CLASS[k].skills):
			sv.kit[k] = R.CLASS[k].pick.duplicate()

func look(kind: String) -> Dictionary:
	return Gear.look(sv.worn[kind]) if sv.worn.has(kind) else {}

## Puts on what is worn, or the item being tried.
func dress(kind: String) -> void:
	var o := look(kind)
	if trial != "" and hud and hud.page == "gear" and hud.g_cls == kind and Gear.ITEM[trial][0] in ["weapon", "outfit", "shield"]:
		o[Gear.ITEM[trial][0]] = Gear.tier(trial)
	Figs.dress(pool[kind][0], o)

func wear(kind: String, id: String) -> void:
	var w: Dictionary = sv.worn[kind]
	var s: String = Gear.ITEM[id][0]
	if s == "ring":
		if id in w.ring:
			w.ring[w.ring.find(id)] = ""
		elif "" in w.ring:
			w.ring[w.ring.find("")] = id
		else:
			w.ring = [w.ring[1], id]
	elif s == "neck":
		w.neck = "" if w.neck == id else id
	else:
		w[s] = id

func store() -> void:
	var c := ConfigFile.new()
	for k in sv:
		c.set_value("s", k, sv[k])
	c.save(save_path)

func apply_settings() -> void:
	AudioServer.set_bus_mute(0, false)
	music.volume_db = -11.0 if sv.music else -80.0
	wind.volume_db = -20.0 if sv.sound else -80.0
	get_viewport().scaling_3d_scale = 0.9 if sv.hq else 0.62
	get_viewport().mesh_lod_threshold = (1.0 if fight == null else (1.6 if men.size() + foes.size() < 5 else 2.4)) if sv.hq else 4.0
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
	for m in marks:
		m.visible = false
		m.material_override.set_shader_parameter("a", 0.0)
	for d in domes:
		d.visible = false
	for n in flying:
		flying[n].queue_free()
	flying.clear()
	men.clear()
	foes.clear()
	arena.rune.emission_energy_multiplier = 0.0
	arena.env.ambient_light_energy = 0.62
	lesson = ""
	stop_t = 0.0
	slow_t = 0.0

func to_menu() -> void:
	_clear()
	fight = null
	trial = ""
	for k in show:
		show[k].reset()
		if k in R.ORDER:
			dress(k)
			show[k].rig.carry(Figs.SHOW.get(k, Figs.POSE[k]), true)
	apply_settings()
	set_mode(M.MENU)

func start_stage() -> void:
	_clear()
	key.visible = false
	fight = Fight.new()
	var team := [sv.cls]
	for c in sv.mates:
		if c != sv.cls and not c in team:
			team.append(c)
	var kit := {}
	for c in team:
		kit[c] = {"skills": sv.kit[c], "gear": Gear.total(sv.worn[c], sv.own)}
		dress(c)
	fight.setup(sv.lvl, sv.foe, sv.diff, team, sv.crowd, 0, kit)
	fight.rng.randomize()
	fight.ev.connect(_on_ev)
	result = {}
	walked = 0.0
	for h in fight.heroes:
		var r := _figure(h.cls, 0)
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
	set_mode(M.INTRO)
	play("roar", -4.0, 0.9)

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
				get_tree().quit()
			press("back")
		elif mode != M.INTRO:
			to_menu()
	elif w == NOTIFICATION_APPLICATION_PAUSED and fight:
		pause()

func press(id: String) -> void:
	play("tap", -6.0)
	if id.begins_with("lead_"):
		var c := id.trim_prefix("lead_")
		if sv.cls != c:
			# the old leader stays in the team when the new one was already in it
			if c in sv.mates:
				sv.mates.erase(c)
				sv.mates.append(sv.cls)
			sv.cls = c
			_greet(c)
	elif id.begins_with("mate_"):
		var c := id.trim_prefix("mate_")
		if c in sv.mates:
			sv.mates.erase(c)
		else:
			sv.mates.append(c)
			_greet(c)
	elif id.begins_with("crowd_"):
		sv.crowd = int(id.trim_prefix("crowd_"))
	elif id.begins_with("gc_"):
		_try("")
		hud.g_cls = id.trim_prefix("gc_")
		if not hud.g_slot in Gear.slots(hud.g_cls) and hud.g_slot != "skill":
			hud.g_slot = "weapon"
		turn = 0.0
		_greet(hud.g_cls)
	elif id.begins_with("gs_"):
		_try("")
		hud.g_slot = id.trim_prefix("gs_")
	elif id.begins_with("gi_"):
		_try(id.trim_prefix("gi_"))
	elif id.begins_with("sk_"):
		var k: Array = sv.kit[hud.g_cls]
		var i := id.trim_prefix("sk_")
		hud.g_skill = i
		if i in k:
			if k.size() > 1:
				k.erase(i)
		elif k.size() < 4:
			k.append(i)
		else:
			hud.toast("พกได้ 4 สกิล แตะสกิลที่พกอยู่เพื่อเอาออกก่อน")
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
			hud.g_cls = sv.cls
			hud.g_slot = "weapon"
			turn = 0.0
		"found": # straight from the chest to the item
			var it: Array = Gear.ITEM[result.find]
			to_menu()
			hud.g_back = ""
			hud.page = "gear"
			hud.g_cls = it[1] if it[1] != "" else sv.cls
			hud.g_slot = it[0]
			_try(result.find)
		"wear":
			if trial != "" and sv.own.has(trial):
				wear(hud.g_cls, trial)
				_try(trial)
				if not hud.g_slot in ["ring", "neck"]:
					_greet(hud.g_cls)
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
			_try("")
			if hud.page == "gear":
				for c in R.ORDER: # never leaves with fewer than four
					for i in R.CLASS[c].pick + R.CLASS[c].skills:
						if sv.kit[c].size() < 4 and not i in sv.kit[c]:
							sv.kit[c].append(i)
				hud.page = hud.g_back
			else:
				hud.page = ""
		"diff":
			sv.diff = (sv.diff + 1) % 3
		"arrow", "sound", "music", "vib", "hq":
			sv[id] = not sv[id]
		"replay":
			sv.seen = {}
			hud.toast("เปิดบทสอนใหม่แล้ว")
	apply_settings()
	store()

func _try(id: String) -> void:
	trial = id
	sv.fresh.erase(id)
	dress(hud.g_cls)

func _greet(c: String) -> void:
	var a: Actor = show[c]
	match c:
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
	Engine.time_scale = ts
	if fight:
		_sync(dt)
	else:
		_stage_menu(dt)
	_trail(dt)
	_camera(dt, real)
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
	key.visible = team or gear
	key.light_energy = 5.0 if gear else 3.0
	for k in show:
		var a: Actor = show[k]
		a.rig.visible = (k != "guard") if team else (k == hud.g_cls if gear else k in ["guard", sv.cls])
		if not a.rig.visible:
			continue
		var y := PI
		if team:
			var x: float = hud.card_x(k)
			var z := 0.9 if k == sv.cls else (0.75 if k in sv.mates else -0.1)
			a.rig.position.x = _under(x, z)
			a.rig.position.z = lerpf(a.rig.position.z, z, 1.0 - exp(-dt * 7.0))
			y = PI + a.rig.position.x * -0.05 + (-0.30 if k == "tank" else 0.0)
		elif gear:
			a.rig.position = Vector3.ZERO
			y = PI + turn + {"tank": 0.12, "great": 0.55}.get(k, 0.0)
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
		domes[i].visible = h.has("aegis") and not over
		if domes[i].visible:
			domes[i].position = a.rig.position + Vector3(0, 1.0, 0)
			domes[i].material_override.set_shader_parameter("a", clampf(h.buff.aegis * 2.0, 0.0, 1.0) * (1.0 if h == fight.me else 0.35))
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
	_shots(dt)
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
			var m := MeshInstance3D.new()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			match w.id:
				"wave", "sunwave":
					m.mesh = crescent
					m.material_override = _glow_mat()
				"disk":
					m.mesh = disc_mesh
				"knives":
					m.mesh = knife_mesh
				_:
					var q := QuadMesh.new()
					q.size = Vector2.ONE * {"fire": 1.5, "nova": 0.9 + 1.3 * w.k, "shard": 0.45}.get(w.id, 0.85)
					q.material = Arena.sprite_mat("glow", Color(1.0, 0.55, 0.18) if w.id == "fire" else Color(0.45, 0.8, 1.0))
					m.mesh = q
					var c := MeshInstance3D.new()
					var q2 := QuadMesh.new()
					q2.size = q.size * 0.45
					q2.material = Arena.sprite_mat("glow", Color.WHITE)
					c.mesh = q2
					m.add_child(c)
			add_child(m)
			flying[w.n] = m
		var n: MeshInstance3D = flying[w.n]
		n.position = Vector3(w.pos.x, 0.0 if w.id in ["wave", "sunwave"] else 1.25, w.pos.y)
		n.rotation.y = Fight.yaw_to(w.dir)
		match w.id:
			"disk": n.rotation.y = mt * 22.0
			"knives": n.rotation.x = -PI / 2
			"wave", "sunwave":
				n.scale = Vector3.ONE * (0.8 + w.t * 0.8)
				n.material_override.albedo_color.a = clampf((0.95 - w.t) * 4.0, 0.0, 1.0)
			"fire":
				if fmod(w.t, 0.05) < dt:
					embers.global_position = n.position
					embers.restart()
	for k in flying.keys():
		if not seen.has(k):
			flying[k].queue_free()
			flying.erase(k)

func _decoy(dt: float) -> void:
	if fight.decoys.is_empty():
		if shade:
			shade.visible = false
		return
	if shade == null:
		shade = Figs.make("swift", look("swift"))
		add_child(shade)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.5, 0.18, 0.9, 0.30)
		Figs.cover(shade, m)
		shade.play_clip("Sword_Idle", true)
	var d: Array = fight.decoys[0]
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
	elif fight == null and hud.page == "gear":
		var near: float = {"weapon": 0.0, "shield": 0.0, "skill": 0.0, "outfit": 0.35}.get(hud.g_slot, 1.0)
		var side := 1.02 * hud.size.x / 1280.0 * lerpf(1.0, 0.62, near)
		p = Vector3(side, lerpf(1.25, 1.55, near), lerpf(5.0, 3.1, near))
		l = Vector3(side, lerpf(1.08, 1.42, near), 0)
		fov = 34.0
		sp = 6.0 if mt > 0.1 else 1000.0
	elif fight == null:
		var a := 0.42 + sin(mt * 0.13) * 0.30
		p = Vector3(sin(a) * 4.6, 1.15 + 0.25 * sin(mt * 0.17), -0.6 + cos(a) * 4.6)
		l = Vector3(-1.0, 1.75, -1.4)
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
		if id != "":
			press(id)
		elif mode == M.MENU and hud.page == "gear":
			touches[i] = {"role": "turn", "c": p}
		return
	if mode == M.INTRO:
		if mt > 0.3:
			mt = maxf(mt, 2.0)
		return
	if id == "pause":
		pause()
		return
	if id == "block":
		touches[i] = {"role": "block"}
		fight.block(true)
		learned("block")
		return
	if id.begins_with("take_"):
		if fight.take(int(id.trim_prefix("take_"))):
			learned("take")
		return
	if id == "" and _pair(i, p):
		return
	if id == "" and p.x < hud.size.x * 0.40 and p.y > hud.size.y * 0.30 and not joy_on:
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

func do_dash(dir := Vector2.ZERO) -> bool:
	if lesson == "parry" or not fight.dash(null, dir):
		return false
	learned("red")
	return true

func do_skill(id: String) -> void:
	if lesson in ["parry", "red"]:
		return
	var me := fight.me
	if id == "super":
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
	if q.role == "joy":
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
	var mine := h == fight.me # shaking and slow motion only for the player's own moves
	match n:
		"wind":
			b.cut(d.name, d.time + Fight.STRIKE_T, 0.55, 11.0)
			if d.heavy:
				play("roar", -9.0 if mine else -16.0, 1.5 if f.kind == "guard" else 1.9)
			_teach_attack(d)
		"strike":
			play("swing_big", -2.0 if mine else -9.0, randf_range(0.9, 1.05) * (1.0 if f.kind == "guard" else 1.2))
		"idle":
			b.lock = minf(b.lock, 0.12)
		"slash":
			if h.cls == "mage":
				a.cast(0.42, 1.3)
				play("fire", -14.0 if mine else -22.0, 1.9)
			else:
				a.swipe(d.dir, maxf(d.time, 0.06), 0.30 if h.cls != "great" else 0.42)
				play("swing%d" % randi_range(1, 2) if h.cls != "great" else "swing_big", -5.0 if mine else -13.0, randf_range(0.92, 1.12))
		"dash":
			if h.cls == "mage":
				_poof(Vector3(d.from.x, 0, d.from.y), Color(0.4, 0.8, 1.0))
				_poof(Vector3(h.pos.x, 0, h.pos.y), Color(0.4, 0.8, 1.0))
				play("heal", -9.0, 1.7)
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
			play("break", -2.0 if mine else -9.0, 1.0 if f.kind == "guard" else 1.2)
			burst(b.rig.position + Vector3(0, 1.45 * b.rig.scale.x, 0), 1.5, Color(1.0, 0.6, 0.25))
			set_heat(0.25 if f.phase == 1 else 1.0, b.rig)
			if mine:
				slow(0.35, 0.25)
				shake = maxf(shake, 0.7)
				_pop(ring, b.rig.position + Vector3(0, 1.35 * b.rig.scale.x, 0), 0.3, 3.6, 0.45, Color(1.0, 0.6, 0.3))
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
			_pop(ring, b.rig.position + Vector3(0, 1.6, 0), 0.5, 9.0, 0.9, Color(1.0, 0.35, 0.12))
			create_tween().tween_property(arena.env, "ambient_light_energy", 0.45, 1.2)
		"super":
			if h.cls == "mage":
				a.act("Spell_Simple_Enter", 0.7, 1.4, 0.0, 16.0)
			else:
				a.cut("down", 0.12, 0.5, 20.0)
			play("charge", 0.0 if mine else -8.0, 1.4)
			play("crit", 0.0 if mine else -8.0)
			_pop(ring, a.rig.position + Vector3(0, 1.0, 0), 0.4, 9.0, 0.5, h.k.col)
			create_tween().tween_property(arena.rune, "emission_energy_multiplier", 0.0, 2.6).from(6.0)
			if mine:
				shake = 1.0
		"skill":
			_skill(d.id, h, a, Vector3(d.at.x, 0, d.at.y), mine)
		"area":
			_area(d.id, h, a, Vector3(d.at.x, 0, d.at.y), d.r, mine)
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
			_die(b)
		"win":
			_win(b)
		"lose":
			_lose(a)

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
		"disk", "knives": a.cut("down", w, 0.35, 16.0)
		"quake": a.cut("down", w, 0.5, 12.0)
		"split": a.cut("ltr", w, 0.5, 11.0)
		"pierce":
			a.cut("charge", 0.22, 0.45, 18.0)
			play("swing2", db, 0.8)
		"storm":
			a.cut("rtl", 0.12, 0.7, 18.0)
			a.twirl(2.0, 0.72)
			play("swing2", db)
		"sweep":
			a.cut("rtl", w, 0.55, 14.0)
			a.twirl(1.0, 0.42)
			play("swing_big", db, 0.8)
		"wave":
			a.cut("rtl", w, 0.45, 16.0)
			play("swing_big", db, 1.1)
			play("charge", db - 8.0, 2.0)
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
			play("charge", db, 0.8)
			_fall(at)
		"shout":
			a.act("Chest_Open", 0.85, 1.7, 0.0, 14.0, 0.2)
			play("roar", db, 1.35)
		"vanish":
			_poof(a.rig.position, Color(0.6, 0.25, 0.9))
			play("swing1", db, 0.5)
		"clone":
			_poof(a.rig.position, Color(0.6, 0.25, 0.9))
			play("charge", db - 4.0, 1.8)
		"poison":
			a.act("Sword_Block", 0.4, 2.0, 0.1, 18.0, 0.3)
			_light(a.rig.position + Vector3(0, 1.4, 0), Color(0.5, 1.0, 0.3), 6.0)
			play("heal", db - 6.0, 0.7)
		"rage":
			a.act("Chest_Open", 0.6, 2.2, 0.0, 14.0, 0.3)
			_light(a.rig.position + Vector3(0, 1.4, 0), Color(1.0, 0.3, 0.1), 10.0)
			_pop(ring, a.rig.position + Vector3(0, 1.0, 0), 0.3, 3.0, 0.4, Color(1.0, 0.35, 0.12))
			play("roar", db, 1.2)
		"wall", "barrier":
			a.cast(0.5, 1.2) if h.cls == "mage" else a.act("Shield_OneShot", 0.45, 1.3, 0.0, 18.0, 0.3)
			play("charge", db - 3.0, 1.7)
			_light(a.rig.position + Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.5), 6.0)
		"heal":
			a.cast(0.6, 0.9)
			play("heal", db)

func _fall(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.6
	q.material = Arena.sprite_mat("glow", Color(1.0, 0.5, 0.15))
	m.mesh = q
	add_child(m)
	m.position = at + Vector3(4.0, 13.0, -5.0)
	var tw := create_tween()
	tw.tween_property(m, "position", at + Vector3(0, 0.6, 0), 0.95).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(m.queue_free)

func _area(id: String, h: Fight.Hero, a: Actor, at: Vector3, r: float, mine: bool) -> void:
	var db := 0.0 if mine else -10.0
	var col: Color = h.k.col
	match id:
		"bash", "charge":
			play("block", db, 0.8)
			burst(a.rig.position - a.rig.basis.z.normalized() * 1.1 + Vector3(0, 1.2, 0), 1.4, Color(1.0, 0.8, 0.45))
		"quake", "split", "leap":
			if id == "leap":
				a.cut("ltr", 0.05, 0.45, 22.0)
			play("thunder", db - 6.0, 0.8)
			play("block", db, 0.6)
			_dust(at)
			_pop(ring, at + Vector3(0, 0.5, 0), 0.4, r * 2.2, 0.4, Color(1.0, 0.7, 0.4))
			_light(at + Vector3(0, 0.8, 0), Color(1.0, 0.6, 0.3), 8.0)
		"shout":
			_pop(ring, at + Vector3(0, 1.2, 0), 0.4, r * 2.0, 0.5, col)
		"fire":
			_boom(at, 0.9, mine)
		"meteor":
			_boom(at, 1.5, mine)
			_pop(ring, at + Vector3(0, 0.6, 0), 0.5, 7.5, 0.5, Color(1.0, 0.5, 0.2))
			play("break", db, 0.6)
			shake = maxf(shake, 1.1 if mine else 0.5)
		"bolt":
			play("thunder", db)
			_strike_bolt(at)
			if mine:
				shake = 0.9
				buzz(110)
		"ice":
			play("break", db - 3.0, 1.6)
			var m := MeshInstance3D.new()
			m.mesh = ice_mesh
			add_child(m)
			m.position = at
			m.scale = Vector3(1.25, 0.05, 1.25)
			var tw := create_tween()
			tw.tween_property(m, "scale", Vector3.ONE * 1.25, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tw.tween_interval(2.2)
			tw.tween_property(m, "scale", Vector3(1.25, 0.02, 1.25), 0.25)
			tw.tween_callback(m.queue_free)
			_light(at + Vector3(0, 1.3, 0), Color(0.5, 0.85, 1.0), 9.0)
	if id == "cleave":
		play("block", db - 5.0, 0.6)
		_light(a.rig.position - a.rig.basis.z.normalized() * 1.4 + Vector3(0, 1.1, 0), Color(1.0, 0.55, 0.25), 8.0)
	elif id == "nova":
		_boom(at, 0.6, mine)
	if mine and id in ["bash", "quake", "split", "leap", "charge", "shout", "sweep"]:
		shake = maxf(shake, 0.8)
		buzz(60)

func _boom(at: Vector3, s: float, mine: bool) -> void:
	play("fire", 0.0 if mine else -9.0)
	play("thunder", -10.0 if mine else -18.0, 1.6)
	blaze.global_position = at + Vector3(0, 0.7, 0)
	blaze.restart()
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
	arena.env.ambient_light_energy = 0.62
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
	arena.env.ambient_light_energy = 0.62
	get_tree().create_timer(0.4).timeout.connect(func(): play("lose"))
	var left := 0.0
	var all := 0.0
	for f in fight.foes:
		left += f.hp
		all += f.hp_max
	_xp(int(20 + 70.0 * (1.0 - left / all)), false)

func _xp(gain: int, won: bool) -> void:
	var l0: int = sv.lvl
	sv.xp += gain
	while sv.xp >= need():
		sv.xp -= need()
		sv.lvl += 1
	var find := ""
	var up := 0
	if won:
		sv.foe += 1
		sv.wins += 1
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		find = Gear.roll(rng, sv.own, [sv.cls] + sv.mates, fight.stage, sv.diff, fight.foes.size())
		if find != "":
			up = Gear.take(sv.own, find)
			if up == 0:
				sv.fresh.append(find)
	else:
		sv.gen += 1
	result = {"won": won, "xp": gain, "up": sv.lvl - l0, "stat": fight.stat, "foe": fight.stage, "find": find, "find_up": up}
	store()

func need() -> int:
	return 100 + 50 * (sv.lvl - 1)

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
	crescent = _crescent()
	disc_mesh = _disc()
	ice_mesh = _ice()
	knife_mesh = _knife()

func _dome() -> MeshInstance3D:
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.05
	sm.height = 2.1
	dome.mesh = sm
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/dome.gdshader")
	dome.material_override = dm
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.visible = false
	add_child(dome)
	return dome

func _keep_mesh(k) -> ArrayMesh:
	var n := Node3D.new()
	var m: ArrayMesh = k.commit(n).mesh
	n.free()
	return m

func _disc() -> ArrayMesh:
	var k := Kit.new()
	k.lathe(Armor.metal(Color(0.3, 0.45, 0.8), 0.7), Kit.T(), [Vector2(0.001, 0.06), Vector2(0.2, 0.04), Vector2(0.42, 0.0), Vector2(0.2, -0.03), Vector2(0.001, -0.04)], 24)
	k.lathe(Armor.glow(Color(1.0, 0.8, 0.35), 3.0), Kit.T(), [Vector2(0.42, -0.02), Vector2(0.45, 0.0), Vector2(0.42, 0.02)], 24)
	return _keep_mesh(k)

func _ice() -> ArrayMesh:
	var k := Kit.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.85, 1.0, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = Color(0.12, 0.35, 0.6)
	for i in 9:
		var a := TAU * i / 9.0
		var h := 0.7 + 0.55 * fmod(i * 0.618, 1.0)
		k.lathe(m, Transform3D(Basis(Vector3(cos(a), 0, -sin(a)).normalized(), 0.35), Vector3(sin(a) * 0.62, -0.05, cos(a) * 0.62)), [Vector2(0.17, 0.0), Vector2(0.14, h * 0.6), Vector2(0.001, h)], 6)
	return _keep_mesh(k)

func _knife() -> ArrayMesh:
	var k := Kit.new()
	k.blade(Armor.glow(Color(0.85, 0.5, 1.0), 2.5), 0.0, 0.42, 0.07, 0.02, 0.2)
	return _keep_mesh(k)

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

func _crescent() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lay in 3:
		var prev := []
		for i in 33:
			var u := i / 32.0
			var a := lerpf(-1.35, 1.35, u)
			var w := sin(u * PI)
			var d := Vector3(sin(a), 0.42 * sin(a), -cos(a))
			var c := Vector3(0, 1.15, 0.75 + lay * 0.05)
			var cur := [[c + d * (1.25 - lay * 0.03), Color(0.85, 1, 1, [1.0, 0.7, 0.35][lay] * w)], [c + d * (1.25 - [0.10, 0.34, 0.75][lay] * w) + Vector3(0, 0.35 * w * lay * 0.5, 0), Color(0.2, 0.8, 1, 0)]]
			if i > 0:
				for q in [prev[0], cur[0], cur[1], prev[0], cur[1], prev[1]]:
					st.set_color(q[1])
					st.add_vertex(q[0])
			prev = cur
	return st.commit()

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

func _strike_bolt(at: Vector3) -> void:
	var k := Kit.new()
	var m := Armor.glow(Color(0.55, 0.75, 1.0), 14.0)
	var end := at + Vector3(0, 1.9, 0)
	var pts := []
	for i in 15:
		var u := i / 14.0
		pts.append(end + Vector3(0, 11.0 * (1.0 - u), 0) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.55 * (1.0 - u) * float(i > 0) + Vector3(randf_range(-0.12, 0.12), 0, 0))
	k.tube(m, pts, [0.05], 5)
	for j in 4:
		var s: Vector3 = pts[3 + j * 3]
		var b := [s]
		for i in 4:
			b.append(b[-1] + Vector3(randf_range(-0.7, 0.7), -0.5, randf_range(-0.4, 0.4)))
		k.tube(m, b, [0.022, 0.018, 0.012, 0.008, 0.002], 4)
	var tmp := k.commit(bolt, false)
	bolt.mesh = tmp.mesh
	tmp.queue_free()
	bolt.set_meta("t", 0.42)
	bolt.visible = true
	_light(end + Vector3(0, 0.6, 1.0), Color(0.6, 0.75, 1.0), 16.0)
	burst(end, 1.8, Color(0.6, 0.8, 1.0))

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
			im.surface_set_color(Color(col.r, col.g, col.b, 0.42 * k * k))
			im.surface_add_vertex(p[0])
			im.surface_set_color(Color(col.r, col.g, col.b, 0.0))
			im.surface_add_vertex(p[0].lerp(p[1], 0.62))
		im.surface_end()

# ---------------------------------------------------------------- audio
func _make_audio() -> void:
	for n in ["swing1", "swing2", "swing_big", "clang1", "clang2", "clang3", "parry", "block", "hit1", "hit2", "crit", "hurt", "step", "roar", "break", "thunder", "fire", "heal", "charge", "tap", "win", "lose"]:
		snd[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for q in [[music, "music"], [wind, "wind"]]:
		var s: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % q[1])
		s.loop = true
		q[0].stream = s
		add_child(q[0])
		q[0].play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not sv.sound:
		return
	var v := voices[vi]
	vi = (vi + 1) % voices.size()
	v.stream = snd[n]
	v.volume_db = db - 3.0
	v.pitch_scale = pitch
	v.play()
