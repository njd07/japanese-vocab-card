#!/usr/bin/env bash
set -euo pipefail

# Cross-distro KDE Plasma 6 installer for Japanese Vocab Card (org.nrishan.jpvocab)
# Description: Learn Vocabs for JLPT N5

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PLASMOID_ID="org.nrishan.jpvocab"
TARGET_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$PLASMOID_ID"

echo "==> Installing $PLASMOID_ID (Learn Vocabs for JLPT N5)"

if command -v kpackagetool6 >/dev/null 2>&1; then
    if kpackagetool6 -t Plasma/Applet --show "$PLASMOID_ID" >/dev/null 2>&1; then
        echo "==> Existing installation found, upgrading..."
        kpackagetool6 -t Plasma/Applet -u "$REPO_ROOT"
    else
        echo "==> Installing via kpackagetool6..."
        kpackagetool6 -t Plasma/Applet -i "$REPO_ROOT"
    fi
else
    echo "==> kpackagetool6 not found; copying directly to $TARGET_DIR"
    mkdir -p "$TARGET_DIR"
    cp -r "$REPO_ROOT/metadata.json" "$REPO_ROOT/contents" "$TARGET_DIR/"
fi

if [ ! -f "$HOME/jp-vocab.txt" ]; then
    cp "$REPO_ROOT/contents/data/jp-vocab.txt" "$HOME/jp-vocab.txt"
    echo "==> Created starter vocabulary list at ~/jp-vocab.txt"
else
    echo "==> Keeping existing ~/jp-vocab.txt untouched"
fi

echo "==> Done! Right-click your desktop -> Enter Edit Mode -> Add Widgets -> search 'Japanese Vocab Card'."
echo "    If updating, restart Plasma with: systemctl --user restart plasma-plasmashell.service"
