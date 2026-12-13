#!/usr/bin/env bash
set -euo pipefail

# Prints one random JLPT N5 word from ~/jp-vocab.txt for GNOME top-bar extensions (Executor / Argos)
# or desktop notifications (notify-send).

VOCAB_FILE="${JP_VOCAB_FILE:-$HOME/jp-vocab.txt}"

if [ ! -f "$VOCAB_FILE" ]; then
    echo "jp-vocab.txt not found"
    exit 0
fi

LINE="$(grep -v -E '^\s*(#|$)' "$VOCAB_FILE" | shuf -n 1 || true)"
if [ -z "$LINE" ]; then
    echo "No words in $VOCAB_FILE"
    exit 0
fi

JP="$(printf '%s' "$LINE" | awk -F'|' '{print $1}')"
ROMAJI="$(printf '%s' "$LINE" | awk -F'|' '{print $2}')"
MEANING="$(printf '%s' "$LINE" | awk -F'|' '{print $3}')"

if [ "${1:-}" = "--notify" ]; then
    EX1="$(printf '%s' "$LINE" | awk -F'|' '{print $4}' | awk -F';;' '{print $1}')"
    BODY="$ROMAJI — $MEANING"
    if [ -n "$EX1" ]; then
        BODY="$BODY\n$EX1"
    fi
    notify-send -a "Japanese Vocab Card" "$JP" "$(printf '%b' "$BODY")"
else
    printf '%s (%s) — %s\n' "$JP" "$ROMAJI" "$MEANING"
fi
