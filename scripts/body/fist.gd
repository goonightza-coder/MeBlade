extends RefCounted
## How one fights with bare hands: our own moves, drawn as a few key poses each and turned into clips when the game starts, so that the rest
## of the game plays them like the recorded ones. Hips lead, the chest follows, the hand or the foot comes last, as in a real blow.
## In the space of the figure: -z is where he looks, x to the right. Two figures are shown to a clip: right first, then left.
const Rig = preload("res://scripts/body/rig.gd")
const Stance = preload("res://scripts/body/stance.gd")
const X := Vector3.RIGHT
const UP := Vector3.UP
## hip: place. pelvis, chest, head: [turned to the right, bent forward, to the side].
## feet: [place, toes to the right, toes down, knee], a fourth true = it is in the air and goes on along the shin.
## hands: [place, elbow, thumb], seen from the chest; a fourth true = seen from the figure; a fifth: where the fingers point when the hand is open
const GUARD := {"hip": Vector3(0.0, 0.885, 0.03), "pelvis": [0.52, 0.06, 0.0], "chest": [0.46, 0.16, 0.0], "head": [0.04, 0.10, 0.0],
	"feet": [[Vector3(0.15, 0.095, 0.25), 0.75, 0.22, Vector3(0.45, 0, -1)], [Vector3(-0.10, 0.075, -0.24), 0.12, 0.0, Vector3(-0.12, 0, -1)]],
	"hands": [[Vector3(0.10, 0.41, -0.25), Vector3(0.45, -1, 0.25), Vector3(-0.55, 0.85, 0.1)], [Vector3(-0.20, 0.36, -0.42), Vector3(-0.45, -1, 0.15), Vector3(0.55, 0.85, 0.1)]]}
