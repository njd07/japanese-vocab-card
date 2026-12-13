#!/usr/bin/env bash
set -euo pipefail

# Packages the KDE Plasma 6 plasmoid into dist/ for KDE Store & GitHub Releases.
# dist/ is gitignored so build archives are never committed to the repository.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION="$(python3 -c "import json; print(json.load(open('$REPO_ROOT/metadata.json'))['KPlugin']['Version'])")"

mkdir -p "$REPO_ROOT/dist"
OUT_FILE="$REPO_ROOT/dist/org.nrishan.jpvocab-${VERSION}.plasmoid"

cd "$REPO_ROOT"
rm -f "$OUT_FILE"
zip -r "$OUT_FILE" metadata.json contents/ LICENSE README.md
echo "==> Built $OUT_FILE"
