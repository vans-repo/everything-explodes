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
