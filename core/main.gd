# main.gd — Phase 0 boot screen.
#
# WHAT THIS IS
#   The very first scene the game loads (set as "run/main_scene" in
#   project.godot). In Phase 0 it has one job: prove that a Godot web build
#   starts on a real phone, and show enough diagnostic information to check
#   that the screen size, orientation and touch input are all behaving.
#   Milestone 1 will replace this with the real game scene.
#
# HOW IT FITS WITH OTHER SYSTEMS
#   Nothing depends on it yet. It deliberately contains no game logic.
#
# KEY GODOT IDEAS USED HERE
#   * Scenes and nodes: main.tscn is a tree of nodes (a Control with
#     labels inside containers). This script is attached to the root node,
#     so `self` is that Control.
#   * `@onready`: a variable initialised just before _ready() runs, i.e.
#     once the node and its children exist in the scene tree. You can't
#     look up child nodes earlier than that.
#   * Signals: Godot's event system. A node "emits" a signal and any
#     number of functions can be "connected" to it. Here we connect to the
#     viewport's `size_changed` signal so the info text updates when the
#     phone rotates or the browser window is resized.
#   * _unhandled_input(): called for input events that no UI element
#     consumed. The labels have mouse_filter = IGNORE, so taps fall
#     through to here.
#   * _draw(): a Control can paint simple shapes itself. We call
#     queue_redraw() to ask Godot to call _draw() again on the next frame.

extends Control

## How long a tap marker stays visible, in seconds.
const TAP_MARKER_LIFETIME := 1.0
## Radius of the tap marker, in viewport pixels.
const TAP_MARKER_RADIUS := 36.0

# `$Center/Stack/Info` is shorthand for get_node("Center/Stack/Info"):
# a path from this node down to a child.
@onready var _info_label: Label = $Center/Stack/Info

# Each recent tap: {"pos": Vector2, "age": float, "kind": String}.
var _taps: Array[Dictionary] = []
# What the last input event was, shown on screen to check touch handling.
var _last_input_kind := "none yet"


func _ready() -> void:
	# Re-run the info text whenever the visible area changes size
	# (rotation, browser resize, the mobile address bar hiding, ...).
	get_viewport().size_changed.connect(_update_info)
	_update_info()


func _process(delta: float) -> void:
	# _process runs once per rendered frame; `delta` is the seconds since
	# the previous frame. Use it for visuals and timing like this fade-out.
	# (Its sibling _physics_process runs at a fixed rate and is meant for
	# physics; we won't need it much, because game logic is cell-based.)
	if _taps.is_empty():
		return
	for tap in _taps:
		tap.age += delta
	_taps = _taps.filter(func(t): return t.age < TAP_MARKER_LIFETIME)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# On phones a finger produces InputEventScreenTouch. Because the project
	# setting "emulate_mouse_from_touch" is on, Godot ALSO sends a fake mouse
	# click for the same tap. That fake click has device ==
	# DEVICE_ID_EMULATION, so we skip it here to avoid counting one tap
	# twice. Milestone 1 will build a proper unified touch/mouse input layer
	# (GDD §14.0); this is just enough to verify both input paths work.
	if event is InputEventScreenTouch and event.pressed:
		_add_tap(event.position, "touch")
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		_add_tap(event.position, "mouse")


func _add_tap(pos: Vector2, kind: String) -> void:
	_taps.append({"pos": pos, "age": 0.0, "kind": kind})
	_last_input_kind = kind
	_update_info()
	queue_redraw()


func _draw() -> void:
	for tap in _taps:
		# Fade the marker out over its lifetime.
		var alpha: float = 1.0 - tap.age / TAP_MARKER_LIFETIME
		var colour := Color(1.0, 0.45, 0.1, alpha) if tap.kind == "touch" \
				else Color(0.2, 0.45, 1.0, alpha)
		draw_circle(tap.pos, TAP_MARKER_RADIUS, colour)


func _update_info() -> void:
	var visible_size := get_viewport_rect().size
	var window_size := DisplayServer.window_get_size()
	var orientation := "portrait" if visible_size.y >= visible_size.x else "landscape"
	var lines := [
		"v%s  ·  Godot %s" % [
			ProjectSettings.get_setting("application/config/version"),
			Engine.get_version_info().string,
		],
		"Renderer: %s" % RenderingServer.get_current_rendering_method(),
		"Platform: %s%s" % [OS.get_name(), " (web)" if OS.has_feature("web") else ""],
		"Screen: %d × %d px  (%s)" % [window_size.x, window_size.y, orientation],
		"Game view: %d × %d units" % [visible_size.x, visible_size.y],
		"Last input: %s" % _last_input_kind,
	]
	_info_label.text = "\n".join(lines)
