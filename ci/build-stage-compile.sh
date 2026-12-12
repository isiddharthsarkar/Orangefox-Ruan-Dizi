#!/usr/bin/env bash
#
# Stage 2: compile
# Runs in the same job as stage 1/3 so they share the source checkout.
# Uses -j2 on the 2-core free runner to avoid OOM during Android 14's
# heavy soong/ninja compile.
#
# NOTE: envsetup.sh must be re-sourced here because `mka` is a shell
# function defined by it, and shell functions don't carry across
# separate bash processes (each stage runs in its own process).
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

[ -d "$FOX_SOURCE" ] || { echo "E: $FOX_SOURCE not found - run ci/sync-sources.sh first" >&2; exit 1; }

cd "$FOX_SOURCE"

echo "=== STAGE 2/3: compile ($BUILD_TARGETS with $J_VAL) ==="
echo "FOX_BRANCH=$FOX_BRANCH"
free -h || true
nproc --all || true

# Re-source envsetup.sh so the `mka` shell function is available (it's not
# an executable binary, so it doesn't carry across stage boundaries).
# Re-run lunch so TARGET_PRODUCT and friends are set for this process.
set +eu
export FOX_BUILD_DEVICE="${FOX_BUILD_DEVICE:-$DEVICE}"
# shellcheck disable=SC1091
source build/envsetup.sh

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

echo "I: compile complete"
