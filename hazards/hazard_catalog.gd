# hazard_catalog.gd — the list of every hazard type, looked up by symbol.
#
# WHY AN EXPLICIT LIST OF PATHS
#   It would be tempting to scan hazards/defs/ for .tres files, but in an
#   exported build Godot converts and renames resources, so directory scans
#   behave differently on the web than in the editor. A short explicit
#   list is boring and reliable.
#
# KEY IDEA
#   `static var` holds one shared value for the whole class (not one per
#   object), so the definitions are loaded once and reused.

class_name HazardCatalog
extends RefCounted

const DEFINITION_PATHS := [
	"res://hazards/defs/floor_mine.tres",
]

static var _by_symbol := {}


## Dictionary: layout symbol (String) -> HazardDefinition.
static func by_symbol() -> Dictionary:
	if _by_symbol.is_empty():
		for path in DEFINITION_PATHS:
			var definition: HazardDefinition = load(path)
			_by_symbol[definition.symbol] = definition
	return _by_symbol
