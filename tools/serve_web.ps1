# serve_web.ps1 — serve the web build locally so it can be played in a browser.
#
# Usage (from the project folder, in PowerShell):
#   .\tools\serve_web.ps1            # then open http://localhost:8000
#   .\tools\serve_web.ps1 -Lan       # also reachable from a phone on the same Wi-Fi
#
# WHY THIS IS NEEDED
#   Double-clicking build\web\index.html opens it as a file:// page.
#   Browsers forbid a file:// page from fetching the .wasm and .pck files
#   next to it, so Godot sits on its logo forever. Serving the folder over
#   http:// (like a real web host does) fixes that.
#
# NOTE ON -Lan
#   A phone can open http://<this-laptop's-IP>:8000. Our build doesn't use
#   threads, so plain http works for testing. Windows may ask to allow
#   Python through the firewall; allow it on private networks only.
#   Press Ctrl+C to stop the server.

param(
    [int]$Port = 8000,
    [switch]$Lan
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$web = Join-Path $root "build\web"

if (-not (Test-Path (Join-Path $web "index.html"))) {
    throw "No build found. Run .\tools\build_web.ps1 first."
}
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    throw "Python is needed to serve the files. Install it from python.org, or use Godot's 'Run in Browser' button instead."
}

$bind = if ($Lan) { "0.0.0.0" } else { "127.0.0.1" }
Write-Host "Serving $web"
Write-Host "Open http://localhost:$Port in your browser."
if ($Lan) {
    $ips = Get-NetIPAddress -AddressFamily IPv4 |
        Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" } |
        Select-Object -ExpandProperty IPAddress
    foreach ($ip in $ips) { Write-Host "From a phone on the same Wi-Fi: http://${ip}:$Port" }
}
Write-Host "Press Ctrl+C to stop."
python -m http.server $Port --bind $bind --directory $web
