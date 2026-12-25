extends "res://tools/sim.gd"
## Balance table: win rate and length for the four classes. args: number of fights, stage list
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 40
	for q in [[1, 1, 1, 0.8, 0], [2, 1, 1, 0.8, 0], [2, 5, 5, 0.8, 1], [2, 12, 12, 0.8, 2]]:
		var line := "foes %d stage %-2d lvl %-2d gear %s " % [q[0], q[1], q[2], ["plain", "rare", "legend"][q[4]]]
		for c in R.ORDER:
			var w := G.start_worn(c); var own := {}
			for sl in ["weapon", "outfit", "shield"]:
				if w[sl] != "": w[sl] = w[sl].trim_suffix("c") + ["c", "r", "l"][q[4]]
			if q[4] == 1: w.ring = ["ring3", ""]; w.neck = "neck3"
			if q[4] == 2: w.ring = ["ring3", "ring8"]; w.neck = "neck4"
			for i in G.worn_list(w): own[i] = q[4]
			var k := {c: {"gear": G.total(w, own)}}
			var win := 0; var t := 0.0
			for i in n:
				var o := play([c], q[0], q[3], 1, q[2], i + 100, k, q[1])
				win += int(o.r == "win"); t += o.t
			line += "| %s %3d%% %3ds " % [c, win * 100 / n, t / n]
		print(line)
	quit()
