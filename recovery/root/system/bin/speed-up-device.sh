#!/system/bin/sh
#
# Speed Up Device script (by Siddharth_Sarkar)
# Clears Android/app caches, stale temp/log directories, empty folders,
# and trims old local backups while keeping the 3 most recent ones.
#

if [ ! -d /data/media/0 ]; then
    mount /data 2>/dev/null || true
fi
if [ ! -d /cache ]; then
    mount /cache 2>/dev/null || true
fi

if [ ! -d /data/media/0 ]; then
    echo "E: /data/media/0 not found (decrypt /data first)"
    exit 1
fi

echo "Speed Up Device (by Siddharth_Sarkar): starting optimization..."

dirs=$(find /data -type d \( \
    -name 'cache' -o -name 'code_cache' -o -name 'dalvik-cache' \
    -o -name 'package_cache' -o -name 'resource-cache' -o -name 'gallery_disk_cache' \
\) 2>/dev/null)

total_size=0
for dir in $dirs; do
    [ -d "$dir" ] || continue
    dir_size=$(du -ms "$dir" 2>/dev/null | awk '{print $1}')
    case "$dir_size" in
        ''|*[!0-9]*) dir_size=0 ;;
    esac
    total_size=$((total_size + dir_size))
done

mkdir -p /data/media/0/Download 2>/dev/null || true
echo "[$(date +"%H:%M:%S-%d/%m/%Y")]: Delete ${total_size}MB cache" >> /data/media/0/Download/Speed-Up-by-Siddharth_Sarkar.log

# Clear system and app caches
rm -rf /cache/* 2>/dev/null || true
find /data -type d \( \
    -name 'resource-cache' -o -name 'package_cache' -o -name 'dalvik-cache' \
    -o -name 'code_cache' -o -name 'cache' -o -name 'gallery_disk_cache' \
\) -exec rm -rf {} + 2>/dev/null || true

# Clean temporary/log directories in primary and dual-app spaces
for media_dir in /data/media/0 /data/media/10; do
    [ -d "$media_dir" ] || continue
    find "$media_dir" \( \
        -name "com.xiaomi.bluetooth" -o -name "debug_log" -o -name "BugReportCache" \
        -o -name ".deleteRecord" -o -name ".UTSystemConfig" -o -name ".xlDownload" \
        -o -name ".thumbnails" \
    \) -type d -exec rm -rf {} + 2>/dev/null || true
    find "$media_dir" -type d -empty -delete 2>/dev/null || true
done

# Keep only the 3 most recent local backups
for pattern in \
    "/data/media/0/SwiftBackup/accounts/*/backups/calls/local/*" \
    "/data/media/0/SwiftBackup/accounts/*/backups/sms/local/*" \
    "/data/media/0/MIUI/backup/AllBackup/*/"; do
    # shellcheck disable=SC2086
    ls -dt $pattern 2>/dev/null | tail -n +4 | xargs rm -rf 2>/dev/null || true
done

sync
echo "I: Optimization completed! Freed ~${total_size}MB cache."
echo "I: Log saved to /sdcard/Download/Speed-Up-by-Siddharth_Sarkar.log"
