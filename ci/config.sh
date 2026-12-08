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

# Build selection. PRODUCT is the lunch target, DEVICE its codename (ruan or dizi).
export PRODUCT="${PRODUCT:-twrp_dizi}"
export DEVICE="${DEVICE:-${PRODUCT#twrp_}}"
export DEVICE_PATH="${DEVICE_PATH:-device/xiaomi/$DEVICE}"
export BUILD_TARGETS="${BUILD_TARGETS:-adbd recoveryimage}"

# Version appended to the image name after UNOFFICIAL:
#   OrangeFox-R12.0-<device>-UNOFFICIAL-<version>-<date>.img
export RUAN_RELEASE_VERSION="${RUAN_RELEASE_VERSION:-v.1.1}"

# Name used in artifact file names (matches DEVICE: ruan or dizi).
export ASSET_DEVICE="${ASSET_DEVICE:-$DEVICE}"

# Build tuning.
export ALLOW_MISSING_DEPENDENCIES=true
export USE_CCACHE="${USE_CCACHE:-1}"
export CCACHE_EXEC="${CCACHE_EXEC:-/usr/bin/ccache}"
export CCACHE_DIR="${CCACHE_DIR:-$HOME/.ccache}"
export CCACHE_MAXSIZE="${CCACHE_MAXSIZE:-20G}"
NPROC="$(nproc --all 2>/dev/null || echo 4)"
export J_VAL="${J_VAL:--j$NPROC}"
