# game_camera.gd — follow camera with level overview (GDD §3.3).
#
# WHAT THIS DOES
#   * FOLLOW mode: centred on the character, zoomed so that about 7 cells
#     fit across the screen's SHORT side. In portrait that means 7 columns
#     and more rows; in landscape, 7 rows and more columns.
#   * OVERVIEW mode: the whole level fits on screen.
#   * At level start it shows the overview for INTRO_SECONDS, then settles
#     on the character. A tap skips this intro.
#   * The zoom is recomputed whenever the screen size changes (rotation).
#
# KEY IDEAS
#   * Camera2D.zoom: values above 1 magnify. zoom = screen units per world
#     unit, so "7 cells across" means zoom = short_side / (7 * CELL_SIZE).
#   * get_viewport_rect().size is the visible area in the project's base
#     units (the stretch setting scales those to real pixels), so the maths
#     is the same on every phone.
#   * Position smoothing (set in the scene) glides the camera to its
#     target; a Tween animates the zoom. A Tween changes a property from its
#     current value to a goal value over time.

class_name GameCamera
extends Camera2D

enum Mode { FOLLOW, OVERVIEW }

## Emitted whenever the mode changes (e.g. so the HUD button can relabel).
signal mode_changed(new_mode: Mode)

const CELLS_ACROSS_SHORT_SIDE := 7.0
const INTRO_SECONDS := 1.5
const ZOOM_SECONDS := 0.35
## Leave a small margin around the level in overview.
const OVERVIEW_FILL := 0.92

var mode := Mode.FOLLOW
var in_intro := false
var target: Node2D
var level_rect := Rect2()

var _zoom_tween: Tween
var _intro_id := 0   # guards against an old level's intro timer firing late


## Zoom that shows ~7 cells across the short side of `view_size`.
static func follow_zoom(view_size: Vector2) -> float:
	return minf(view_size.x, view_size.y) / (CELLS_ACROSS_SHORT_SIDE * GridLevel.CELL_SIZE)


## Zoom that fits a level of `level_size` (world units) in `view_size`.
## Never zooms in closer than follow mode (small levels just look small).
static func overview_zoom(view_size: Vector2, level_size: Vector2) -> float:
	var fit := minf(view_size.x / level_size.x, view_size.y / level_size.y) * OVERVIEW_FILL
	return minf(fit, follow_zoom(view_size))


func _ready() -> void:
	get_viewport().size_changed.connect(func(): _apply_zoom(false))


func _process(_delta: float) -> void:
	if target == null:
		return
	position = target.position if mode == Mode.FOLLOW else level_rect.get_center()


## Begin a level: show the overview, then glide to the character.
func start_level(follow_target: Node2D, rect: Rect2) -> void:
	target = follow_target
	level_rect = rect
	mode = Mode.OVERVIEW
	in_intro = true
	position = level_rect.get_center()
	reset_smoothing()   # jump there instantly instead of gliding
	_apply_zoom(false)
	mode_changed.emit(mode)
	_intro_id += 1
	var my_id := _intro_id
	get_tree().create_timer(INTRO_SECONDS).timeout.connect(func():
		if my_id == _intro_id and in_intro:
			skip_intro())


func skip_intro() -> void:
	in_intro = false
	set_mode(Mode.FOLLOW)


func toggle_overview() -> void:
	in_intro = false
	set_mode(Mode.OVERVIEW if mode == Mode.FOLLOW else Mode.FOLLOW)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_apply_zoom(true)
	mode_changed.emit(mode)


func _apply_zoom(animate: bool) -> void:
	if level_rect.size == Vector2.ZERO:
		return
	var view := get_viewport_rect().size
	var z := follow_zoom(view) if mode == Mode.FOLLOW else overview_zoom(view, level_rect.size)
	if _zoom_tween:
		_zoom_tween.kill()
	if animate:
		_zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_zoom_tween.tween_property(self, "zoom", Vector2(z, z), ZOOM_SECONDS)
	else:
		zoom = Vector2(z, z)
