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
    # Series isolation: 12.1 stays in v1.0.x, 14.1 in v1.1.x, 16.0 in
    # v1.2.x even when higher-series tags already exist.
    [ "$(printf 'v1.0.8\nv1.1.0\n' | bash ci/next-version.sh v1.0)" = "v1.0.9" ]
    [ "$(printf 'v1.0.8\nv1.1.0\n' | bash ci/next-version.sh v1.1)" = "v1.1.1" ]
    [ "$(printf 'v1.0.8\n' | bash ci/next-version.sh v1.1)" = "v1.1.0" ]
    [ "$(printf '' | bash ci/next-version.sh v1.2)" = "v1.2.0" ]
}

test_tree() {
    bash scripts/check-tree.sh >/dev/null
    bash scripts/check-deps.sh >/dev/null
}

test_verify_image() {
    # Craft a minimal v0 boot image: 2048-byte page, kernel/ramdisk sizes
    # in the standard header offsets (8 / 16 / 36).
    python3 - "$TMP/boot.img" <<'EOF'
import struct, sys
page = 2048
hdr = bytearray(1632)
hdr[0:8] = b"ANDROID!"
struct.pack_into("<I", hdr, 8, 100)     # kernel_size
struct.pack_into("<I", hdr, 16, 200)    # ramdisk_size
struct.pack_into("<I", hdr, 36, page)   # page_size
out = bytes(hdr).ljust(page, b"\0") + b"K" * 100
out = out.ljust(page * 2, b"\0") + b"R" * 200
out = out.ljust(page * 3, b"\0")
open(sys.argv[1], "wb").write(out)
EOF
    bash ci/make-installer-zip.sh "$TMP/boot.img" "$TMP/boot.zip" >/dev/null
    bash ci/verify-image.sh "$TMP/boot.img" "$TMP/boot.zip" >/dev/null
    # v3 layout (what mkbootimg emits for fox_12.1): ramdisk_size @12,
    # header_size @36, 4096-byte pages, cmdline present after the header.
    python3 - "$TMP/boot3.img" <<'EOF'
import struct, sys
hdr = bytearray(4096)
hdr[0:8] = b"ANDROID!"
struct.pack_into("<I", hdr, 8, 100)      # kernel_size
struct.pack_into("<I", hdr, 12, 200)     # ramdisk_size (v3 offset)
struct.pack_into("<I", hdr, 16, 0x0C000001)  # os_version (must not be read as ramdisk)
struct.pack_into("<I", hdr, 36, 4096)    # header_size (v3 offset)
hdr[40:48] = b"console="                 # cmdline starts here in v3
out = bytes(hdr) + b"K" * 100
out = out.ljust(8192, b"\0") + b"R" * 200
out = out.ljust(12288, b"\0")
open(sys.argv[1], "wb").write(out)
EOF
    bash ci/verify-image.sh "$TMP/boot3.img" >/dev/null
    # Bad magic must be rejected.
    head -c 8192 /dev/zero > "$TMP/bad.img"
    if bash ci/verify-image.sh "$TMP/bad.img" >/dev/null 2>&1; then
        echo "verify-image accepted a non-boot image" >&2
        return 1
    fi
    # An image larger than the 100 MiB recovery partition must be rejected.
    cp "$TMP/boot.img" "$TMP/big.img"
    truncate -s 104857601 "$TMP/big.img"
    if bash ci/verify-image.sh "$TMP/big.img" >/dev/null 2>&1; then
        echo "verify-image accepted an oversize image" >&2
        return 1
    fi
}

