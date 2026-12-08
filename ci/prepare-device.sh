#!/usr/bin/env bash
#
# Copy this device tree into the OrangeFox source checkout and stage the
# device prebuilts (kernel, modules, touch firmware).
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

[ -d "$FOX_SOURCE" ] || { echo "E: $FOX_SOURCE not found - run ci/sync-sources.sh first" >&2; exit 1; }

bash "$ROOT/scripts/fetch-prebuilts.sh"

DEST="$FOX_SOURCE/$DEVICE_PATH"
mkdir -p "$(dirname "$DEST")"

if command -v rsync >/dev/null; then
    rsync -a --delete \
        --exclude '.git' --exclude '.ccache' --exclude 'fox' --exclude 'out' --exclude 'artifacts' \
        "$ROOT/" "$DEST/"
else
    rm -rf "$DEST"
    mkdir -p "$DEST"
    (cd "$ROOT" && tar --exclude=.git --exclude=.ccache --exclude=fox --exclude=out --exclude=artifacts -cf - .) | (cd "$DEST" && tar -xf -)
fi

echo "I: device tree installed at $DEST"
