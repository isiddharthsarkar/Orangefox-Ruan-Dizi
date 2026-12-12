#!/usr/bin/env bash
#
# Sync the OrangeFox sources for $FOX_BRANCH into $FOX_SOURCE.
# Re-running is cheap: an existing checkout is reused.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

mkdir -p "$FOX_ROOT"

if [ -d "$FOX_SOURCE/.repo" ]; then
    echo "I: sources already present in $FOX_SOURCE"
else
    if [ ! -d "$FOX_ROOT/sync/.git" ]; then
        git clone https://gitlab.com/OrangeFox/sync.git "$FOX_ROOT/sync"
    fi
    # Pin the sync tooling itself to the commit recorded in deps.lock, so
    # orangefox_sync.sh behaviour cannot drift between builds. The full
    # clone normally already contains the recorded commit; failures fall
    # back to the cloned HEAD with a warning. PIN_DEPS=0 disables pinning.
    if [ "${PIN_DEPS:-1}" = 1 ] && [ -f "$ROOT/deps.lock" ]; then
        sync_sha="$(awk '$1 == "orangefox-sync" && $3 ~ /^[0-9a-f]{40}$/ { print $3; exit }' "$ROOT/deps.lock")"
        if [ -n "$sync_sha" ]; then
            git -C "$FOX_ROOT/sync" fetch -q origin "$sync_sha" 2>/dev/null || true
            if git -C "$FOX_ROOT/sync" rev-parse --verify -q "${sync_sha}^{commit}" >/dev/null 2>&1 \
                && git -C "$FOX_ROOT/sync" checkout -q "$sync_sha"; then
                echo "I: pinned orangefox-sync -> $sync_sha"
            else
                echo "W: could not check out pinned orangefox-sync $sync_sha - using cloned HEAD" >&2
            fi
        fi
    fi
    # orangefox_sync.sh uses $PWD as its base directory for the manifest
    # patches, so it must run from inside the sync checkout.
    (cd "$FOX_ROOT/sync" && ./orangefox_sync.sh --branch "$FOX_BRANCH" --path "$FOX_SOURCE")
fi

echo "FOX_SOURCE=$FOX_SOURCE"
