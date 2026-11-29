# grid_level.gd — the logical grid of one level.
#
# WHAT THIS DOES
#   Parses a LevelData layout into a grid the game can query: its size,
#   which cells block movement, where the start and exit are. It also
#   converts between cell coordinates and world (pixel) positions.
#
# HOW IT FITS
#   * Game logic is cell-based (CLAUDE.md rule 1), so almost every system
#     talks in cells (Vector2i). Only rendering uses world positions, and
#     cell_to_world()/world_to_cell() are the single bridge between them.
#   * Pathfinder builds its AStarGrid2D from a GridLevel.
#   * The level validator (Milestone 4) will also consume GridLevel.
#
# KEY IDEAS
#   * `extends RefCounted`: a plain object, not a node. It isn't drawn and
#     isn't in the scene tree; it's freed automatically when unused.
#   * Vector2i is an integer 2D vector, ideal for cell coordinates.
#   * Anything outside the grid counts as blocked, so layouts don't need
#     border walls.
#   * Hazards (e.g. "m" = floor mine) are looked up in HazardCatalog. A
#     hazard cell is still walkable floor (CLAUDE.md rule 3). Only the
#     detection and game-rule code may read `hazards`: the pathfinder must
#     never see it (rule 2).

class_name GridLevel
extends RefCounted

## World units per cell. The camera decides how big that looks on screen.
const CELL_SIZE := 64.0

var size := Vector2i.ZERO
var start := Vector2i(-1, -1)
var exit := Vector2i(-1, -1)
## Problems found while parsing. Empty means the layout is well-formed.
var errors := PackedStringArray()
## Hidden truth: cell -> HazardDefinition. NOT player knowledge.
var hazards := {}

# Set of blocked cells. A Dictionary used as a set: key = cell, value = true.
var _blocked := {}


static func from_data(data: LevelData) -> GridLevel:
	return from_rows(data.layout)


## `catalog` maps layout symbols to HazardDefinitions; defaults to all known hazards.
static func from_rows(rows: PackedStringArray, catalog: Dictionary = {}) -> GridLevel:
	if catalog.is_empty():
		catalog = HazardCatalog.by_symbol()
	var level := GridLevel.new()
	if rows.is_empty():
		level.errors.append("layout is empty")
		return level
	level.size = Vector2i(rows[0].length(), rows.size())
	var starts := 0
	var exits := 0
	for y in rows.size():
		var row := rows[y]
		if row.length() != level.size.x:
			level.errors.append("row %d has %d cells, expected %d" % [y, row.length(), level.size.x])
		for x in row.length():
			var cell := Vector2i(x, y)
			match row[x]:
				".":
					pass
				"#":
					level._blocked[cell] = true
				"S":
					level.start = cell
					starts += 1
				"E":
					level.exit = cell
					exits += 1
				_:
					if catalog.has(row[x]):
						level.hazards[cell] = catalog[row[x]]
					else:
						level.errors.append("unknown symbol '%s' at %s" % [row[x], cell])
	if starts != 1:
		level.errors.append("expected exactly one start (S), found %d" % starts)
	if exits != 1:
		level.errors.append("expected exactly one exit (E), found %d" % exits)
	return level


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## True if the character may stand on this cell (floor objects included,
## once they exist: rule 3, floor objects are walkable).
func is_walkable(cell: Vector2i) -> bool:
	return in_bounds(cell) and not _blocked.has(cell)


func is_blocked(cell: Vector2i) -> bool:
	return not is_walkable(cell)


## Size of the whole level in world units.
func pixel_size() -> Vector2:
	return Vector2(size) * CELL_SIZE


## Centre of a cell in world units.
static func cell_to_world(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE


## The cell containing a world position (may be out of bounds).
static func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / CELL_SIZE), floori(pos.y / CELL_SIZE))


## Grid distance counting diagonals as 1 (GDD §7.1): the larger of the
## column and row difference. Adjacent cells, diagonals included, are 1.
static func chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
