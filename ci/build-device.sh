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

if { [ "$USE_CCACHE" = 1 ] || [ "$USE_CCACHE" = true ]; } && [ -x "$CCACHE_EXEC" ]; then
    "$CCACHE_EXEC" -M "$CCACHE_MAXSIZE"
fi

# envsetup.sh and the build system are not written for `set -u`, and the
# OrangeFox-patched envsetup can return non-zero for benign reasons (an
# unguarded `[ -s ... ] && echo` at the end of orangefox_envsetup). Keep
# errexit/nounset off while sourcing it and while running lunch, then verify
# that lunch actually selected our product.
set +eu
# Export FOX_BUILD_DEVICE so vendorsetup.sh runs its device setup (including
# fetching sm84xx-common) when build/envsetup.sh sources it without arguments.
export FOX_BUILD_DEVICE="${FOX_BUILD_DEVICE:-$DEVICE}"
# shellcheck disable=SC1091
source build/envsetup.sh

# The lunch target carries the platform codename on newer branches:
#   12.1 -> twrp_<device>-eng
#   14.1 -> twrp_<device>-ap2a-eng (falls back to -eng)
#   16.0 -> twrp_<device>-bp2a-eng (falls back to -eng)
if [ "$FOX_BRANCH" = "16.0" ]; then
    lunch "${PRODUCT}-bp2a-eng" || lunch "${PRODUCT}-eng"
elif [ "$FOX_BRANCH" = "14.1" ]; then
    lunch "${PRODUCT}-ap2a-eng" || lunch "${PRODUCT}-eng"
else
    lunch "${PRODUCT}-eng"
fi

set -e
if [ "${TARGET_PRODUCT:-}" != "$PRODUCT" ]; then
    echo "E: lunch did not select $PRODUCT (TARGET_PRODUCT=${TARGET_PRODUCT:-unset})" >&2
    exit 1
fi

# shellcheck disable=SC2086
mka ${BUILD_TARGETS} ${J_VAL}

OUT="$FOX_SOURCE/out/target/product/$DEVICE"
echo "I: build output:"
ls -l "$OUT/recovery.img"
