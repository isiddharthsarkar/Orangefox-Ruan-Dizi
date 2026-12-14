#!/usr/bin/env bash
#
# Stage 2: compile
# Runs in the same job as stage 1/3 so they share the source checkout.
# Parallelism comes from the workflow J_VAL (-j2 for 14.1/16.0, -j4 for
# 12.1); Android 14's soong analysis peak is tamed by GOMEMLIMIT + swap.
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

# Cap the Go runtime's heap (soong_build is a Go binary and its graph
# analysis is the peak-RAM phase that OOMs the free runner at 99% of
# bootstrap): GOMEMLIMIT makes Go GC aggressively instead of ballooning.
if [ "$FOX_BRANCH" = "16.0" ]; then
    # 16.0's analysis live-heap is larger, but 6GiB cap + -j3 starved the
    # runner agent (run 49145936894 lost communication). Back to the
    # proven 4GiB cap that survived analysis in run 49099709219.
    export GOMEMLIMIT="${GOMEMLIMIT:-4GiB}"
else
    export GOMEMLIMIT="${GOMEMLIMIT:-5GiB}"
fi
export GOGC="${GOGC:-50}"
echo "I: GOMEMLIMIT=$GOMEMLIMIT GOGC=$GOGC"

# Single mka invocation. (An earlier split ran `mka nothing` first to
# "pre-warm" analysis, but run 49127660126 proved soong re-analyzes on
# EVERY mka call - 41 min repeated - because the requested target set
# differs. The analysis peak is one Go process; instead of splitting,
# it is tamed by GOMEMLIMIT above + swap in the workflow.)
# shellcheck disable=SC2086
mka ${BUILD_TARGETS} ${J_VAL}

echo "I: compile complete"
