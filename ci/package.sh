#!/usr/bin/env bash
#
# Collect the built recovery image, rename it and build the flashable zip.
# No .sha256 files are published (deliberately, for user convenience).
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=ci/config.sh
source "$ROOT/ci/config.sh"

IMG="$FOX_SOURCE/out/target/product/$DEVICE/recovery.img"
[ -f "$IMG" ] || { echo "E: $IMG not found - run ci/build-device.sh first" >&2; exit 1; }

DEST="${DEST:-$ROOT/artifacts}"
mkdir -p "$DEST"

ASSET="${ASSET_DEVICE:-$DEVICE}"
NAME="OrangeFox-R12.0-${ASSET}-UNOFFICIAL-${RUAN_RELEASE_VERSION}-$(date -u +%Y%m%d).img"
NAME="$(printf '%s' "$NAME" | tr ' /:' '___')"
ZIP_NAME="${NAME%.img}.zip"

cp "$IMG" "$DEST/$NAME"

bash "$ROOT/ci/make-installer-zip.sh" "$DEST/$NAME" "$DEST/$ZIP_NAME"

echo "I: packaged $DEST/$NAME"
echo "I: packaged $DEST/$ZIP_NAME"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
    echo "artifact=$DEST/$NAME" >> "$GITHUB_OUTPUT"
    echo "artifact_name=$NAME" >> "$GITHUB_OUTPUT"
    echo "zip_artifact=$DEST/$ZIP_NAME" >> "$GITHUB_OUTPUT"
    echo "zip_name=$ZIP_NAME" >> "$GITHUB_OUTPUT"
fi
true
