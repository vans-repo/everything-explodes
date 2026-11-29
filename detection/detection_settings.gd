# detection_settings.gd — tunable numbers for the beep and danger meter.
#
# GDD §7.1 and §17 item 3: the exact beep timing, pitch and volume are to
# be tuned in testing, so they live here as data (detection/default_detection.tres),
# not in code. Each array has one entry per tier, tier 1 first.

class_name DetectionSettings
extends Resource

## Seconds between pulses at each tier (faster = closer).
@export var pulse_intervals := PackedFloat32Array([0.9, 0.5, 0.22])
## Beep pitch multiplier per tier.
@export var beep_pitches := PackedFloat32Array([1.0, 1.19, 1.41])
## Beep volume per tier, in decibels (0 = full, -6 = about half).
@export var beep_volumes_db := PackedFloat32Array([-14.0, -9.0, -4.0])
## How strongly the danger meter flashes on each pulse (0..1).
@export var meter_peaks := PackedFloat32Array([0.35, 0.55, 0.8])
