# character.gd — the player character: smooth movement, cell-based logic.
#
# WHAT THIS DOES
#   Walks the character along a list of cells. The movement on screen is
#   smooth, but the character's *logical* position (`cell`) changes in one
#   moment, and that moment emits `cell_entered`. Everything that matters
#   for the game (floor numbers, beeps, triggering hazards) will hang off
#   that signal, never off pixel positions (CLAUDE.md rule 1).
#
# WHEN DOES THE CHARACTER "ENTER" A CELL?
#   When it is halfway along the step, i.e. its centre crosses the border
#   into the new cell. Before that, it is still logically in the old cell.
#
# STOPPING (GDD §3.1: tap to interrupt; later also auto-pause on danger)
#   stop() always ends with the character standing on its logical cell:
#   * if it hasn't crossed into the next cell yet, it turns back;
#   * if it already crossed, it finishes that step.
#   So stopping never makes the character "enter" a cell it hadn't entered.
#
# HOW IT FITS
#   game.gd decides *where* to go (step or route) and calls follow_path().
#   This script only knows how to walk; it knows nothing about hazards,
#   input or the camera. That separation is GDD §14.1's "avoid coupling".
#
# KEY IDEAS
#   * Signals: `cell_entered` and `stopped` are declared here and emitted
#     with .emit(). Other nodes connect to them, so this script doesn't
#     need to know who's listening.
#   * _process(delta) runs every frame. We forward to advance(delta) so the
#     automated tests can drive movement frame-by-frame without a window.

class_name GridCharacter
extends Node2D

## Emitted the moment the character's logical cell changes.
signal cell_entered(cell: Vector2i)
## Emitted when the character comes to rest on a cell.
signal stopped(cell: Vector2i)

## Walking speed. Diagonal steps take ~1.41 times longer (same pace).
@export var cells_per_second := 4.0

## The cell the character logically occupies.
var cell := Vector2i.ZERO

var _queue: Array[Vector2i] = []   # cells still to walk to, in order
var _seg_from := Vector2i.ZERO     # current step: from this cell...
var _seg_to := Vector2i.ZERO       # ...to this cell
var _t := 0.0                      # progress along the current step, 0..1
var _moving := false


func _ready() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


## Teleport to a cell and stand still (level start / restart).
func place_at(target: Vector2i) -> void:
	cell = target
	_seg_from = target
	_seg_to = target
	_t = 0.0
	_moving = false
	_queue.clear()
	position = GridLevel.cell_to_world(target)


## Walk through `path` in order. `path` must NOT include the current cell,
## and each cell must be adjacent to the one before it.
## If already moving, the current step finishes first, then the new path.
func follow_path(path: Array[Vector2i]) -> void:
	if path.is_empty():
		return
	_queue = path.duplicate()
	if not _moving:
		_begin_next_step()


## Stop as soon as possible, ending on the logical cell (see top comment).
func stop() -> void:
	if not _moving:
		return
	_queue.clear()
	if _t < 0.5:
		# Not yet in the next cell: walk back to the one we're in.
		var back_to := _seg_from
		_seg_from = _seg_to
		_seg_to = back_to
		_t = 1.0 - _t


func is_moving() -> bool:
	return _moving


## Cells still queued after the current step. 0 during a single step.
func remaining_steps() -> int:
	return _queue.size()


## Move forward by `delta` seconds of walking.
func advance(delta: float) -> void:
	if not _moving:
		return
	var step_length := Vector2(_seg_to - _seg_from).length()  # 1 or ~1.41
	_t += delta * cells_per_second / step_length
	if _t >= 0.5 and cell != _seg_to:
		cell = _seg_to
		# A listener may call stop() here (e.g. auto-pause on danger later).
		cell_entered.emit(cell)
	if _t >= 1.0:
		position = GridLevel.cell_to_world(_seg_to)
		if _queue.is_empty():
			_moving = false
			stopped.emit(cell)
		else:
			_begin_next_step()
		return
	position = GridLevel.cell_to_world(_seg_from).lerp(GridLevel.cell_to_world(_seg_to), _t)


func _begin_next_step() -> void:
	_seg_from = cell
	_seg_to = _queue.pop_front()
	_t = 0.0
	_moving = true


func _draw() -> void:
	# Placeholder art: a round character with eyes (GDD §17 item 2: final
	# art style is undecided). Drawn relative to this node's position.
	var r := GridLevel.CELL_SIZE * 0.32
	draw_circle(Vector2(0, 4), r, Color(0, 0, 0, 0.15))          # shadow
	draw_circle(Vector2.ZERO, r, Color(0.98, 0.55, 0.2))          # body
	draw_circle(Vector2(-7, -5), 5.0, Color.WHITE)                # eyes
	draw_circle(Vector2(7, -5), 5.0, Color.WHITE)
	draw_circle(Vector2(-7, -4), 2.5, Color(0.1, 0.1, 0.15))
	draw_circle(Vector2(7, -4), 2.5, Color(0.1, 0.1, 0.15))
