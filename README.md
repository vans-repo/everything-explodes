# Everything Explodes!

A whimsical, top-down environmental puzzle game: Minesweeper-style deduction meets free movement, in everyday rooms where almost anything might explode.

- **Engine:** Godot 4 (GDScript), web export, mobile-first
- **Play builds:** itch.io (link to be added after Phase 0)

## Documents
- [`GDD.md`](GDD.md): Game Design Document, the design authority
- [`CLAUDE.md`](CLAUDE.md): working instructions for Claude Code
- [`DEVLOG.md`](DEVLOG.md): change history, newest first

## Status
Milestone 1 (movement prototype) built. Phase 0 phone check failed and is unresolved (see DEVLOG).

## Building
```powershell
.\tools\build_web.ps1 -Zip   # runs tests, exports build/web, zips for itch.io
```

## Playing the web build locally
Don't double-click `build/web/index.html`: browsers block a page opened as a file from loading the game engine, so it hangs on the Godot logo. Serve it instead:
```powershell
.\tools\serve_web.ps1        # then open http://localhost:8000
.\tools\serve_web.ps1 -Lan   # also prints an address a phone on the same Wi-Fi can open
```
Alternatively, open the project in the Godot editor and use the **Run in Browser** button (top right, next to Play).

## Working from anywhere
GitHub is the shared copy. Work can happen on the laptop or in a Claude Code cloud session (claude.ai/code, or the Claude mobile app), and the two stay in step through git.

- **Cloud sessions:** in the cloud environment's settings, set the setup script to `bash tools/setup_linux.sh`. Each session then has Godot and can run the headless tests:
  `godot --headless --path . --import && godot --headless --path . -s res://tests/run_tests.gd`
- **Every push** (from anywhere) runs GitHub Actions (`.github/workflows/web.yml`). It runs the tests, builds the web version, and attaches it to the run as a zip named `everything-explodes-web` (open the repo's **Actions** tab, then the run).
- **Back on the laptop**, bring in cloud work with `git pull`. If the cloud session left its work on a branch, merge it or open a pull request first.
