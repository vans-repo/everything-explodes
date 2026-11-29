# danger_ring.gd — danger meter form B: a pulsing ring around the character.
#
# It follows `target` (the character) every frame but is a separate node,
# so the character script stays free of detection code. DangerMeter sets
# this node's `modulate.a` (transparency) to make it flash.
#
# Like the screen-edge form, it says HOW CLOSE danger is, never WHERE:
# the ring is the same all the way round (GDD §7.2: non-directional).

class_name DangerRing
extends Node2D

const COLOUR := Color(0.9, 0.1, 0.08)

var target: Node2D


func _ready() -> void:
	modulate.a = 0.0


func _process(_delta: float) -> void:
	if target:
		position = target.position


func _draw() -> void:
	var r := GridLevel.CELL_SIZE * 0.48
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, COLOUR, 6.0, true)
	draw_arc(Vector2.ZERO, r + 8.0, 0.0, TAU, 48, Color(COLOUR, 0.4), 4.0, true)
