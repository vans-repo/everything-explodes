# pathfinder.gd — route finding for route mode (GDD §3.1).
#
# WHAT THIS DOES
#   Finds a walking route between two cells using Godot's AStarGrid2D, and
#   decides whether a single adjacent step is legal.
#
# THE RULES IT ENFORCES (CLAUDE.md rule 2)
#   * It only knows what the PLAYER knows: furniture, and which cells the
#     player has visited. It is never told where hidden hazards are.
#   * It prefers visited ("proven safe") cells: entering an unvisited cell
#     costs UNVISITED_COST times as much as entering a visited one, so a
#     slightly longer route over known ground beats a short unknown one.
#   * It never routes through a cell the player has flagged (GDD §3.1).
#     Flagged cells are marked "solid", exactly like furniture. That also
#     means routes won't cut diagonally past a flag's corner: a deliberately
#     cautious choice. Step mode ignores flags entirely, so the player can
#     always walk onto or past a flag by hand.
#   * If the player is standing on a flagged cell (they stepped onto it on
#     purpose), routes may still start from there.
#
# A SECOND GRID FOR "WOULD IT WORK WITHOUT FLAGS?"
#   When no route exists, the game needs to know whether the flags are to
#   blame, so it can say "the only route crosses a flag" (GDD §3.1).
#   `_astar_no_flags` is the same grid with furniture only, used for that
#   yes/no question.
#
# KEY IDEAS
#   * AStarGrid2D is a ready-made A* search over a rectangular grid. We give
#     it the region, mark blocked cells "solid", and give each cell a
#     "weight scale" (a cost multiplier for entering it).
#   * Diagonal moves are allowed, but not around corners: moving diagonally
#     needs both orthogonal neighbours free (DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES),
#     so the character never visually clips through a sofa's corner.
#   * can_step_directly() applies the same corner rule, so step mode and
#     route mode always agree about what a legal move is.

class_name Pathfinder
extends RefCounted

## Cost multiplier for entering a cell the player hasn't visited yet.
## 1.0 would mean "no preference". Tune during the greybox fun test.
const UNVISITED_COST := 1.5

var _astar := AStarGrid2D.new()            # furniture + flags, with visit weights
var _astar_no_flags := AStarGrid2D.new()   # furniture only
var _level: GridLevel
var _flags := {}                           # cell -> true


func setup(level: GridLevel) -> void:
	_level = level
	_flags.clear()
	_astar = _make_grid(level)
	_astar_no_flags = _make_grid(level)
	for y in level.size.y:
		for x in level.size.x:
			var cell := Vector2i(x, y)
			if level.is_walkable(cell):
				_astar.set_point_weight_scale(cell, UNVISITED_COST)


static func _make_grid(level: GridLevel) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, level.size)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	# Octile distance: diagonal steps cost ~1.41, straight steps cost 1.
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	# update() must be called after changing region/size settings and
	# before setting per-cell data.
	grid.update()
	for y in level.size.y:
		for x in level.size.x:
			if level.is_blocked(Vector2i(x, y)):
				grid.set_point_solid(Vector2i(x, y), true)
	return grid


## Add or remove a flag. Flags on furniture are ignored (already solid).
func set_flagged(cell: Vector2i, flagged: bool) -> void:
	if _level == null or not _level.is_walkable(cell):
		return
	if flagged:
		_flags[cell] = true
	else:
		_flags.erase(cell)
	_astar.set_point_solid(cell, flagged)


## True if a route would exist if the player had placed no flags.
func reachable_ignoring_flags(from: Vector2i, to: Vector2i) -> bool:
	if _level == null or not _level.is_walkable(from) or not _level.is_walkable(to):
		return false
	return not _astar_no_flags.get_id_path(from, to).is_empty()


## Tell the pathfinder the player has proven this cell safe.
func mark_visited(cell: Vector2i) -> void:
	if _level and _level.is_walkable(cell):
		_astar.set_point_weight_scale(cell, 1.0)


## Cells to walk through from `from` to `to`, both included.
## Empty if `to` can't be reached without crossing furniture or a flag.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if _level == null or not _level.is_walkable(from) or not _level.is_walkable(to):
		return []
	if _flags.has(to):
		return []
	# Standing on a flag: let the route start here, then restore the flag.
	var standing_on_flag := _flags.has(from)
	if standing_on_flag:
		_astar.set_point_solid(from, false)
	var path := _astar.get_id_path(from, to)
	if standing_on_flag:
		_astar.set_point_solid(from, true)
	return path


## True if the character can move from `from` to the adjacent cell `to`
## in one step (step mode), using the same corner rule as the pathfinder.
func can_step_directly(from: Vector2i, to: Vector2i) -> bool:
	if _level == null or GridLevel.chebyshev(from, to) != 1 or not _level.is_walkable(to):
		return false
	var is_diagonal := from.x != to.x and from.y != to.y
	if is_diagonal:
		return _level.is_walkable(Vector2i(to.x, from.y)) and _level.is_walkable(Vector2i(from.x, to.y))
	return true
