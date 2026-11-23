# game.gd — the Milestone 1 game scene: ties the movement systems together.
#
# WHAT THIS DOES
#   Loads a test room and turns taps into movement, following GDD §3.1:
#   * Tap an adjacent cell (diagonals too)  -> step there immediately.
#   * Tap a distant cell                   -> show a route preview.
#   * Tap the same cell again              -> confirm; the character walks.
#   * Tap a different cell                 -> replace the preview.
#   * Tap anything while walking           -> stop.
#   * Tap furniture or an unreachable cell -> brief red cross, nothing else.
#   And flagging (GDD §3.1):
#   * Long-press (touch) or right-click (desktop) a cell -> flag / unflag it.
#   * Routes never cross a flag. If the only route does, a message says so.
#   * Stepping onto a flagged neighbour is still allowed (on purpose).
#   * Flags reveal nothing, and are cleared when the room (re)starts.
#   It also records visited ("proven safe") cells and feeds them, and the
#   flags, to the pathfinder and the board view. Both are player knowledge
#   only (CLAUDE.md rule 2).
#
# HOW IT FITS (the scene tree in core/game.tscn)
#   Game (this script)
#     Board         BoardView     draws the grid and preview
#     Character     GridCharacter walks; emits cell_entered
#     Camera        GameCamera    follow / overview
#     PointerInput  PointerInput  touch+mouse -> tap / flag / zoom signals
#     HUD           CanvasLayer   buttons and messages, drawn above the world
#   This script is the only one that knows about all the others. They talk
#   to it through signals, and it calls their methods. That keeps each of
#   them simple and testable on its own.
#
# KEY IDEAS
#   * A CanvasLayer draws its children in screen space, unaffected by the
#     camera. That's why the HUD lives in one.
#   * To turn a screen tap into a world position we undo the camera's
#     transform: get_canvas_transform().affine_inverse() * screen_pos.

extends Node2D

## The rooms to cycle through with the "Next room" button.
## Milestone 1 test rooms; the real level list comes later.
const ROOMS := [
	"res://levels/rooms/m1_room_a.tres",
	"res://levels/rooms/m1_room_b.tres",
]
const TOAST_SECONDS := 2.0

@onready var _board: BoardView = $Board
@onready var _character: GridCharacter = $Character
@onready var _camera: GameCamera = $Camera
@onready var _input: PointerInput = $PointerInput
@onready var _overview_button: Button = $HUD/TopBar/OverviewButton
@onready var _next_room_button: Button = $HUD/TopBar/NextRoomButton
@onready var _toast: Label = $HUD/Toast
@onready var _version: Label = $HUD/Version

var level: GridLevel
var visited := {}   # cell -> true; the player's "proven safe" cells
var flags := {}     # cell -> true; cells the player suspects
var _pathfinder := Pathfinder.new()
var _room_index := 0
var _preview_target := Vector2i(-1, -1)
var _preview_path: Array[Vector2i] = []
var _toast_tween: Tween


func _ready() -> void:
	# Connecting signals: "when X happens, call this function".
	_input.tapped.connect(_on_tapped)
	_input.flag_requested.connect(_on_flag_requested)
	_input.zoom_out_requested.connect(func(): _camera.set_mode(GameCamera.Mode.OVERVIEW))
	_input.zoom_in_requested.connect(func(): _camera.set_mode(GameCamera.Mode.FOLLOW))
	_camera.mode_changed.connect(func(_mode): _refresh_hud())
	_character.cell_entered.connect(_on_cell_entered)
	_overview_button.pressed.connect(_camera.toggle_overview)
	_next_room_button.pressed.connect(func(): load_room(_room_index + 1))
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	load_room(0)


func load_room(index: int) -> void:
	_room_index = index % ROOMS.size()
	var data: LevelData = load(ROOMS[_room_index])
	level = GridLevel.from_data(data)
	if not level.errors.is_empty():
		push_error("Room %s is invalid: %s" % [ROOMS[_room_index], ", ".join(level.errors)])
		return
	_pathfinder.setup(level)
	visited.clear()
	flags.clear()
	_clear_preview()
	_character.place_at(level.start)
	_mark_visited(level.start)
	_board.show_level(level, visited, flags)
	_camera.start_level(_character, Rect2(Vector2.ZERO, level.pixel_size()))
	_show_toast(data.level_name)


