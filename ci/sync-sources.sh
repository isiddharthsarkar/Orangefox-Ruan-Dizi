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
    # orangefox_sync.sh uses $PWD as its base directory for the manifest
    # patches, so it must run from inside the sync checkout.
    (cd "$FOX_ROOT/sync" && ./orangefox_sync.sh --branch "$FOX_BRANCH" --path "$FOX_SOURCE")
fi

echo "FOX_SOURCE=$FOX_SOURCE"
