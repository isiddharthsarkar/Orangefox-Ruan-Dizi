#!/usr/bin/env bash
#
# Stage 1: envsetup + lunch
# Runs in the same job as the other stages so they share the source checkout.
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

[ -d "$FOX_SOURCE" ] || { echo "E: $FOX_SOURCE not found - run ci/sync-sources.sh first" >&2; exit 1; }

cd "$FOX_SOURCE"

echo "=== STAGE 1/3: envsetup + lunch ==="
echo "FOX_BRANCH=$FOX_BRANCH PRODUCT=$PRODUCT DEVICE=$DEVICE"

set +eu
# envsetup.sh and the build system are not written for `set -u`.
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
echo "I: lunch selected $PRODUCT (TARGET_PRODUCT=$TARGET_PRODUCT)"
