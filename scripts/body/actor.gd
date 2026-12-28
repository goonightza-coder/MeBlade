extends RefCounted
## Chooses which clip a figure plays: an action while it lasts, otherwise standing, walking, running or riding the sword.
const Rig = preload("res://scripts/body/rig.gd")
const People = preload("res://scripts/body/people.gd")
const S = preload("res://scripts/play/skills.gd")
const CAST := {"ua_l": 1.0, "fa_l": 1.0, "hd_l": 1.0, "chest": 0.55, "head": 0.3}
const COVER := {"ua_r": 1.0, "fa_r": 1.0, "hd_r": 1.0, "ua_l": 1.0, "fa_l": 1.0, "hd_l": 1.0, "chest": 0.9, "head": 0.8} # both arms in front of the face
const ARM_L := {"ua_l": 1.0, "fa_l": 1.0, "hd_l": 1.0, "chest": 0.4}
## while the big key is held: counter stance, gathered magic, the blade over the shoulder
const BRACE := {"swift": [[Vector3(0.13, 0.12, -0.40), Vector3(-0.75, 1, -0.30)], [Vector3(-0.13, 0.06, -0.43), Vector3(0.75, 1, -0.30)]],
	"mage": [[Vector3(0.27, 0.30, -0.40), Vector3(0.04, 1, -0.30)], []],
	"great": [[Vector3(0.24, 0.27, -0.16), Vector3(0.30, 0.85, 0.80)], []]}
const PARRY := [[Vector3(0.20, 0.30, -0.40), Vector3(-0.62, 0.95, 0.10)], []] # a sword alone, across the body
const THRUST := [[Vector3(0.20, 0.34, -0.50), Vector3(0.02, 0.86, -0.62)], []] # the staff does the pointing when the other arm carries a shield
const REST := {"tank": "Idle_Shield_Loop", "swift": "Sword_Idle", "mage": "Idle_Loop", "great": "Sword_Idle", "fist": "Fist_Idle", "brute": "Idle_Shield_Loop"}
var rig: Rig
var kind := ""
var armed := true # weapon in hand; in peace it is put away
var lock := 0.0
var soft := 0.0 # when this much of the action is left, walking may cancel it
var next := [] # [clip, speed, seconds] after the current one
var over_t := 0.0
var spin := 0.0
var spin_v := 0.0
var hop_t := -1.0
var hop_d := 0.5
var dead := false
var riding := false
var guard := false

func _init(r: Rig, k: String) -> void:
	rig = r
	kind = k
	rig.staff = 0.0
	rig.play_clip(_rest(), true)
	rig.ct = randf() * 2.0
	arm(true, true)
	rig.post = _touch

var firm := 0.0 # the same with the weapon in the hand
var easy := 0.0 # how much he stands at ease
var _easy_t := randf() * 9.0
## The last touch on every pose of the clips.
func _touch(o: Dictionary) -> void:
	if easy > 0.001: Stance.ease(o, easy * easy * (3.0 - 2.0 * easy), _easy_t)
	if firm > 0.001: Stance.ready_(o, firm)
	if riding or stance.w > 0.0: stance.bend(o, rig.sh_w, rig.wr_len + 0.02)
func _easily(dt: float) -> void:
	_easy_t += dt
	var on: bool = rig.clip == "Idle_Loop" and rig.wr_len > 0.0 and not armed and lock <= 0.0 and not riding and not dead
	easy = move_toward(easy, 1.0 if on else 0.0, dt * (3.0 if on else 6.0))
	firm = move_toward(firm, 1.0 if armed and rig.wr_len > 0.0 and lock <= 0.0 and not riding and not dead and rig.clip in ["Sword_Idle", "Idle_Shield_Loop"] else 0.0, dt * 5.0)

func _rest() -> String:
	if not armed: return "Idle_Loop"
	if kind == "fist": return "Fist_Idle"

	if kind in S.ONE and rig.has_meta("board"): return "Idle_Shield_Loop" if rig.get_meta("board") else ("Sword_Idle" if kind == "tank" else "Idle_Loop")
	return REST.get(kind, "Sword_Idle")

## The other weapon in the hand, without a stop.
func take(k: String) -> void:
	kind = k
	guard = false
	rig.overlay("", {}, false)
	People.take_arm(rig, k)
	arm(true, true)

func arm(on: bool, now := false) -> void:
	if armed == on and not now:
		return
	armed = on
	People.show_arms(rig, on and (not riding or keeps))
	People.fists(rig, on and kind == "fist")
	rig.staff = 1.0 if on and kind == "mage" else 0.0
	rig.carry(People.POSE.get(kind, []) if on else [], now)

