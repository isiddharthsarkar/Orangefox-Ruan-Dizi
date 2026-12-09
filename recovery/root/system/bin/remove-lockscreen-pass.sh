#!/system/bin/sh
#
# Remove Android lockscreen password/PIN/pattern credential files from /data/system.
#

if [ ! -d /data/system ]; then
    mount /data 2>/dev/null || true
fi

if [ ! -d /data/system ]; then
    echo "E: /data/system not found (decrypt /data first)"
    exit 1
fi

rm -f \
    /data/system/locksettings.db \
    /data/system/locksettings.db-shm \
    /data/system/locksettings.db-wal \
    /data/system/gatekeeper.password.key \
    /data/system/gatekeeper.pattern.key \
    /data/system/password.key \
    /data/system/gesture.key \
    /data/system/users/*/gatekeeper.*.key 2>/dev/null

sync
echo "I: Lockscreen password/PIN/pattern files removed."
