# beep_player.gd — the proximity beep (GDD §7.1).
#
# WHAT THIS DOES
#   Plays a short beep every time DangerPulse pulses. Higher tiers beep
#   higher and louder (and DangerPulse makes them more frequent).
#
# WHY THE SOUND IS GENERATED IN CODE
#   The greybox needs a beep, not a sound design. Building a short sine
#   wave in code means no audio file to source or license yet. A real
#   sound file can replace `stream` later without touching anything else.
#
# KEY IDEAS
#   * AudioStreamPlayer plays an AudioStream that isn't positioned in the
#     world (unlike AudioStreamPlayer2D), which suits a non-directional
#     warning (GDD §7.2: no directional clues).
#   * AudioStreamWAV holds raw samples. We fill it with 16-bit numbers:
#     a sine wave with a quick fade-in/out so it doesn't click.
#   * Browsers only allow sound after the player has touched the page.
#     Godot handles that: the first tap unlocks audio.

class_name BeepPlayer
extends AudioStreamPlayer

const MIX_RATE := 22050
const BEEP_HZ := 880.0
const BEEP_SECONDS := 0.07

@export var settings: DetectionSettings


func _ready() -> void:
	stream = make_beep()


## React to one DangerPulse pulse.
func play_tier(tier: int) -> void:
	if settings == null or tier <= 0:
		return
	pitch_scale = settings.beep_pitches[tier - 1]
	volume_db = settings.beep_volumes_db[tier - 1]
	play()


static func make_beep() -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * BEEP_SECONDS)
	var data := PackedByteArray()
	data.resize(sample_count * 2)   # 2 bytes per 16-bit sample
	var fade := int(MIX_RATE * 0.008)
	for i in sample_count:
		var envelope := minf(1.0, minf(float(i) / fade, float(sample_count - i) / fade))
		var value := sin(TAU * BEEP_HZ * i / MIX_RATE) * envelope * 0.6
		data.encode_s16(i * 2, int(value * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
