extends Node
## A save code from version 0.5 must open in the new game: four classes become four people.
func _ready() -> void:
	var G = load("res://scripts/gear.gd")
	var g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_old.cfg"
	add_child(g)
	await get_tree().process_frame
	var old := {"lvl": 14, "xp": 30, "foe": 9, "gen": 2, "wins": 8, "diff": 1, "cls": "mage", "mates": ["tank", "swift"], "crowd": 3, "gold": 1234, "stage": 9, "own": G.start(), "fresh": [],
		"worn": {"tank": {"weapon": "tank_w_l", "outfit": "tank_o_r", "shield": "tank_s_c", "ring": ["ring1", ""], "neck": "neck2"}, "swift": {"weapon": "swift_w_c", "outfit": "swift_o_c", "shield": "", "ring": ["", ""], "neck": ""}, "mage": {"weapon": "mage_w_c", "outfit": "mage_o_c", "shield": "", "ring": ["", ""], "neck": ""}, "great": {"weapon": "great_w_c", "outfit": "great_o_c", "shield": "", "ring": ["", ""], "neck": ""}},
		"kit": {"tank": ["bash", "wall", "disk", "heal"], "swift": ["pierce", "storm", "knives", "clone"], "mage": ["fire", "bolt", "ice", "heal"], "great": ["sweep", "split", "leap", "wave"]}}
	old.own.merge({"tank_w_l": 6, "tank_o_r": 2, "ring1": 1, "neck2": 0})
	var b := var_to_bytes(old); var z := b.compress(FileAccess.COMPRESSION_DEFLATE)
	var code := "MEBLADE1-%d-%s-%s" % [b.size(), Marshalls.raw_to_base64(z), str(b.size() * 31 + hash(z)).md5_text().left(6)]
	print("old code opens: ", g.take_code(code))
	var H: Array = g.sv.heroes
	print("four people: ", H.size() == 4 and H[0].lvl == 14 and H[0].pts == 39 and g.sv.lead == 2)
	print("things kept: ", H[0].worn.weapon == "tank_w_l" and g.sv.own.tank_w_l == 6 and H[0].worn.ring[0] == "ring1" and H[0].worn.neck == "neck2" and g.sv.gold == 1234 and g.sv.foe == 9)
	print("skills kept: ", H[0].kit == ["bash", "wall", "disk", "heal"] and g.sv.book.has("wall") and H[1].kit[3] == "clone")
	var c: String = g.code(); H[0].name = "X"; print("new code opens: ", g.take_code(c) and g.sv.heroes[0].name != "X")
	g.hud.page = ""; g.press("play"); g.press("go"); await get_tree().process_frame; print("and it plays: ", g.fight != null and g.fight.heroes.size() >= 1)
	get_tree().quit()
