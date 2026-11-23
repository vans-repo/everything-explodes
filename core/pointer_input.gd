# pointer_input.gd — one input layer for touch and mouse (GDD §14.0).
#
# WHAT THIS DOES
#   Turns raw touch and mouse events into a few game-level gestures:
#     tapped(screen_pos)          a quick press-and-release without much movement
#     flag_requested(screen_pos)  a long press (touch or mouse), or a right-click
#     zoom_out_requested          pinch fingers together, or mouse wheel down
#     zoom_in_requested           spread fingers apart, or mouse wheel up
#   The rest of the game listens to these signals and never looks at raw
#   events, so touch and mouse behave identically.
#
# TAP VS LONG PRESS
#   A finger always wobbles a little, so both gestures allow up to
#   TAP_MAX_MOVE of movement. Released before LONG_PRESS_SECONDS = tap.
#   Still held at LONG_PRESS_SECONDS = long press: it fires immediately,
#   while the finger is still down, so the player sees the flag appear and
#   knows they can let go. The release afterwards is then ignored.
#   A long press with the mouse works too (one input layer, identical
#   behaviour); right-click is the quicker desktop shortcut (GDD §3.1).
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
#   * Press duration is measured by adding up `delta` in _process rather
#     than reading the clock, so tests can simulate time exactly.

class_name PointerInput
extends Node

signal tapped(screen_pos: Vector2)
signal flag_requested(screen_pos: Vector2)
signal zoom_out_requested
signal zoom_in_requested

## A press that moves more than this (screen units) is neither tap nor long press.
const TAP_MAX_MOVE := 24.0
## Held this long without moving = long press. Shorter = tap.
const LONG_PRESS_SECONDS := 0.45
## A pinch counts once the finger distance changes by this fraction.
const PINCH_THRESHOLD := 0.15

var _touches := {}               # finger index -> current position
var _pressing := false           # a single-pointer press is in progress
var _press_pos := Vector2.ZERO
var _press_seconds := 0.0
var _press_still := false        # hasn't moved too far or been cancelled
var _pinch_start_distance := 0.0
var _pinch_done := false         # one zoom step per pinch gesture


## Pure rule, kept static so tests can check it without any events.
static func is_tap(press_pos: Vector2, release_pos: Vector2, seconds: float) -> bool:
	return press_pos.distance_to(release_pos) <= TAP_MAX_MOVE and seconds < LONG_PRESS_SECONDS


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


func _process(delta: float) -> void:
	if not _pressing:
		return
	_press_seconds += delta
	if _press_still and _press_seconds >= LONG_PRESS_SECONDS:
		_press_still = false   # the release must not also count as a tap
		flag_requested.emit(_press_pos)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return   # fake mouse event generated from a touch: already handled
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion and _pressing:
		_on_pointer_moved(event.position)


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_begin_press(event.position)
		else:
			# A second finger turns this gesture into a pinch, never a tap.
			_press_still = false
			_pinch_start_distance = _finger_distance()
			_pinch_done = false
	else:
		_touches.erase(event.index)
		if _touches.is_empty():
			_end_press(event.position)


func _on_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	if _touches.size() == 1:
		_on_pointer_moved(event.position)
	elif not _pinch_done:
		var direction := pinch_direction(_pinch_start_distance, _finger_distance())
		if direction != 0:
			_pinch_done = true
			if direction < 0:
				zoom_out_requested.emit()
			else:
				zoom_in_requested.emit()


func _on_mouse_button(event: InputEventMouseButton) -> void:
	if not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_end_press(event.position)
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_begin_press(event.position)
		MOUSE_BUTTON_RIGHT:
			flag_requested.emit(event.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			zoom_out_requested.emit()
		MOUSE_BUTTON_WHEEL_UP:
			zoom_in_requested.emit()


func _on_pointer_moved(pos: Vector2) -> void:
	if _press_pos.distance_to(pos) > TAP_MAX_MOVE:
		_press_still = false


func _begin_press(pos: Vector2) -> void:
	_pressing = true
	_press_pos = pos
	_press_seconds = 0.0
	_press_still = true


func _end_press(pos: Vector2) -> void:
	if _pressing and _press_still and is_tap(_press_pos, pos, _press_seconds):
		tapped.emit(pos)
	_pressing = false
	_press_still = false


func _finger_distance() -> float:
	var points := _touches.values()
	if points.size() < 2:
		return 0.0
	return (points[0] as Vector2).distance_to(points[1])
