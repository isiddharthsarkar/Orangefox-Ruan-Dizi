#!/usr/bin/env bash
#
# Build one device: PRODUCT=twrp_ruan (or twrp_dizi) ci/build-device.sh
#
# Convenience wrapper that runs all 3 stages sequentially. CI calls the
# individual stage scripts as separate workflow steps for granular
# failure isolation; locally this script does the same thing in one go.
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

set -e
"$ROOT/ci/build-stage-envsetup.sh"
"$ROOT/ci/build-stage-compile.sh"
"$ROOT/ci/build-stage-verify.sh"

echo "I: build complete"
