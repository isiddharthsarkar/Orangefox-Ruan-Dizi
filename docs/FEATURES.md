# Features and validation

Everything below is configured in this tree. None of it has been validated on
hardware in this repository yet - flash the built image and work through the
checklist at the end.

> Using the Clyra-Flip kernel? Read
> [CLYRA-FLIP.md](CLYRA-FLIP.md) first. Its installer patches this recovery and
> rewrites `twres/ui.xml` unless the patch in `patches/clyra-flip/` is applied.
>
> Kernel 5.10 vs 6.6: see [KERNEL-COMPAT.md](KERNEL-COMPAT.md).

## Extra recovery features

Besides the core recovery features this tree enables:

- screenshots (`TW_INCLUDE_FB2PNG`, `TW_INCLUDE_JPEG`)
- zstd support (`TW_INCLUDE_ZSTD`)
- all partition tools and LP tools (`OF_ENABLE_ALL_PARTITION_TOOLS`,
  `OF_ENABLE_LPTOOLS`)
- USB storage button in the Mount menu (`OF_ENABLE_USB_STORAGE`)
- FRP addon (`OF_ENABLE_FRP_ADDON`)
- dmctl (`OF_USE_DMCTL`), LZ4 ramdisk compression
- NTFS-3G, fastbootd, MTP, adb/sideload, extra languages
- version-aware module staging for 5.10 and 6.6 kernels: `select-modules.sh`
  copies the running kernel's set into `/vendor/lib/modules/1.1`, the only
  prebuilt directory TWRP indexes

## Display and rotation

- The NT36532 panel is **1600×2560 portrait** at the kernel level
  (`hactive=1600, vactive=2560`). Android rotates it to 2560×1600; recovery
  has no display-rotation service.
- `TW_THEME := portrait_hdpi`, `OF_SCREEN_H := 1728` (2560 × 1080 / 1600).
- Rotation is not forced: OrangeFox only ships a portrait theme, so a rotated
  build would just turn the portrait layout sideways. If a landscape theme is
  added later, use `OF_SCREEN_H := 675` plus `TW_ROTATION` and the touch axis
  flags in `BoardConfig.mk`.
- DPI: the theme is authored 1080 wide and TWRP scales it 1.48x to the 1600 px
  panel, which is why it looks large on a 12.1" tablet. `TARGET_SCREEN_DENSITY`
  does not change this; only a tablet-resolution theme would.
- Brightness: `/sys/devices/platform/soc/ae00000.qcom,mdss_mdp/backlight/panel0-backlight/brightness`.
- CPU temperature: `cpu-temp.sh` finds the CPU thermal zone at boot and links
  it to `/tmp/cpu_temp` (`TW_CUSTOM_CPU_TEMP_PATH`), because the zone number is
  not stable across device trees.

Check:

```bash
adb shell grep -i scaling /tmp/recovery.log     # theme scale factors
adb shell cat /sys/class/graphics/fb0/virtual_size
```

## Pen

- Kernel 6.6 has the NT36532 and Xiaomi touch drivers built in
  (`CONFIG_TOUCHSCREEN_NT36xxx_HOSTDL_SPI=y`,
  `CONFIG_TOUCHSCREEN_XIAOMI_TOUCHFEATURE=y`).
- BOE and CSOT firmware are staged in `/vendor/firmware`.
- `NVTCapacitivePen` is not blacklisted; `/dev/mipp_pen0` and
  `/dev/xiaomi-touch` get permissions after modules load.

Stylus contact and hover come from the touch IC. Pressure and barrel buttons
travel over Bluetooth HID and are handled by `DiziPen` and
`xiaomi-pen-pressure` in Android, which recovery does not run.

Check:

```bash
adb shell cat /proc/bus/input/devices | grep -E 'NVT|Pen'
adb shell ls -l /dev/mipp_pen0 /dev/xiaomi-touch
adb shell ls /vendor/firmware/novatek_ts_fw_*.bin
```

## USB-OTG

