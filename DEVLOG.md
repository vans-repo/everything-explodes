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

## 2026-11-29 — Cloud workflow: work away from the laptop
**Phase:** Tooling (between greybox build and greybox playtest)
**Type:** Build

### Changed
- `tools/setup_linux.sh`: installs Godot 4.7.2 for Linux into `~/.local/godot`, puts `godot` on the PATH, and with `--templates` adds only the web export templates. It is safe to run again. It is meant as the setup script for a Claude Code cloud environment, and the CI workflow uses it too.
- `.github/workflows/web.yml`: GitHub Actions. On every push to any branch, it installs Godot, runs the headless tests, exports the web build, injects the loading diagnostics and attaches the build to the run as a downloadable zip.
- README: a "Working from anywhere" section.

### Why
- The developer wants to keep working when away from the laptop. The GitHub repo is the shared source of truth. Cloud sessions push branches, and the laptop pulls them, so nothing is tied to one machine.
- With CI, a change made in the cloud gets the same tests and build as one made on the laptop.

### GDD sections affected
- none

### Tested
- Download URLs for the Linux editor and templates checked (HTTP 200). The template folder name matches the Windows install (`4.7.2.stable`).
- The script and workflow could not run on the Windows laptop (no WSL). The first GitHub Actions run is the real test.

### Open questions / next
- **Hosting decision:** the repo is private, so free GitHub Pages isn't available. Options:
  - itch.io, with a restricted page, via a deploy key stored as a repo secret.
  - Make the repo public and use Pages.
  - Keep downloading the zip from each run.
- A hosted HTTPS URL would also make the overdue phone test easy.

---

## 2026-11-29 — Greybox fun test build
**Phase:** Greybox fun test
**Type:** Design | Code | Test | Build

### Changed
- **Process:** the developer chose to postpone the real-phone test (Phase 0 / Milestone 1) and continue. It is still owed.
- **Developer decisions:**
  - Flagging choices confirmed: no diagonal past a flag's corner; a long press while walking stops the character; no new flag on your own cell; 0.45 s long press.
  - Triggered hazards stay active (recorded in GDD §16).
  - Build both danger meter forms, switchable (GDD §17 item 16 stays open until the developer chooses).
- **Hazards as data:**
  - `HazardDefinition` Resource (`hazards/hazard_definition.gd`) and `floor_mine.tres`. The floor mine is hidden, with detection range 3 and damage 2 (damage is unused until Milestone 3).
  - `HazardCatalog` maps layout symbols to definitions; `m` = floor mine.
  - `GridLevel.hazards` holds the hidden truth. The pathfinder never reads it.
- **Detection** (`detection/detection.gd`):
  - `floor_number`: Minesweeper count of the 8 neighbours, ignoring walls.
  - `danger_tier`: from the nearest hazard within its range, using Chebyshev distance and ignoring walls. Tier 1 is at the edge of range; tier 3 is adjacent or on top.
- **One pulse for beep and meter** (`detection/danger_pulse.gd`):
  - Pulses immediately when the tier changes, then at the tier's interval. The beep and the meter both listen to it, so they cannot differ (rule 5).
  - Tuning (intervals, pitches, volumes, meter strength) lives in `detection/default_detection.tres`.
- **Beep** (`audio/beep_player.gd`): an 880 Hz sine beep generated in code (no audio asset). Pitch and volume rise with the tier.
- **Danger meter** (`detection/danger_meter.gd`, `danger_ring.gd`): form EDGE is a red radial vignette; form RING is a red ring around the character. Both are non-directional.
- **Game rules** (`game.gd`):
  - Entering a cell either registers a hit, or marks the cell visited and chalks its number.
  - A hit stops the character, shows a placeholder blast and a scorch mark, and auto-flags the cell. A hit cell is never "visited".
  - When the tier rises during a route, the character auto-pauses ("Danger rising: paused").
  - Restart resets everything the player learned.
