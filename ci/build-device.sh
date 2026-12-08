#!/usr/bin/env bash
#
# Build one device: PRODUCT=twrp_ruan (or twrp_dizi) ci/build-device.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

[ -d "$FOX_SOURCE" ] || { echo "E: $FOX_SOURCE not found - run ci/sync-sources.sh first" >&2; exit 1; }

cd "$FOX_SOURCE"

if [ "$USE_CCACHE" = 1 ] && [ -x "$CCACHE_EXEC" ]; then
    "$CCACHE_EXEC" -M "$CCACHE_MAXSIZE"
fi

# shellcheck disable=SC1091
source build/envsetup.sh
lunch "${PRODUCT}-eng"

# shellcheck disable=SC2086
mka ${BUILD_TARGETS} ${J_VAL}

OUT="$FOX_SOURCE/out/target/product/$DEVICE"
echo "I: build output:"
ls -l "$OUT/recovery.img"
