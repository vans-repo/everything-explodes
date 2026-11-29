# detection.gd — the two information layers (GDD §7.0–7.1), as pure maths.
#
# WHAT THIS DOES
#   * floor_number(): how many hazards are in the 8 cells around a cell
#     (Minesweeper rules). The cell itself is not counted. Walls don't
#     matter: a hazard behind a sofa still counts (GDD §7.0).
#   * danger_tier(): the beep / danger-meter level at a cell, from the
#     NEAREST hazard within that hazard's detection range (GDD §7.1).
#     Distance is Chebyshev (diagonals count as 1), ignoring walls.
#       tier 0  = no hazard in range: silence, no meter
#       tier 1  = at the edge of range: slow pulse
#       ...
#       tier MAX_TIER = adjacent (or on top): rapid pulse
#     With the default range of 3: distance 3 -> 1, 2 -> 2, 1 or 0 -> 3.
#
# HOW IT FITS
#   game.gd calls these when the character enters a cell (rule 1: logic is
#   cell-based). DangerPulse turns the tier into timed pulses, which drive
#   BOTH the beep and the danger meter, so they always match (rule 5).
#
# WHY "STATIC" FUNCTIONS
#   These are pure: same inputs, same answer, no hidden state. That makes
#   them trivial to test and safe to reuse later in the level validator.

class_name Detection
extends RefCounted

const MAX_TIER := 3


## Number of hazards in the 8 neighbouring cells.
static func floor_number(level: GridLevel, cell: Vector2i) -> int:
	var count := 0
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			if level.hazards.has(cell + Vector2i(dx, dy)):
				count += 1
	return count


## Danger tier at `cell`: 0 (nothing in range) up to MAX_TIER.
static func danger_tier(level: GridLevel, cell: Vector2i) -> int:
	var nearest_distance := -1
	var nearest_range := 0
	for hazard_cell in level.hazards:
		var definition: HazardDefinition = level.hazards[hazard_cell]
		var distance := GridLevel.chebyshev(cell, hazard_cell)
		if distance > definition.detection_range:
			continue
		if nearest_distance < 0 or distance < nearest_distance:
			nearest_distance = distance
			nearest_range = definition.detection_range
	if nearest_distance < 0:
		return 0
	return tier_for(nearest_distance, nearest_range)


## Map a distance inside `detection_range` to a tier 1..MAX_TIER.
## The edge of the range is tier 1; adjacent (distance 1) is MAX_TIER.
static func tier_for(distance: int, detection_range: int) -> int:
	if distance > detection_range:
		return 0
	if distance <= 1:
		return MAX_TIER
	# Spread the remaining distances evenly over tiers 1..MAX_TIER-1.
	var steps := maxi(detection_range - 1, 1)
	var fraction := float(detection_range - distance) / float(steps)   # 0 at the edge
	return clampi(1 + int(round(fraction * (MAX_TIER - 1))), 1, MAX_TIER)
