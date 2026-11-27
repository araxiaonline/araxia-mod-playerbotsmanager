#!/usr/bin/env bash
# Pull addon files from a live Interface/AddOns tree back into this repo.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/AraxiaPlayerbotsManager"

SRC="${1:-}"
if [[ -z "$SRC" ]]; then
  if [[ -d "$ROOT/../AraxiaClientWotLK/bin/Mac/Interface/AddOns/AraxiaPlayerbotsManager" ]]; then
    SRC="$ROOT/../AraxiaClientWotLK/bin/Mac/Interface/AddOns/AraxiaPlayerbotsManager"
  else
    echo "usage: $0 /path/to/Interface/AddOns/AraxiaPlayerbotsManager" >&2
    exit 1
  fi
fi

rsync -a --delete \
  --exclude '.git' \
  --exclude '*.bak' \
  "$SRC/" "$DEST/"
echo "Synced $SRC -> $DEST"
