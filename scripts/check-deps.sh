#!/usr/bin/env bash
#
# Offline consistency check for deps.lock: every recorded ref must match
# the branch the build scripts actually use, and every commit must be a
# full SHA (or UNRESOLVED, which is reported but not fatal here - run
# scripts/record-deps.sh to fix it).
#
# This catches the common drift: someone changes a default branch in
# ci/config.sh or scripts/fetch-prebuilts.sh without re-recording deps.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK="$ROOT/deps.lock"
[ -f "$LOCK" ] || { echo "E: $LOCK not found" >&2; exit 1; }

fail=0
err() { echo "E: $*" >&2; fail=1; }

# Branch defaults the build uses.
fox_branch="$(grep -m1 'FOX_BRANCH:-' "$ROOT/ci/config.sh" | sed 's/.*FOX_BRANCH:-\([0-9.]*\).*/\1/')"
[ -n "$fox_branch" ] || fox_branch="12.1"
kernel_branch="$(sed -n 's/^DEFAULT_KERNEL_BRANCH="\(.*\)"/\1/p' "$ROOT/scripts/fetch-prebuilts.sh" | head -n1)"
vendor_branch="$(sed -n 's/^DEFAULT_VENDOR_BRANCH="\(.*\)"/\1/p' "$ROOT/scripts/fetch-prebuilts.sh" | head -n1)"

declare -A expected_ref=(
    [sm84xx-common]="refs/heads/fox_${fox_branch}"
    [kernel-ruan-6.6]="refs/heads/${kernel_branch}"
    [device-ruan-6.6]="refs/heads/${kernel_branch}"
    [ruan-kernel-6.6]="refs/heads/${kernel_branch}"
    [vendor-ruan-6.6]="refs/heads/${vendor_branch}"
)

seen=0
while read -r name ref sha _; do
    case "$name" in ''|'#'*) continue ;; esac
    seen=$((seen + 1))
    if [ -z "${ref:-}" ] || [ -z "${sha:-}" ]; then
        err "deps.lock: malformed row for '$name' (want: name ref sha)"; continue
    fi
    case "$sha" in
        UNRESOLVED) echo "W: deps.lock: $name is UNRESOLVED - run scripts/record-deps.sh" >&2 ;;
        *[!0-9a-f]*|'') err "deps.lock: $name sha '$sha' is not a hex commit" ;;
        *)
            [ ${#sha} -eq 40 ] || err "deps.lock: $name sha has ${#sha} chars, want 40" ;;
    esac
    exp="${expected_ref[$name]:-}"
    if [ -n "$exp" ] && [ "$ref" != "$exp" ]; then
        err "deps.lock: $name ref is '$ref', build scripts use '$exp' - run scripts/record-deps.sh"
    fi
done < "$LOCK"

[ "$seen" -gt 0 ] || err "deps.lock: no dependency rows found"

if [ "$fail" -eq 0 ]; then
    echo "I: deps.lock consistent ($seen entries; fox_${fox_branch}, kernel/vendor ${kernel_branch}/${vendor_branch})"
fi
exit "$fail"
