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
