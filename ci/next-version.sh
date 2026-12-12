#!/usr/bin/env bash
#
# Print the next release tag from a list of existing tags on stdin.
#
#   git tag -l 'v*' | ./ci/next-version.sh          # highest vX.Y.Z + 1 patch
#   git tag -l 'v*' | ./ci/next-version.sh v1.1     # next within the v1.1 series
#
# Series policy (enforced by build.yml): OrangeFox branch 12.1 releases
# under v1.0.x, 14.1 under v1.1.x, 16.0 under v1.2.x. With a series
# argument only tags of that series are considered, and the series
# starts at .0 when none exist yet - so a 12.1 build can never consume
# a v1.1.x number (or vice versa). Without an argument the highest
# vX.Y.Z overall is bumped (v1.0.0 when there are no such tags).
#
set -euo pipefail

series="${1:-}"

latest=""
if [ -n "$series" ]; then
    case "$series" in
        v[0-9]*.[0-9]*) ;;
        *) echo "E: series must look like v1.1 (got '$series')" >&2; exit 1 ;;
    esac
    esc="${series//./\\.}"
    latest="$(grep -E "^${esc}\\.[0-9]+$" | sort -Vu | tail -n 1 || true)"
    if [ -z "$latest" ]; then
        echo "${series}.0"
        exit 0
    fi
else
    latest="$(grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -Vu | tail -n 1 || true)"
    if [ -z "$latest" ]; then
        echo "v1.0.0"
        exit 0
    fi
fi

IFS='.' read -r major minor patch <<< "${latest#v}"
# 10# avoids octal interpretation of patch numbers such as 08/09.
echo "v${major}.${minor}.$((10#$patch + 1))"
