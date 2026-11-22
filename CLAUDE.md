# CLAUDE.md — Everything Explodes!

Read this first in every session. It tells you how to work on this project.

## What this project is

*Everything Explodes!* is a whimsical top-down environmental puzzle game in which you deduce where the hazards are. It is inspired by Minesweeper and by Hunter Assassin's movement.

- **Design authority:** `GDD.md`. Follow it. Do not invent major mechanics or silently change design decisions.
- **Change history:** `DEVLOG.md`. Add an entry for every significant change (see "Devlog rules" below).

## Tech stack (decided)

- Godot 4, current stable release. Use the **Compatibility** renderer: it is the only one the web export supports.
- **GDScript only.** Do not use C#: Godot 4 C# projects cannot export to the web.
- Web export, mobile-first and responsive; also fully playable on desktop.
- Grid pathfinding: `AStarGrid2D`.
- Particles: prefer `CPUParticles2D` for mobile web.
- Saves: `user://`.

## Who you're working with

- The developer **tests and directs; Claude writes the code**.
- The developer is **learning Godot from this code**. So:
  - Start every script with a short overview comment: what the system does, how it fits with others, and the key ideas.
  - Comment *why*, not only *what*. Explain Godot-specific concepts (signals, nodes, Resources, `_process` vs `_physics_process`) the first time they appear in a file.
  - Prefer clear, readable code over clever code.
  - In reports, explain significant technical decisions and trade-offs in plain language.

## Core design rules you must not break

1. **Game logic is cell-based. Rendering is smooth.** Triggers, numbers and activation fire when the character enters a cell.
2. **Pathfinding never uses hidden hazard positions.** It may prefer cells the player has visited, and it must avoid cells the player has flagged. Both use player knowledge only.
3. **Floor objects are walkable; furniture blocks movement.** Contact hazards are floor objects.
4. **Floor numbers** count hazards in the 8 surrounding cells. The beep reacts to the nearest hazard within range, using Chebyshev distance and ignoring walls.
5. **Audio and visual information must be equivalent.** The danger meter mirrors the beep exactly. Glow and shimmer are supplementary clues.
6. **Levels are fixed and identical for every player.** The generator is a design tool whose chosen seeds are frozen into a level list. A level's layout is the same on every retry until it is cleared.
7. **Data-driven:** hazards, objects, generation rules and difficulty live in data (custom `Resource` files), not hardcoded logic.
8. **No timers, move limits or action budgets.**
9. Never assume a generated level is solvable just because it was generated: validate it.

## Suggested project layout

Adjust this if a better structure emerges, and record why in the devlog.

```
res://
  core/        # game state, level manager, grid, pathfinding
  actors/      # character controller
  hazards/     # hazard behaviours + hazard Resource definitions
  detection/   # floor numbers, beep, danger meter
  levels/      # level data, templates, handmade levels
  generation/  # generator, validator, candidate scoring (tools)
  fx/          # explosions, particles, shaders
  ui/          # HUD, hearts, menus, screens
  audio/
  tests/       # automated tests (run headless)
```

## How to work

Develop incrementally. Follow the phase order in `GDD.md` §16, including the two playtest gates.

For each phase:
1. Explain the intended implementation, and the systems it touches and depends on.
2. Implement it.
3. Test it: automated tests where possible (run headless), plus a web build the developer checks on a real phone.
4. Report what works and what remains incomplete.
5. List any design decisions that need the developer's input. Never invent answers to items in `GDD.md` §17.
6. Add a devlog entry.

Do not start a more complex phase while the previous one has unresolved core functionality. Do not implement deferred features early.

## Devlog rules

- Add a new entry at the **top** of `DEVLOG.md` for each work session or significant change.
- Use the entry template in the devlog.
- Record design changes as well as code changes, and note which GDD sections changed.
- When a design decision is made, update `GDD.md` and mark the changed section with the version.
