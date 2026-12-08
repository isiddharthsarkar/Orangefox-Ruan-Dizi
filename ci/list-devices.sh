#!/usr/bin/env bash
#
# Print the build matrix.
#
# ruan (5G) and dizi (WiFi) are built as separate products (twrp_ruan and
# twrp_dizi) so each image carries its own ro.product.device for kernel/ROM
# zip assertions.
#
#   ci/list-devices.sh --json
#   ci/list-devices.sh --devices ruan --json
#
set -euo pipefail

JSON=0
FILTER="both"

while [ $# -gt 0 ]; do
    case "$1" in
        --devices) FILTER="$2"; shift 2 ;;
        --json)    JSON=1; shift ;;
        -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

case "$FILTER" in
    both|all)
        if [ "$JSON" = 1 ]; then
            printf '{"include":[{"device":"ruan","product":"twrp_ruan","model":"Redmi Pad Pro 5G / POCO Pad 5G"},{"device":"dizi","product":"twrp_dizi","model":"Redmi Pad Pro / POCO Pad"}]}\n'
        else
            printf 'ruan\ndizi\n'
        fi
        ;;
    ruan)
        if [ "$JSON" = 1 ]; then
            printf '{"include":[{"device":"ruan","product":"twrp_ruan","model":"Redmi Pad Pro 5G / POCO Pad 5G"}]}\n'
        else
            echo ruan
        fi
        ;;
    dizi)
        if [ "$JSON" = 1 ]; then
            printf '{"include":[{"device":"dizi","product":"twrp_dizi","model":"Redmi Pad Pro / POCO Pad"}]}\n'
        else
            echo dizi
        fi
        ;;
    *)
        echo "Unknown --devices value: $FILTER (expected both|ruan|dizi)" >&2
        exit 1
        ;;
esac
