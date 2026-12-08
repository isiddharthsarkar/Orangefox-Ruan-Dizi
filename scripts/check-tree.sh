#!/usr/bin/env bash
#
# Fast, source-less sanity checks for the device tree. Runs locally and in
# .github/workflows/validate.yml.
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

FAILED=0
ok()   { printf '  ok   %s\n' "$*"; }
fail() { printf '  FAIL %s\n' "$*"; FAILED=$((FAILED + 1)); }

echo "== required files =="
for f in \
    AndroidProducts.mk BoardConfig.mk device.mk fox_ruan_dizi.mk \
    twrp_ruan.mk twrp_dizi.mk vendorsetup.sh \
    recovery/root/system/etc/recovery.fstab \
    recovery/root/system/etc/twrp.flags \
    recovery/root/init.recovery.qcom.rc \
    recovery/root/system/bin/otg-watch.sh \
    recovery/root/system/bin/otg-mode.sh \
    prebuilt/Android.mk prebuilt/modules.seed \
    ci/make-installer-zip.sh \
    scripts/fetch-prebuilts.sh README.md; do
    [ -e "$f" ] && ok "$f" || fail "missing $f"
done

echo "== shell syntax =="
while IFS= read -r script; do
    if bash -n "$script" 2>/dev/null; then
        ok "$script"
    else
        fail "bash -n $script"
    fi
done < <(find . -path ./.git -prune -o -name '*.sh' -print | sort)

echo "== fstab syntax =="
for f in recovery/root/system/etc/recovery.fstab recovery/root/system/etc/twrp.flags; do
    while IFS= read -r line; do
        case "$line" in ''|'#'*) continue ;; esac
        # shellcheck disable=SC2086
        set -- $line
        if [ "$#" -lt 4 ]; then
            fail "$f: too few fields: $line"
        fi
    done < "$f"
    ok "$f parsed"
done

echo "== executables =="
for f in vendorsetup.sh recovery/root/system/bin/*.sh scripts/*.sh ci/*.sh; do
    [ -x "$f" ] && ok "$f is executable" || fail "$f is not executable"
done

echo "== line endings =="
while IFS= read -r f; do
    if grep -q $'\r' "$f" 2>/dev/null; then
        fail "CRLF line endings: $f"
    fi
done < <(find . -path ./.git -prune -o -type f \
    \( -name '*.sh' -o -name '*.mk' -o -name '*.rc' -o -name '*.fstab' \
       -o -name '*.flags' -o -name '*.yml' -o -name '*.md' -o -name '*.prop' \
       -o -name '*.patch' \) -print | sort)
ok "text files checked for CRLF"

echo "== no binaries committed in prebuilt =="
while IFS= read -r f; do
    case "$f" in
        prebuilt/Android.mk|prebuilt/modules.seed|prebuilt/README.md) ;;
        *) fail "unexpected staged file: $f (run scripts/fetch-prebuilts.sh instead)" ;;
    esac
done < <(find prebuilt -type f | sort)

echo
if [ "$FAILED" -gt 0 ]; then
    echo "E: $FAILED check(s) failed"
    exit 1
fi
echo "All checks passed."