test_theme_canvas() {
    python3 - <<'EOF'
import glob
import xml.etree.ElementTree as ET
from collections import Counter

ui = ET.parse("recovery/theme/ui.xml").getroot()
res = ui.find("./details/resolution")
W, H = int(res.get("width")), int(res.get("height"))

pages = Counter()
bad = []
for f in sorted(glob.glob("recovery/theme/**/*.xml", recursive=True)):
    root = ET.parse(f).getroot()
    for p in root.iter("page"):
        pages[p.get("name")] += 1
    for el in root.iter():
        for child in el:
            if child.tag != "placement":
                continue
            try:
                x, y = int(child.get("x")), int(child.get("y"))
                w, h = int(child.get("w", 0)), int(child.get("h", 0))
            except (TypeError, ValueError):
                continue  # %var% placements are resolved at runtime
            if el.tag == "battery":
                # Battery placement x is the cluster's RIGHT edge (icon
                # extends left from it); only the anchor must be in canvas.
                if not (0 <= x <= W and 0 <= y and y + h <= H):
                    bad.append(f"{f}: battery anchor ({x},{y}) outside {W}x{H}")
                continue
            if x < 0 or y < 0 or x + w > W or y + h > H:
                bad.append(f"{f}: {el.tag} at ({x},{y}) {w}x{h} overflows {W}x{H}")
assert not bad, "\n".join(bad)

# Battery ICON removed by request: percentage only, bolt before the
# percentage while charging, single-space separators (no double gap).
statusbar = open("recovery/theme/pages/templates/statusbar.xml").read()
assert "<battery" not in statusbar, "battery icon object must be gone"
assert "%tw_battery_charge%" in statusbar, "percentage text missing"
assert 'var1="charging_now"' in statusbar and 'resource="bolt"' in statusbar, "charging bolt missing"
assert "  |  " not in statusbar, "double-space separator still present"

# Navbar must render AFTER tablet_right_pane in every body variant:
# the pane's console rect covers the button row, so navbar-first order
# hid the navbar on Settings and every other base/body page.
base_root = ET.parse("recovery/theme/pages/templates/base.xml").getroot()
# Only definitions (direct children of <templates>), not <template/> usages.
for t in base_root.find("templates"):
    name = t.get("name")
    if name not in ("body", "body_key", "body_num", "body_ct", "tabs"):
        continue
    kids = [c.get("name") for c in t if c.tag == "template"]
    nav_idx = [i for i, k in enumerate(kids) if k and "navbar" in k]
    assert nav_idx, f"{name} template has no navbar"
    if "tablet_right_pane" in kids:
        assert min(nav_idx) > kids.index("tablet_right_pane"), \
            f"{name}: navbar must come after tablet_right_pane"
dups = [n for n, c in pages.items() if c > 1]
assert not dups, f"duplicate overlay pages: {dups}"
vars_ = Counter(v.get("name") for v in ET.parse("recovery/theme/resources/vars.xml").getroot().iter("variable"))
vdups = [n for n, c in vars_.items() if c > 1]
assert not vdups, f"duplicate theme variables: {vdups}"
EOF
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

test_nav_customization() {
    python3 - <<'EOF'
import xml.etree.ElementTree as ET

# Forced navbar behaviour: Nougat style always, gestures off, console
# button always shown - none of them may be persist-backed, otherwise a
# previously saved user setting would override the forced values.
vars_root = ET.parse('recovery/theme/resources/vars.xml').getroot()
vmap = {v.get('name'): v for v in vars_root.iter('variable')}
assert vmap['navbar_style'].get('value') == '0', 'navbar_style must be 0 (Nougat)'
assert vmap['navbar_style'].get('persist') is None, 'navbar_style must not persist'
assert vmap['navbar_sams'].get('persist') is None, 'navbar_sams must not persist'
assert vmap['show_slideout'].get('value') == '1' and vmap['show_slideout'].get('persist') is None

nav_root = ET.parse('recovery/theme/themes/navbar.xml').getroot()
nmap = {v.get('name'): v for v in nav_root.iter('variable')}
assert nmap['real_gestures_enable'].get('value') == '0', 'gestures must be forced off'
assert nmap['real_gestures_enable'].get('persist') is None

# Customization overlay: gesture/nav/splash pages and the brand-theme
# selector removed; battery style selector and dark-forced theme kept.
cust = open('recovery/theme/pages/customization.xml').read()
for gone in ('ext_custom_gest', 'ext_custom_nav', 'ext_custom_splash',
             'apply_splash', 'get_splash_info', 'Fox brand themes',
             'theme_style_tmp=Cream', 'theme_style_tmp=Black',
             'ext_custom_theme', 'ext_custom_status'):
    assert gone not in cust, f'customization still references {gone}'
cust_root = ET.parse('recovery/theme/pages/customization.xml').getroot()
pages = {p.get('name') for p in cust_root.iter('page')}
assert 'ext_custom_status' not in pages and 'apply_changes' in pages
assert 'style_battery' not in cust, 'status bar customization (battery style) must be removed'
assert 'tw_action_thread_running' in cust, 'apply_changes ftls guard missing'

style_root = ET.parse('recovery/theme/themes/style.xml').getroot()
smap = {v.get('name'): v for v in style_root.iter('variable')}
assert smap['theme_style'].get('value') == 'Dark', 'theme must be forced Dark'
assert smap['theme_style'].get('persist') is None

# Advanced -> ADB Sideload: no ftls in the tap chain (a threaded action
# anywhere makes the whole chain threaded and droppable); the probe
# lives on the sideload page load instead, guarded by thread state.
adv = open('recovery/theme/pages/advanced.xml').read()
listitem = adv[adv.index('{@adb_sideload_btn}'):adv.index('{@adb_sideload_btn}') + 400]
assert 'function="ftls"' not in listitem.split('</listitem>')[0], 'ftls still in sideload tap chain'
sideload = adv[adv.index('<page name="sideload">'):]
assert 'tw_action_thread_running' in sideload[:600], 'sideload page-load probe guard missing'

# Notification-panel brightness is a swipe bar (thick track + pill
# handle), not the old thin line bar.
anywhere = open('recovery/theme/pages/anywhere.xml').read()
qs = anywhere[anywhere.index('<page name="quick_settings">'):]
assert 'qs_bright_track' in qs and 'qs_bright_handle' in qs, 'swipe-bar brightness resources missing'
assert 'lineh="40"' in qs and 'sliderw="112"' in qs, 'swipe-bar dimensions missing'
assert '<dimensions lineh="6"' not in qs, 'old thin line bar still in quick_settings'
assert 'w="2560"' in anywhere, 'QS panel not widened to 2560'
assert 'w="2304"' in qs, 'brightness swipe bar not widened to 2304'

# NTFS mount path: kernel ntfs3 preferred over ntfs-3g (which exits 16
# EBUSY on volumes claimed by the kernel driver), ntfs3.ko staged, and
# init must not pre-create the storage mountpoints TWRP creates itself.
patch = open('patches/recovery/0007-partition-ntfs3-kernel-mount.patch').read()
assert '/sys/module/ntfs3' in patch and '"ntfs3"' in patch
assert 'ntfs3.ko' in open('prebuilt/modules.seed').read()
init_rc = open('recovery/root/init.recovery.qcom.rc').read()
assert 'mkdir /external_sd' not in init_rc and 'mkdir /usb_otg' not in init_rc

# Home (O) button goes up one level per tap (key back), ending at the
# Files/main page; it must not jump straight to main via key home.
navbar = open('recovery/theme/pages/templates/navbar.xml').read()
home_tpl = navbar[navbar.index('<template name="navbar_home">'):]
home_tpl = home_tpl[:home_tpl.index('</template>')]
assert '<action function="key">back</action>' in home_tpl, 'home button must pop one level (key back)'
assert '<action function="key">home</action>' not in home_tpl, 'home button must not jump straight to main'

# Numbers row always shown on the keyboard (forced, not persisted).
assert vmap['key_numbar'].get('value') == '1' and vmap['key_numbar'].get('persist') is None

# Storage entries detect independently: no shared device2 fallback that
# makes MicroSD appear when only USB-OTG is attached (or vice versa).
flags = open('recovery/root/system/etc/twrp.flags').read()
usb_line = [l for l in flags.splitlines() if l.startswith('/usb_otg')][0]
sd_line = [l for l in flags.splitlines() if l.startswith('/external_sd')][0]
assert '/dev/block/usb_otg' in usb_line.split('flags=')[0], 'usb_otg primary must be the watcher symlink'
assert usb_line.count('/dev/block/') == 2 and '/dev/block/sdg1' in usb_line
assert sd_line.count('/dev/block/') == 1 and 'mmcblk1p1' in sd_line, 'external_sd must have no device2 fallback'

# Battery cluster alignment: anchor clear of the rounded corner, slot
# text ending close enough that the gap stays even at 100%.
statusbar = open('recovery/theme/pages/templates/statusbar.xml').read()
assert '<placement x="3300" y="22" placement="1"/>' in statusbar, 'battery percent anchor'
assert '<placement x="3165" y="28" placement="1"/>' in statusbar, 'charging bolt anchor'
assert '<placement x="3100" y="22" placement="1"/>' in statusbar

# QS tile uses Copy Log to SD (kernel + logcat), not the old Logcat dump.
assert 'tw_action=copylog' in anywhere and 'dump-fox-logs' not in anywhere.split('<page name="quick_settings">')[1]

# Screenshots go directly to internal storage root (C++ patch 0008).
shot_patch = open('patches/recovery/0008-action-screenshot-to-sdcard-root.patch').read()
assert 'strcpy(path, "/sdcard/");' in shot_patch

# Install ZIP page: KernelSU (not Magisk), bounded filename, compressed
# layout with no screen_h-anchored rows colliding with the options list.
install = open('recovery/theme/pages/install.xml').read()
fc = install[install.index('<page name="flash_confirm">'):]
fc = fc[:fc.index('</page>')]
assert 'Add KernelSU' in fc and 'Magisk' not in fc and 'fox_magisk' not in fc
assert 'KernelSU_Installer.zip' in fc and '/FFiles/KernelSU' in fc
assert 'w="980"' in fc and '%row_btn' not in fc and '%slider_y%' not in fc
assert 'y="1805"' in fc and 'h="560"' in fc
# Swipe-to-flash must be visible and touchable: the flash slider carries an
# inline resource (base/used/touch) backed by our own high-contrast images,
# so a missing/dark upstream handle can't leave it invisible or 20px-wide.
assert '<resource base="slider_track" used="slider_track_used" touch="slider_touch"/>' in fc, 'flash slider inline resource missing'
_style = open('recovery/theme/themes/style.xml').read()
for _n in ('slider_track', 'slider_track_used', 'slider_touch'):
    assert f'name="{_n}"' in _style, f'{_n} not defined in theme style.xml'
assert '{@swipe_to_install}' in fc

# Decrypt pages are full-screen centered (lockscreen-style), not split-pane:
# no body_ct/decrypt_page templates, centered PIN pad + navbar cluster.
mount = open('recovery/theme/pages/mount.xml').read()
dec = mount[mount.index('<page name="decrypt">'):mount.index('<page name="decrypt_redirect">')]
assert 'body_ct' not in dec and 'decrypt_page' not in dec and 'keyboardnum"/' not in dec.replace('keyboardnum_centered', '')
assert 'keyboardnum_centered' in dec and 'keyboardtemplate_centered' in dec
assert '<placement x="1680" y="300" placement="4"/>' in dec, 'centered decrypt header missing'
assert '<placement x="1374" y="%row_navbtn_y%"' in dec, 'centered navbar cluster missing'
assert '<placement x="1356" y="760" w="648" h="648"/>' in dec, 'centered pattern grid missing'

# No direct arithmetic in placement attributes anywhere in the overlay:
# LoadAttrInt only substitutes %vars% (atoi truncates at the operator),
# arithmetic is evaluated only when a <variable> is loaded.
import glob as _glob
import re as _re
for f in _glob.glob('recovery/theme/**/*.xml', recursive=True):
    for tag in _re.findall(r'<placement[^>]*>', open(f).read()):
        m = _re.search(r'(?:x|y|w|h)="%[a-z_]+%[-+*/]', tag)
        if m:
            raise AssertionError(f'{f}: direct placement arithmetic in {tag[:80]} - use a variable instead')
assert 'name="decrypt_switch_y"' in open('recovery/theme/resources/vars.xml').read()

# Two-workflow split must stay correct: publish-release checks out the
# tree (ci/publish-release.sh lives there) and derives the tag from the
# artifact filename - never from head_branch, which is `main` even for
# fox_14.1 dispatches and would publish the wrong series.
pub = open('.github/workflows/publish-release.yml').read()
assert 'actions/checkout' in pub, 'publish workflow missing checkout'
assert "grep -oE 'v[0-9]+" in pub, 'publish workflow must derive tag from artifact filename'
assert 'head_branch' not in pub, 'publish workflow must not derive series from head_branch'
assert 'actions: read' in pub, 'publish workflow needs actions:read to download cross-run artifacts'
assert 'run-attempt' not in pub, 'download-artifact@v8 dropped the run-attempt input'
assert 'workflow_dispatch' in pub and 'inputs.run_id' in pub, 'manual publish recovery path missing'
build_wf = open('.github/workflows/build.yml').read()
assert 'Publish release assets' not in build_wf, 'release step leaked back into build.yml'
assert 'tags:' not in build_wf, 'tag push trigger re-adds duplicate rebuilds on release publish'
assert "inputs.fox_branch == '16.0' && '-j1' || inputs.fox_branch == '14.1' && '-j2' || '-j4'" in open('.github/workflows/_build-device.yml').read()
assert not _re.search(r'(?m)^mka nothing\b', open('ci/build-stage-compile.sh').read()), 'split compile re-runs soong analysis per mka call (measured 41m repeat)'
_wf = open('.github/workflows/_build-device.yml').read()
assert '16.0) swap_gb=20' in _wf and '*)    swap_gb=16' in _wf, 'fox_16.0 needs 20G swap (16G OOMd soong_build); others 16G'
assert 'USE_CCACHE: "false"' in _wf, 'ccache must be disabled on CI to save runner disk'
assert '.ccache' not in _wf, 'ccache restore/prepare steps must stay removed'
assert 'fox_${FOX_BRANCH}/.repo' in _wf, '.repo must be pruned after prepare-device to free disk'
assert _wf.index('./ci/prepare-device.sh') < _wf.index('fox_${FOX_BRANCH}/.repo'), \
    '.repo must be pruned AFTER prepare-device.sh (which needs bootable/recovery/.git)'
assert _wf.index('fox_${FOX_BRANCH}/.repo') < _wf.index('./ci/build-stage-envsetup.sh'), \
    '.repo must be pruned BEFORE compile starts'
assert 'avail_gb' in _wf and '16.0' in _wf, 'fox_16.0 free-disk preflight check missing'
assert './ci/verify-image.sh' in _wf, 'post-build image/zip verification missing'

# Branch-specific compile/envsetup guards for fox_16.0.
assert 'bp2a-eng' in open('ci/build-stage-envsetup.sh').read(), 'fox_16.0 lunch target missing in envsetup'
_compile = open('ci/build-stage-compile.sh').read()
assert 'bp2a-eng' in _compile and 'GOMEMLIMIT:-4GiB' in _compile, 'fox_16.0 GOMEMLIMIT/lunch missing in compile'

# Branch-specific recovery patches: prepare-device.sh must select
# patches/recovery-<branch>/ overrides, and the 16.0 set must exist for
# the patches whose fox_12.1 context drifted on fox_16.0 (0002/0003).
prep = open('ci/prepare-device.sh').read()
assert 'patches/recovery-${FOX_BRANCH}' in prep, 'prepare-device lacks branch patch override logic'
for _n in ('0002-twrp-functions-clean-console-banner.patch',
           '0003-data-enable-fastcharge-and-ist-timezone.patch'):
    assert open(f'patches/recovery-16.0/{_n}').read().startswith('diff --git'), _n
EOF
}

echo "== script/config tests =="
run "device matrix JSON" test_list_devices
run "installer zip" test_installer_zip
run "package img + zip (no sha256)" test_package
run "next-version auto tag" test_next_version
run "device tree + deps checks" test_tree
run "verify-image (boot header/size)" test_verify_image
run "theme XML / workflow YAML" test_xml_yaml
run "theme canvas bounds" test_theme_canvas
run "navbar forced + customization removals" test_nav_customization

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
