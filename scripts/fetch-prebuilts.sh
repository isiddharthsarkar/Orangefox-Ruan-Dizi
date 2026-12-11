#!/usr/bin/env bash
#
# Stage the device-specific binaries that cannot live in git:
#
#   prebuilt/kernel                          <- Image from a device kernel repo
#   prebuilt/dtb/ruan.dtb                     <- ruan.dtb from the same repo
#   prebuilt/vendor/lib/modules/<ver>/*.ko    <- modules, grouped by kernel version
#   prebuilt/vendor/firmware/*               <- NT36532 touch firmware
#
# Modules are grouped by their vermagic (5.10, 6.6, ...), which is exactly the
# directory layout TWRP searches for the running kernel. Give --kernel-repo
# more than once to stage several kernel generations side by side.
#
# The module list is resolved with modules.dep, so a seed module always comes
# with its dependencies.
#
# By default the noble6 kernel/vendor checkouts are pinned to the exact
# commits recorded in deps.lock (regenerate with scripts/record-deps.sh);
# pass --no-pin (or PIN_DEPS=0) to track the branch tips instead. Pinning
# failures fall back to the branch tip with a warning, never a hard error.
#
# Usage:
#   scripts/fetch-prebuilts.sh [--kernel-repo URL]... [--kernel-branch B]...
#                              [--vendor-repo URL] [--vendor-branch B]
#                              [--cache DIR] [--force] [--no-pin]
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="${RUAN_PREBUILT_CACHE:-$HOME/.cache/ruan-recovery}"

DEFAULT_KERNEL_REPO="https://github.com/noble6/device_xiaomi_ruan-kernel-6.6"
DEFAULT_KERNEL_BRANCH="axion"
DEFAULT_VENDOR_REPO="https://github.com/noble6/vendor_xiaomi_ruan-6.6"
DEFAULT_VENDOR_BRANCH="axion"

KERNEL_REPOS=()
KERNEL_BRANCHES=()
VENDOR_REPO="$DEFAULT_VENDOR_REPO"
VENDOR_BRANCH="$DEFAULT_VENDOR_BRANCH"
FORCE=0
PIN_DEPS="${PIN_DEPS:-1}"

while [ $# -gt 0 ]; do
    case "$1" in
        --kernel-repo)
            KERNEL_REPOS+=("$2")
            KERNEL_BRANCHES+=("$DEFAULT_KERNEL_BRANCH")
            shift 2 ;;
        --kernel-branch)
            [ ${#KERNEL_REPOS[@]} -gt 0 ] || { echo "--kernel-branch needs a --kernel-repo" >&2; exit 1; }
            KERNEL_BRANCHES[$((${#KERNEL_REPOS[@]} - 1))]="$2"
            shift 2 ;;
        --vendor-repo)   VENDOR_REPO="$2"; shift 2 ;;
        --vendor-branch) VENDOR_BRANCH="$2"; shift 2 ;;
        --cache)         CACHE="$2"; shift 2 ;;
        --force)         FORCE=1; shift ;;
        --no-pin)        PIN_DEPS=0; shift ;;
        -h|--help)       awk 'NR>1 && /^set -euo/{exit} NR>1' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

if [ ${#KERNEL_REPOS[@]} -eq 0 ]; then
    KERNEL_REPOS=("$DEFAULT_KERNEL_REPO")
    KERNEL_BRANCHES=("$DEFAULT_KERNEL_BRANCH")
fi

log()  { printf 'I: %s\n' "$*"; }
warn() { printf 'W: %s\n' "$*" >&2; }
die()  { printf 'E: %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null || die "git is required"

# ---------------------------------------------------------------------------
# Source checkouts (cached between runs)
# ---------------------------------------------------------------------------

# Recorded commit for a repo URL from deps.lock (empty if unpinned/unknown).
# deps.lock rows are: <name> <ref> <sha>; names are the short repo names.
lock_sha() {
    [ "$PIN_DEPS" = 1 ] && [ -f "$ROOT/deps.lock" ] || return 0
    local base="${1%.git}"
    base="${base##*/}"
    local name=""
    case "$base" in
        device_xiaomi_ruan-kernel-6.6) name="ruan-kernel-6.6" ;;
        kernel_xiaomi_ruan-6.6)        name="kernel-ruan-6.6" ;;
        device_xiaomi_ruan-6.6)        name="device-ruan-6.6" ;;
        vendor_xiaomi_ruan-6.6)        name="vendor-ruan-6.6" ;;
        *) return 0 ;;
    esac
    awk -v n="$name" '$1 == n && $3 ~ /^[0-9a-f]{40}$/ { print $3; exit }' "$ROOT/deps.lock"
}

