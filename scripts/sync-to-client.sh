#!/usr/bin/env bash
# Copy addon from this repo (source of truth) into a WowClient Interface/AddOns tree.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/AraxiaPlayerbotsManager"

# Prefer explicit dest; else Mac bring-up symlink; else Windows-style relative.
DEST="${1:-}"
if [[ -z "$DEST" ]]; then
  if [[ -d "$ROOT/../AraxiaClientWotLK/bin/Mac/Interface/AddOns" ]]; then
    DEST="$ROOT/../AraxiaClientWotLK/bin/Mac/Interface/AddOns/AraxiaPlayerbotsManager"
  elif [[ -d "$ROOT/../AraxiaClientWotLK/bin/Win/Interface/AddOns" ]]; then
    DEST="$ROOT/../AraxiaClientWotLK/bin/Win/Interface/AddOns/AraxiaPlayerbotsManager"
  else
    echo "usage: $0 /path/to/Interface/AddOns/AraxiaPlayerbotsManager" >&2
    exit 1
  fi
fi

mkdir -p "$(dirname "$DEST")"
rsync -a --delete "$SRC/" "$DEST/"
echo "Synced $SRC -> $DEST"
