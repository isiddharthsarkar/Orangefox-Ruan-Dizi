# prebuilt staging area

This directory holds the binary inputs that are too large (or too proprietary)
to commit. Run:

```bash
./scripts/fetch-prebuilts.sh
```

It stages:

| Path | Content |
|---|---|
| `kernel` | `Image` from a device kernel repository |
| `dtb/ruan.dtb` | device tree blob |
| `vendor/lib/modules/<major.minor>/*.ko` | kernel modules, grouped by vermagic |
| `vendor/firmware/novatek_ts_fw_*.bin` | NT36532 touch firmware |

`Android.mk` copies the `vendor/` tree into the recovery ramdisk and runs
`depmod` for every module version. `modules.seed` lists the modules that are
resolved (with their dependencies) from `modules.dep`.

Nothing in this directory except `Android.mk`, `modules.seed` and this README
is tracked by git - see `.gitignore`.
