#!/usr/bin/env bash
# setup_linux.sh — install Godot on a Linux machine with no screen.
#
# Who uses this:
#   * Claude Code cloud sessions (claude.ai/code), so work done away from the
#     laptop can still run the headless tests. Set this as the cloud
#     environment's setup script:   bash tools/setup_linux.sh
#   * The GitHub Actions workflow (.github/workflows/web.yml).
#
# What it does: downloads the official Godot release for Linux into
# ~/.local/godot, and (with --templates) the web export templates into the
# folder Godot looks in. Running it twice is safe: it skips what is there.
# Afterwards, `godot` is on the PATH via ~/.local/bin.
#
# Keep GODOT_VERSION in step with the Windows install the developer uses,
# so the laptop and the cloud build exactly the same thing.

set -euo pipefail

GODOT_VERSION="4.7.2"
RELEASE="${GODOT_VERSION}-stable"
BASE_URL="https://github.com/godotengine/godot/releases/download/${RELEASE}"
INSTALL_DIR="${HOME}/.local/godot"
BIN_DIR="${HOME}/.local/bin"
# Godot looks for templates in a folder named "<version>.stable".
TEMPLATE_DIR="${HOME}/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

WANT_TEMPLATES=0
[[ "${1:-}" == "--templates" ]] && WANT_TEMPLATES=1

mkdir -p "$INSTALL_DIR" "$BIN_DIR"
EXE="${INSTALL_DIR}/Godot_v${RELEASE}_linux.x86_64"

if [[ ! -x "$EXE" ]]; then
	echo "== Downloading Godot ${RELEASE}"
	curl -fsSL -o /tmp/godot.zip "${BASE_URL}/Godot_v${RELEASE}_linux.x86_64.zip"
	unzip -oq /tmp/godot.zip -d "$INSTALL_DIR"
	rm /tmp/godot.zip
	chmod +x "$EXE"
fi
ln -sf "$EXE" "${BIN_DIR}/godot"

if [[ $WANT_TEMPLATES == 1 && ! -f "${TEMPLATE_DIR}/web_nothreads_release.zip" ]]; then
	echo "== Downloading web export templates (large, about 1 GB)"
	curl -fsSL -o /tmp/templates.tpz "${BASE_URL}/Godot_v${RELEASE}_export_templates.tpz"
	# A .tpz is a zip with a "templates/" folder inside. Keep only the web
	# templates: the desktop and mobile ones are most of the size.
	mkdir -p "$TEMPLATE_DIR"
	unzip -oq -j /tmp/templates.tpz 'templates/web*' 'templates/version.txt' -d "$TEMPLATE_DIR"
	rm /tmp/templates.tpz
fi

echo "== Godot ready: $("${BIN_DIR}/godot" --headless --version)"
echo "   Run the tests:  godot --headless --path . --import && godot --headless --path . -s res://tests/run_tests.gd"
