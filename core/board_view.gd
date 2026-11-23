# board_view.gd — draws the level grid and the route preview (greybox).
#
# WHAT THIS DOES
#   Paints, in plain shapes: the floor, furniture, start and exit, cells the
#   player has visited, the player's flags, the route preview (GDD §3.1),
#   and a short red cross when a tapped cell can't be reached.
#
# ROUTE PREVIEW COLOURS
#   * Cells on the route the player has NOT visited are tinted amber
#     ("unproven", GDD §3.1).
#   * Cells already visited are tinted pale green.
#   * A line joins the cell centres, and the destination gets a ring.
#
# HOW IT FITS
#   Pure presentation: it reads GridLevel and the visited set but never
#   changes game state. game.gd tells it what to show.
#
# KEY IDEAS
#   * _draw() is Godot's "paint yourself" callback for 2D nodes. It is not
#     called every frame; call queue_redraw() whenever something changes.
#   * Shapes are drawn in this node's local space, which here equals world
#     space (the Board sits at position 0,0).

class_name BoardView
extends Node2D

const FLOOR_A := Color(0.93, 0.87, 0.76)
const FLOOR_B := Color(0.90, 0.83, 0.71)
const GRID_LINE := Color(0, 0, 0, 0.06)
const FURNITURE := Color(0.45, 0.33, 0.25)
const FURNITURE_TOP := Color(0.55, 0.41, 0.31)
const VISITED := Color(0.55, 0.75, 0.55, 0.25)
const EXIT_COLOUR := Color(0.25, 0.65, 0.35)
const START_COLOUR := Color(0.35, 0.5, 0.8, 0.35)
const PREVIEW_UNPROVEN := Color(1.0, 0.68, 0.1, 0.55)
const PREVIEW_PROVEN := Color(0.4, 0.8, 0.45, 0.4)
const PREVIEW_LINE := Color(0.25, 0.2, 0.15, 0.8)
const BLOCKED_FLASH := Color(0.85, 0.15, 0.1)
const FLASH_SECONDS := 0.5
const FLAG_POLE := Color(0.25, 0.2, 0.15)
const FLAG_CLOTH := Color(0.9, 0.2, 0.15)

var level: GridLevel
var visited := {}   # shared with game.gd: cell -> true
var flags := {}     # shared with game.gd: cell -> true

var _preview_from := Vector2i.ZERO
var _preview_path: Array[Vector2i] = []
var _flash_cell := Vector2i.ZERO
var _flash_left := 0.0


func show_level(new_level: GridLevel, visited_cells: Dictionary, flagged_cells: Dictionary) -> void:
	level = new_level
	visited = visited_cells
	flags = flagged_cells
	_preview_path.clear()
	_flash_left = 0.0
	queue_redraw()


## Show a route preview starting at `from` through `path`.
func set_preview(from: Vector2i, path: Array[Vector2i]) -> void:
	_preview_from = from
	_preview_path = path.duplicate()
	queue_redraw()


func clear_preview() -> void:
	_preview_path.clear()
	queue_redraw()


## Briefly mark a cell the player can't go to.
func flash_blocked(cell: Vector2i) -> void:
	_flash_cell = cell
	_flash_left = FLASH_SECONDS
	queue_redraw()


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		queue_redraw()


func _draw() -> void:
	if level == null:
		return
	var s := GridLevel.CELL_SIZE
	for y in level.size.y:
		for x in level.size.x:
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(cell) * s, Vector2(s, s))
			draw_rect(rect, FLOOR_A if (x + y) % 2 == 0 else FLOOR_B)
			draw_rect(rect, GRID_LINE, false, 1.0)
			if level.is_blocked(cell):
				draw_rect(rect.grow(-2), FURNITURE)
				draw_rect(Rect2(rect.position + Vector2(6, 4), rect.size - Vector2(12, 18)), FURNITURE_TOP)
			elif visited.has(cell):
				draw_rect(rect, VISITED)

	_draw_cell_marker(level.start, START_COLOUR, "")
	_draw_cell_marker(level.exit, EXIT_COLOUR, "EXIT")
	_draw_preview()
	for cell in flags:
		_draw_flag(cell)

	if _flash_left > 0.0:
		var c := BLOCKED_FLASH
		c.a = clampf(_flash_left / FLASH_SECONDS, 0.0, 1.0)
		var centre := GridLevel.cell_to_world(_flash_cell)
		var d := s * 0.25
		draw_line(centre + Vector2(-d, -d), centre + Vector2(d, d), c, 6.0)
		draw_line(centre + Vector2(-d, d), centre + Vector2(d, -d), c, 6.0)


func _draw_cell_marker(cell: Vector2i, colour: Color, label: String) -> void:
	var s := GridLevel.CELL_SIZE
	var rect := Rect2(Vector2(cell) * s, Vector2(s, s)).grow(-6)
	draw_rect(rect, colour)
	if label != "":
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(rect.position.x, rect.get_center().y + 7), label,
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, Color.WHITE)


## A little pennant, drawn on top of everything else in the cell.
func _draw_flag(cell: Vector2i) -> void:
	var s := GridLevel.CELL_SIZE
	var base := Vector2(cell) * s + Vector2(s * 0.38, s * 0.82)
	var top := base - Vector2(0, s * 0.62)
	draw_line(base, top, FLAG_POLE, 4.0)
	draw_colored_polygon(PackedVector2Array([
		top, top + Vector2(s * 0.34, s * 0.13), top + Vector2(0, s * 0.26),
	]), FLAG_CLOTH)
	draw_circle(base, 4.0, FLAG_POLE)


func _draw_preview() -> void:
	if _preview_path.is_empty():
		return
	var s := GridLevel.CELL_SIZE
	for cell in _preview_path:
		var rect := Rect2(Vector2(cell) * s, Vector2(s, s)).grow(-4)
		draw_rect(rect, PREVIEW_PROVEN if visited.has(cell) else PREVIEW_UNPROVEN)
	var points := PackedVector2Array([GridLevel.cell_to_world(_preview_from)])
	for cell in _preview_path:
		points.append(GridLevel.cell_to_world(cell))
	draw_polyline(points, PREVIEW_LINE, 4.0, true)
	draw_arc(points[points.size() - 1], s * 0.3, 0.0, TAU, 32, PREVIEW_LINE, 4.0, true)
