#!/system/bin/sh
#
# Detect the exact hardware codename (ruan for 5G, dizi for WiFi) at boot
# and set ro.product.device / ro.build.product via resetprop so AnyKernel3
# kernel installers and ROM OTA asserts see 'ruan' or 'dizi' instead of the
# unified build identifier 'ruan_dizi'.

LOG=/tmp/set-device-codename.log

RESETPROP=""
for bin in /system/bin/resetprop /sbin/resetprop; do
    if [ -x "$bin" ]; then
        RESETPROP="$bin"
        break
    fi
done

if [ -z "$RESETPROP" ]; then
    echo "set-device-codename: resetprop not found" > "$LOG"
    exit 0
fi

HWNAME="$(getprop ro.boot.hwname 2>/dev/null)"
if [ -z "$HWNAME" ]; then
    HWNAME="$(sed -n 's/.*androidboot\.hwname=\([^ ]*\).*/\1/p' /proc/cmdline 2>/dev/null)"
fi

case "$HWNAME" in
    ruan|dizi)
        CODENAME="$HWNAME"
        ;;
    *)
        SKU="$(getprop ro.boot.hardware.sku 2>/dev/null)"
        case "$SKU" in
            *ruan*|*5G*) CODENAME="ruan" ;;
            *) CODENAME="dizi" ;;
        esac
        ;;
esac

for prop in \
    ro.product.device \
    ro.build.product \
    ro.product.system.device \
    ro.product.vendor.device \
    ro.product.odm.device \
    ro.product.product.device \
    ro.product.system_ext.device \
    ro.twrp.device; do
    "$RESETPROP" "$prop" "$CODENAME" 2>/dev/null
done

echo "set-device-codename: hwname='${HWNAME:-unset}' -> codename='$CODENAME'" > "$LOG"
exit 0
