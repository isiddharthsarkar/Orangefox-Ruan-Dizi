#!/usr/bin/env bash
#
# Self-contained tests: no Android source tree and no device required.
#
#   ./tests/run-tests.sh
#
# Exercises the CI scripts (device matrix, installer zip, packaging) and the
# static checks (device tree, theme XML, workflow YAML).
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PASS=0
FAIL=0
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

run() {
    local name="$1"
    shift
    if "$@" >"$TMP/test.log" 2>&1; then
        PASS=$((PASS + 1))
        printf '  ok   %s\n' "$name"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL %s\n' "$name"
        sed 's/^/       /' "$TMP/test.log" | tail -20
    fi
}

test_list_devices() {
    bash ci/list-devices.sh --json | python3 -c '
import json, sys
d = json.load(sys.stdin)
inc = d["include"]
assert len(inc) == 1, inc
assert inc[0]["device"] == "ruan_dizi", inc
assert inc[0]["product"] == "twrp_ruan_dizi", inc
'
    [ "$(bash ci/list-devices.sh)" = "ruan_dizi" ]
}

test_installer_zip() {
    dd if=/dev/zero of="$TMP/recovery.img" bs=1024 count=8 2>/dev/null
    bash ci/make-installer-zip.sh "$TMP/recovery.img" "$TMP/installer.zip" >/dev/null
    unzip -l "$TMP/installer.zip" | grep -q 'recovery.img'
    unzip -l "$TMP/installer.zip" | grep -q 'META-INF/com/google/android/update-binary'
    unzip -p "$TMP/installer.zip" META-INF/com/google/android/update-binary | bash -n
    unzip -p "$TMP/installer.zip" META-INF/com/google/android/updater-script | grep -q 'FLASHAFTERUPDATEV2'
}

test_package() {
    mkdir -p "$TMP/fox/out/target/product/ruan_dizi" "$TMP/artifacts"
    dd if=/dev/zero of="$TMP/fox/out/target/product/ruan_dizi/recovery.img" bs=1024 count=8 2>/dev/null
    FOX_SOURCE="$TMP/fox" DEVICE=ruan_dizi DEST="$TMP/artifacts" RUAN_RELEASE_VERSION=9.9 \
        bash ci/package.sh >/dev/null
    ls "$TMP/artifacts"/*UNOFFICIAL-9.9*.img >/dev/null
    ls "$TMP/artifacts"/*UNOFFICIAL-9.9*.zip >/dev/null
    # sha256 files are deliberately not published (user convenience).
    if ls "$TMP/artifacts"/*.sha256 >/dev/null 2>&1; then
        echo "unexpected .sha256 file(s) in artifacts:" >&2
        ls "$TMP/artifacts" >&2
        return 1
    fi
}

test_next_version() {
    # No tags yet -> first release.
    [ "$(printf '' | bash ci/next-version.sh)" = "v1.0.0" ]
    # Highest vX.Y.Z wins by version sort (v1.0.10 > v1.0.9); non-semver
    # tags such as v2.5 / latest are ignored.
    [ "$(printf 'v1.0.4\nv1.0.9\nv1.0.10\nv2.5\nlatest\n' | bash ci/next-version.sh)" = "v1.0.11" ]
    [ "$(printf 'v1.0.4\nv2.0.0\nv1.9.9\n' | bash ci/next-version.sh)" = "v2.0.1" ]
    # Current repo state: v1.0.4 is the latest tag, so next is v1.0.5.
    [ "$(printf 'v1.0.0\nv1.0.1\nv1.0.2\nv1.0.3\nv1.0.4\n' | bash ci/next-version.sh)" = "v1.0.5" ]
}

test_tree() {
    bash scripts/check-tree.sh >/dev/null
}

test_xml_yaml() {
    python3 - <<'EOF'
import glob
import xml.etree.ElementTree as ET

files = sorted(glob.glob('recovery/theme/**/*.xml', recursive=True))
assert files, 'no theme XML files found'
for f in files:
    ET.parse(f)

try:
    import yaml
except ImportError:
    yaml = None
if yaml:
    for f in sorted(glob.glob('.github/workflows/*.yml') + glob.glob('.github/actions/*/action.yml')):
        with open(f) as fh:
            yaml.safe_load(fh)
EOF
}

echo "== script/config tests =="
run "device matrix JSON" test_list_devices
run "installer zip" test_installer_zip
run "package img + zip (no sha256)" test_package
run "next-version auto tag" test_next_version
run "device tree checks" test_tree
run "theme XML / workflow YAML" test_xml_yaml

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
