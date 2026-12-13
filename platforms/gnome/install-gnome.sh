#!/usr/bin/env bash
set -euo pipefail

# Installs the GNOME / generic Linux helper script & optional 1-minute notification timer.
# Reads from ~/jp-vocab.txt (shared across KDE, GNOME, Windows, and macOS).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/contents/data/jp-vocab.txt" ]; then
    REPO_ROOT="$SCRIPT_DIR"
else
    REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
fi
BIN_DIR="$HOME/.local/bin"

mkdir -p "$BIN_DIR"
cp "$SCRIPT_DIR/jp-vocab-gnome.sh" "$BIN_DIR/jp-vocab-gnome.sh"
chmod +x "$BIN_DIR/jp-vocab-gnome.sh"

if [ ! -f "$HOME/jp-vocab.txt" ]; then
    cp "$REPO_ROOT/contents/data/jp-vocab.txt" "$HOME/jp-vocab.txt"
    echo "==> Created ~/jp-vocab.txt"
fi

echo "==> Installed $BIN_DIR/jp-vocab-gnome.sh"
echo "    - For GNOME Top Bar (Executor extension): set command to '$BIN_DIR/jp-vocab-gnome.sh' every 60s."
echo "    - For standalone floating card on GNOME/Linux: run 'python3 $REPO_ROOT/platforms/desktop-app/jp_vocab_app.py'"
