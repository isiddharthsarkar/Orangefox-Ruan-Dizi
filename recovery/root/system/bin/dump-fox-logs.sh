#!/system/bin/sh
#
# Collect high-signal recovery diagnostics into a timestamped directory under
# /sdcard/Fox/logs/ (falling back to /tmp/) for fast bug triage.
#

STAMP="$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown)"
BASE="/sdcard/Fox/logs"
if ! mkdir -p "$BASE" 2>/dev/null || [ ! -w "$BASE" ]; then
    BASE="/tmp"
fi

OUT="$BASE/fox-logs-$STAMP"
mkdir -p "$OUT/state" "$OUT/pstore" 2>/dev/null || exit 1

# Core logs (single high-signal format, no duplicates)
logcat -b all -d -v threadtime > "$OUT/logcat-all.txt" 2>&1
dmesg > "$OUT/dmesg.txt" 2>&1
[ -f /tmp/recovery.log ] && cp /tmp/recovery.log "$OUT/recovery.log" 2>/dev/null

# SELinux denials & kernel crash buffers
grep -i 'avc:.*denied' "$OUT/dmesg.txt" > "$OUT/selinux-denials.txt" 2>/dev/null || true
for f in /sys/fs/pstore/* /proc/last_kmsg*; do
    [ -e "$f" ] && cp "$f" "$OUT/pstore/" 2>/dev/null || true
done
rmdir "$OUT/pstore" 2>/dev/null || true

# Runtime state
getprop > "$OUT/state/getprop.txt" 2>&1
mount > "$OUT/state/mounts.txt" 2>&1
df -h > "$OUT/state/df.txt" 2>&1
ps -A > "$OUT/state/ps.txt" 2>&1
lsmod > "$OUT/state/lsmod.txt" 2>&1

# Instant bug-triage summary
{
    echo "=== Fox Recovery Diagnostics ($STAMP) ==="
    echo "Device   : $(getprop ro.product.device) ($(getprop ro.product.model))"
    echo "Slot     : $(getprop ro.boot.slot_suffix)"
    echo "Kernel   : $(uname -a)"
    echo "Crypto   : $(getprop ro.crypto.state)"
    echo "USB      : cfg=$(getprop sys.usb.config) state=$(getprop sys.usb.state)"
    echo ""
    echo "=== Logcat Errors (*:E) ==="
    logcat -b all -d -v threadtime '*:E' 2>/dev/null | tail -n 120
    echo ""
    echo "=== Kernel Errors / Denials / Hardware ==="
    grep -iE 'error|fail|panic|avc:.*denied|oom|nt36532|adsp|qcom_hv|usb' "$OUT/dmesg.txt" 2>/dev/null | tail -n 120
    echo ""
    if [ -f "$OUT/recovery.log" ]; then
        echo "=== Recovery Log Errors ==="
        grep -iE 'error|fail|unable|cannot|denied' "$OUT/recovery.log" 2>/dev/null | tail -n 80
    fi
} > "$OUT/summary.txt" 2>&1

echo "Logcat & diagnostics saved to $OUT"
echo "Summary: $OUT/summary.txt"
