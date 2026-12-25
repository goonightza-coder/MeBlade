extends Node3D
## Music, air and noises of the world. Two tunes can fade into each other; places hum while one is near.
const DIR := "res://assets/world/sound/"
## map -> [tune, air]
const OF := {"metro": ["m_day", "a_city"], "night": ["m_night", "a_night"], "danger": ["m_danger", "a_city"], "tale": ["m_tale", "a_wind"], "castle": ["m_castle", "a_lava"],
	"throne": ["m_throne", "a_lava"], "forest": ["m_forest", "a_forest"], "desert": ["m_desert", "a_wind"], "sea": ["m_sea", "a_sea"], "station": ["m_station", "a_night"], "ice": ["m_ice", "a_wind"],
	"guild": ["m_inside", ""], "forge": ["m_inside", ""], "dojo": ["m_inside", ""], "vault": ["m_sea", ""]}
const FADE := 1.8
var music: Array = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var air: Array = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var hum := AudioStreamPlayer3D.new()
var spots: Array = []
var now := {"music": "", "air": ""}
var side := {"music": 0, "air": 0}
var music_level := 0.7 # 0..1, for the settings page
var noise_level := 0.8
var _next := 0

func _ready() -> void:
	for l in [music, air]:
		for p in l:
			p.volume_db = -80.0
			add_child(p)
	for i in 6: # noises that come from a place
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0
		p.max_distance = 160.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		spots.append(p)
	hum.unit_size = 9.0
	hum.max_distance = 90.0
	add_child(hum)

static func _load(n: String, loop := false) -> AudioStream:
	var s: AudioStream = load(DIR + n + ".ogg") if ResourceLoader.exists(DIR + n + ".ogg") else null
	if s is AudioStreamOggVorbis:
		s.loop = loop
	return s

## what = a key of OF. Nothing happens when it is already playing.
func scene(what: String) -> void:
	var l: Array = OF.get(what, ["", ""])
	_swap("music", music, l[0])
	_swap("air", air, l[1])

func _swap(kind: String, l: Array, n: String) -> void:
	if now[kind] == n:
		return
	now[kind] = n
	side[kind] = 1 - side[kind]
	var p: AudioStreamPlayer = l[side[kind]]
	p.stop()
	if n != "":
		p.stream = _load(n, true)
		p.volume_db = -50.0
		if p.stream:
			p.play()

## A noise at a place, or everywhere when no place is given.
func play(n: String, at := Vector3.INF, loud := 0.0) -> void:
	var p: AudioStreamPlayer3D = spots[_next]
	_next = (_next + 1) % spots.size()
	p.stream = _load(n)
	if at == Vector3.INF:
		var cam := get_viewport().get_camera_3d()
		at = cam.global_position if cam else Vector3.ZERO
	p.position = at
	p.volume_db = loud + linear_to_db(maxf(noise_level, 0.0001))
	if p.stream:
		p.play()

func gate(at: Vector3, k: float) -> void:
	if k > 0.02 and not hum.playing:
		hum.stream = _load("gate_hum", true)
		if hum.stream:
			hum.play()
	elif k <= 0.02 and hum.playing:
		hum.stop()
	hum.position = at + Vector3(0, 5, 0)
	hum.volume_db = linear_to_db(maxf(k * noise_level, 0.0001))

func _process(dt: float) -> void:
	for q in [["music", music, music_level * 0.62], ["air", air, noise_level * 0.75]]:
		for i in 2:
			var p: AudioStreamPlayer = q[1][i]
			if not p.playing:
				continue
			var want: float = q[2] if i == side[q[0]] and now[q[0]] != "" else 0.0
			var v := move_toward(db_to_linear(p.volume_db), want, dt / FADE * maxf(q[2], 0.2))
			p.volume_db = linear_to_db(maxf(v, 0.0001))
			if want == 0.0 and v <= 0.0002:
				p.stop()
