extends RefCounted
## Daily tasks and lasting goals. Everything is counted in one tally; a day remembers where the tally stood in the morning.
const Gear = preload("res://scripts/gear.gd")
const DAY := {"win": [3, "ชนะ %d ด่าน", 40000], "parry": [20, "ปัดป้อง %d ครั้ง", 30000], "skill": [30, "ใช้สกิล %d ครั้ง", 30000], "kill": [10, "ล้มศัตรู %d ตัว", 30000], "forge": [3, "ตีบวก %d ครั้ง", 20000]}
const LIFE := {"win": ["ชนะสะสม", [5, 25, 100]], "parry": ["ปัดป้องสะสม", [50, 300, 1000]], "kill": ["ล้มศัตรูสะสม", [20, 200, 1000]], "boss": ["ล้มบอส", [1, 5, 20]], "stage": ["ปลดล็อกถึงด่าน", [6, 16, 31]], "best": ["ตีบวกสูงสุด", [5, 7, 10]], "items": ["มีของสะสม", [15, 28, 41]]}
const PAY := [50000, 250000, 1000000]

static func today(sv: Dictionary) -> void:
	var d := Time.get_date_string_from_system()
	if sv.day.get("d", "") != d:
		sv.day = {"d": d, "base": sv.tally.duplicate(), "got": []}

static func add(sv: Dictionary, k: String, n := 1) -> void:
	today(sv)
	sv.tally[k] = sv.tally.get(k, 0) + n

## [so far, needed, may be claimed, already claimed]
static func day(sv: Dictionary, k: String) -> Array:
	today(sv)
	var n: int = sv.tally.get(k, 0) - sv.day.base.get(k, 0)
	var need: int = DAY[k][0]
	return [mini(n, need), need, n >= need and not k in sv.day.got, k in sv.day.got]

static func life(sv: Dictionary, k: String) -> Array:
	var got: int = sv.prize.get(k, 0)
	var need: int = LIFE[k][1][mini(got, 2)]
	var n: int = {"stage": sv.foe, "items": sv.own.size()}.get(k, sv.tally.get(k, 0))
	return [mini(n, need), need, got < 3 and n >= need, got >= 3]

static func any(sv: Dictionary) -> bool:
	return DAY.keys().any(func(k): return day(sv, k)[2]) or LIFE.keys().any(func(k): return life(sv, k)[2])

## Pays out and returns the gold, 0 when there was nothing to claim.
static func claim(sv: Dictionary, group: String, k: String) -> int:
	if group == "d" and DAY.has(k) and day(sv, k)[2]:
		sv.day.got.append(k)
		return DAY[k][2]
	if group == "l" and LIFE.has(k) and life(sv, k)[2]:
		var g: int = sv.prize.get(k, 0)
		sv.prize[k] = g + 1
		return PAY[g]
	return 0
