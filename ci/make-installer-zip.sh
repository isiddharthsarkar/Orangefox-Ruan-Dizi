#!/usr/bin/env bash
#
# Build a flashable recovery zip around an already-built recovery image.
#
#   ci/make-installer-zip.sh <recovery.img> <output.zip>
#
# The zip writes recovery.img to the recovery partition(s) with dd. It does
# not touch boot, vendor_boot or vbmeta.
#
set -euo pipefail

IMG="${1:?usage: make-installer-zip.sh <recovery.img> <output.zip>}"
OUT="${2:?usage: make-installer-zip.sh <recovery.img> <output.zip>}"

[ -f "$IMG" ] || { echo "E: $IMG not found" >&2; exit 1; }
command -v zip >/dev/null || { echo "E: zip is required" >&2; exit 1; }

mkdir -p "$(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/META-INF/com/google/android"
cp "$IMG" "$WORK/recovery.img"

cat > "$WORK/META-INF/com/google/android/updater-script" <<'EOF'
#FLASHAFTERUPDATEV2
#
# Dummy file; update-binary is a shell script (DO NOT CHANGE)
#
# OrangeFox Recovery installer for Redmi Pad Pro / POCO Pad
# (ruan 5G / dizi WiFi, SM7435 parrot)
EOF

cat > "$WORK/META-INF/com/google/android/update-binary" <<'EOF'
#!/sbin/sh
#
# OrangeFox Recovery installer for Redmi Pad Pro / POCO Pad
# (ruan 5G / dizi WiFi, SM7435 parrot).
#
# Writes recovery.img to the recovery partition(s). boot, vendor_boot and
# vbmeta are left alone.

OUTFD="$2"
ZIPFILE="$3"
[ -n "$OUTFD" ] || OUTFD=1

ui_print() {
    echo "ui_print $1" >> "/proc/self/fd/$OUTFD"
    echo "ui_print" >> "/proc/self/fd/$OUTFD"
}

abort() {
    ui_print "ERROR: $1"
    exit 1
}

DEVICE="$(getprop ro.product.device)"
case "$DEVICE" in
    ""|ruan_dizi|parrot|ruan|dizi) ;;
    *) abort "This package is for RUAN-DIZI (ruan/dizi), not '$DEVICE'." ;;
esac

[ -n "$ZIPFILE" ] && [ -f "$ZIPFILE" ] || abort "ZIPFILE not found."

command -v unzip >/dev/null 2>&1 || abort "unzip is not available in this recovery."

TMP=/tmp/ofr_install
rm -rf "$TMP"
mkdir -p "$TMP"

unzip -o "$ZIPFILE" recovery.img -d "$TMP" >/dev/null 2>&1 || abort "Could not extract recovery.img."
[ -s "$TMP/recovery.img" ] || abort "recovery.img is empty."

SLOT="$(getprop ro.boot.slot_suffix)"
if [ -z "$SLOT" ]; then
    SLOT="$(grep -o 'androidboot.slot_suffix=[^ ]*' /proc/cmdline 2>/dev/null | cut -d= -f2)"
fi

# Collect existing recovery partitions: current slot first, then the other
# slot and the unsuffixed partition. Duplicates are skipped.
PARTS=""
add_part() {
    [ -e "$1" ] || return 0
    case " $PARTS " in *" $1 "*) return 0 ;; esac
    PARTS="$PARTS $1"
}
for base in /dev/block/bootdevice/by-name /dev/block/by-name; do
    [ -n "$SLOT" ] && add_part "$base/recovery$SLOT"
    [ "$SLOT" = "_a" ] && add_part "$base/recovery_b"
    [ "$SLOT" = "_b" ] && add_part "$base/recovery_a"
    add_part "$base/recovery"
done

[ -n "$PARTS" ] || abort "Recovery partition not found."

ui_print "Flashing OrangeFox recovery..."
for part in $PARTS; do
    ui_print "  -> $(basename "$part")"
    dd if="$TMP/recovery.img" of="$part" bs=4096 2>/dev/null || abort "Failed to write $part."
done

sync
rm -rf "$TMP"
ui_print "Done. Rebooting to recovery..."
(sleep 1; reboot recovery) >/dev/null 2>&1 &
exit 0
EOF

chmod 0755 "$WORK/META-INF/com/google/android/update-binary"

rm -f "$OUT"
(cd "$WORK" && zip -r -9 "$OUT" META-INF recovery.img >/dev/null)

echo "I: built $OUT"
