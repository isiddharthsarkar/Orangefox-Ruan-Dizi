#!/usr/bin/env bash
# Shared defaults for local and CI builds. Source this file; do not run it.

CI_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# OrangeFox branch to sync: 12.1 (default), 14.1 or 16.0.
FOX_BRANCH="${FOX_BRANCH:-12.1}"
FOX_BRANCH="${FOX_BRANCH#fox_}"
export FOX_BRANCH

# Where the OrangeFox source tree lives.
export FOX_ROOT="${FOX_ROOT:-$CI_ROOT/fox}"
export FOX_SOURCE="${FOX_SOURCE:-$FOX_ROOT/fox_$FOX_BRANCH}"

# Device tree location inside the source tree. The tree is unified for
# ruan/dizi (product RUAN-DIZI).
export DEVICE_PATH="${DEVICE_PATH:-device/xiaomi/ruan_dizi}"

# Build selection. PRODUCT is the lunch target, DEVICE its codename.
export PRODUCT="${PRODUCT:-twrp_ruan_dizi}"
export DEVICE="${DEVICE:-${PRODUCT#twrp_}}"
export BUILD_TARGETS="${BUILD_TARGETS:-adbd recoveryimage}"

# Version appended to the image name after UNOFFICIAL:
#   OrangeFox-R12.0-<device>-<date>-UNOFFICIAL-<version>.img
export RUAN_RELEASE_VERSION="${RUAN_RELEASE_VERSION:-1.0}"

# Name used in artifact file names. Build identifiers use ruan_dizi (no
# hyphen), but the published files are labelled RUAN-DIZI.
export ASSET_DEVICE="${ASSET_DEVICE:-RUAN-DIZI}"

# Build tuning.
export ALLOW_MISSING_DEPENDENCIES=true
export USE_CCACHE="${USE_CCACHE:-1}"
export CCACHE_EXEC="${CCACHE_EXEC:-/usr/bin/ccache}"
export CCACHE_DIR="${CCACHE_DIR:-$RUNNER_TEMP/.ccache}"
export CCACHE_MAXSIZE="${CCACHE_MAXSIZE:-20G}"
NPROC="$(nproc --all 2>/dev/null || echo 4)"
export J_VAL="${J_VAL:--j$NPROC}"