# Check out $sha in $dir if it can be fetched; warn and keep the current
# branch checkout otherwise. Returns 0 if the pin is in place.
try_pin() {
    local dir="$1" sha="$2" url="$3"
    if git -C "$dir" fetch -q --depth 1 origin "$sha" 2>/dev/null \
        && git -C "$dir" rev-parse --verify --quiet "${sha}^{commit}" >/dev/null; then
        git -C "$dir" checkout -q "$sha"
        log "Pinned $url -> $sha"
        return 0
    fi
    warn "could not fetch pinned commit $sha for $url - using branch tip instead (run scripts/record-deps.sh)"
    return 1
}

sync_repo() {
    local url="$1" branch="$2" dir="$3" sparse="${4:-}"
    local -a sparse_paths=()
    if [ -n "$sparse" ]; then
        read -r -a sparse_paths <<< "$sparse"
    fi
    local sha
    sha="$(lock_sha "$url")"

    if [ -d "$dir/.git" ] && [ "$FORCE" = 0 ]; then
        if [ -n "$sha" ]; then
            log "Updating $dir (pinned $sha)"
            try_pin "$dir" "$sha" "$url" || {
                git -C "$dir" fetch -q --depth 1 origin "$branch"
                git -C "$dir" checkout -q FETCH_HEAD
            }
        else
            log "Updating $dir ($branch)"
            git -C "$dir" fetch --depth 1 origin "$branch"
            git -C "$dir" checkout -q FETCH_HEAD
        fi
        if [ ${#sparse_paths[@]} -gt 0 ]; then
            git -C "$dir" sparse-checkout set "${sparse_paths[@]}"
        fi
    else
        log "Cloning $url ($branch) -> $dir"
        rm -rf "$dir"
        if [ ${#sparse_paths[@]} -gt 0 ]; then
            # Only fetch the requested paths (e.g. touch firmware from a
            # multi-gigabyte vendor repository).
            git clone --depth 1 --filter=blob:none --sparse --branch "$branch" "$url" "$dir"
            git -C "$dir" sparse-checkout set "${sparse_paths[@]}"
        else
            git clone --depth 1 --branch "$branch" "$url" "$dir"
        fi
        if [ -n "$sha" ]; then
            try_pin "$dir" "$sha" "$url" || true
            if [ ${#sparse_paths[@]} -gt 0 ]; then
                git -C "$dir" sparse-checkout set "${sparse_paths[@]}"
            fi
        fi
    fi
}

# Kernel release of a module, from its vermagic (e.g.
# 5.10.198-abOS3.0.303.0.WNSEUXM). Grouping by the full release avoids
# loading a module built for a different kernel with the same major.minor.
module_kver() {
    local file="$1" vm
    vm="$(strings "$file" 2>/dev/null | grep -m1 '^vermagic=' || true)"
    vm="${vm#vermagic=}"
    vm="${vm%% *}"
    case "$vm" in
        [0-9]*) printf '%s\n' "$vm" ;;
        *)      printf 'unknown\n' ;;
    esac
}

# Dependencies of <module> listed in <src>/modules.dep.
module_deps() {
    local src="$1" mod="$2"
    awk -v key="/vendor/lib/modules/$mod" '
        $1 == key ":" {
            sub(/^[^:]*:[[:space:]]*/, "");
            print
        }' "$src/modules.dep"
}

MOD_ROOT="$ROOT/prebuilt/vendor/lib/modules"
SEED_FILE="$ROOT/prebuilt/modules.seed"
[ -f "$SEED_FILE" ] || die "seed file not found: $SEED_FILE"

mapfile -t SEEDS < <(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$SEED_FILE")

rm -rf "$MOD_ROOT"
mkdir -p "$MOD_ROOT"

stage_modules() {
    local src="$1"
    if [ ! -f "$src/modules.dep" ]; then
        warn "no modules.dep in $src - skipping modules"
        return 0
    fi

    local -A seen=()
    local -a queue=("${SEEDS[@]}")
    local mod kver dep

    while [ ${#queue[@]} -gt 0 ]; do
        mod="${queue[0]}"
        queue=("${queue[@]:1}")

        if [ -n "${seen[$mod]:-}" ]; then
            continue
        fi
        if [ ! -f "$src/$mod" ]; then
            warn "module not present in $src: $mod"
            continue
        fi

        seen[$mod]=1
        kver="$(module_kver "$src/$mod")"
        mkdir -p "$MOD_ROOT/$kver"
        install -m 0644 "$src/$mod" "$MOD_ROOT/$kver/$mod"

        for dep in $(module_deps "$src" "$mod"); do
            queue+=("$(basename "$dep")")
        done
    done

    # depmod warns when these are absent; empty files keep the log clean.
    for dir in "$MOD_ROOT"/*/; do
        [ -d "$dir" ] || continue
        [ -e "$dir/modules.order" ] || : > "$dir/modules.order"
        [ -e "$dir/modules.builtin" ] || : > "$dir/modules.builtin"
    done

    log "Staged ${#seen[@]} module(s) from $src"
}

mkdir -p "$CACHE"

KERNEL_DONE=0
DTB_DONE=0

for idx in "${!KERNEL_REPOS[@]}"; do
    kernel_url="${KERNEL_REPOS[$idx]}"
    kernel_branch="${KERNEL_BRANCHES[$idx]}"
    repo_key="$(printf '%s' "$kernel_url" | cksum | cut -d' ' -f1)"
    kernel_dir="$CACHE/$(basename "${kernel_url%.git}")-$repo_key"

    sync_repo "$kernel_url" "$kernel_branch" "$kernel_dir"

    if [ "$KERNEL_DONE" = 0 ] && [ -f "$kernel_dir/Image" ]; then
        mkdir -p "$ROOT/prebuilt"
        install -m 0644 "$kernel_dir/Image" "$ROOT/prebuilt/kernel"
        KERNEL_DONE=1
    fi
    if [ "$DTB_DONE" = 0 ] && [ -f "$kernel_dir/dtb/ruan.dtb" ]; then
        mkdir -p "$ROOT/prebuilt/dtb"
        install -m 0644 "$kernel_dir/dtb/ruan.dtb" "$ROOT/prebuilt/dtb/ruan.dtb"
        DTB_DONE=1
    fi

    stage_modules "$kernel_dir/modules/vendor_dlkm"
done

[ "$KERNEL_DONE" = 1 ] || die "no Image found in the given kernel repositories"
[ "$DTB_DONE" = 1 ] || warn "dtb/ruan.dtb not found - skipping"

# ---------------------------------------------------------------------------
# Touch firmware
# ---------------------------------------------------------------------------
VENDOR_SRC="$CACHE/$(basename "${VENDOR_REPO%.git}")-$(printf '%s' "$VENDOR_REPO" | cksum | cut -d' ' -f1)"
sync_repo "$VENDOR_REPO" "$VENDOR_BRANCH" "$VENDOR_SRC" "proprietary/vendor/firmware"

FW_SRC="$VENDOR_SRC/proprietary/vendor/firmware"
FW_DEST="$ROOT/prebuilt/vendor/firmware"
rm -rf "$FW_DEST"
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
du -sh "$ROOT/prebuilt/kernel" "$ROOT/prebuilt/dtb" "$MOD_ROOT"/* "$FW_DEST" 2>/dev/null || true