- **Board:** chalk numbers in Minesweeper colours with a white outline; 0 is blank.
- **HUD:** hit counter, plus Meter, Sound and Restart buttons on a second row.
- **Rooms:** four greybox rooms (7×10, 7×10, 10×14, 10×14). The Milestone 1 rooms stay as fixtures for movement tests.
- **Tests:** new `test_detection.gd`. The room validation now also requires a mine-free route from start to exit, and hazard-free start and exit squares. Version 0.2.0.

### Why
- **One shared pulse:** the simplest way to guarantee the audio and visual cues are equivalent.
- **Auto-flagging hit cells:** after a hit, the player knows the hazard is there. Without the flag, route mode would walk them back over it. This is player knowledge, so rule 2 holds. The player can remove the flag.
- **A route paused by a rise stops on the cell where the tier rose**, because the check runs on cell entry. A single step simply arrives, with no pause message.

### GDD sections affected
- Header (v1.2), §16 Greybox Fun Test.

### Tested
- Headless: 37 tests, 171 checks, all pass. They cover:
  - floor numbers, tiers, walls ignored, Chebyshev diagonals, nearest-hazard;
  - pulse timing;
  - the pathfinder walking straight over an unknown mine (rule 2);
  - hits: auto-flag, no chalk, the mine staying active, restart;
  - auto-pause at each tier rise;
  - every room having a mine-free route.
- Browser at 375×812:
  - HUD fits, and the vignette pulses at the start square of room 1 (tier 1);
  - a confirmed route auto-paused where danger rose to tier 2;
  - no console errors.
