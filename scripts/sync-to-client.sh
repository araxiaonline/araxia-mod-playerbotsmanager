#!/usr/bin/env bash
# Copy addon from this repo (source of truth) into a WowClient Interface/AddOns tree.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/AraxiaPlayerbotsManager"

# Prefer explicit dest; else live Mac Games install; else repo bin/Mac|Win.
DEST="${1:-}"
if [[ -z "$DEST" ]]; then
  if [[ -d "$HOME/Games/World of Warcraft WotLK Araxia/Interface/AddOns" ]]; then
    DEST="$HOME/Games/World of Warcraft WotLK Araxia/Interface/AddOns/AraxiaPlayerbotsManager"
  elif [[ -d "$ROOT/../AraxiaClientWotLK/bin/Mac/Interface/AddOns" ]]; then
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

# Keep repo bin/Mac tree in sync when the live Games install was the target.
BIN_MAC="$ROOT/../AraxiaClientWotLK/bin/Mac/Interface/AddOns/AraxiaPlayerbotsManager"
if [[ "$DEST" != "$BIN_MAC" && -d "$(dirname "$BIN_MAC")" ]]; then
  rsync -a --delete "$SRC/" "$BIN_MAC/"
  echo "Also synced -> $BIN_MAC"
fi
