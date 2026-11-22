# Everything Explodes! — Devlog

Newest entries first. Each entry records what changed, why, and what's next.

---

## Entry template

```
## YYYY-MM-DD — Short title
**Phase:** (e.g. Phase 0 / Milestone 1)
**Type:** Design | Code | Test | Art | Build

### Changed
- What was done.

### Why
- The reason, especially for design or architecture choices.

### GDD sections affected
- §x.x (or "none")

### Tested
- How it was checked (automated tests, phone build, desktop).

### Open questions / next
- Decisions needed from the developer, and the next step.
```

---

## 2026-11-23 — Phase 0: project foundations
**Phase:** Phase 0
**Type:** Code | Build | Test

### Changed
- Created the Godot 4.7.2 project (`project.godot`):
  - GDScript only, using the Compatibility renderer on both desktop and mobile.
  - Base viewport is 720×1280 (portrait-first) with `canvas_items` stretch and `expand` aspect, so any screen shape is filled and nothing is letterboxed.
  - Orientation follows the device sensor, so the game runs in both portrait and landscape.
  - ETC2/ASTC texture compression is enabled for mobile.
- Created the folder layout from `CLAUDE.md`. Empty folders hold a `.gitkeep`.
- Added a boot scene (`core/main.tscn` + `main.gd`). It is a diagnostic screen showing:
  - the version, renderer, platform, and screen and game-view sizes;
  - the last input type, plus a dot at each tap (orange for touch, blue for mouse).
- Added a headless test runner (`tests/run_tests.gd`) and the Phase 0 checks (`tests/test_project_setup.gd`).
- Added a Web export preset (`export_presets.cfg`) with threads off.
- Added `tools/build_web.ps1`, which runs the tests, then exports to `build/web/`. With `-Zip`, it also writes an itch.io zip.
- Added a placeholder icon (`icon.svg`).

### Why
- **Threads off:** a threaded web build needs the host to send COOP/COEP headers. A non-threaded build runs on any static host, including itch.io, with no setup. Our game logic is light, so threads give no benefit.
- **Home-made test runner:** about 60 lines with no addon to install or learn. We can move to GUT or gdUnit4 if the tests outgrow it.
- **Diagnostic boot screen:** the Phase 0 criterion is "an empty scene loads on a phone". Showing the screen size and the touch/mouse path also checks orientation handling and input early, before Milestone 1 builds the unified input layer.
- **Emulated mouse clicks:** `emulate_mouse_from_touch` stays on (Godot's default). The boot screen ignores the emulated mouse click so that one tap counts once. Milestone 1 will design the real input layer.

### GDD sections affected
- None.

### Tested
- Headless tests: 5 tests, 20 checks, all pass.
- Web export succeeds. The `.wasm` is about 39.5 MB uncompressed; hosts normally serve it gzipped.
- The build was served locally and loaded in a desktop browser at desktop and 375×812 phone sizes. Click input registered, and the console showed no errors.
- **Not yet tested on a real phone** (this needs hosting; see below).

### Open questions / next
- **Hosting:** the README says itch.io. The developer needs to create the itch.io project, then upload `build/everything-explodes-web.zip`, or set up `butler` for scripted uploads.
- Then test on a real Android phone (and iOS Safari if possible): the boot screen should load, rotate, and show orange dots on tap.
- Next: Milestone 1, once Phase 0 passes on a phone.

---

## 2026-11-22 — Flagging confirmed
**Phase:** Pre-production
**Type:** Design

### Changed
- Added Minesweeper-style flags:
  - Long-press (touch) or right-click (desktop) flags or unflags a cell.
  - The pathfinder never routes through flagged cells.
  - Step mode can still step onto a flagged cell deliberately.
  - Flags reveal nothing and clear when the level restarts.

### Why
- Route mode couldn't know which cells the player suspected, so a long route could cross a spotted hidden mine. Flags let the player's own deductions steer the pathfinder without it using hidden information.

### GDD sections affected
- §3.1, §7.0, §15, §17 (item 15 resolved).

### Tested
- Not applicable: design only.

### Open questions / next
- Next: Phase 0.

---

## 2026-11-22 — Design review, GDD v1.1
**Phase:** Pre-production
**Type:** Design

### Changed
- **Engine:** Godot 4 with GDScript, web export, mobile-first and responsive. Chosen over Phaser for familiarity, its visual editor and the option of a native Android export later.
- **Movement:** hybrid model.
  - Tapping an adjacent square steps there immediately.
  - Tapping a distant square shows a path preview (unproven squares tinted amber); tapping again confirms.
  - The character auto-pauses when danger rises.
  - The pathfinder prefers visited squares.
- **Floor vs furniture:** floor objects are walkable and can be contact hazards; furniture blocks movement.
- **Information model:**
  - Minesweeper-style floor numbers (hazards in the 8 surrounding cells), kept as chalk marks.
  - The beep becomes a nearest-hazard early warning, about 3 cells, Chebyshev distance, ignoring walls.
- **Accessibility:** a non-directional danger meter mirrors the beep. Glow and shimmer become supplementary.
- **Pressure:** four sources introduced gradually — tight detection/activation gaps, hazards masking each other, proximity hazards in corridors, star ratings.
- **Retries:**
  - The layout stays the same until the level is cleared.
  - Scorch marks show where you were hit before.
  - A no-death clear earns a star.
- **Levels:** a fixed set, identical for all players. The generator becomes an offline design tool (generate, validate, score, playtest, freeze seeds). Teaching levels are handmade. Endless mode is deferred.
- **Camera:** follows the player; about 7 cells across the short side of the screen; both orientations; overview at level start plus zoom-out.
- **Grid:** rectangular levels: 7×10, 10×14, 14×20.
- **Damage:** catastrophic hazards are reserved for boss levels, with rewards to match.
- **MVP hazards:** cushion (1), toy bricks (1), lumpy rug (2), floor mine (2, hidden).
- **Roadmap:** added Phase 0 (foundations) and a greybox fun test, plus two playtest gates. The core loop is proven on handmade levels before the generator is built.
- **Art:** placeholders now; probably AI-generated later.

### Why
- The design review found the following:
  - Contact hazards on furniture could never be touched, because the pathfinder routes around furniture.
  - Tap-to-move could walk players into hidden hazards on routes they didn't choose.
  - Unlimited time made cautious creeping the best strategy.
  - Audio and visual cues carried different information.
  - Procedural generation in the MVP didn't help answer whether the core loop is fun.

### GDD sections affected
- Header, §1.1, §3.1, §3.2, §3.3, §4.4 (new), §5.1, §6.2, §6.3, §6.3.1 (new), §6.4, §7.0 (new), §7.1, §7.2, §8.2, §8.4, §11.2, §13, §14.0 (new), §15, §16, §17, §18.

### Tested
- Not applicable: design only.

### Open questions / next
- Flagging suspected hazards: resolved in the next entry.
- Form of the danger meter: to be chosen during the greybox fun test.
- Next: Phase 0 (project setup, first web build on a phone).
