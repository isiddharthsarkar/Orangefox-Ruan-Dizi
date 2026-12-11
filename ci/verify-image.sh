#!/usr/bin/env bash
#
# Verify a packaged recovery image (and optionally its flashable zip)
# before it is uploaded or published:
#
#   ci/verify-image.sh <recovery.img> [flashable.zip]
#
# Checks: non-empty, fits the 100 MiB recovery partition, valid Android
# boot image header (magic + kernel/ramdisk layout for header v0-v2), and
# for the zip: recovery.img at the root, an update-binary that parses as
# shell, and an updater-script with FLASHAFTERUPDATEV2.
#
set -euo pipefail

IMG="${1:?usage: verify-image.sh <recovery.img> [flashable.zip]}"
ZIP="${2:-}"
MAX_SIZE=104857600    # 100 MiB recovery partition

[ -f "$IMG" ] || { echo "E: $IMG not found" >&2; exit 1; }

python3 - "$IMG" "$MAX_SIZE" <<'EOF'
import os
import struct
import sys

path, max_size = sys.argv[1], int(sys.argv[2])
size = os.path.getsize(path)
if size == 0:
    sys.exit(f"E: {path} is empty")
if size > max_size:
    sys.exit(f"E: {path} is {size} bytes, exceeds the {max_size}-byte recovery partition")

with open(path, "rb") as fh:
    head = fh.read(2048)
if len(head) < 48 or head[:8] != b"ANDROID!":
    sys.exit(f"E: {path} does not start with the Android boot image magic")

kernel_size, ramdisk_size, page_size = struct.unpack_from("<III", head, 8)[0], \
    struct.unpack_from("<I", head, 16)[0], struct.unpack_from("<I", head, 36)[0]
header_version = struct.unpack_from("<I", head, 40)[0]

if page_size < 2048 or page_size & (page_size - 1):
    sys.exit(f"E: implausible page size {page_size} in boot image header")
if ramdisk_size == 0:
    sys.exit("E: boot image has an empty ramdisk")

def pages(n):
    return (n + page_size - 1) // page_size * page_size

if header_version >= 3:
    # v3/v4 squeeze header+kernel+ramdisk into the first page differently;
    # magic, size and non-empty ramdisk checks above still apply.
    print(f"I: boot image header v{header_version}: layout check skipped")
else:
    need = page_size + pages(kernel_size) + pages(ramdisk_size)
    if size < need:
        sys.exit(f"E: truncated boot image: {size} bytes, layout needs >= {need}")
print(f"I: {path}: {size} bytes, page={page_size} kernel={kernel_size} ramdisk={ramdisk_size}")
EOF

if [ -n "$ZIP" ]; then
    [ -f "$ZIP" ] || { echo "E: $ZIP not found" >&2; exit 1; }
    unzip -l "$ZIP" | grep -q ' recovery\.img$' \
        || { echo "E: $ZIP has no recovery.img at its root" >&2; exit 1; }
    unzip -p "$ZIP" META-INF/com/google/android/update-binary | bash -n \
        || { echo "E: update-binary in $ZIP does not parse as shell" >&2; exit 1; }
    unzip -p "$ZIP" META-INF/com/google/android/updater-script \
        | grep -q 'FLASHAFTERUPDATEV2' \
        || { echo "E: updater-script in $ZIP lacks FLASHAFTERUPDATEV2" >&2; exit 1; }
    echo "I: $ZIP: installer zip OK"
fi

echo "I: verify-image OK"
