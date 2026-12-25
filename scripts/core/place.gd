extends Node3D
## The one door between the game and the scenes of chat B. Uses the real world (the class named World, see WORLD.md)
## as soon as it is in the project, and the flat test ground until then. Nothing else may load the world by itself.
signal arrived(at: Transform3D)
const FLAT := "res://scripts/flat/flat.gd"

var world: Node3D
var flat := false # true while the test ground stands in

func _ready() -> void:
	var path := FLAT
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == "World":
			path = c.path
	flat = path == FLAT
	world = load(path).new()
	add_child(world)
	world.map_ready.connect(_there)

func go(map: String) -> void:
	world.load_map(map)

func name_of(map: String) -> String:
	return world.get_script().get_script_constant_map().get("NAMES", {}).get(map, map)

func _there(_a = null) -> void:
	arrived.emit(as_place(world.arrival()))

## A place may come as a point or as a point with a direction.
static func as_place(v) -> Transform3D:
	return v if v is Transform3D else Transform3D(Basis(), v)
