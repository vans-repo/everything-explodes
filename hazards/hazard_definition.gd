# hazard_definition.gd — the data describing one KIND of hazard.
#
# WHAT THIS IS
#   A custom Resource (see levels/level_data.gd for what Resources are).
#   One .tres file per hazard type lives in hazards/defs/. The game code
#   never hard-codes "a mine does X": it reads these fields instead
#   (CLAUDE.md rule 7, GDD §14.2). Adding a hazard type should mostly mean
#   adding a .tres file.
#
# HOW IT FITS
#   * Level layouts place hazards by `symbol` (e.g. "m" for a floor mine).
#   * HazardCatalog maps symbols to definitions.
#   * Detection reads `detection_range` to drive the beep and danger meter.
#
# Only the fields the greybox needs exist so far. Fields from GDD §14.2
# such as activation radius, disarmable and explosion behaviour arrive with
# the milestones that use them.

class_name HazardDefinition
extends Resource

## Stable identifier, e.g. "floor_mine".
@export var id := ""
@export var display_name := ""
## One character used in level layouts. Must not clash with . # S E.
@export var symbol := ""
## Hidden hazards have no visible object (GDD §6.4).
@export var hidden := true
## The beep/meter reacts to this hazard within this many cells
## (Chebyshev distance, ignoring walls: GDD §7.1).
@export_range(1, 6) var detection_range := 3
## Hearts lost when triggered (used from Milestone 3; the greybox counts hits).
@export_range(1, 3) var damage := 1
