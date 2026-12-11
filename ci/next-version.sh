#!/usr/bin/env bash
#
# Print the next release tag from a list of existing tags on stdin.
#
#   git tag -l 'v*' | ./ci/next-version.sh    # -> v1.0.5 (after v1.0.4)
#
# Only tags matching v<major>.<minor>.<patch> are considered. The highest
# one (version sort) gets its patch component incremented; with no such
# tag the first release is v1.0.0.
#
set -euo pipefail

latest="$(grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -Vu | tail -n 1 || true)"

if [ -z "$latest" ]; then
    echo "v1.0.0"
    exit 0
fi

IFS='.' read -r major minor patch <<< "${latest#v}"
# 10# avoids octal interpretation of patch numbers such as 08/09.
echo "v${major}.${minor}.$((10#$patch + 1))"