## name: [loops, [[second, how it is reached (1 even, >1 starts slowly and lands hard, 0 swings in softly), what differs from the guard], ...]]
static var MOVE := {
	"Fist_Idle": [true, [[0.0, 0, {}],
		[0.30, 0, {"hip": Vector3(0.012, 0.866, 0.015), "chest": [0.44, 0.18, 0.012], "hands": [[Vector3(0.105, 0.395, -0.255), Vector3(0.45, -1, 0.25), Vector3(-0.55, 0.85, 0.1)], [Vector3(-0.19, 0.345, -0.435), Vector3(-0.45, -1, 0.15), Vector3(0.55, 0.85, 0.1)]]}],
		[0.62, 0, {"hip": Vector3(-0.006, 0.892, 0.035)}],
		[0.95, 0, {"hip": Vector3(-0.014, 0.868, 0.03), "chest": [0.49, 0.18, -0.012], "hands": [[Vector3(0.095, 0.40, -0.245), Vector3(0.45, -1, 0.25), Vector3(-0.55, 0.85, 0.1)], [Vector3(-0.205, 0.35, -0.41), Vector3(-0.45, -1, 0.15), Vector3(0.55, 0.85, 0.1)]]}],
		[1.27, 0, {}]]],
	"Fist_Jab": [false, [[0.0, 0, {}],
		[0.16, 0, {"hip": Vector3(0.02, 0.870, 0.07), "chest": [0.30, 0.16, 0.0], "l": [Vector3(-0.17, 0.35, -0.30), Vector3(-0.45, -1, 0.3), Vector3(0.55, 0.85, 0.1)]}],
		[0.34, 1.8, {"hip": Vector3(-0.015, 0.862, -0.10), "pelvis": [0.66, 0.10, 0.0], "chest": [0.86, 0.17, -0.03], "head": [0.06, 0.12, 0.05],
			"l": [Vector3(-0.02, 1.42, -0.95), Vector3(-0.8, -0.75, 0.1), Vector3(1, 0.12, 0), true], "fl": [Vector3(-0.10, 0.075, -0.36), 0.08, 0.0, Vector3(-0.12, 0, -1)]}],
		[0.42, 1, {"hip": Vector3(-0.012, 0.864, -0.09), "pelvis": [0.65, 0.10, 0.0], "chest": [0.83, 0.17, -0.03], "head": [0.06, 0.12, 0.05],
			"l": [Vector3(-0.02, 1.41, -0.90), Vector3(-0.8, -0.75, 0.1), Vector3(1, 0.12, 0), true], "fl": [Vector3(-0.10, 0.075, -0.36), 0.08, 0.0, Vector3(-0.12, 0, -1)]}],
		[0.78, 0, {}]]],
	"Fist_Cross": [false, [[0.0, 0, {}],
		[0.18, 0, {"hip": Vector3(0.035, 0.862, 0.07), "pelvis": [0.66, 0.05, 0.02], "chest": [0.80, 0.12, 0.03], "r": [Vector3(0.17, 0.38, -0.16), Vector3(0.7, -1, 0.5), Vector3(-0.6, 0.8, 0.1)]}],
		[0.40, 1.9, {"hip": Vector3(-0.03, 0.868, -0.13), "pelvis": [-0.42, 0.10, -0.03], "chest": [-0.72, 0.22, -0.05], "head": [0.0, 0.14, -0.05],
			"r": [Vector3(-0.03, 1.43, -1.02), Vector3(0.85, -0.7, 0.1), Vector3(-1, 0.12, 0), true], "l": [Vector3(-0.09, 0.40, -0.22), Vector3(-0.5, -1, 0.2), Vector3(0.55, 0.85, 0.1)],
			"fr": [Vector3(0.12, 0.145, 0.24), -0.10, 0.62, Vector3(0.10, 0, -1)]}],
		[0.49, 1, {"hip": Vector3(-0.03, 0.870, -0.12), "pelvis": [-0.40, 0.10, -0.03], "chest": [-0.66, 0.22, -0.05], "head": [0.0, 0.14, -0.05],
			"r": [Vector3(-0.03, 1.42, -0.97), Vector3(0.85, -0.7, 0.1), Vector3(-1, 0.12, 0), true], "l": [Vector3(-0.09, 0.40, -0.22), Vector3(-0.5, -1, 0.2), Vector3(0.55, 0.85, 0.1)],
			"fr": [Vector3(0.12, 0.140, 0.24), -0.08, 0.58, Vector3(0.10, 0, -1)]}],
		[0.90, 0, {}]]],
	"Fist_Elbow": [false, [[0.0, 0, {}],
		[0.18, 0, {"hip": Vector3(-0.05, 0.850, 0.0), "pelvis": [-0.10, 0.10, -0.04], "chest": [-0.42, 0.20, -0.06], "l": [Vector3(-0.19, 0.36, -0.20), Vector3(-1, -0.35, 0.3), Vector3(0.7, 0.6, 0)]}],
		[0.40, 1.8, {"hip": Vector3(0.0, 0.875, -0.14), "pelvis": [0.72, 0.06, 0.03], "chest": [1.05, 0.12, 0.06], "head": [0.10, 0.10, 0.03],
			"l": [Vector3(0.02, 0.36, -0.20), Vector3(-1.0, 0.45, -0.55), Vector3(0.1, 0.35, 1.0)], "fl": [Vector3(-0.09, 0.075, -0.34), 0.45, 0.0, Vector3(0.05, 0, -1)]}],
		[0.50, 1, {"hip": Vector3(0.0, 0.875, -0.13), "pelvis": [0.76, 0.06, 0.03], "chest": [1.12, 0.12, 0.06], "head": [0.10, 0.10, 0.03],
			"l": [Vector3(0.03, 0.36, -0.20), Vector3(-1.0, 0.40, -0.50), Vector3(0.1, 0.35, 1.0)], "fl": [Vector3(-0.09, 0.075, -0.34), 0.45, 0.0, Vector3(0.05, 0, -1)]}],
		[0.92, 0, {}]]],
	"Fist_Knee": [false, [[0.0, 0, {}],
		[0.18, 0, {"hip": Vector3(-0.03, 0.855, -0.04), "chest": [0.20, 0.24, 0.0], "r": [Vector3(0.12, 1.42, -0.52), Vector3(0.8, -1, 0), Vector3(-0.4, 0.6, 0.5), true], "l": [Vector3(-0.12, 1.42, -0.54), Vector3(-0.8, -1, 0), Vector3(0.4, 0.6, 0.5), true]}],
		[0.40, 1.7, {"hip": Vector3(-0.06, 0.955, -0.22), "pelvis": [-0.22, -0.24, -0.05], "chest": [-0.12, -0.02, -0.03], "head": [0.0, 0.16, 0.0],
			"r": [Vector3(0.17, 1.08, -0.50), Vector3(0.9, -0.5, 0.5), Vector3(-0.2, 0.9, 0.3), true], "l": [Vector3(-0.20, 1.10, -0.52), Vector3(-0.9, -0.5, 0.5), Vector3(0.2, 0.9, 0.3), true],
			"fr": [Vector3(0.02, 0.665, -0.42), 0.0, 0.75, Vector3(0.0, 1.0, -0.55), true], "fl": [Vector3(-0.10, 0.125, -0.24), 0.30, 0.42, Vector3(-0.05, 0, -1)]}],
		[0.52, 1, {"hip": Vector3(-0.06, 0.945, -0.21), "pelvis": [-0.20, -0.20, -0.05], "chest": [-0.10, 0.0, -0.03], "head": [0.0, 0.16, 0.0],
			"r": [Vector3(0.17, 1.10, -0.48), Vector3(0.9, -0.5, 0.5), Vector3(-0.2, 0.9, 0.3), true], "l": [Vector3(-0.20, 1.12, -0.50), Vector3(-0.9, -0.5, 0.5), Vector3(0.2, 0.9, 0.3), true],
			"fr": [Vector3(0.03, 0.62, -0.40), 0.0, 0.75, Vector3(0.0, 1.0, -0.6), true], "fl": [Vector3(-0.10, 0.110, -0.24), 0.30, 0.32, Vector3(-0.05, 0, -1)]}],
		[0.72, 0, {"hip": Vector3(-0.03, 0.90, -0.06), "pelvis": [0.15, 0.0, 0.0], "chest": [0.2, 0.12, 0.0], "fr": [Vector3(0.13, 0.26, 0.06), 0.4, 0.5, Vector3(0.25, 0.1, -1), true]}],
		[1.0, 0, {}]]],
	"Fist_Kick": [false, [[0.0, 0, {}],
		[0.20, 0, {"hip": Vector3(-0.07, 0.880, -0.08), "pelvis": [0.30, 0.08, -0.04], "chest": [0.42, 0.18, 0.0], "fl": [Vector3(-0.10, 0.075, -0.24), -0.45, 0.0, Vector3(-0.35, 0, -1)], "fr": [Vector3(0.19, 0.12, 0.16), 0.5, 0.5, Vector3(0.4, 0, -1)]}],
		[0.34, 1.2, {"hip": Vector3(-0.09, 0.925, -0.10), "pelvis": [-0.45, 0.0, -0.22], "chest": [-0.12, 0.05, -0.26], "head": [0.05, 0.08, -0.08], "fl": [Vector3(-0.10, 0.095, -0.24), -1.0, 0.18, Vector3(-0.8, 0, -0.7)],
			"fr": [Vector3(0.46, 0.68, 0.10), 0.0, 0.9, Vector3(0.75, 0.8, -0.8), true], "r": [Vector3(0.22, 0.30, -0.18), Vector3(0.6, -1, 0.3), Vector3(-0.5, 0.8, 0)], "l": [Vector3(-0.12, 0.42, -0.28), Vector3(-0.5, -1, 0.1), Vector3(0.5, 0.85, 0)]}],
		[0.50, 1.6, {"hip": Vector3(-0.11, 0.945, -0.14), "pelvis": [-1.30, -0.05, -0.42], "chest": [-0.80, -0.04, -0.66], "head": [-0.08, 0.05, -0.22], "fl": [Vector3(-0.10, 0.120, -0.24), -1.75, 0.38, Vector3(-1, 0, 0.1)],
			"fr": [Vector3(0.02, 1.34, -1.08), 0.0, 1.0, Vector3(0.6, 0.9, 0.2), true], "r": [Vector3(0.40, 0.10, 0.12), Vector3(0.6, -0.4, 0.8), Vector3(-0.2, 0.9, -0.3)], "l": [Vector3(-0.10, 0.44, -0.24), Vector3(-0.6, -1, 0.1), Vector3(0.5, 0.85, 0)]}],
		[0.60, 1, {"hip": Vector3(-0.11, 0.940, -0.13), "pelvis": [-1.48, -0.04, -0.40], "chest": [-0.96, 0.0, -0.60], "head": [-0.14, 0.06, -0.20], "fl": [Vector3(-0.10, 0.115, -0.24), -1.85, 0.34, Vector3(-1, 0, 0.1)],
			"fr": [Vector3(-0.30, 1.24, -1.00), 0.0, 1.0, Vector3(0.6, 0.9, 0.0), true], "r": [Vector3(0.38, 0.12, 0.10), Vector3(0.6, -0.4, 0.8), Vector3(-0.2, 0.9, -0.3)], "l": [Vector3(-0.10, 0.44, -0.24), Vector3(-0.6, -1, 0.1), Vector3(0.5, 0.85, 0)]}],
		[0.80, 0, {"hip": Vector3(-0.08, 0.915, -0.08), "pelvis": [-0.55, 0.04, -0.12], "chest": [-0.25, 0.10, -0.14], "fl": [Vector3(-0.10, 0.09, -0.24), -0.9, 0.12, Vector3(-0.6, 0, -0.8)], "fr": [Vector3(0.24, 0.48, -0.16), 0.0, 0.8, Vector3(0.4, 0.7, -0.9), true]}],
		[1.16, 0, {}]]],
	"Fist_Palm": [false, [[0.0, 0, {}],
		[0.26, 0, {"hip": Vector3(0.03, 0.780, 0.12), "pelvis": [0.75, 0.05, 0.0], "chest": [0.80, 0.10, 0.02], "head": [0.05, 0.05, 0.0],
			"r": [Vector3(0.24, 0.12, -0.10), Vector3(0.5, -0.4, 1), Vector3(-0.4, 0.2, -0.9), false, Vector3(0.2, 0.9, -0.3)], "l": [Vector3(0.02, 0.10, -0.24), Vector3(-1, -0.5, 0.2), Vector3(0.9, 0.0, -0.3), false, Vector3(0.6, 0.6, 0.4)]}],
		[0.50, 2.0, {"hip": Vector3(-0.02, 0.770, -0.22), "pelvis": [-0.05, 0.10, 0.0], "chest": [-0.08, 0.20, 0.0], "head": [0.0, 0.05, 0.0],
			"r": [Vector3(0.10, 1.24, -1.02), Vector3(0.8, -0.8, 0.1), Vector3(-1, 0.25, 0), true, Vector3(0.25, 1, 0.15)], "l": [Vector3(-0.10, 1.12, -1.00), Vector3(-0.8, -0.8, 0.1), Vector3(1, 0.25, 0), true, Vector3(-0.25, 1, 0.15)],
			"fl": [Vector3(-0.12, 0.075, -0.50), 0.02, 0.0, Vector3(-0.12, 0, -1)], "fr": [Vector3(0.15, 0.105, 0.28), 0.45, 0.30, Vector3(0.3, 0, -1)]}],
		[0.78, 1, {"hip": Vector3(-0.02, 0.774, -0.20), "pelvis": [-0.04, 0.10, 0.0], "chest": [-0.06, 0.18, 0.0], "head": [0.0, 0.05, 0.0],
			"r": [Vector3(0.10, 1.23, -0.97), Vector3(0.8, -0.8, 0.1), Vector3(-1, 0.25, 0), true, Vector3(0.25, 1, 0.15)], "l": [Vector3(-0.10, 1.11, -0.95), Vector3(-0.8, -0.8, 0.1), Vector3(1, 0.25, 0), true, Vector3(-0.25, 1, 0.15)],
			"fl": [Vector3(-0.12, 0.075, -0.50), 0.02, 0.0, Vector3(-0.12, 0, -1)], "fr": [Vector3(0.15, 0.105, 0.28), 0.45, 0.30, Vector3(0.3, 0, -1)]}],
		[1.24, 0, {}]]],
	"Fist_Rise": [false, [[0.0, 0, {}],
		[0.24, 0, {"hip": Vector3(0.05, 0.700, 0.02), "pelvis": [0.75, 0.16, 0.05], "chest": [0.85, 0.36, 0.08], "head": [0.0, -0.05, 0.0], "r": [Vector3(0.26, 0.02, -0.14), Vector3(0.4, -0.3, 1), Vector3(0.9, 0.2, -0.2)]}],
		[0.46, 1.8, {"hip": Vector3(-0.02, 0.965, -0.14), "pelvis": [-0.30, -0.04, 0.0], "chest": [-0.55, 0.02, -0.06], "head": [0.0, -0.18, 0.0],
			"r": [Vector3(0.02, 1.82, -0.52), Vector3(0.35, -1, -0.9), Vector3(1, 0, 0.1), true], "l": [Vector3(-0.16, 0.28, -0.14), Vector3(-0.5, -0.7, 0.8), Vector3(0.4, 0.9, 0)],
			"fr": [Vector3(0.13, 0.170, 0.16), 0.0, 0.85, Vector3(0.1, 0, -1)], "fl": [Vector3(-0.10, 0.130, -0.24), 0.0, 0.42, Vector3(-0.1, 0, -1)]}],
		[0.62, 1, {"hip": Vector3(-0.02, 0.955, -0.13), "pelvis": [-0.28, -0.03, 0.0], "chest": [-0.52, 0.02, -0.06], "head": [0.0, -0.16, 0.0],
			"r": [Vector3(0.02, 1.80, -0.50), Vector3(0.35, -1, -0.9), Vector3(1, 0, 0.1), true], "l": [Vector3(-0.16, 0.28, -0.14), Vector3(-0.5, -0.7, 0.8), Vector3(0.4, 0.9, 0)],
			"fr": [Vector3(0.13, 0.160, 0.16), 0.0, 0.8, Vector3(0.1, 0, -1)], "fl": [Vector3(-0.10, 0.120, -0.24), 0.0, 0.36, Vector3(-0.1, 0, -1)]}],
		[1.05, 0, {}]]],
	"Fist_Stomp": [false, [[0.0, 0, {}],
		[0.30, 0, {"hip": Vector3(-0.07, 0.960, -0.06), "pelvis": [0.10, -0.10, -0.06], "chest": [0.10, 0.02, -0.05], "head": [0.0, 0.18, 0.0], "fr": [Vector3(0.10, 0.62, -0.30), 0.0, 0.05, Vector3(0.1, 1, -0.7)],
			"r": [Vector3(0.40, 1.52, -0.22), Vector3(1, -0.6, 0.2), Vector3(-0.3, 0.9, 0.3), true], "l": [Vector3(-0.42, 1.50, -0.24), Vector3(-1, -0.6, 0.2), Vector3(0.3, 0.9, 0.3), true]}],
		[0.48, 2.2, {"hip": Vector3(0.02, 0.700, -0.20), "pelvis": [-0.05, 0.16, 0.0], "chest": [-0.08, 0.36, 0.0], "head": [0.0, 0.16, 0.0], "fr": [Vector3(0.16, 0.075, -0.52), 0.15, 0.0, Vector3(0.25, 0, -1)], "fl": [Vector3(-0.16, 0.120, 0.18), -0.35, 0.38, Vector3(-0.35, 0, -1)],
			"r": [Vector3(0.36, 0.74, -0.40), Vector3(0.7, 0.1, 1), Vector3(-0.5, 0.2, -1), true], "l": [Vector3(-0.36, 0.74, -0.34), Vector3(-0.7, 0.1, 1), Vector3(0.5, 0.2, -1), true]}],
		[0.74, 1, {"hip": Vector3(0.02, 0.712, -0.20), "pelvis": [-0.05, 0.14, 0.0], "chest": [-0.07, 0.32, 0.0], "head": [0.0, 0.14, 0.0], "fr": [Vector3(0.16, 0.075, -0.52), 0.15, 0.0, Vector3(0.25, 0, -1)], "fl": [Vector3(-0.16, 0.120, 0.18), -0.35, 0.38, Vector3(-0.35, 0, -1)],
			"r": [Vector3(0.37, 0.76, -0.39), Vector3(0.7, 0.1, 1), Vector3(-0.5, 0.2, -1), true], "l": [Vector3(-0.37, 0.76, -0.33), Vector3(-0.7, 0.1, 1), Vector3(0.5, 0.2, -1), true]}],
		[1.20, 0, {}]]],
	"Fist_Block": [true, [[0.0, 0, {"hip": Vector3(0.0, 0.850, 0.04), "chest": [0.20, 0.24, 0.0], "head": [0.02, 0.20, 0.0], "r": [Vector3(0.09, 0.47, -0.27), Vector3(0.6, -1, -0.1), Vector3(-0.9, 0.3, 0.3)], "l": [Vector3(-0.08, 0.45, -0.31), Vector3(-0.6, -1, -0.1), Vector3(0.9, 0.3, 0.3)]}],
		[0.8, 0, {"hip": Vector3(0.0, 0.842, 0.04), "chest": [0.20, 0.25, 0.0], "head": [0.02, 0.20, 0.0], "r": [Vector3(0.09, 0.465, -0.27), Vector3(0.6, -1, -0.1), Vector3(-0.9, 0.3, 0.3)], "l": [Vector3(-0.08, 0.445, -0.31), Vector3(-0.6, -1, -0.1), Vector3(0.9, 0.3, 0.3)]}],
		[1.6, 0, {"hip": Vector3(0.0, 0.850, 0.04), "chest": [0.20, 0.24, 0.0], "head": [0.02, 0.20, 0.0], "r": [Vector3(0.09, 0.47, -0.27), Vector3(0.6, -1, -0.1), Vector3(-0.9, 0.3, 0.3)], "l": [Vector3(-0.08, 0.45, -0.31), Vector3(-0.6, -1, -0.1), Vector3(0.9, 0.3, 0.3)]}]]]}
