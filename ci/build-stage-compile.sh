#!/usr/bin/env bash
#
# Stage 2: compile
# Runs in the same job as stage 1/3 so they share the source checkout.
# Uses -j2 on the 2-core free runner to avoid OOM during Android 14's
# heavy soong/ninja compile.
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

# shellcheck disable=SC2086
mka ${BUILD_TARGETS} ${J_VAL}

echo "I: compile complete"
