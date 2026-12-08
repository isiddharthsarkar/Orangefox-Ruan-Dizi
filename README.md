# OrangeFox Recovery for Redmi Pad Pro / Pad Pro 5G (dizi / ruan)

OrangeFox Recovery device tree for the **Redmi Pad Pro** (Wi-Fi, `dizi`), the
**POCO Pad** (`dizi`) and the **Redmi Pad Pro 5G / POCO Pad 5G** (`ruan`),
all built on Qualcomm's **SM7435** platform (codename `parrot`).

This tree targets the current OrangeFox release line (**R12.0**) and replaces
the earlier R11.3 port that shipped in `recovery.img` with a broken resolution,
no pen support, flaky USB-OTG, no working data decryption, SD-card mounting
problems and unreliable adb.

> **Status:** the configuration is complete and validated in CI, but the
> recovery still has to be flashed on real hardware to confirm each item.
> See [Status](#status) for the issue-by-issue notes.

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
| **Resolution** | The NT36532 panel is natively **1600×2560 portrait** (`hactive=1600, vactive=2560`), not 2560×1600. `TW_THEME := portrait_hdpi` is used with `OF_SCREEN_H := 1728` (2560 × 1080 / 1600), so the OrangeFox theme is scaled uniformly instead of being stretched. The backlight path (`ae00000.qcom,mdss_mdp/backlight/panel0-backlight`) and brightness range are set explicitly. |
| **Pen support** | `nt36532_spi.ko` + `xiaomi_touch.ko` are loaded, the NT36532 firmware for both panels (BOE/CSOT) is staged, `NVTCapacitivePen` is **not** blacklisted, and `/dev/mipp_pen0` / `/dev/xiaomi-touch` get the right permissions. Pen contact works as a stylus; Bluetooth pen buttons and pressure need the Android stack and are out of scope for recovery. |
| **USB-OTG** | `dwc3-msm`, USB PHY, `ucsi_glink`, `altmode-glink` and `fsa4480-i2c` are loaded. `twrp.flags` uses `/dev/block/sdg1` with `/dev/block/usb_otg` as alternate, and `otg-watch.sh` keeps that symlink pointed at the first USB mass-storage partition (UFS takes `sda`–`sdf`, USB is usually `sdg`). `otg-mode.sh host|device` forces the controller role if Type-C role switching doesn't. |
| **Data decryption** | FBE v2 + metadata encryption: `TW_USE_FSCRYPT_POLICY := 2`, `TW_INCLUDE_FBE_METADATA_DECRYPT := true`, `BOARD_USES_QCOM_FBE_DECRYPTION := true`. The KeyMint/Keymaster 4.1, gatekeeper and `qseecomd` services come from `sm84xx-common`, and `OF_DEFAULT_KEYMASTER_VERSION=4.1` is exported. |
| **SD card** | The card slot is SDC2 (`8804000.sdhci`) and enumerates as **`mmcblk1`** (verified in kernel logs). `/external_sd` is declared in `twrp.flags` for `mmcblk1p1`, with exFAT handled by the kernel (`TW_NO_EXFAT_FUSE := true`). |
| **ADB** | The Qualcomm USB gadget is configured by `init.recovery.usb.rc` from `sm84xx-common`, with `ro.recovery.usb.vid=18D1` and `ro.recovery.usb.adb.pid=4EE7`. The `a600000.ssusb` controller path is handled by the same init script the official garnet tree uses. |
| **Old base** | Built from the current OrangeFox R12.0 sources (fox_12.1) instead of R11.3, on the official SM84xx common tree and the current SM7435 device tree. |
| **Kernel support** | One image works with the stock 5.10 and with 6.6 kernels: modules are staged per kernel version (`vendor/lib/modules/<major.minor>`) and the load list contains both driver generations. See [docs/KERNEL-COMPAT.md](docs/KERNEL-COMPAT.md). |
| **Extras** | Screenshots (FB2PNG/JPEG), zstd, USB storage button, FRP addon, all partition/LP tools, NTFS-3G, fastbootd, MTP, extra languages. |

Legend: ✅ = configured and self-checked in CI · ⏳ = needs a flash on hardware.

| Feature | State |
|---|---|
| Display, brightness, UI scaling | ✅ (⏳ panel check) |
| Touch (finger) | ✅ (⏳) |
| Active pen (stylus contact) | ✅ (⏳) |
| USB-OTG storage | ✅ (⏳) |
| FBE / metadata decryption | ✅ (⏳) |
| MicroSD | ✅ (⏳) |
| adb / sideload / MTP | ✅ (⏳) |
| Backup / restore, flashing | ✅ |
| Fastbootd | ✅ |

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
├── recovery/root/              # ramdisk overlay (fstab, twrp.flags, init)
│   ├── init.recovery.qcom.rc
│   ├── system/bin/otg-watch.sh
│   ├── system/bin/otg-mode.sh
│   └── system/etc/{recovery.fstab,twrp.flags,task_profiles.json}
├── prebuilt/                   # binary staging area (not committed)
│   ├── Android.mk
│   ├── modules.seed            # modules resolved through modules.dep
│   └── README.md
├── scripts/
│   ├── fetch-prebuilts.sh       # kernel, modules, touch firmware
│   └── check-tree.sh           # fast validation
├── ci/                         # shared build logic (local + CI)
│   ├── config.sh  sync-sources.sh  prepare-device.sh
│   ├── build-device.sh  package.sh  make-installer-zip.sh
│   └── list-devices.sh
├── docs/about.html             # standalone about page
├── docs/FEATURES.md            # per-feature notes + validation checklist
├── docs/KERNEL-COMPAT.md       # 5.10 and 6.6 support
├── docs/CLYRA-FLIP.md          # Clyra-Flip kernel compatibility
├── docs/TABLET-UI.md           # split/tablet UI analysis and plan
├── patches/clyra-flip/         # fixes to apply to the Clyra-Flip repo
└── .github/
    ├── actions/free-disk-space/
    └── workflows/
        ├── build.yml           # orchestrator (matrix, release)
        ├── _build-device.yml   # reusable worker
        └── validate.yml        # tree, shellcheck, workflow YAML
```

### CI structure

`build.yml` is the orchestrator. It asks `ci/list-devices.sh` for the matrix
(one entry, `ruan_dizi`) and calls `_build-device.yml` with `max-parallel: 1`:

- the build runs in its own reusable job, separate from validation and release;
- the job syncs, prepares, builds and uploads its artifacts;
- ccache and the kernel/vendor checkouts are cached;
- every successful build publishes its assets to GitHub Releases: a tag
  (`v*`) creates a release for that tag, manual/scheduled runs update the
  rolling `latest` pre-release;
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
There is one unified build for ruan and dizi. It uploads the `.img`, the
flashable `.zip` and their `.sha256` files.
The version comes from the `release_version` workflow input (default `1.0`,
also settable as `RUAN_RELEASE_VERSION` for local builds). On a tag build the
tag is used instead (`v2.5` becomes `2.5`).

After a successful build the assets are also attached to **Releases**:

- a tag push (`v*`) creates a release for that tag;
- a manual or scheduled run recreates the rolling **`latest`** pre-release,
  so its assets always match the most recent successful build.

---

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