static var KNUCKLES := 0.12 # the hands are made to hold a handle: turned back so far the knuckles are in front
const LEAD := {"pelvis": 0.035, "feet": 0.045, "chest": 0.018} # seconds that a part is ahead of the hand

static func _whole(d: Dictionary) -> Dictionary: # a key with everything the guard adds; hands as places in the figure
	var o := GUARD.duplicate(true)
	for k in d:
		match k:
			"r": o.hands[0] = d[k]
			"l": o.hands[1] = d[k]
			"fr": o.feet[0] = d[k]
			"fl": o.feet[1] = d[k]
			_: o[k] = d[k]
	return o

## All numbers of a pose in one row, so that it can be blended.
static func _row(d: Dictionary) -> Dictionary:
	var P := _whole(d)
	var body := _body(P.hip, P.pelvis, P.chest)
	var o := {"hip": P.hip, "pelvis": P.pelvis, "chest": P.chest, "head": P.head}
	for k in 2:
		var f: Array = P.feet[k]
		o["f%d" % k] = [f[0], Vector3(f[1], f[2], 1.0 if f.size() > 4 else 0.0), (f[3] as Vector3).normalized()]
		var h: Array = P.hands[k]
		var fixed: bool = h.size() > 3 and h[3]
		var open: Vector3 = h[4] if h.size() > 4 else Vector3.ZERO
		if fixed: o["h%d" % k] = [body.affine_inverse() * (h[0] as Vector3), body.basis.inverse() * (h[1] as Vector3).normalized(), body.basis.inverse() * (h[2] as Vector3).normalized(), body.basis.inverse() * open]
		else: o["h%d" % k] = [h[0], (h[1] as Vector3).normalized(), (h[2] as Vector3).normalized(), open]
	return o