func _on_tapped(screen_pos: Vector2) -> void:
	handle_cell_tap(_screen_to_cell(screen_pos))


func _on_flag_requested(screen_pos: Vector2) -> void:
	handle_flag_request(_screen_to_cell(screen_pos))


func _screen_to_cell(screen_pos: Vector2) -> Vector2i:
	var world_pos := get_canvas_transform().affine_inverse() * screen_pos
	return GridLevel.world_to_cell(world_pos)


## The movement rules of GDD §3.1. Returns what happened, for tests:
## "intro_skipped", "stopped", "ignored", "blocked", "step", "confirm",
## "preview", "flagged_target", "blocked_by_flag" or "unreachable".
func handle_cell_tap(cell: Vector2i) -> String:
	if _camera.in_intro:
		_camera.skip_intro()
		return "intro_skipped"
	if _character.is_moving():
		_character.stop()
		_clear_preview()
		return "stopped"
	if not level.in_bounds(cell) or cell == _character.cell:
		_clear_preview()
		return "ignored"
	if level.is_blocked(cell):
		_clear_preview()
		_board.flash_blocked(cell)
		return "blocked"
	if _pathfinder.can_step_directly(_character.cell, cell):
		_clear_preview()
		_character.follow_path([cell])
		return "step"
	if cell == _preview_target and not _preview_path.is_empty():
		var route := _preview_path
		_clear_preview()
		_character.follow_path(route)
		return "confirm"
	return _preview_route_to(cell)


## Flag or unflag a cell (GDD §3.1). Returns what happened, for tests:
## "intro_skipped", "flagged", "unflagged" or "ignored".
func handle_flag_request(cell: Vector2i) -> String:
	if _camera.in_intro:
		_camera.skip_intro()
		return "intro_skipped"
	# Like a tap, a long press while walking stops the character first.
	if _character.is_moving():
		_character.stop()
	if level.is_blocked(cell):
		return "ignored"   # furniture or outside the room
	var outcome: String
	if flags.has(cell):
		flags.erase(cell)
		outcome = "unflagged"
	elif cell == _character.cell:
		return "ignored"   # you're standing on it: nothing to suspect
	else:
		flags[cell] = true
		outcome = "flagged"
	_pathfinder.set_flagged(cell, flags.has(cell))
	# A shown preview may now cross a flag (or have a better route): redo it.
	if not _preview_path.is_empty():
		_preview_route_to(_preview_target)
	_board.queue_redraw()
	return outcome


## Show the route preview to a distant cell, or explain why there isn't one.
func _preview_route_to(cell: Vector2i) -> String:
	_clear_preview()
	if flags.has(cell):
		_board.flash_blocked(cell)
		_show_toast("That square is flagged. Remove the flag to route there.")
		return "flagged_target"
	var path := _pathfinder.find_path(_character.cell, cell)
	if path.is_empty():
		_board.flash_blocked(cell)
		if _pathfinder.reachable_ignoring_flags(_character.cell, cell):
			_show_toast("The only route crosses a flag. Step past it yourself, or remove the flag.")
			return "blocked_by_flag"
		return "unreachable"
	path.remove_at(0)   # find_path includes the cell we're standing on
	_preview_target = cell
	_preview_path = path
	_board.set_preview(_character.cell, path)
	return "preview"


func _on_cell_entered(cell: Vector2i) -> void:
	_mark_visited(cell)
	# Later milestones hook in here: floor numbers, beep, hazards, auto-pause.
	if cell == level.exit:
		_show_toast("You reached the exit!")


func _mark_visited(cell: Vector2i) -> void:
	visited[cell] = true
	_pathfinder.mark_visited(cell)
	_board.queue_redraw()


func _clear_preview() -> void:
	_preview_target = Vector2i(-1, -1)
	_preview_path = []
	_board.clear_preview()


func _refresh_hud() -> void:
	_overview_button.text = "Follow" if _camera.mode == GameCamera.Mode.OVERVIEW else "Overview"


func _show_toast(message: String) -> void:
	_toast.text = message
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_SECONDS)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