- DWC3, XHCI, USB storage, UCSI and Type-C support are built into the kernel.
- `twrp.flags`: `/usb_otg` mounts `/dev/block/sdg1` with
  `/dev/block/usb_otg` as alternate (UFS occupies `sda`–`sdf`).
- `otg-watch.sh` keeps `/dev/block/usb_otg` pointed at the actual USB disk.
- `otg-mode.sh host|device` forces the controller role if Type-C role
  switching doesn't do it automatically.

Check:

```bash
adb shell dmesg | grep -i xhci
adb shell ls -l /dev/block/usb_otg /sys/block
# if the stick is not detected while adb works:
adb shell otg-mode.sh host
# back to adb:
adb shell otg-mode.sh device
```

## MicroSD

- Slot is SDC2 (`8804000.sdhci`), card enumerates as `mmcblk1`.
- `/external_sd` is declared for `mmcblk1p1` in `twrp.flags`.
- exFAT is built into the kernel; `TW_NO_EXFAT_FUSE` makes TWRP use it.

Check:

```bash
adb shell ls -l /dev/block/mmcblk1*
# Mount page -> MicroSD
```

## ADB / MTP / fastbootd

- USB gadget is set up by `init.recovery.usb.rc`; UDC comes from
  `androidboot.usbcontroller=a600000.dwc3`.
- adb IDs: `18D1:4EE7`; MTP uses the Xiaomi/Google PIDs from the rc file.
- `adbd` is an explicit build target; fastbootd is enabled.

Check:

```bash
adb devices
adb shell getprop sys.usb.controller
adb shell getprop sys.usb.state
```

## Data decryption

The stock fstab uses FBE v2 with metadata encryption and wrapped keys:

```
fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized+wrappedkey_v0
keydirectory=/metadata/vold/metadata_encryption
metadata_encryption=aes-256-xts:wrappedkey_v0
```

This tree enables:

- `TW_INCLUDE_CRYPTO`, `TW_INCLUDE_FBE_METADATA_DECRYPT`
- `TW_USE_FSCRYPT_POLICY := 2`
- `BOARD_USES_QCOM_FBE_DECRYPTION := true`
- KeyMint / Keymaster 4.1, gatekeeper and `qseecomd` from `sm84xx-common`
- `OF_DEFAULT_KEYMASTER_VERSION=4.1`

Check:

```bash
adb shell getprop ro.crypto.state
adb shell getprop ro.crypto.type
adb shell logcat | grep -Ei 'keymint|keymaster|qseecom|gatekeeper|decrypt'
# recovery.log:
adb shell grep -iE 'decrypt|metadata' /tmp/recovery.log
```

Expected: `Successfully decrypted metadata encrypted data partition`.

## Validation checklist

| # | Test | Expected |
|---|---|---|
| 1 | Boot to recovery | OrangeFox UI, correct proportions, no stretching |
| 2 | Touch (finger) | Navigation works, coordinates match |
| 3 | Pen | Stylus contact navigates; pen device listed |
| 4 | Brightness slider | Backlight changes |
| 5 | `adb devices` | Device listed |
| 6 | MTP | Internal storage visible on PC |
| 7 | MicroSD | Mounts, files listed, backup writes |
| 8 | USB-OTG | Stick appears, files listed |
| 9 | Decrypt `/data` | Data mounts after entering PIN/pattern/password |
| 10 | Backup / restore | Boot and data backup complete |
| 11 | Flash a zip / image | Completes without error |
| 12 | Fastbootd | `fastboot devices` in fastbootd |
| 13 | Flash Clyra-Flip zip over this recovery | `/metadata/clyra/recheck.log` shows 6.6.192-Clyra-Flip, 0 old modules, correct resolution |
| 14 | Boot with the stock 5.10 kernel | Recovery starts; `/vendor/lib/modules/5.10` is used |
| 15 | Boot with a 6.6 kernel | Recovery starts; built-in drivers, no module mismatch |

Record the result per device (dizi / ruan) when validating.
