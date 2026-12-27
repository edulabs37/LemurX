#!/bin/bash
# LemurX: shallow checkout of a pinned official Chromium release (no history).
# Safe to re-run on an existing checkout: a tree already synced to the pinned
# version is left untouched, so a persisted build tree keeps its mtimes and the
# next build stays incremental.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEPOT_TOOLS="${DEPOT_TOOLS:-$ROOT/depot_tools}"
if [ ! -x "$DEPOT_TOOLS/gclient" ]; then
  git clone --depth 1 https://chromium.googlesource.com/chromium/tools/depot_tools.git "$DEPOT_TOOLS"
fi
export PATH="$DEPOT_TOOLS:$PATH"
export DEPOT_TOOLS_UPDATE=0
cd "$(dirname "$0")"
VER=$(sed -n 's/.*src.git@\([0-9.]*\)".*/\1/p' .gclient)
STAMP=src/.lemurx_synced
if [ "$(cat "$STAMP" 2>/dev/null)" = "$VER" ]; then
  echo "FETCH_DONE $VER (already synced)"
  exit 0
fi
if [ ! -d src/.git ]; then
  git clone --depth 1 --branch "$VER" https://chromium.googlesource.com/chromium/src.git src
else
  # Existing checkout of another version: move it to the pinned tag in place.
  git -C src fetch --depth 1 origin "refs/tags/$VER"
  want=$(git -C src rev-parse FETCH_HEAD)
  if [ "$(git -C src rev-parse HEAD)" != "$want" ]; then
    git -C src checkout -f "$want"
  fi
fi
gclient sync --nohooks --no-history -D --shallow -j"$(nproc)"
gclient runhooks
echo "$VER" > "$STAMP"
echo "FETCH_DONE $VER"
