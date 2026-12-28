extends RefCounted
## The skill books: where each of them lies, and which one somebody finds. Skills come from here or from a weapon, from nowhere else.
const S = preload("res://scripts/play/skills.gd")
## The lord of a place keeps these; the chests of the place after the next hold them too, now and then.
const HOME := {
	"station": ["bash", "pierce", "fire", "sweep", "charge", "storm", "p_hp", "p_walk", "f_wind"],
	"tale": ["disk", "heal", "knives", "clone", "vanish", "bolt", "rage", "p_gold", "f_moon"],
	"forest": ["quake", "chain", "poison", "tornado", "split", "shout", "execute", "p_regen", "f_quake"],
	"ice": ["rock", "smoke", "ice", "barrier", "slow", "erupt", "pull", "p_cd", "f_soar"],
	"desert": ["wall", "taunt", "rain", "drain", "firewall", "leap", "spin", "p_crit", "f_sky"],
	"sea": ["banner", "thorn", "disc", "mark", "hole", "wave", "stab", "p_res", "f_hundred"],
	"castle": ["judge", "step", "meteor", "ray", "chainbolt", "blood", "p_dash"]}
const SHORT := {"station": "สถานี", "tale": "เทพนิยาย", "forest": "ป่ายักษ์", "ice": "น้ำแข็ง", "desert": "ทะเลทราย", "sea": "ใต้ทะเล", "castle": "ปราสาท"} # what stands on the cover of one that is missing
const FIRST := {"tank": "bash", "swift": "pierce", "mage": "fire", "great": "sweep", "fist": "f_wind"} # for holding the city the first time
const SURE := 4 # the book one is looking for comes at the latest when its lord falls for the fourth time
const LUCK := 0.35 # and earlier with this luck
const FOE := 0.02
const GUARD := 0.40
const CHEST := [0.10, 0.25, 0.50] # wood, silver, gold
const RAID := 0.25
const MAX := 10 # the highest level of a skill
## How many copies the next level takes.
static func need(lv: int) -> int: return (lv + 1) / 2

static func home(id: String) -> String:
	for m in HOME:
		if id in HOME[m]: return m
	return ""
static func chest(id: String) -> String: # where else it may lie
	return S.PATH[(S.PATH.find(home(id)) + 2) % S.PATH.size()]
static func in_chests(m: String) -> Array:
	return HOME[S.PATH[posmod(S.PATH.find(m) - 2, S.PATH.size())]]
static func all() -> Array:
	var o := []
	for m in HOME: o += HOME[m]
	return o

## A book by chance, rather one that is still missing. Never one that has nothing left to give; "" when there is none.
static func pick(pf, from: Array, r: RandomNumberGenerator) -> String:
	var L: Array = from.filter(func(id): return not pf.full(id))
	var new: Array = L.filter(func(id): return not pf.knows(id) and pf.copies(id) == 0)
	if not new.is_empty() and r.randf() < 0.75: L = new
	return L[r.randi() % L.size()] if not L.is_empty() else ""
## What a lord leaves.
static func of_lord(pf, m: String, r: RandomNumberGenerator) -> String:
	var from: Array = HOME.get(m, all())
	if pf.want != "" and pf.want in from and HOME.has(m):
		pf.want_n += 1
		if pf.want_n >= SURE or r.randf() < LUCK: return pf.want
	return pick(pf, from, r)
