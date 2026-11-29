# level_data.gd — the saved, hand-editable description of one level.
#
# WHAT THIS IS
#   A custom Resource. Resources are Godot's data objects: they can be saved
#   as .tres text files, edited in the Inspector, and loaded with load().
#   Keeping levels as data (not code) follows CLAUDE.md rule 7 and lets the
#   generator (Milestone 4) later write levels in the very same format.
#
# HOW IT FITS
#   LevelData is only data. GridLevel (core/grid_level.gd) reads it and
#   turns it into something the game can query ("is this cell walkable?").
#
# LAYOUT FORMAT (Milestone 1)
#   One string per row, top row first, one character per cell:
#     .  floor
#     #  furniture / wall (blocks movement)
#     S  start (exactly one)
#     E  exit  (exactly one)
#     m  floor mine (hidden hazard; walkable floor)
#   Hazard symbols come from the HazardDefinition files (hazards/defs/).
#
# `class_name` registers a global type name, so other scripts can write
# `LevelData` as a type and the editor offers it in "New Resource".

class_name LevelData
extends Resource

## Shown briefly when the level starts.
@export var level_name := ""
## Rows of the level, top to bottom. See the legend at the top of this file.
@export var layout := PackedStringArray()
