extends RefCounted
## Bodies of the foes that were made for the plain of ice, the fallen city and the drowned capital.
## They wear the paint of People and move like the figures of the game: hang them in with two lines, see FOES.md.
const DIR := "res://assets/world/foes/"
static var _book := {}

## Everything about the bodies: bones, colours, size. The same shape as assets/foes/foes.bin.
static func book() -> Dictionary:
	if _book.is_empty():
		_book = bytes_to_var(FileAccess.get_file_as_bytes(DIR + "foes.bin")).body
		for k in _book:
			_book[k].dir = DIR
	return _book

static func has(kind: String) -> bool:
	return book().has("f_" + kind)
