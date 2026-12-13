#!/usr/bin/env bash
set -euo pipefail

# Builds release archives for all platforms into dist/ (gitignored).
# - KDE Plasma 6 (.plasmoid) [Released]
# - Linux / GNOME / Ubuntu (.tar.gz) [Experimental]
# - Windows (.zip with double-click .bat launcher) [Experimental]
# - macOS (.zip with double-click .command launcher) [Experimental]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION="$(python3 -c "import json; print(json.load(open('$REPO_ROOT/metadata.json'))['KPlugin']['Version'])")"
DIST="$REPO_ROOT/dist"
STAGE="$REPO_ROOT/build/stage"

rm -rf "$STAGE"
mkdir -p "$DIST" "$STAGE"

# 1. KDE Plasma 6 (.plasmoid)
"$SCRIPT_DIR/package-plasmoid.sh"

# 2. Linux / GNOME / Ubuntu (Experimental)
LINUX_DIR="$STAGE/JapaneseVocabCard-Linux"
mkdir -p "$LINUX_DIR/contents/data"
cp "$REPO_ROOT/platforms/desktop-app/jp_vocab_app.py" "$LINUX_DIR/"
cp "$REPO_ROOT/contents/data/jp-vocab.txt" "$LINUX_DIR/contents/data/"
cp "$REPO_ROOT/platforms/gnome/jp-vocab-gnome.sh" "$LINUX_DIR/"
cp "$REPO_ROOT/platforms/gnome/install-gnome.sh" "$LINUX_DIR/"
cp "$REPO_ROOT/docs/GNOME-LINUX.md" "$LINUX_DIR/README-LINUX.md"
cp "$REPO_ROOT/LICENSE" "$LINUX_DIR/"
cat > "$LINUX_DIR/run-linux.sh" <<'EOF'
#!/usr/bin/env bash
cd "$(dirname "$0")"
exec python3 jp_vocab_app.py
EOF
chmod +x "$LINUX_DIR/run-linux.sh" "$LINUX_DIR/jp-vocab-gnome.sh" "$LINUX_DIR/install-gnome.sh"
tar -C "$STAGE" -czf "$DIST/JapaneseVocabCard-Linux-Experimental-${VERSION}.tar.gz" "JapaneseVocabCard-Linux"

# 3. Windows (Experimental)
WIN_DIR="$STAGE/JapaneseVocabCard-Windows"
mkdir -p "$WIN_DIR/contents/data"
cp "$REPO_ROOT/platforms/desktop-app/jp_vocab_app.py" "$WIN_DIR/"
cp "$REPO_ROOT/contents/data/jp-vocab.txt" "$WIN_DIR/contents/data/"
cp "$REPO_ROOT/docs/WINDOWS.md" "$WIN_DIR/README-WINDOWS.md"
cp "$REPO_ROOT/LICENSE" "$WIN_DIR/"
cat > "$WIN_DIR/Run-JapaneseVocabCard.bat" <<'EOF'
@echo off
cd /d "%~dp0"
where pythonw >nul 2>nul
if %errorlevel%==0 (
    start "" pythonw jp_vocab_app.py
) else (
    python jp_vocab_app.py
)
EOF
(cd "$STAGE" && zip -qr "$DIST/JapaneseVocabCard-Windows-Experimental-${VERSION}.zip" "JapaneseVocabCard-Windows")

# 4. macOS (Experimental)
MAC_DIR="$STAGE/JapaneseVocabCard-macOS"
mkdir -p "$MAC_DIR/contents/data"
cp "$REPO_ROOT/platforms/desktop-app/jp_vocab_app.py" "$MAC_DIR/"
cp "$REPO_ROOT/contents/data/jp-vocab.txt" "$MAC_DIR/contents/data/"
cp "$REPO_ROOT/docs/MACOS.md" "$MAC_DIR/README-MACOS.md"
cp "$REPO_ROOT/LICENSE" "$MAC_DIR/"
cat > "$MAC_DIR/Run-JapaneseVocabCard.command" <<'EOF'
#!/usr/bin/env bash
cd "$(dirname "$0")"
exec python3 jp_vocab_app.py
EOF
chmod +x "$MAC_DIR/Run-JapaneseVocabCard.command"
(cd "$STAGE" && zip -qr "$DIST/JapaneseVocabCard-macOS-Experimental-${VERSION}.zip" "JapaneseVocabCard-macOS")

rm -rf "$STAGE"
ls -lh "$DIST"
