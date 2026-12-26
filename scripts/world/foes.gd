extends RefCounted
## Bodies of the foes that were made to fit their worlds, from the walking train to the giant of the glacier.
## They wear the paint of People and move like the figures of the game: hang them in with two lines, see FOES.md.
const DIR := "res://assets/world/foes/"
const OLD := "res://assets/foes/"
## Lords of the castle that keep their figure and only grow, so that none looks small beside the others.
const TALLER := {"b_grave": 1.24, "b_storm": 1.22, "b_raven": 1.22, "b_demon": 1.36}
static var _book := {}

## Everything about the bodies: bones, colours, size. The same shape as assets/foes/foes.bin.
static func book() -> Dictionary:
	if _book.is_empty():
		_book = bytes_to_var(FileAccess.get_file_as_bytes(DIR + "foes.bin")).body
		for k in _book:
			_book[k].dir = DIR
		var old: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(OLD + "foes.bin")).body
		for k in TALLER:
			var h: Dictionary = old["f_" + k]
			h.scale *= TALLER[k]
			h.dir = OLD
			_book["f_" + k] = h
	return _book

static func has(kind: String) -> bool:
	return book().has("f_" + kind)
