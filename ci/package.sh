#!/usr/bin/env bash
#
# Collect the built recovery image, rename it and write a sha256 file.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

IMG="$FOX_SOURCE/out/target/product/$DEVICE/recovery.img"
[ -f "$IMG" ] || { echo "E: $IMG not found - run ci/build-device.sh first" >&2; exit 1; }

DEST="${DEST:-$ROOT/artifacts}"
mkdir -p "$DEST"

VARIANT_SUFFIX=""
if [ "${RUAN_LANDSCAPE:-false}" = "true" ]; then
    VARIANT_SUFFIX="-landscape"
fi

NAME="OrangeFox-R12.0-${DEVICE}-$(date -u +%Y%m%d)-UNOFFICIAL-${RUAN_RELEASE_VERSION}${VARIANT_SUFFIX}.img"
NAME="$(printf '%s' "$NAME" | tr ' /:' '___')"
cp "$IMG" "$DEST/$NAME"
(cd "$DEST" && sha256sum "$NAME" > "$NAME.sha256")

echo "I: packaged $DEST/$NAME"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
    echo "artifact=$DEST/$NAME" >> "$GITHUB_OUTPUT"
    echo "artifact_name=$NAME" >> "$GITHUB_OUTPUT"
fi
true