static func _body(hip: Vector3, p: Array, c: Array) -> Transform3D:
	var pb := Stance.turned(p[0], p[1], p[2])
	var cb := Stance.turned(c[0], c[1], c[2])
	return Transform3D(cb, hip + pb.slerp(cb, 0.4) * Vector3(0, 0.15, 0))

static func _at(keys: Array, rows: Array, t: float, what: String): # one part of the pose at a time
	var n := 0
	while n < keys.size() - 2 and t >= keys[n + 1][0]: n += 1
	var u := clampf((t - keys[n][0]) / (keys[n + 1][0] - keys[n][0]), 0.0, 1.0)
	var e: float = keys[n + 1][1]
	u = u * u * (3.0 - 2.0 * u) if e == 0 else pow(u, e)
	var a = rows[n][what]
	var b = rows[n + 1][what]
	if a is Vector3: return a.lerp(b, u)
	var o := []
	for i in a.size(): o.append(a[i].lerp(b[i], u) if a[i] is Vector3 else lerpf(a[i], b[i], u))
	return o

static func pose(keys: Array, rows: Array, t: float, order: Array) -> Dictionary:
	var T: float = keys[-1][0]
	var go := func(k: String) -> float: return clampf(t + LEAD.get(k, 0.0) * sin(clampf(t / T, 0.0, 1.0) * PI), 0.0, T)
	var hip: Vector3 = _at(keys, rows, go.call("pelvis"), "hip")
	var p: Array = _at(keys, rows, go.call("pelvis"), "pelvis")
	var c: Array = _at(keys, rows, go.call("chest"), "chest")
	var h: Array = _at(keys, rows, t, "head")
	var B := {"pelvis": Stance.turned(p[0], p[1], p[2]), "chest": Stance.turned(c[0], c[1], c[2]), "head": Stance.turned(h[0], h[1], h[2])}
	var root := Transform3D(B.pelvis, hip)
	var body := _body(hip, p, c)
	var v := [hip]
	for k in 2:
		var N: Array = Rig.LIMB[k]
		var sg := 1.0 if k == 0 else -1.0
		var a: Array = _at(keys, rows, t, "h%d" % k)
		var reach: float = clampf((-(a[0] as Vector3).z - 0.42) * 0.5, 0.0, 0.09) # the shoulder goes along with a long blow
		var sh := Vector3(0.195 * sg, -0.065, 0.045 - reach)
		v.append(sh)
		var s := body * (Vector3(0, 0.40, -0.07) + sh)
		var at: Vector3 = body * (a[0] as Vector3)
		var thumb: Vector3 = (body.basis * (a[2] as Vector3)).normalized()
		var L := Stance._on(at, body.basis * (a[1] as Vector3), s, 0.27, sg)
		var fore: Vector3 = -(L[1] as Basis).y
		if (a[3] as Vector3).length() > 0.05: fore = fore.lerp(body.basis * (a[3] as Vector3), clampf((a[3] as Vector3).length(), 0.0, 1.0)).normalized()
		B[N[0]] = L[0]
		B[N[1]] = L[1]
		var hb := Rig._grip((thumb - fore * thumb.dot(fore)).normalized(), fore, k)
		B[N[2]] = hb.rotated(hb.y, -sg * KNUCKLES * (1.0 - clampf((a[3] as Vector3).length(), 0.0, 1.0)))
		var f: Array = _at(keys, rows, go.call("feet"), "f%d" % k)
		var hj := root * Vector3(0.105 * sg, -0.05, 0)
		var knee: Vector3 = f[2]
		var q := Rig.ik(hj, f[0], 0.44, 0.44, knee)
		B[N[3]] = Rig.along(Vector3.ZERO, hj - q[0], knee + Vector3(0, 0.001, 0)).basis
		B[N[4]] = Rig.along(Vector3.ZERO, q[0] - q[1], knee).basis
		var flat := Stance.turned(f[1].x, f[1].y)
		var free: Basis = B[N[4]] * Basis(Vector3.RIGHT, -f[1].y)
		B[N[5]] = Basis(flat.get_rotation_quaternion().slerp(free.orthonormalized().get_rotation_quaternion(), f[1].z))
	return {"v": v, "q": order.map(func(n): return (B[n] as Basis).orthonormalized().get_rotation_quaternion())}

## Adds the moves to the clips.
static func bake(C) -> void:
	var more := PackedFloat32Array()
	var at: int = C.data.size()
	for n in MOVE:
		var keys: Array = MOVE[n][1]
		var rows := keys.map(func(k): return _row(k[2]))
		var frames := roundi(keys[-1][0] * C.fps) + 1
		C.info[n] = [at, frames]
		at += frames * C.stride
		for i in frames:
			var o := pose(keys, rows, minf(i / C.fps, keys[-1][0]), C.order)
			for x in o.v: more.append_array(PackedFloat32Array([x.x, x.y, x.z]))
			for x in o.q: more.append_array(PackedFloat32Array([x.x, x.y, x.z, x.w]))
	C.data.append_array(more)
