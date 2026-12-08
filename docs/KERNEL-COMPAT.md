# Kernel compatibility (5.10 and 6.6)

The recovery boots with **whatever kernel is in the `boot` partition** - it
does not carry its own kernel (`BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE :=
true`). This tree therefore has to work with both kernel generations used by
the Redmi Pad Pro / Pad Pro 5G:

| Kernel | Where it comes from | Driver layout |
|---|---|---|
| **5.10** | stock HyperOS firmware | display, touch, USB, crypto are loadable modules (`vendor_boot` / `vendor_dlkm`) |
| **6.6** | [kernel_xiaomi_ruan-6.6](https://github.com/noble6/kernel_xiaomi_ruan-6.6), [Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip) | display, USB, MMC, exFAT, touch and qseecom are built into the Image; modules are mostly vendor extras |

## How modules are selected

TWRP builds its module search path from `uname -r` and looks in:

```
/vendor/lib/modules/1.1          # prebuilt modules (TWRP indexes this one)
/vendor_dlkm/lib/modules/...     # installed ROM
/lib/modules/...                # vendor_boot ramdisk
```

`scripts/fetch-prebuilts.sh` reads each module's `vermagic` and stages it under
`prebuilt/vendor/lib/modules/<full kernel release>/` (for example
`5.10.198-abOS3.0.303.0.WNSEUXM`). `prebuilt/Android.mk` runs `depmod` for
every release directory, and `TW_LOAD_VENDOR_MODULES` contains the union of the
5.10 and 6.6 module names (the loader skips names the running kernel doesn't
have).

Because TWRP only indexes `/vendor/lib/modules/1.1`, `select-modules.sh` runs
early in `init.recovery.qcom.rc` and copies the set matching `uname -r` (exact
release first, then major.minor) into `1.1/`. A set built for a different
kernel is never copied: vermagic would reject it, and an empty `1.1/` lets the
installed ROM's own modules load instead. No `depmod` is needed at runtime -
the index is generated at build time.

So one recovery image can serve both kernels: the matching set is selected at
boot, the other is ignored.

## Staging both generations

By default the script stages the module set from
`device_xiaomi_ruan-kernel-6.6` (currently vermagic 5.10 - the stock
vendor_dlkm set). A 6.6 source can be added at the same time:

```bash
./scripts/fetch-prebuilts.sh \
  --kernel-repo https://github.com/noble6/device_xiaomi_ruan-kernel-6.6 --kernel-branch axion \
  --kernel-repo <another-kernel-repo-with-6.6-modules> --kernel-branch <branch>
```

The first `Image` and the first `dtb/ruan.dtb` found are used; every
repository contributes modules to its version directory.

## What is kernel-independent

- **Display:** panel is 1600x2560 portrait; brightness path is the same on both.
- **Touch / pen:** firmware in `/vendor/firmware`; 5.10 uses `nt36xxx-spi`,
  6.6 uses `nt36532_spi` - both names are in the load list.
- **MicroSD / USB-OTG:** the stock 5.10 and the 6.6 kernels provide exFAT,
  VFAT, USB storage, XHCI and DWC3 (built into the 6.6 kernel).
- **Decryption:** the fstab flags (FBE v2 + metadata encryption) are the same;
  KeyMint / Keymaster 4.1 and `qseecomd` come from `sm84xx-common`.
- **ADB / MTP / fastbootd:** USB gadget configuration is userspace, not kernel.

## Caveats

- `module.ignore_loads` is set at early-init so a 6.6 kernel ignores the
  incompatible 5.10 vendor modules. It does not prevent TWRP from loading the
  matching set.
- Do not copy modules from one version directory into another - the vermagic
  check will reject them.
- Clyra-Flip's installer deletes `/vendor/lib/modules/1.1` and patches its own
  kernel into recovery. That is fine for this tree: the 6.6 kernel has the
  drivers built in. See [CLYRA-FLIP.md](CLYRA-FLIP.md).
- A kernel without FBE/metadata support or without the USB gadget driver cannot
  decrypt or run adb in recovery, regardless of the device tree.
