# danger_meter.gd — the visual twin of the beep (GDD §7.2).
#
# WHAT THIS DOES
#   On every DangerPulse pulse, flashes the active meter form, then fades
#   it out. The flash strength depends on the tier, and the flash RATE
#   comes from DangerPulse, exactly like the beep. So a player with the
#   sound off gets the same information, no more and no less (rule 5).
#
# TWO FORMS, FOR THE GREYBOX TEST
#   GDD §17 item 16 leaves the meter's form open. Both candidates exist so
#   the developer can compare them in play; the losing one is deleted once
#   chosen:
#     EDGE  a red vignette around the screen edges (HUD layer)
#     RING  a red ring around the character (world layer)
#
# KEY IDEA
#   `modulate` tints a node and all its children; its `.a` (alpha) is
#   transparency. Tweening modulate.a from a peak back to 0 is the flash.

class_name DangerMeter
extends Node

enum Form { EDGE, RING }

signal form_changed(form: Form)

@export var settings: DetectionSettings
@export var edge: CanvasItem     # the vignette TextureRect in the HUD
@export var ring: CanvasItem     # the DangerRing in the world

var form := Form.EDGE
var _tween: Tween


func _ready() -> void:
	edge.modulate.a = 0.0
	ring.modulate.a = 0.0


func toggle_form() -> void:
	set_form(Form.RING if form == Form.EDGE else Form.EDGE)


func set_form(new_form: Form) -> void:
	form = new_form
	clear()
	form_changed.emit(form)


## React to one DangerPulse pulse.
func flash(tier: int) -> void:
	if settings == null or tier <= 0:
		return
	var target := _active()
	if _tween:
		_tween.kill()
	target.modulate.a = settings.meter_peaks[tier - 1]
	_tween = create_tween()
	# Fade over most of the gap before the next pulse, so the rhythm shows.
	_tween.tween_property(target, "modulate:a", 0.0, settings.pulse_intervals[tier - 1] * 0.8)


## Hide the meter immediately (danger gone, or room restarted).
func clear() -> void:
	if _tween:
		_tween.kill()
	edge.modulate.a = 0.0
	ring.modulate.a = 0.0


func _active() -> CanvasItem:
	return edge if form == Form.EDGE else ring