- **Not tested:** hearing the beep (sound can't be checked here), the ring form in play, and anything on a real phone.

### Open questions / next
- Play the four rooms and answer the gate question: is cautious play interesting, or does creeping forward solve everything?
- Please choose:
  1. The danger meter form (edge or ring).
  2. Whether the detection range of 3 feels right.
  3. Whether the beep timing, pitch and volume feel right (`default_detection.tres`).
  4. Whether chalk numbers are readable on a phone.
- Please confirm:
  1. Hit cells are auto-flagged.
  2. 0 is shown blank.
  3. Auto-pause applies only to routes.
- The real-phone test is still owed.

---

## 2026-11-29 — Laptop load failure: serving the web build
**Phase:** Phase 0 follow-up
**Type:** Build

### Changed
- Added `tools/serve_web.ps1`. It serves `build/web` over http on port 8000. With `-Lan`, it also prints the laptop's address so a phone on the same Wi-Fi can open the build.
- The diagnostics overlay now detects a page opened as a file (`file://`) and says how to serve it instead.
- Added a README section: "Playing the web build locally".

### Why
- The developer reported the build also failed to run on their laptop. The same build runs when served over http. The most likely cause is opening `index.html` directly as a file: browsers block a `file://` page from fetching the `.wasm`/`.pck` files beside it, so Godot hangs on its logo with no message.
- **Confirmed:** the developer had opened the laptop build by double-clicking `index.html`.
- This may also explain the earlier phone failure, depending on how that build was opened.

### GDD sections affected
- None.

### Tested
- Rebuilt: all tests pass (117 checks).
- `serve_web.ps1` started the server, and the game loaded and ran at http://localhost:8000 with no console errors.
- The `file://` case could not be reproduced faithfully: the in-app browser shows local files as static snapshots.

### Open questions / next
- Retest on the laptop with `serve_web.ps1`.
- Retest on the phone via `serve_web.ps1 -Lan` or itch.io. A phone can't open the build as a local file either, so it must be served.

---

## 2026-11-23 — Flagging, and phone-loading diagnostics
**Phase:** Milestone 1 (addition) / Phase 0 follow-up
**Type:** Code | Test | Build

### Changed
- **Developer confirmed** all seven Milestone 1 implementation choices (corner rule, halfway cell entry, tap-while-walking only stops, 1.5× visited preference, 4 cells/s, 1.5 s intro, own-cell tap clears preview).
- **Flagging** (GDD §3.1), brought forward from the MVP list at the developer's request:
  - **Input** (`pointer_input.gd`): holding a press still for 0.45 s requests a flag, and it fires while the finger is still down. The release afterwards is not a tap. A long press with the mouse works too, and right-click is the desktop shortcut. Moving the finger cancels the long press. Press duration now uses frame time, so tests can simulate it exactly.
  - **Pathfinder:** flagged cells are solid, like furniture, so routes never cross them. A second furniture-only grid answers "would a route exist without flags?". A route may start from a flagged cell the player is standing on.
  - **Game rules** (`game.gd`):
    - Flags toggle on any floor cell, but not on furniture, and a new flag can't go on the cell you stand on (removing one is fine).
    - A long press while walking stops the character, like a tap.
    - An open preview is recomputed when a flag changes.
    - Routing to a flagged cell, or when every route crosses a flag, shows a message and a red cross.
    - Stepping onto an adjacent flagged cell is still allowed.
    - Flags clear when the room loads or restarts.
  - **Board:** red pennant marker.
- **Web loading diagnostics** (`tools/web_diagnostics.html`, injected into `index.html` by `build_web.ps1`):
  - Shows any JS error on screen.
  - If the game is still loading after 20 s, it also shows the download progress, user agent, device memory, WebGL2/WebAssembly support and secure-context status.
  - Temporary: remove before release.
- Tests: new `test_flags.gd`. In total, 28 tests and 117 checks.

### Why
- **Phone diagnostics:** on the developer's phone, the Phase 0 build never got past the Godot logo. Godot's own loading screen only reports errors it catches itself, so a stalled download or a mobile-only crash shows nothing. The overlay turns the next phone test into data.
- **Flags as solid cells:** routes also won't cut diagonally past a flag's corner. This is the cautious reading of "never routes through a flagged cell". Step mode ignores flags, so the player is never trapped.
- **Long press fires while still held:** the flag appears under the finger, which tells the player they can let go.

### GDD sections affected
- None. Flagging behaviour follows §3.1. The implementation choices below await confirmation.

### Tested
- Headless: 28 tests, 117 checks, all pass. They cover:
  - long press vs tap, drag cancelling, and right-click;
  - pathfinder avoidance, a flag blocking the only route, and routing from a flag;
  - every game rule above on the real scene, including clearing on restart.
- Browser at 375×812: right-click flags drawn correctly, the preview detoured around two flags, no context menu, no console errors.
- **Not tested:** a real long press on a touch screen, or any real phone.

### Open questions / next
- Upload the new build and open it on the phone. If it sticks on the logo again, screenshot the black diagnostics box after 20 s. Also: which phone and browser, and where is the build hosted?
- Please confirm or change these flag choices:
  1. Routes won't pass diagonally by a flag's corner.
  2. A long press while walking stops the character.
  3. You can't place a new flag on your own cell.
  4. Long press time is 0.45 s.
- Next: the greybox fun test.

---

## 2026-11-23 — Milestone 1: movement prototype
**Phase:** Milestone 1
**Type:** Code | Test | Build

### Changed
- **Phase 0 gate skipped by the developer:** the Phase 0 build did not run on the developer's phone. They chose to continue anyway. The cause has not been investigated yet (no error details so far).
- **Level data** (`levels/level_data.gd`, `levels/rooms/*.tres`):
  - A `LevelData` Resource with a text layout: `.` floor, `#` furniture, `S` start, `E` exit.
  - Two test rooms: A (7×10) and B (14×20).
- **Grid** (`core/grid_level.gd`): parses and validates layouts, converts between cells and world positions, and provides the Chebyshev distance.
- **Pathfinder** (`core/pathfinder.gd`):
  - Uses `AStarGrid2D` with diagonal moves, but never cuts a furniture corner.
  - Unvisited cells cost 1.5× as much as visited ones, so routes prefer proven ground.
  - Step mode uses the same corner rule.
- **Character** (`actors/character.gd`):
  - Moves smoothly at 4 cells/s.
  - Its logical cell changes halfway through each step, and that moment emits `cell_entered`.
  - `stop()` always ends on the logical cell: the character turns back if it was less than halfway, otherwise it finishes the step.
- **Input** (`core/pointer_input.gd`):
  - One layer handles both touch and mouse.
  - A tap is a press under 0.45 s that moves less than 24 units.
  - Long presses are ignored for now; they are reserved for flagging.
  - Pinching or the mouse wheel zooms out to the overview or back in.
- **Camera** (`core/game_camera.gd`):
  - Follows the character with about 7 cells across the short side.
  - Overview fits the whole level.
  - Each level starts with a 1.5 s overview intro, which a tap skips.
  - The zoom is recomputed when the screen rotates.
- **Board view** (`core/board_view.gd`):
  - Greybox drawing of the floor, furniture, start, exit and visited tint.
  - Route preview: unvisited cells are amber, visited cells green, with a line and a ring on the destination.
  - A red cross appears on refused taps.
- **Game scene** (`core/game.tscn` + `game.gd`):
  - Applies the tap rules of GDD §3.1.
  - HUD with Overview/Follow and Next room buttons, a message line and the version number.
  - Replaces the Phase 0 boot screen.
- **Base viewport is now 720×720 (was 720×1280).** On desktop the window still opens at 720×1280 (override).
- The test runner now finds every `tests/test_*.gd` file automatically. New suites: `test_grid_and_paths.gd`, `test_movement.gd`.
- Version 0.1.0.

### Why
- **Square base viewport:** Godot's `expand` mode scales the UI by whichever side is relatively smaller. With a portrait base, landscape UI shrank to about 30% and the buttons became untappable. A square base scales by the short side in both orientations.
- **Cell entry at halfway:** a cell is entered when the character's centre crosses into it. This is the natural reading of "triggers fire when the character enters a cell" (CLAUDE.md rule 1).
- **No corner cutting:** the character would visually clip through furniture otherwise. Step mode and route mode share the rule, so they never disagree.
- **Tapping while walking only stops:** GDD §3.1 says "tapping anywhere stops", so that tap is not also treated as a new destination.

### GDD sections affected
- None. The choices above are implementation details awaiting the developer's confirmation (see below).

### Tested
- Headless: 21 tests, 90 checks, all pass. They cover:
  - layout parsing and rejection of bad layouts;
  - furniture and corner avoidance, and the visited-cell preference;
  - every room being reachable from start to exit;
  - cell entry order, the halfway switch, and both stop cases;
  - the tap and pinch rules, and the zoom maths in both orientations;
  - the intro timer;
  - the full GDD §3.1 tap sequence on the real scene.
- Web build checked in a desktop browser at 375×812 (portrait) and 812×375 (landscape):
  - stepping, preview, confirm, walking, follow camera and visited tint all work;
  - rotation, the overview button and Next room work;
  - no console errors.
- **Not tested on a real phone,** and real multi-touch pinch is untested.

### Open questions / next
- **Phone failure:** what did the phone show (blank page, error text, endless loading)? Which phone, browser and hosting (itch.io or other) did you use? Mobile-first is the target, so this blocks judging "feels responsive on phone".
- Please confirm or change these implementation choices:
  1. No diagonal moves around furniture corners.
  2. A cell counts as entered at the halfway point of a step.
  3. A tap while walking only stops the character.
  4. Visited-route preference 1.5×.
  5. Walking speed 4 cells/s.
  6. Overview intro 1.5 s.
  7. Tapping your own cell clears the preview.
- Flagging (long-press / right-click) is in the MVP but not in Milestone 1's list. Proposal: add it in the greybox fun test, since deduction needs it.
- Next: the greybox fun test (floor numbers, beep, danger meter on 3–5 handmade rooms).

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
