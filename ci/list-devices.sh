#!/usr/bin/env bash
#
# Print the build matrix.
#
# The tree is unified: ruan (5G), dizi (WiFi) and their POCO rebrands are the
# same SM7435 hardware, so there is exactly one build. --devices is kept for
# compatibility with older invocations and accepted values are ignored
# (both/ruan/dizi/ruan_dizi all produce the same entry).
#
#   ci/list-devices.sh --json
#
set -euo pipefail

JSON=0

while [ $# -gt 0 ]; do
    case "$1" in
        --devices) shift 2 ;;
        --json)    JSON=1; shift ;;
        -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

if [ "$JSON" = 1 ]; then
    printf '{"include":[{"device":"ruan_dizi","product":"twrp_ruan_dizi","model":"Redmi Pad Pro / POCO Pad"}]}\n'
else
    echo ruan_dizi
fi