const Stance = preload("res://scripts/body/stance.gd")
var stance := Stance.new()
var keeps := false # does the weapon stay in the hand up there
var blown := false # the cloth is still in the wind
var air := Vector3.ZERO # while flying: speed 0..1, the curve, up or down

func ride(on: bool, how := {}) -> void:
	riding = on
	keeps = how.get("pose", "") == "mount" or how.get("held", false)
	lock = 0.0
	next = []
	People.show_arms(rig, armed and (not on or keeps)) # on the back of a servant the hands are free for the weapon, on the wings of a nano weapon it is there anyway
	rig.carry(People.POSE.get(kind, []) if armed and not on else [])
	if on:
		stance.kind = how.get("pose", "board")
		rig.heading = 0.0
		Stance.learn()
		rig.play_clip(Stance.CLIP[stance.kind], true, 0.85, 0.0, 9.0)

func act(clip: String, secs: float, speed := 1.0, start := 0.0, flow := 15.0, cancel := 0.0) -> void:
	rig.play_clip(clip, false, speed, start, flow)
	_lock(secs, cancel)

func _lock(secs: float, cancel: float) -> void:
	lock = secs
	soft = cancel
	next = []

func cut(name: String, T: float, tail := 0.34, flow := 16.0) -> void:
	var a: Dictionary = S.ATK[name]
	rig.cut_clip(a, T, flow, 1.0)
	_lock(T + tail, tail - 0.04)
	if a.clip == "Sword_Regular_A" or a.clip == "Sword_Regular_B":
		next = [a.clip + "_Rec", 1.25, 0.45]

func brace(on: bool) -> void:
	guard = on
	if kind == "tank" and not rig.get_meta("board", true):
		rig.overlay("Idle_Loop", {"chest": 1.0, "head": 1.0}, on) # upright behind the blade
		rig.carry(PARRY if on else [])
	elif kind == "tank":
		rig.overlay("Idle_Shield_Loop", ARM_L, on)
	elif kind == "fist":
		rig.overlay("Fist_Block", COVER, on)
	else:
		rig.carry(BRACE.get(kind, []) if on else (People.POSE.get(kind, []) if armed else []))

func cast(secs := 0.42, speed := 1.25) -> void:
	if kind == "mage" and rig.get_meta("board", false):
		rig.carry(THRUST)
		over_t = secs * 0.7
		return
	rig.overlay("Spell_Simple_Shoot", CAST, true, false, speed)
	rig.up_w = maxf(rig.up_w, 0.5)
	over_t = secs

func twirl(turns: float, secs: float) -> void:
	spin = TAU * turns
	spin_v = spin / secs

func hop(secs: float) -> void:
	hop_t = 0.0
	hop_d = secs

func die() -> void:
	dead = true
	rig.overlay("", {}, false)
	act("Death01", 99.0, 1.15, 0.0, 14.0)

func rise() -> void:
	dead = false
	act("LayToIdle", 0.95, 1.6, 0.05, 9.0, 0.2)

## v: floor speed seen from the body, x to the right and y forward
func tick(dt: float, v: Vector2, yaw: float) -> void:
	lock -= dt
	if over_t > 0.0:
		over_t -= dt
		if over_t <= 0.0 and not guard:
			rig.overlay("", {}, false)
			if kind == "mage" and armed and not riding: rig.carry(People.POSE.mage)
	if not dead and not riding:
		if lock <= 0.0 and not next.is_empty() and v.length() < 0.6:
			var n: Array = next
			act(n[0], n[2], n[1], 0.0, 14.0, n[2])
		elif lock <= 0.0 or (lock < soft and v.length() > 1.2):
			lock = 0.0
			next = []
			rig.loco(v, _rest(), dt)
		else:
			rig.heading = lerpf(rig.heading, 0.0, 1.0 - exp(-dt * 14.0))
	if riding: rig.heading = 0.0
	if riding or stance.w > 0.0: stance.tick(dt, riding, air.x, air.y, air.z)
	if spin > 0.0:
		spin = maxf(0.0, spin - spin_v * dt)
	rig.rotation.y = yaw + spin
	if hop_t >= 0.0:
		hop_t += dt
		var u := clampf(hop_t / hop_d, 0.0, 1.0)
		rig.position.y = sin(u * PI) * 1.7
		if u >= 1.0:
			hop_t = -1.0
			rig.position.y = 0.0
	_easily(dt)
	rig.advance(dt)
	if riding or blown:
		blown = stance.gust != Vector4.ZERO
		stance.blow(rig)
