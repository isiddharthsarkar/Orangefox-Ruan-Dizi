#!/usr/bin/env bash
#
# Print the build matrix for the requested devices.
#
#   ci/list-devices.sh --devices both --json
#
set -euo pipefail

DEVICES="both"
JSON=0

while [ $# -gt 0 ]; do
    case "$1" in
        --devices) DEVICES="$2"; shift 2 ;;
        --json)    JSON=1; shift ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

json_entries() {
    local first=1 d product model
    for d in "$@"; do
        case "$d" in
            ruan) product=twrp_ruan; model=24074RPD2G ;;
            dizi) product=twrp_dizi; model=2405CRPFDG ;;
            *) continue ;;
        esac
        [ "$first" = 1 ] || printf ','
        first=0
        printf '{"device":"%s","product":"%s","model":"%s"}' "$d" "$product" "$model"
    done
}

case "$DEVICES" in
    both)   SET=(ruan dizi) ;;
    ruan)   SET=(ruan) ;;
    dizi)   SET=(dizi) ;;
    *) echo "Unknown devices value: $DEVICES" >&2; exit 1 ;;
esac

if [ "$JSON" = 1 ]; then
    printf '{"include":['
    json_entries "${SET[@]}"
    printf ']}\n'
else
    for d in "${SET[@]}"; do echo "$d"; done
fi
