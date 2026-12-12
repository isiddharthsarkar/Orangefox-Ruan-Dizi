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
# USB gadget rebind attempts (dwc3 first-bind failures) and CPU temp link
[ -f /tmp/usb-rebind.log ] && cp /tmp/usb-rebind.log "$OUT/state/usb-rebind.txt" 2>/dev/null
[ -f /tmp/cpu_temp ] && cp /tmp/cpu_temp "$OUT/state/cpu_temp.txt" 2>/dev/null
true

# Instant bug-triage summary
{
    echo "=== Fox Recovery Diagnostics ($STAMP) ==="
    echo "Device   : $(getprop ro.product.device) ($(getprop ro.product.model))"
    echo "Slot     : $(getprop ro.boot.slot_suffix)"
    echo "Kernel   : $(uname -a)"
    echo "Crypto   : $(getprop ro.crypto.state)"
    echo "USB      : cfg=$(getprop sys.usb.config) state=$(getprop sys.usb.state)"
    echo ""
    echo "=== Hardware checklist evidence (docs/REGRESSION.md) ==="
    echo "Battery  : $(cat /sys/class/power_supply/battery/capacity 2>/dev/null)% $(cat /sys/class/power_supply/battery/status 2>/dev/null) (type=$(cat /sys/class/power_supply/battery/type 2>/dev/null))"
    echo "USB UDCs : $(ls /sys/class/udc 2>/dev/null | tr '\n' ' ')"
    echo "KeyMint  : $(getprop | grep -i keymint | head -n 3 | tr '\n' ';')"
    echo "Modules  : loaded=$(grep -c . /proc/modules 2>/dev/null) staged=[$(ls /vendor/lib/modules 2>/dev/null | tr '\n' ' ')]"
    echo "CPU temp : $(cat /tmp/cpu_temp 2>/dev/null)"
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -f "$zone/type" ] && [ -f "$zone/temp" ] && echo "  $zone $(cat "$zone/type" 2>/dev/null)=$(cat "$zone/temp" 2>/dev/null)"
    done
    echo "Storage mounts:"
    grep -E 'sdcard|media_rw|fuse' "$OUT/state/mounts.txt" 2>/dev/null | head -n 10
    echo ""
    echo "=== Regression verdicts (docs/REGRESSION.md rows) ==="
    cap="$(cat /sys/class/power_supply/battery/capacity 2>/dev/null)"
    case "$cap" in
        ''|*[!0-9]*) echo "  [FAIL]   row 7  battery capacity (got '$cap')" ;;
        *)           echo "  [PASS]   row 7  battery capacity=$cap" ;;
    esac
    cput="$(cat /tmp/cpu_temp 2>/dev/null)"
    case "$cput" in
        ''|0*) echo "  [FAIL]   row 8  CPU temp (got '$cput')" ;;
        *)     echo "  [PASS]   row 8  CPU temp=$cput" ;;
    esac
    udcs="$(ls /sys/class/udc 2>/dev/null | tr '\n' ' ')"
    if [ -n "$udcs" ]; then
        echo "  [PASS]   row 12/13 USB gadget UDCs: $udcs"
    else
        echo "  [FAIL]   row 12/13 USB gadget (no UDC found)"
    fi
    nmod="$(grep -c . /proc/modules 2>/dev/null)"
    case "$nmod" in
        ''|0) echo "  [FAIL]   row 19/20 kernel modules loaded=$nmod" ;;
        *)    echo "  [PASS]   row 19/20 kernel modules loaded=$nmod staged=[$(ls /vendor/lib/modules 2>/dev/null | tr '\n' ' ')]" ;;
    esac
    if grep -qE 'sdcard|media_rw' "$OUT/state/mounts.txt" 2>/dev/null; then
        echo "  [PASS]   row 10/11 storage mounted (see mounts above)"
    else
        echo "  [MANUAL] row 10/11 storage (insert SD/OTG, re-check mounts.txt)"
    fi
    if getprop 2>/dev/null | grep -qi keymint; then
        echo "  [PASS]   row 9  KeyMint props present (decrypt still needs a PIN/pattern test)"
    else
        echo "  [FAIL]   row 9  KeyMint props missing"
    fi
    echo "  [MANUAL] rows 1-6, 14-18, 21-23 boot/display/touch/pen/keys/brightness,"
    echo "           sideload/backup/flash/wipe/fastbootd, USB-PD wattage, reboot targets,"
    echo "           log saving - human check at the device"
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
