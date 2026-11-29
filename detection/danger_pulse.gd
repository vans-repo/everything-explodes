# danger_pulse.gd — the single heartbeat behind the beep AND the meter.
#
# WHY THIS EXISTS (CLAUDE.md rule 5)
#   Audio and visual information must be equivalent. The safest way to
#   guarantee that is to have ONE source of timing: this node emits
#   `pulsed(tier)`, and both the BeepPlayer and the DangerMeter react to
#   that same signal. They can't drift apart, and neither can carry
#   information the other lacks.
#
# BEHAVIOUR
#   * set_tier(0): silence.
#   * set_tier(n): pulses immediately if the tier changed, then every
#     pulse_intervals[n-1] seconds.

class_name DangerPulse
extends Node

signal pulsed(tier: int)

@export var settings: DetectionSettings

var tier := 0
var _until_next := 0.0


func set_tier(new_tier: int) -> void:
	if new_tier == tier:
		return
	tier = new_tier
	_until_next = 0.0   # a change of tier is announced straight away


func _process(delta: float) -> void:
	advance(delta)


## Separate from _process so tests can step time exactly.
func advance(delta: float) -> void:
	if tier <= 0 or settings == null:
		return
	_until_next -= delta
	if _until_next <= 0.0:
		pulsed.emit(tier)
		_until_next = settings.pulse_intervals[tier - 1]
