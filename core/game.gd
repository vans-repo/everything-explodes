# game.gd — the game scene: ties movement, detection and the HUD together.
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
# GREYBOX DETECTION RULES (GDD §7, greybox fun test in §16)
#   When the character ENTERS a cell (rule 1):
#   * Hazard there -> a "hit": the hit counter rises, a blast shows, the
#     character stops, and the cell is flagged for the player (they now
#     know). The hazard stays active, so stepping on it again is another hit.
#   * Otherwise -> the cell is visited and gets a chalk floor number.
#   * The danger tier (beep + meter) is recalculated. If it ROSE while
#     walking a route, the character auto-pauses so the player can re-plan.
#
# HOW IT FITS (the scene tree in core/game.tscn)
#   Game (this script)
#     Board         BoardView     draws the grid and preview
#     Character     GridCharacter walks; emits cell_entered
#     Camera        GameCamera    follow / overview
#     PointerInput  PointerInput  touch+mouse -> tap / flag / zoom signals
#     DangerPulse   DangerPulse   one heartbeat for beep + meter (rule 5)
#     BeepPlayer    BeepPlayer    the beep
#     DangerRing    DangerRing    meter form B, around the character
#     DangerMeter   DangerMeter   flashes the vignette or the ring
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

## The rooms to cycle through with the "Next room" button: the greybox
## fun-test rooms. The real, ordered level list comes later.
const ROOMS := [
	"res://levels/rooms/greybox_1.tres",
	"res://levels/rooms/greybox_2.tres",
	"res://levels/rooms/greybox_3.tres",
	"res://levels/rooms/greybox_4.tres",
]
const TOAST_SECONDS := 2.0

@onready var _board: BoardView = $Board
@onready var _character: GridCharacter = $Character
@onready var _camera: GameCamera = $Camera
@onready var _input: PointerInput = $PointerInput
@onready var _pulse: DangerPulse = $DangerPulse
@onready var _beep: BeepPlayer = $BeepPlayer
@onready var _ring: DangerRing = $DangerRing
@onready var _meter: DangerMeter = $DangerMeter
@onready var _overview_button: Button = $HUD/Buttons/Row1/OverviewButton
@onready var _next_room_button: Button = $HUD/Buttons/Row1/NextRoomButton
@onready var _meter_button: Button = $HUD/Buttons/Row2/MeterButton
@onready var _sound_button: Button = $HUD/Buttons/Row2/SoundButton
@onready var _restart_button: Button = $HUD/Buttons/Row2/RestartButton
@onready var _hits_label: Label = $HUD/Hits
@onready var _toast: Label = $HUD/Toast
@onready var _version: Label = $HUD/Version

var level: GridLevel
var visited := {}   # cell -> true; the player's "proven safe" cells
var flags := {}     # cell -> true; cells the player suspects
var chalk := {}     # cell -> floor number shown on the floor
var hit_cells := {} # cell -> true; where the player has been hit
var hits := 0       # greybox stand-in for damage (GDD §16)
var danger_tier := 0
var _level_data: LevelData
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
	# One pulse drives both the beep and the meter, so they always match.
	_pulse.pulsed.connect(_beep.play_tier)
	_pulse.pulsed.connect(_meter.flash)
	_ring.target = _character
	_meter.form_changed.connect(func(_form): _refresh_hud())
	_overview_button.pressed.connect(_camera.toggle_overview)
	_next_room_button.pressed.connect(func(): load_room(_room_index + 1))
	_meter_button.pressed.connect(_meter.toggle_form)
	_sound_button.pressed.connect(_toggle_sound)
	_restart_button.pressed.connect(func(): load_level_data(_level_data))
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	load_room(0)


func load_room(index: int) -> void:
	_room_index = index % ROOMS.size()
	load_level_data(load(ROOMS[_room_index]))


## Start (or restart) a level from its data. Everything the player learned
## (visited cells, numbers, flags, hits) is reset; the layout never changes
## (CLAUDE.md rule 6).
func load_level_data(data: LevelData) -> void:
	var new_level := GridLevel.from_data(data)
	if not new_level.errors.is_empty():
		push_error("Level %s is invalid: %s" % [data.level_name, ", ".join(new_level.errors)])
		return
	_level_data = data
	level = new_level
	_pathfinder.setup(level)
	visited.clear()
	flags.clear()
	chalk.clear()
	hit_cells.clear()
	hits = 0
	danger_tier = 0
	_pulse.set_tier(0)
	_meter.clear()
	_clear_preview()
	_character.place_at(level.start)
	_board.show_level(level, visited, flags, chalk, hit_cells)
	_update_cell_knowledge(level.start)
	_camera.start_level(_character, Rect2(Vector2.ZERO, level.pixel_size()))
	_refresh_hud()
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
	var was_on_route := _character.remaining_steps() > 0
	var previous_tier := danger_tier
	var hit := _update_cell_knowledge(cell)
	if hit:
		_character.stop()
		_show_toast("BOOM! Hit %d" % hits)
	elif danger_tier > previous_tier and was_on_route:
		# GDD §3.1/§7.1: a new warning tier pauses route movement.
		_character.stop()
		_show_toast("Danger rising: paused")
	elif cell == level.exit:
		_show_toast("You reached the exit! (%d hit%s)" % [hits, "" if hits == 1 else "s"])


## Apply what the player learns on entering `cell`: a hit, or a visited
## cell with its chalk number. Then update the danger tier. Returns true on a hit.
func _update_cell_knowledge(cell: Vector2i) -> bool:
	var hit := level.hazards.has(cell)
	if hit:
		hits += 1
		hit_cells[cell] = true
		_board.show_blast(cell)
		if not flags.has(cell):
			# The player now knows; flag it so routes avoid it. This is
			# player knowledge (learned the hard way), so rule 2 holds.
			flags[cell] = true
			_pathfinder.set_flagged(cell, true)
		_refresh_hud()
	else:
		_mark_visited(cell)
		chalk[cell] = Detection.floor_number(level, cell)
	danger_tier = Detection.danger_tier(level, cell)
	_pulse.set_tier(danger_tier)
	if danger_tier == 0:
		_meter.clear()
	_board.queue_redraw()
	return hit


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
	_meter_button.text = "Meter: Edge" if _meter.form == DangerMeter.Form.EDGE else "Meter: Ring"
	_sound_button.text = "Sound: Off" if AudioServer.is_bus_mute(0) else "Sound: On"
	_hits_label.text = "Hits: %d" % hits


func _toggle_sound() -> void:
	# Bus 0 is the "Master" audio bus: everything the game plays goes through it.
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_refresh_hud()


func _show_toast(message: String) -> void:
	_toast.text = message
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_SECONDS)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
