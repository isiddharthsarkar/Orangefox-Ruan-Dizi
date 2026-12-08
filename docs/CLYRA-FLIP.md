# Clyra-Flip compatibility

[Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip) is the Linux
6.6.192 LTS kernel for the Redmi Pad Pro / POCO Pad family (ruan and dizi,
SM7435), with KernelSU Next, KowSU, susfs and an AnyKernel3 installer.

This port is kernel-agnostic, but Clyra-Flip also patches the **recovery**
partition when you flash its zip, so the two projects overlap. This page
records what it changes and how to use it with this device tree.

## What Clyra-Flip changes in recovery

From `flashable/anykernel.sh` on Clyra-Flip `main`:

1. Finds `recovery$slot` / `recovery` / `recovery_a` / `recovery_b`, unpacks
   the boot image and the ramdisk.
2. Swaps in the Clyra-Flip `Image` if the recovery kernel is not already
   Clyra-Flip.
3. Deletes `/vendor/lib/modules/1.1/*.ko` and writes a stub `modules.load`
   ("Modules disabled for Clyra-Flip 6.6 kernel"). Modules in versioned
   directories (`/vendor/lib/modules/5.10`, `/6.6`) are not touched; a 6.6
   kernel simply ignores the 5.10 set.
4. Copies `init.recovery.clyra-flip.rc` into the ramdisk and imports it from
   `system/etc/init/hw/init.rc`.
5. Rewrites `ro.product.*.device=dizi` to `parrot` in `default.prop` /
   `prop.default`.
6. Adds an `/external_sd` entry to `twrp.flags` if none exists.
7. Repacks and flashes the recovery image. This is best effort: if it does not
   fit or repacking fails, the boot/vendor_boot kernel install still proceeds.

After the install it reboots to recovery, runs `/metadata/clyra/recheck.sh` and
writes `/metadata/clyra/recheck.log` (kernel version, remaining 5.10 modules,
init file, screen resolution).

`init.recovery.clyra-flip.rc` sets `module.ignore_loads`, the
`ro.clyra.flip.*` properties, permissions for the touch/pen/vibrator nodes and
the recheck service.

## Why this kernel works with the port

The kernel config (`gki_defconfig` + `vendor/parrot_GKI.config` +
`vendor/{ruan,dizi}_GKI.config`) has what recovery needs built in:

- exFAT/VFAT, USB storage, XHCI, DWC3, UCSI, Type-C
- NT36532 touch and Xiaomi touch feature
- QSEECOM proxy, FBE inline encryption, `dm-default-key`
- F2FS and EROFS

Clyra-Flip's README also notes ThinLTO is used to keep the Image small enough
for the 100 MB recovery partition.

## Compatibility with this tree

| Clyra-Flip behaviour | This tree |
|---|---|
| Sets device to `parrot` | `parrot` is the shared Qualcomm platform name (garnet uses it too). This tree identifies as `RUAN-DIZI`; the installer accepts `parrot` for compatibility. |
| Adds `/external_sd` if missing | Already declared (`mmcblk1p1`) - no duplicate |
| Removes bundled `/vendor/lib/modules/1.1` | Fine: our modules are versioned (`5.10/`, `6.6/`) and are not removed. A 6.6 kernel ignores the 5.10 directory. |
| Adds `init.recovery.clyra-flip.rc` | Coexists with `init.recovery.qcom.rc`; duplicate `chmod`/`chown` lines are idempotent |
| Sets `module.ignore_loads` | Our `init.recovery.qcom.rc` sets it too |
| Rewrites `twres/ui.xml` to 2560x1600 | **Conflict** - see below |

## The ui.xml conflict (apply the patch)

Clyra-Flip checks `twres/ui.xml` for `width="2560"` and, if missing, rewrites
`<resolution width="1080" height="1920" />` to
`<resolution width="2560" height="1600" />`.

That is wrong for OrangeFox: `ui.xml` contains the **theme design size**, not
the panel size. OrangeFox always designs at 1080 wide and TWRP scales it to the
framebuffer; `OF_SCREEN_H` supplies the logical height. With the rewritten
width on this device:

- portrait (fb 1600x2560): `scale_w = 1600/2560 = 0.625`,
  `scale_h = 2560/1728 = 1.48`
- landscape (fb 2560x1600): `scale_w = 1.0`, `scale_h = 1600/675 = 2.37`

The UI is badly distorted in both cases. The rewrite also forces
`RD_NEEDS=1` on every flash, so the recovery patch never takes its
"already fixed" path.

The patch in `patches/clyra-flip/` removes both blocks. Apply it to Clyra-Flip:

```bash
git clone https://github.com/isiddharthsarkar/Clyra-Flip
cd Clyra-Flip
git apply /path/to/Orangefox-Ruan-Dizi/patches/clyra-flip/0001-recovery-do-not-rewrite-the-theme-resolution.patch
```

Alternatively delete the two `if [ -f "$RAMDISK/twres/ui.xml" ] ...` blocks by
hand. Do not set `ui.xml` to the panel resolution.

## Size note

The Clyra-Flip `Image` in the v1.0.1 release is ~51.5 MB. The recovery
partition is 100 MB, so the OrangeFox ramdisk must fit in the rest. Keeping the
ramdisk lean (`OF_ENABLE_ALL_PARTITION_TOOLS` is the main size knob) matters if
you want the recovery kernel swap to succeed.

## Verifying after flashing

```bash
# in the rebooted recovery
adb shell cat /metadata/clyra/recheck.log
adb shell grep -i scaling /tmp/recovery.log
adb shell getprop ro.clyra.flip.version
adb shell grep -c . /vendor/lib/modules/1.1/modules.load   # stub: comment only
adb shell ls /vendor/lib/modules                            # 5.10 and/or 6.6
```
