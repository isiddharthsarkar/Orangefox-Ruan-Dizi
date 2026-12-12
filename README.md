# OrangeFox Recovery for Redmi Pad Pro / Pad Pro 5G (dizi / ruan)

OrangeFox Recovery device tree for the **Redmi Pad Pro** (Wi-Fi, `dizi`), the
**POCO Pad** (`dizi`) and the **Redmi Pad Pro 5G / POCO Pad 5G** (`ruan`),
all built on Qualcomm's **SM7435** platform (codename `parrot`).

This tree targets the current OrangeFox release line (**R12.0**) and replaces
the earlier R11.3 port that shipped in `recovery.img` with a broken resolution,
no pen support, flaky USB-OTG, no working data decryption, SD-card mounting
problems and unreliable adb.

> **Status:** built in CI and tested on real hardware (`ruan` / `dizi`) with a custom **2560×1600 landscape split-pane tablet UI**, working FBE decryption, USB-PD charging/CPU temperature reporting, ADB/MTP, and unified `ruan`/`dizi` runtime codename detection.
>
> **Latest Release (`v1.0.7`):** [GitHub Releases](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/tag/v1.0.7) · [Recovery `.img`](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/download/v1.0.7/OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.7-20261212.img) · [Flashable `.zip`](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/download/v1.0.7/OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.7-20261212.zip)
>
> See [Status](#status) for the issue-by-issue notes and [docs/XDA-POST.md](docs/XDA-POST.md) for the XDA thread template. XDA thread: [OrangeFox Recovery Revamped R12.0 for RUAN-DIZI](https://xdaforums.com/t/recovery-unofficial-orangefox-recovery-revamped-r12-0-ruan-dizi.4812131/).

---

## About

| | |
|---|---|
| **Device** | Redmi Pad Pro / POCO Pad (`dizi`) · Redmi Pad Pro 5G / POCO Pad 5G (`ruan`) |
| **Platform** | Qualcomm SM7435-AB Snapdragon 7s Gen 2 (`parrot`) |
| **Recovery** | OrangeFox R12.0 (fox_12.1 by default; 14.1 and 16.0 selectable, 12.1 is the validated branch) |
| **Kernel** | Linux 5.10 (stock) or 6.6 ([kernel_xiaomi_ruan-6.6](https://github.com/noble6/kernel_xiaomi_ruan-6.6), [Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip)) |
| **Device trees** | [device_xiaomi_ruan-6.6](https://github.com/noble6/device_xiaomi_ruan-6.6) · [device_xiaomi_ruan-kernel-6.6](https://github.com/noble6/device_xiaomi_ruan-kernel-6.6) · [vendor_xiaomi_ruan-6.6](https://github.com/noble6/vendor_xiaomi_ruan-6.6) |

The standalone version of this page is [docs/about.html](docs/about.html).

### Device specifications

| | |
|---|---|
| SoC | Qualcomm SM7435-AB Snapdragon 7s Gen 2 (4 nm) |
| CPU | 4× Cortex-A78 @ 2.4 GHz + 4× Cortex-A55 @ 1.95 GHz |
| GPU | Adreno 710 |
| Display | 12.1" LCD, 2560×1600 (WQXGA), 120 Hz |
| Touch / pen | Novatek NT36532 (SPI), active pen support |
| RAM | 6 / 8 GB |
| Storage | 128 / 256 GB UFS 2.2 + microSDXC |
| Battery | 10 000 mAh, 33 W |
| Shipped OS | Android 14 (HyperOS) |
| Recovery partition | 100 MB (`BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600`) |

---

## Status

What changed relative to the previous R11.3 port:

| Problem | Fix in this tree |
|---|---|
| **Resolution & Tablet UI** | The NT36532 panel (`1600×2560` native portrait) is rotated 90° (`TW_ROTATION := 90`, touch swap/flip) to **2560×1600 landscape** with a `3360×2100` (`0.762×` scale) split-pane OrangeFox theme: left pane for controls/files/menus, right pane for live console + dock + Nougat 3-button nav bar, full-width status bar (`CPU temp | RAM` · `12hr clock & date` · `Slot | codename | battery`), rounded Quick Settings panel, full-width landscape Terminal & Lockscreen, and Dark theme + IST (`+05:30`) + Force fast charge defaults. |
| **Codename & Identity** | Unified build (`twrp_ruan_dizi` / `RUAN-DIZI`) with boot-time `set-device-codename.sh` setting `ro.product.device` / `ro.build.product` to `ruan` (5G) or `dizi` (Wi-Fi) and Redmi/POCO model names via `resetprop` so AnyKernel3 and ROM zips flash cleanly. |
| **Touch & Pen** | `nt36532_spi.ko` + `xiaomi_touch.ko` and BOE/CSOT touch firmware are staged; finger touch works cleanly. `NVTCapacitivePen` (`input6`) is registered in kernel, though active pen tip scanning requires Xiaomi's proprietary Android `mipp`/Bluetooth daemon and is not active in recovery. |
| **USB-OTG & ADB/MTP** | `dwc3-msm`, USB PHY, `ucsi_glink`, `altmode-glink`, and `fsa4480-i2c` are loaded; `usb-rebind.sh` and `otg-watch.sh` handle ADB/MTP and `/dev/block/usb_otg` reliably. |
| **Data decryption** | FBE v2 + metadata encryption: `TW_USE_FSCRYPT_POLICY := 2`, `TW_INCLUDE_FBE_METADATA_DECRYPT := true`, `BOARD_USES_QCOM_FBE_DECRYPTION := true`. KeyMint/Keymaster 4.1, gatekeeper, and `qseecomd` come from `sm84xx-common`. |
| **Charging & Thermal** | `adsp-charger.sh` boots ADSP & restarts `health-hal-2-1` for USB-PD charging/battery status; `cpu-temp.sh` links the CPU thermal zone for live status-bar temperature. |
| **SD card** | SDC2 (`8804000.sdhci`) enumerates as `mmcblk1`; `/external_sd` uses `mmcblk1p1` with kernel exFAT (`TW_NO_EXFAT_FUSE := true`). |
| **Kernel support** | One unified image works on both stock `5.10` and `6.6` kernels (`vendor/lib/modules/<major.minor>`). See [docs/KERNEL-COMPAT.md](docs/KERNEL-COMPAT.md). |
| **Wipe & Fox Addons** | `twrp.flags` exposes `Metadata`, `System`, `System_EXT`, `Product`, `Vendor`, `Vendor_DLKM`, and `ODM` in **Wipe → Advanced Wipe**. **Fox Addons** includes **Remove Lockscreen Password**, **Speed Up Device**, **Remove FRP**, and **Quick Settings → Logcat** (`dump-fox-logs.sh` high-signal triage bundle). |

Legend: ✅ = verified on hardware · ⚠️ = partial / limited by Android userspace dependency.

| Feature | State |
|---|---|
| Landscape split-pane Tablet UI (3360×2100) | ✅ |
| Display, brightness, Dark theme & IST defaults | ✅ |
| Touch (finger) | ✅ |
| Active pen (stylus) | ⚠️ Kernel `input6` registered; needs Android `mipp`/BT daemon |
| USB-OTG storage, ADB, MTP | ✅ |
| FBE / metadata decryption | ✅ |
| Charging (USB-PD) & CPU temperature | ✅ |
| MicroSD | ✅ |
| Wipe (ROM logical partitions + Metadata) & Fox Addons | ✅ |
| Backup / restore, flashing, Fastbootd | ✅ |

**Known issues (v1.0.7):** a few cosmetic UI glitches remain. Everything
functional - boot, tablet UI, touch, decryption, charging, CPU temperature,
ADB/MTP, MicroSD and flashing - is working. Report UI problems on the
[XDA thread](https://xdaforums.com/t/recovery-unofficial-orangefox-recovery-revamped-r12-0-ruan-dizi.4812131/)
or with the "Device test report" issue template.

---

## Repository layout

The repository is a single unified OrangeFox device tree
(`device/xiaomi/ruan_dizi`) plus the automation around it. ruan (5G), dizi
(WiFi) and their POCO rebrands are the same SM7435 hardware, so there is one
product and one build. The CI is deliberately split into small pieces:

```
.
├── AndroidProducts.mk          # twrp_ruan_dizi lunch target
├── BoardConfig.mk              # board flags (display, partitions, modules)
├── device.mk                   # product glue
├── fox_ruan_dizi.mk               # OrangeFox settings
├── twrp_ruan_dizi.mk              # unified product for ruan + dizi
├── vendorsetup.sh              # fetches sm84xx-common, exports FOX/OF vars
├── recovery/
│   ├── root/                   # ramdisk overlay (fstab, twrp.flags, init, bin/)
│   │   ├── init.recovery.qcom.rc
│   │   ├── system/bin/{adsp-charger,cpu-temp,dump-fox-logs,otg-mode,otg-watch,remove-lockscreen-pass,select-modules,set-device-codename,speed-up-device,usb-rebind}.sh
│   │   └── system/etc/{recovery.fstab,twrp.flags,task_profiles.json}
│   └── theme/                  # 3360×2100 landscape split-pane tablet UI overlay
├── prebuilt/                   # binary staging area (not committed)
│   ├── Android.mk
│   ├── modules.seed            # modules resolved through modules.dep
│   └── README.md
├── scripts/
│   ├── fetch-prebuilts.sh      # kernel, modules, touch firmware
│   ├── record-deps.sh          # pin upstream revisions into deps.lock
│   └── check-tree.sh           # fast validation
├── tests/run-tests.sh          # self-contained script/config tests
├── deps.lock                   # recorded upstream revisions
├── ci/                         # shared build logic (local + CI)
│   ├── config.sh  sync-sources.sh  prepare-device.sh
│   ├── build-device.sh  package.sh  make-installer-zip.sh
│   ├── publish-release.sh  list-devices.sh
├── docs/about.html             # standalone about page
├── docs/FEATURES.md            # per-feature notes + validation checklist
├── docs/KERNEL-COMPAT.md       # 5.10 and 6.6 support
├── docs/CLYRA-FLIP.md          # Clyra-Flip kernel compatibility
├── docs/TABLET-UI.md           # split/tablet UI analysis and plan
├── docs/REGRESSION.md          # hardware checklist for ruan/dizi
├── patches/
│   ├── clyra-flip/             # fixes to apply to the Clyra-Flip repo
│   └── recovery/               # OrangeFox bootable/recovery C++ patches
└── .github/
    ├── ISSUE_TEMPLATE/device-test-report.md
    ├── actions/free-disk-space/
    └── workflows/
        ├── build.yml           # orchestrator (auto-versioned v1.0.x release)
        ├── _build-device.yml   # reusable worker
        └── validate.yml        # tree, XML, shellcheck, patch & YAML checks
        └── validate.yml        # tree, shellcheck, workflow YAML
```

### CI structure

`build.yml` is the orchestrator. It asks `ci/list-devices.sh` for the matrix
(one entry, `ruan_dizi`) and calls `_build-device.yml` with `max-parallel: 1`:

- the build runs in its own reusable job, separate from validation and release;
- the job syncs, prepares, builds and uploads its artifacts;
- ccache and the kernel/vendor checkouts are cached; the kernel/vendor
  checkouts are pinned to the commits in `deps.lock` (`--no-pin` in
  `scripts/fetch-prebuilts.sh` tracks branch tips instead), and every
  packaged image/zip must pass `ci/verify-image.sh` before upload;
- every successful build publishes its assets to GitHub Releases with an
  auto-incremented version **within its OrangeFox branch's series**
  (12.1 → `v1.0.x`, 14.1 → `v1.1.x`, 16.0 → `v1.2.x`): a tag (`v*`) creates
  a release for that tag, while manual/scheduled runs bump the patch of
  the highest existing tag *in that branch's series* via
  `ci/next-version.sh` - the series can never cross;
- `validate.yml` is a separate fast gate (tree checks, shellcheck, YAML).

The same `ci/` scripts run locally, so CI and a developer build do exactly the
same steps.

---

## Building

### Requirements

- Linux x86_64, 16 GB RAM recommended
- ~45 GB disk for fox_12.1, ~85 GB for fox_14.1/16.0
- `git`, `repo`, OpenJDK 11 (fox_12.1), build-essential, ccache, rsync

### 1. Put the tree in place

```bash
git clone https://github.com/<you>/Orangefox-Ruan-Dizi.git
cd Orangefox-Ruan-Dizi
```

When building inside an OrangeFox source tree, clone it to
`device/xiaomi/ruan_dizi`.

### 2. Stage the device binaries

The kernel, kernel modules and touch firmware are not stored in git:

```bash
./scripts/fetch-prebuilts.sh
```

This clones `device_xiaomi_ruan-kernel-6.6` and `vendor_xiaomi_ruan-6.6`
into `~/.cache/ruan-recovery`, copies `Image`/`ruan.dtb`, resolves the modules
listed in `prebuilt/modules.seed` through `modules.dep`, and copies the
NT36532 firmware.

### 3. Sync OrangeFox

```bash
./ci/sync-sources.sh          # fox_12.1 by default
# FOX_BRANCH=16.0 ./ci/sync-sources.sh
```

### 4. Build

```bash
./ci/prepare-device.sh
PRODUCT=twrp_ruan_dizi ./ci/build-device.sh
./ci/package.sh
```

Or manually:

```bash
source build/envsetup.sh
lunch twrp_ruan_dizi-eng          # fox_12.1 / fox_14.1
# lunch twrp_ruan_dizi-bp2a-eng   # fox_16.0
mka adbd recoveryimage
```

Output: `out/target/product/ruan_dizi/recovery.img`. `./ci/package.sh` renames it
and also builds the flashable zip:

```
OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-<version>-<date>.img
OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-<version>-<date>.zip
```

The zip writes `recovery.img` to the recovery partition(s) with `dd`; it does
not touch `boot`, `vendor_boot` or `vbmeta`.

### CI

Run **Actions → OrangeFox Recovery → Run workflow** and choose the branch.
There is one unified build for ruan and dizi. It uploads the `.img` and the
flashable `.zip`. No `.sha256` files are published (deliberately, for user
convenience).
The version comes from the `release_version` workflow input (default
`auto`): the highest existing tag **in the selected branch's series**
(12.1 → `v1.0.x`, 14.1 → `v1.1.x`, 16.0 → `v1.2.x`) gets its patch bumped,
computed by `ci/next-version.sh <series>`. An explicit in-series `vX.Y.Z`
can be entered instead (also settable as `RUAN_RELEASE_VERSION` for local
builds); out-of-series explicit versions are rejected. On a tag build the
pushed tag is used as-is.

After a successful build the assets are attached to **Releases** as a new
stable release at that version - every successful build gets its own
incremented release, never a single permanent number:

- a tag push (`v*`) creates a release for that tag;
- a manual or scheduled run creates the next auto-incremented `vX.Y.Z`
  release, so the newest successful build is always the latest release.

---

## Testing

- `./tests/run-tests.sh` - self-contained tests for the device matrix, the
  installer zip, packaging (img + zip, no sha256), the auto-version bump
  (`ci/next-version.sh`), boot-image verification (`ci/verify-image.sh`),
  theme canvas bounds, `deps.lock` consistency and the theme XML /
  workflow YAML. CI runs it in the `Validate device tree` workflow.
- `docs/REGRESSION.md` - the hardware checklist to run on both `ruan` and
  `dizi` after a release candidate; report results with the
  "Device test report" issue template.
- `deps.lock` - upstream revisions recorded by `scripts/record-deps.sh`.

## Notes

The recovery boots the kernel from the `boot` partition and is built to work
with both the stock 5.10 and the 6.6 kernels. Modules are staged per kernel
version (`vendor/lib/modules/<major.minor>`), so one image serves both - see
[docs/KERNEL-COMPAT.md](docs/KERNEL-COMPAT.md).

### Display

The panel reports **1600×2560 portrait** at the kernel level; Android rotates it
to 2560×1600 for the tablet UI. Recovery has no rotation service, so the tree
renders in the native orientation. `OF_SCREEN_H` is computed for a 1080-wide
theme canvas:

```
OF_SCREEN_H = native_height * 1080 / native_width = 2560 * 1080 / 1600 = 1728
```

A tablet is normally held in landscape, but OrangeFox only ships a
`portrait_hdpi` theme. Rotating the output would just turn the portrait layout
sideways - it would not reflow it into a landscape UI - so rotation is
intentionally **not** forced here. The panel's native mode is portrait and the
theme is scaled uniformly to fill it.

That scaling is also why the UI looks large on a 12.1" tablet: the theme is
authored 1080 px wide and TWRP scales it up by 1.48x to the 1600 px panel.
`TARGET_SCREEN_DENSITY` does not affect this - the scale comes from the theme
width and `OF_SCREEN_H`. There is no build flag that reflows the UI for a
tablet; a native-resolution OrangeFox theme would be a separate project.

If OrangeFox adds a landscape theme later, set `TW_THEME`/`TW_ROTATION` and the
touch axis flags (`RECOVERY_TOUCHSCREEN_SWAP_XY`, `FLIP_X`, `FLIP_Y`) in
`BoardConfig.mk`; the matching `OF_SCREEN_H` would be `675` instead of `1728`.

### Pen

`NVTCapacitivePen` is a separate evdev device from `NVTCapacitiveTouchScreen`.
TWRP understands both `ABS_MT_POSITION_*` and `ABS_X/Y`, so the pen is left
enabled. The Bluetooth pen features (buttons, pressure relay through
`/dev/mipp_pen0`) are implemented by `DiziPen` and `xiaomi-pen-pressure` in the
ROM; recovery only provides the kernel/firmware side.

### Decryption

The stock fstab uses wrapped keys and metadata encryption:

```
fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized+wrappedkey_v0
keydirectory=/metadata/vold/metadata_encryption
metadata_encryption=aes-256-xts:wrappedkey_v0
```

That is why the tree enables FBE v2, metadata decrypt and the KeyMint service.
When debugging, check `adb shell logcat | grep -Ei 'keymint|keymaster|qseecom|gatekeeper'`.

### Storage

- MicroSD: `mmcblk1p1` (SDC2, `8804000.sdhci`)
- USB-OTG: `sdg1` by default, `/dev/block/usb_otg` maintained by `otg-watch.sh`
- Internal: `/data/media/0` (`RECOVERY_SDCARD_ON_DATA`)

### Troubleshooting

Per-feature details and the hardware validation checklist are in
[docs/FEATURES.md](docs/FEATURES.md). If you use the Clyra-Flip kernel, read
[docs/CLYRA-FLIP.md](docs/CLYRA-FLIP.md) as well: its installer patches the
recovery partition and rewrites `twres/ui.xml` in a way that distorts the
OrangeFox UI unless the patch in `patches/clyra-flip/` is applied.

- **Touch/pen dead:** `adb shell cat /proc/bus/input/devices`, check that
  `nt36532_spi.ko` and `xiaomi_touch.ko` are in `/proc/modules`, and that
  `/vendor/firmware/novatek_ts_fw_{boe,csot}.bin` exist.
- **UI stretched:** adjust `OF_SCREEN_H` in `fox_ruan_dizi.mk` (formula above).
- **OTG not mounting:** `adb shell dmesg | grep -i xhci`, then
  `ls -l /dev/block/usb_otg /sys/block`.
- **Decryption fails:** make sure the ROM's KeyMint/Keymaster HAL matches the
  firmware, and check `qseecomd` is running.

---

## Credits

- [OrangeFox Recovery Project](https://orangefox.tech) and the TWRP team
- [noble6](https://github.com/noble6) for the SM7435 device, kernel and vendor trees
- [isiddharthsarkar](https://github.com/isiddharthsarkar) for the Clyra-Flip kernel
- The official OrangeFox `garnet` device tree and `sm84xx-common` (same SoC family)
- The original R11.3 port this replaces
- The NT36532 / Xiaomi touch work in `device_xiaomi_ruan-6.6`

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
