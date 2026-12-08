#!/system/bin/sh
#
# dwc3 can fail the first UDC bind with -77 (EBADFD), which leaves adb/MTP
# offline even though adbd is running. Retry the bind for a while once the
# gadget functions are configured.

UDC=a600000.dwc3
CFG=/config/usb_gadget/g1/UDC
LOG=/tmp/usb-rebind.log

[ -e "$CFG" ] || exit 0

i=0
while [ $i -lt 20 ]; do
    i=$((i + 1))
    if ! grep -q "$UDC" "$CFG" 2>/dev/null; then
        echo "$UDC" > "$CFG" 2>/dev/null
        echo "usb-rebind: attempt $i: wrote $UDC" >> "$LOG"
    else
        echo "usb-rebind: $UDC bound after $i check(s)" >> "$LOG"
        exit 0
    fi
    sleep 2
done

echo "usb-rebind: gave up after $i attempts" >> "$LOG"
exit 0
