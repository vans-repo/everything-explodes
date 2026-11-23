# pointer_input.gd — one input layer for touch and mouse (GDD §14.0).
#
# WHAT THIS DOES
#   Turns raw touch and mouse events into a few game-level gestures:
#     tapped(screen_pos)     a quick press-and-release without much movement
#     zoom_out_requested     pinch fingers together, or mouse wheel down
#     zoom_in_requested      spread fingers apart, or mouse wheel up
#   The rest of the game listens to these signals and never looks at raw
#   events, so touch and mouse behave identically.
#
# WHY A TAP NEEDS RULES
#   A finger always wobbles a little, and a press held for a long time will
#   mean "flag this cell" later (GDD §3.1). So a tap is a release within
#   TAP_MAX_MOVE pixels and TAP_MAX_SECONDS of the press. Long presses are
#   currently ignored; flagging will claim them.
#
# TOUCH AND EMULATED MOUSE
#   The project setting "emulate_mouse_from_touch" is on, because Godot's
#   UI buttons only react to mouse events. That means every touch ALSO
#   arrives as a fake mouse event with device == DEVICE_ID_EMULATION. We
#   ignore those here, so a tap is never counted twice.
#
# KEY IDEAS
#   * _unhandled_input() only receives events that no UI control used, so
#     tapping a HUD button doesn't also move the character.
#   * Touch events carry an `index` (which finger). We track the fingers
#     currently down in a Dictionary to detect two-finger pinches.

class_name PointerInput
extends Node

signal tapped(screen_pos: Vector2)
signal zoom_out_requested
signal zoom_in_requested

## A press that moves more than this (screen units) is not a tap.
const TAP_MAX_MOVE := 24.0
## A press held longer than this is not a tap (reserved for flagging).
const TAP_MAX_SECONDS := 0.45
## A pinch counts once the finger distance changes by this fraction.
const PINCH_THRESHOLD := 0.15

var _touches := {}               # finger index -> current position
var _press_pos := Vector2.ZERO
var _press_msec := 0
var _tap_candidate := false      # still possibly a tap?
var _pinch_start_distance := 0.0
var _pinch_done := false         # one zoom step per pinch gesture


## Pure rule, kept static so tests can check it without any events.
static func is_tap(press_pos: Vector2, release_pos: Vector2, seconds: float) -> bool:
	return press_pos.distance_to(release_pos) <= TAP_MAX_MOVE and seconds <= TAP_MAX_SECONDS


## -1 = fingers pinched together (zoom out), +1 = spread (zoom in), 0 = neither yet.
static func pinch_direction(start_distance: float, current_distance: float) -> int:
	if start_distance <= 0.0:
		return 0
	var ratio := current_distance / start_distance
	if ratio < 1.0 - PINCH_THRESHOLD:
		return -1
	if ratio > 1.0 + PINCH_THRESHOLD:
		return 1
	return 0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		_on_mouse_button(event)


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_begin_press(event.position)
		else:
			# A second finger turns this gesture into a pinch, never a tap.
			_tap_candidate = false
			_pinch_start_distance = _finger_distance()
			_pinch_done = false
	else:
		_touches.erase(event.index)
		if _touches.is_empty():
			_end_press(event.position)


func _on_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	if _touches.size() >= 2 and not _pinch_done:
		var direction := pinch_direction(_pinch_start_distance, _finger_distance())
		if direction != 0:
			_pinch_done = true
			if direction < 0:
				zoom_out_requested.emit()
			else:
				zoom_in_requested.emit()


func _on_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin_press(event.position)
			else:
				_end_press(event.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				zoom_out_requested.emit()
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				zoom_in_requested.emit()


func _begin_press(pos: Vector2) -> void:
	_press_pos = pos
	_press_msec = Time.get_ticks_msec()
	_tap_candidate = true


func _end_press(pos: Vector2) -> void:
	var seconds := (Time.get_ticks_msec() - _press_msec) / 1000.0
	if _tap_candidate and is_tap(_press_pos, pos, seconds):
		tapped.emit(pos)
	_tap_candidate = false


func _finger_distance() -> float:
	var points := _touches.values()
	if points.size() < 2:
		return 0.0
	return (points[0] as Vector2).distance_to(points[1])
