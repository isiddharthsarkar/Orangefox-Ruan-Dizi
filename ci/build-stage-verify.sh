#!/usr/bin/env bash
#
# Stage 3: verify build output
# Runs in the same job as stage 1/2 so they share the source checkout.
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

[ -d "$FOX_SOURCE" ] || { echo "E: $FOX_SOURCE not found - run ci/sync-sources.sh first" >&2; exit 1; }

cd "$FOX_SOURCE"

echo "=== STAGE 3/3: verify output ==="

OUT="$FOX_SOURCE/out/target/product/$DEVICE"
echo "I: build output:"
ls -l "$OUT/recovery.img"

echo "I: build complete"
