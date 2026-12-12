#!/usr/bin/env bash
#
# Verify a packaged recovery image (and optionally its flashable zip)
# before it is uploaded or published:
#
#   ci/verify-image.sh <recovery.img> [flashable.zip]
#
# Checks: non-empty, fits the 100 MiB recovery partition, valid Android
# boot image header (magic + kernel/ramdisk layout; both the v0-v2 and
# v3/v4 header layouts are recognised - OrangeFox fox_12.1 emits v3+),
# and for the zip: recovery.img at the root, an update-binary that parses
# as shell, and an updater-script with FLASHAFTERUPDATEV2.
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
    head = fh.read(4096)
if len(head) < 48 or head[:8] != b"ANDROID!":
    sys.exit(f"E: {path} does not start with the Android boot image magic")

def u32(off):
    return struct.unpack_from("<I", head, off)[0] if len(head) >= off + 4 else 0

def pages(n, ps):
    return (n + ps - 1) // ps * ps if ps else n

kernel_size = u32(8)
page_size = u32(36)        # v0-v2: page_size;  v3/v4: header_size
header_version = u32(40)   # v1+: header version; v0: unused (0); v3/v4: cmdline[0:4]

# Candidate layouts, tried in order. A candidate only wins if its ramdisk
# is non-empty and the declared layout fits inside the file, which keeps
# an empty-cmdline v3 image (cmdline bytes read as header_version 0) from
# being misread as v0-v2: its os_version would inflate the v0-v2 "ramdisk"
# far beyond the file size.
candidates = []
if page_size >= 2048 and page_size & (page_size - 1) == 0 and header_version in (0, 1, 2):
    ramdisk = u32(16)
    candidates.append(("v0-v2", page_size, ramdisk,
                       page_size + pages(kernel_size, page_size) + pages(ramdisk, page_size)))
hdr3 = page_size if page_size >= 512 and page_size & (page_size - 1) == 0 else 4096
ramdisk3 = u32(12)
candidates.append(("v3/v4", hdr3, ramdisk3,
                   hdr3 + pages(kernel_size, 4096) + pages(ramdisk3, 4096)))

for name, ps, ramdisk, need in candidates:
    if ramdisk > 0 and size >= need:
        print(f"I: {path}: {size} bytes, boot header {name} page={ps} "
              f"kernel={kernel_size} ramdisk={ramdisk}")
        break
else:
    sys.exit(f"E: {path}: boot image layout does not fit file "
             f"(kernel={kernel_size}, word@36={page_size}, "
             f"ramdisk@v0-v2={u32(16)}, ramdisk@v3={ramdisk3})")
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
