#!/usr/bin/env bash
#
# Stage the device-specific binaries that cannot live in git:
#
#   prebuilt/kernel                     <- Image from device_xiaomi_ruan-kernel-6.6
#   prebuilt/dtb/ruan.dtb                <- ruan.dtb from the same repo
#   prebuilt/vendor/lib/modules/1.1/*.ko <- kernel modules needed by recovery
#   prebuilt/vendor/firmware/*          <- NT36532 touch firmware
#
# The module list is resolved with modules.dep, so a seed module always comes
# with its dependencies and the list does not rot when the kernel changes.
#
# Usage:
#   scripts/fetch-prebuilts.sh [--kernel-repo URL] [--kernel-branch B]
#                              [--vendor-repo URL] [--vendor-branch B]
#                              [--cache DIR] [--force]
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="${RUAN_PREBUILT_CACHE:-$HOME/.cache/ruan-recovery}"

KERNEL_REPO="https://github.com/noble6/device_xiaomi_ruan-kernel-6.6"
KERNEL_BRANCH="axion"
VENDOR_REPO="https://github.com/noble6/vendor_xiaomi_ruan-6.6"
VENDOR_BRANCH="axion"
FORCE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --kernel-repo)   KERNEL_REPO="$2"; shift 2 ;;
        --kernel-branch) KERNEL_BRANCH="$2"; shift 2 ;;
        --vendor-repo)   VENDOR_REPO="$2"; shift 2 ;;
        --vendor-branch) VENDOR_BRANCH="$2"; shift 2 ;;
        --cache)         CACHE="$2"; shift 2 ;;
        --force)         FORCE=1; shift ;;
        -h|--help)       sed -n '2,24p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

log()  { printf 'I: %s\n' "$*"; }
warn() { printf 'W: %s\n' "$*" >&2; }
die()  { printf 'E: %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null || die "git is required"

# ---------------------------------------------------------------------------
# Source checkouts (cached between runs)
# ---------------------------------------------------------------------------
sync_repo() {
    local url="$1" branch="$2" dir="$3"

    if [ -d "$dir/.git" ] && [ "$FORCE" = 0 ]; then
        log "Updating $dir ($branch)"
        git -C "$dir" fetch --depth 1 origin "$branch"
        git -C "$dir" checkout -q FETCH_HEAD
    else
        log "Cloning $url ($branch) -> $dir"
        rm -rf "$dir"
        git clone --depth 1 --branch "$branch" "$url" "$dir"
    fi
}

mkdir -p "$CACHE"
KERNEL_SRC="$CACHE/device_xiaomi_ruan-kernel"
VENDOR_SRC="$CACHE/vendor_xiaomi_ruan"

sync_repo "$KERNEL_REPO" "$KERNEL_BRANCH" "$KERNEL_SRC"
sync_repo "$VENDOR_REPO" "$VENDOR_BRANCH" "$VENDOR_SRC"

# ---------------------------------------------------------------------------
# Kernel and DTB
# ---------------------------------------------------------------------------
[ -f "$KERNEL_SRC/Image" ] || die "Image not found in $KERNEL_SRC"
mkdir -p "$ROOT/prebuilt/dtb"
install -m 0644 "$KERNEL_SRC/Image" "$ROOT/prebuilt/kernel"
if [ -f "$KERNEL_SRC/dtb/ruan.dtb" ]; then
    install -m 0644 "$KERNEL_SRC/dtb/ruan.dtb" "$ROOT/prebuilt/dtb/ruan.dtb"
else
    warn "dtb/ruan.dtb not found - skipping"
fi

# ---------------------------------------------------------------------------
# Kernel modules (resolve seeds through modules.dep)
# ---------------------------------------------------------------------------
MOD_SRC="$KERNEL_SRC/modules/vendor_dlkm"
MOD_DEST="$ROOT/prebuilt/vendor/lib/modules/1.1"
SEED_FILE="$ROOT/prebuilt/modules.seed"

[ -f "$MOD_SRC/modules.dep" ] || die "modules.dep not found in $MOD_SRC"
[ -f "$SEED_FILE" ] || die "seed file not found: $SEED_FILE"

rm -rf "$MOD_DEST"
mkdir -p "$MOD_DEST"

declare -A RESOLVED=()
declare -a QUEUE=()

module_deps() {
    # modules.dep lines look like:
    #   /vendor/lib/modules/foo.ko: /vendor/lib/modules/bar.ko ...
    awk -v key="/vendor/lib/modules/$1" '
        $1 == key ":" {
            sub(/^[^:]*:[[:space:]]*/, "");
            print
        }' "$MOD_SRC/modules.dep"
}

while read -r seed; do
    case "$seed" in ''|'#'*) continue ;; esac
    QUEUE+=("$seed")
done < "$SEED_FILE"

while [ ${#QUEUE[@]} -gt 0 ]; do
    mod="${QUEUE[0]}"
    QUEUE=("${QUEUE[@]:1}")

    [ -n "${RESOLVED[$mod]:-}" ] && continue
    [ -f "$MOD_SRC/$mod" ] || { warn "module not present, skipping: $mod"; continue; }
    RESOLVED[$mod]=1

    for dep in $(module_deps "$mod"); do
        QUEUE+=("$(basename "$dep")")
    done
done

for mod in "${!RESOLVED[@]}"; do
    install -m 0644 "$MOD_SRC/$mod" "$MOD_DEST/$mod"
done

log "Staged ${#RESOLVED[@]} kernel modules in ${MOD_DEST#$ROOT/}"

# ---------------------------------------------------------------------------
# Touch firmware
# ---------------------------------------------------------------------------
FW_SRC="$VENDOR_SRC/proprietary/vendor/firmware"
FW_DEST="$ROOT/prebuilt/vendor/firmware"
mkdir -p "$FW_DEST"

for fw in novatek_ts_fw_boe.bin novatek_ts_fw_csot.bin; do
    if [ -f "$FW_SRC/$fw" ]; then
        install -m 0644 "$FW_SRC/$fw" "$FW_DEST/$fw"
        log "Staged firmware $fw"
    else
        warn "firmware not found: $fw"
    fi
done

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
log "Done. Staged files:"
du -sh "$ROOT/prebuilt/kernel" "$ROOT/prebuilt/dtb" "$MOD_DEST" "$FW_DEST" 2>/dev/null || true
