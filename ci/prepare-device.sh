#!/usr/bin/env bash
#
# Copy this device tree into the OrangeFox source checkout and stage the
# device prebuilts (kernel, modules, touch firmware).
#
# Also ensures device/xiaomi/sm84xx-common (the OrangeFox SM7435 common tree)
# is present in the source checkout before lunch. repo sync's manifest may
# declare it but fail to populate it, so we clone it explicitly here.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

[ -d "$FOX_SOURCE" ] || { echo "E: $FOX_SOURCE not found - run ci/sync-sources.sh first" >&2; exit 1; }

bash "$ROOT/scripts/fetch-prebuilts.sh"

# Ensure sm84xx-common is present in the source checkout. repo sync can leave
# an empty project dir here, so check for BoardConfigCommon.mk specifically.
COMMON_PATH="$FOX_SOURCE/device/xiaomi/sm84xx-common"
if [ ! -f "$COMMON_PATH/BoardConfigCommon.mk" ]; then
    echo "I: sm84xx-common not present - cloning into $COMMON_PATH"
    rm -rf "$COMMON_PATH"
    git clone --depth 1 -b "fox_${FOX_BRANCH}" https://gitlab.com/OrangeFox/device/sm84xx-common.git "$COMMON_PATH"
    # Pin to the deps.lock commit when building the recorded default
    # branch (the lock entry tracks fox_12.1); PIN_DEPS=0 disables.
    if [ "${PIN_DEPS:-1}" = 1 ] && [ "$FOX_BRANCH" = 12.1 ] && [ -f "$ROOT/deps.lock" ]; then
        common_sha="$(awk '$1 == "sm84xx-common" && $3 ~ /^[0-9a-f]{40}$/ { print $3; exit }' "$ROOT/deps.lock")"
        if [ -n "$common_sha" ]; then
            if git -C "$COMMON_PATH" fetch -q --depth 1 origin "$common_sha" 2>/dev/null \
                && git -C "$COMMON_PATH" checkout -q "$common_sha"; then
                echo "I: pinned sm84xx-common -> $common_sha"
            else
                echo "W: could not fetch pinned sm84xx-common $common_sha - using fox_${FOX_BRANCH} tip" >&2
            fi
        fi
    fi
fi

DEST="$FOX_SOURCE/$DEVICE_PATH"
mkdir -p "$(dirname "$DEST")"

if command -v rsync >/dev/null; then
    rsync -a --delete \
        --exclude '.git' --exclude '.ccache' --exclude 'fox' --exclude 'out' --exclude 'artifacts' \
        "$ROOT/" "$DEST/"
else
    rm -rf "$DEST"
    mkdir -p "$DEST"
    (cd "$ROOT" && tar --exclude=.git --exclude=.ccache --exclude=fox --exclude=out --exclude=artifacts -cf - .) | (cd "$DEST" && tar -xf -)
fi

echo "I: device tree installed at $DEST"
printf '%s\n' "${RUAN_RELEASE_VERSION:-v1.0.0}" > "$DEST/recovery/root/system/etc/fox_git_release"

THEME_DEST="$FOX_SOURCE/bootable/recovery/gui/theme/portrait_hdpi"
if [ -d "$ROOT/recovery/theme" ] && [ -d "$THEME_DEST" ]; then
    git -C "$FOX_SOURCE/bootable/recovery" checkout -- gui/theme/portrait_hdpi 2>/dev/null || true
    git -C "$FOX_SOURCE/bootable/recovery" clean -fd gui/theme/portrait_hdpi 2>/dev/null || true
    cp -rf "$ROOT/recovery/theme/." "$THEME_DEST/"
    echo "I: tablet split-pane UI overlay applied to $THEME_DEST"
fi

if [ -d "$ROOT/patches/recovery" ] && [ -d "$FOX_SOURCE/bootable/recovery/.git" ]; then
    # Branch-specific overrides: patches/recovery-<FOX_BRANCH>/<name>.patch
    # replaces patches/recovery/<name>.patch when present (upstream code
    # drift between fox_12.1/14.1 and fox_16.0 broke 0002/0003 contexts).
    patch_files=()
    for p in "$ROOT/patches/recovery/"*.patch; do
        [ -f "$p" ] || continue
        override="$ROOT/patches/recovery-${FOX_BRANCH}/$(basename "$p")"
        if [ -f "$override" ]; then
            patch_files+=("$override")
        else
            patch_files+=("$p")
        fi
    done
    for p in "$ROOT/patches/recovery-${FOX_BRANCH}/"*.patch; do
        [ -f "$p" ] || continue
        [ -f "$ROOT/patches/recovery/$(basename "$p")" ] || patch_files+=("$p")
    done
    # Apply in filename order regardless of directory.
    IFS=$'\n' patch_files=($(printf '%s\n' "${patch_files[@]}" | sort -t/ -k2)); unset IFS
    for p in "${patch_files[@]}"; do
        if git -C "$FOX_SOURCE/bootable/recovery" apply --reverse --check "$p" >/dev/null 2>&1; then
            echo "I: recovery patch already applied: $(basename "$p")"
        else
            git -C "$FOX_SOURCE/bootable/recovery" apply "$p"
            echo "I: applied recovery patch: $(basename "$p")"
        fi
    done
fi
