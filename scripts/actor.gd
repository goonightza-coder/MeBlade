extends RefCounted
## Chooses which clip a figure plays: an action while it lasts, otherwise standing, walking or running.
const Rig = preload("res://scripts/rig.gd")
const R = preload("res://scripts/roster.gd")
const ARM_L := {"ua_l": 1.0, "fa_l": 1.0, "hd_l": 1.0, "chest": 0.4}
const CAST := {"ua_l": 1.0, "fa_l": 1.0, "hd_l": 1.0, "chest": 0.55, "head": 0.3}
const REST := {"tank": "Idle_Shield_Loop", "swift": "Sword_Idle", "mage": "Idle_Loop", "great": "Sword_Idle", "guard": "Sword_Idle", "frost": "Sword_Idle", "stalker": "Sword_Idle", "brute": "Idle_Shield_Loop", "witch": "Idle_Loop", "king": "Sword_Idle", "queen": "Sword_Idle"}
## the same clips as seen by the one who swings: x is mirrored
const CUTS := ["rise", "rtl", "ltr", "cross", "down"]
var rig: Rig
var rest := "" # what it does when nothing else goes on
var kind := ""
var lock := 0.0
var soft := 0.0 # when this much of the action is left, walking may cancel it
var next := [] # [clip, speed, seconds] after the current one
var last_cut := ""
var over_t := 0.0
var guard := false
var spin := 0.0
var spin_v := 0.0
var hop_t := -1.0
var hop_d := 0.5
var dead := false

func _init(r: Rig, k: String) -> void:
	rig = r
	kind = k
	rest = REST[k]
	reset()

func reset() -> void:
	rig._now = {}
	rig.clip = ""
	rig.heading = 0.0
	rig.up_w = 0.0
	rig.up_goal = 0.0
	rig.staff = 1.0 if kind in ["mage", "witch"] else 0.0
	rig.position.y = 0.0
	lock = 0.0
	next = []
	guard = false
	dead = false
	spin = 0.0
	spin_v = 0.0
	hop_t = -1.0
	rig.carry(Figs.WALK.get(kind, []), true)
	rig.play_clip(rest, true)
	rig.ct = randf() * 2.0

func act(clip: String, secs: float, speed := 1.0, start := 0.0, flow := 15.0, cancel := 0.0) -> void:
	rig.play_clip(clip, false, speed, start, flow)
	_lock(secs, cancel)

func _lock(secs: float, cancel: float) -> void:
	lock = secs
	soft = cancel
	next = []

func cut(name: String, T: float, tail := 0.34, flow := 16.0) -> void:
	var a: Dictionary = R.ATK[name]
	rig.cut_clip(a, T, flow, 1.0)
	_lock(T + tail, tail - 0.04)
	last_cut = name
	if a.clip == "Sword_Regular_A" or a.clip == "Sword_Regular_B":
		next = [a.clip + "_Rec", 1.25, 0.45]

## A swipe: takes the clip whose blade runs closest to it, but not the same one twice.
func swipe(v: Vector2, T: float, tail: float) -> void:
	var best := "rtl"
	var bs := -9.0
	for n in CUTS:
		var d: Vector2 = R.ATK[n].dir
		var s := v.dot(Vector2(-d.x, d.y)) - (0.45 if n == last_cut else 0.0)
		if s > bs:
			bs = s
			best = n
	cut(best, T, tail, 19.0)

func cast(secs := 0.42, speed := 1.25) -> void:
	rig.overlay("Spell_Simple_Shoot", CAST, true, false, speed)
	rig.up_w = maxf(rig.up_w, 0.5)
	over_t = secs

func shield(on: bool) -> void:
	guard = on
	rig.overlay("Idle_Shield_Loop", ARM_L, on)

const Figs = preload("res://scripts/figs.gd")
## Counter stance, gathering magic, or the great blade drawn back over the shoulder.
func brace(on: bool) -> void:
	guard = on
	rig.carry(Figs.BRACE.get(kind, []) if on else Figs.WALK.get(kind, []))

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

func tick(dt: float, v: Vector2, yaw: float) -> void:
	lock -= dt
	if over_t > 0.0:
		over_t -= dt
		if over_t <= 0.0 and not guard:
			rig.overlay("", {}, false)
	if not dead:
		if lock <= 0.0 and not next.is_empty() and v.length() < 0.6:
			var n: Array = next
			act(n[0], n[2], n[1], 0.0, 14.0, n[2])
		elif lock <= 0.0 or (lock < soft and v.length() > 1.2):
			lock = 0.0
			next = []
			rig.loco(v, rest, dt)
		else:
			rig.heading = lerpf(rig.heading, 0.0, 1.0 - exp(-dt * 14.0))
	if spin > 0.0:
		spin = maxf(0.0, spin - spin_v * dt)
	rig.rotation.y = yaw + spin
	if hop_t >= 0.0:
		hop_t += dt
		var u := clampf(hop_t / hop_d, 0.0, 1.0)
		rig.position.y = sin(u * PI) * 1.5
		if u >= 1.0:
			hop_t = -1.0
			rig.position.y = 0.0
	rig.advance(dt)
