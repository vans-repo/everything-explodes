# build_web.ps1 — run the tests, then export the web build to build/web/.
#
# Usage (from the project folder, in PowerShell):
#   .\tools\build_web.ps1
#   .\tools\build_web.ps1 -Godot "C:\path\to\Godot_v4.7.2-stable_win64_console.exe"
#   .\tools\build_web.ps1 -Zip      # also writes build/everything-explodes-web.zip for itch.io
#
# Why the "_console" exe: it prints Godot's output into this terminal and
# returns a real exit code, so we can stop if the tests fail.
# Why threads are off in the export preset: a threaded web build needs the
# host to send special security headers (COOP/COEP). A non-threaded build
# runs on any static host, including itch.io, with no setup.

param(
    [string]$Godot = $env:GODOT,
    [switch]$Zip
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

if (-not $Godot) {
    $Godot = Join-Path $env:USERPROFILE "Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
}
if (-not (Test-Path $Godot)) {
    throw "Godot not found at '$Godot'. Pass -Godot <path> or set the GODOT environment variable."
}

Write-Host "== Importing assets"
& $Godot --headless --path $root --import | Out-Null

Write-Host "== Running tests"
& $Godot --headless --path $root -s res://tests/run_tests.gd
if ($LASTEXITCODE -ne 0) { throw "Tests failed; not exporting." }

Write-Host "== Exporting web build"
New-Item -ItemType Directory -Force (Join-Path $root "build\web") | Out-Null
& $Godot --headless --path $root --export-release "Web" "build/web/index.html"
if ($LASTEXITCODE -ne 0) { throw "Export failed." }

# Temporary phone-testing aid: inject tools/web_diagnostics.html into the
# page's <head>, so a stuck load or JS error shows a message on screen.
# Remove this step before release.
$indexPath = Join-Path $root "build\web\index.html"
$diagnostics = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot "web_diagnostics.html"))
$page = [System.IO.File]::ReadAllText($indexPath)
$page = $page.Replace("</head>", $diagnostics + "</head>")
[System.IO.File]::WriteAllText($indexPath, $page, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "== Injected loading diagnostics"

if ($Zip) {
    $zipPath = Join-Path $root "build\everything-explodes-web.zip"
    Compress-Archive -Path (Join-Path $root "build\web\*") -DestinationPath $zipPath -Force
    Write-Host "== Zipped for itch.io: $zipPath"
}

Write-Host "== Done: build\web\index.html"
Write-Host "   Test locally: python -m http.server 8000 --directory build/web  then open http://localhost:8000"
