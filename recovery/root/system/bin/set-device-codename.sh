#!/system/bin/sh
#
# Detect the exact hardware codename (ruan for 5G, dizi for WiFi) and brand/model
# at boot and set ro.product.* properties via resetprop so AnyKernel3 kernel
# installers, ROM OTA asserts, and recovery UI see the exact device identity.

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

SKU="$(getprop ro.boot.product.hardware.sku 2>/dev/null)"
[ -n "$SKU" ] || SKU="$(getprop ro.boot.hardware.sku 2>/dev/null)"
BOOT_BRAND="$(getprop ro.boot.brand 2>/dev/null)"

case "$HWNAME" in
    ruan|dizi)
        CODENAME="$HWNAME"
        ;;
    *)
        case "$SKU" in
            *ruan*|*5G*|*5g*) CODENAME="ruan" ;;
            *) CODENAME="dizi" ;;
        esac
        ;;
esac

# Detect Redmi vs POCO if the bootloader exposes a brand/SKU hint.
BRAND_HINT="$(printf '%s %s' "$SKU" "$BOOT_BRAND" | tr '[:upper:]' '[:lower:]')"
case "$BRAND_HINT" in
    *poco*)
        BRAND="POCO"
        if [ "$CODENAME" = "ruan" ]; then
            MODEL="POCO Pad 5G"
        else
            MODEL="POCO Pad"
        fi
        ;;
    *redmi*)
        BRAND="Redmi"
        if [ "$CODENAME" = "ruan" ]; then
            MODEL="Redmi Pad Pro 5G"
        else
            MODEL="Redmi Pad Pro"
        fi
        ;;
    *)
        BRAND="Redmi"
        if [ "$CODENAME" = "ruan" ]; then
            MODEL="Redmi Pad Pro 5G / POCO Pad 5G"
        else
            MODEL="Redmi Pad Pro (Wi-Fi) / POCO Pad"
        fi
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

for prop in \
    ro.product.brand \
    ro.product.system.brand \
    ro.product.vendor.brand \
    ro.product.odm.brand \
    ro.product.product.brand \
    ro.product.system_ext.brand; do
    "$RESETPROP" "$prop" "$BRAND" 2>/dev/null
done

for prop in \
    ro.product.model \
    ro.product.marketname \
    ro.product.system.model \
    ro.product.vendor.model \
    ro.product.odm.model \
    ro.product.product.model \
    ro.product.system_ext.model; do
    "$RESETPROP" "$prop" "$MODEL" 2>/dev/null
done

echo "set-device-codename: hwname='${HWNAME:-unset}' sku='${SKU:-unset}' -> codename='$CODENAME' brand='$BRAND' model='$MODEL'" > "$LOG"
exit 0
