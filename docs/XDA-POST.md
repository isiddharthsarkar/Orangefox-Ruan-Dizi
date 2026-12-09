# OrangeFox Recovery Project — R12.0 STABLE
**UNOFFICIAL | Unified Landscape Split-Pane Tablet UI Build**

**Target Devices:** `ruan` & `dizi` (Single Unified Build)
* **RUAN:** Redmi Pad Pro 5G / POCO Pad 5G
* **DIZI:** Redmi Pad Pro (Wi-Fi) / POCO Pad

---

## Downloads (Latest Release: `v1.0.4`)

* **GitHub Release Page:** [OrangeFox v1.0.4](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/tag/v1.0.4)
* **Recovery Image (`.img`):** [OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.img](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/download/v1.0.4/OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.img)
* **Flashable Zip (`.zip`):** [OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.zip](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases/download/v1.0.4/OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.zip)

> *Single unified package auto-detects `ruan` (5G) vs `dizi` (Wi-Fi) and Redmi/POCO branding at boot. Flashing via the `.zip` automatically reboots back into the newly flashed recovery.*

---

> **Disclaimer:**
> Your warranty is now void. Unlocking the bootloader breaks the verified boot chain. I am not responsible for bricked devices, lost data, or anything else that happens to your tablet. Always back up your important files to a PC, MicroSD, or USB-OTG drive before flashing.

---

## Key Highlights & Changes

* **2560×1600 Landscape Split-Pane Tablet UI (`3360×2100`, `0.762×` scale):**
  * Left pane for file browser, backups, wipe, menu, and settings; right pane for the live OrangeFox console with the **Files / Backups / Wipe / Menu** dock and **Nougat 3-button navigation bar** cleanly positioned underneath.
  * Full-width landscape **Terminal + Keyboard** and full-width **Lockscreen** layout.
  * Minimal native **Dark theme** by default, **IST (`+05:30` Asia/Kolkata)** timezone, **Gesture Navigation OFF**, **Force Fast Charge** enabled, and **Reflash OrangeFox after ROM flash** enabled by default.
  * Clean console banner displaying `[Git Release]: v1.0.x` right under `[Build date]`.
* **Full-Width Status Bar & Rounded Quick Settings Panel:**
  * Status bar displays `CPU Temp  |  RAM Usage` (left), `12-hr Clock + Full Date` (center), and `Active Slot  |  Codename  |  Battery %` with amber charging bolt (right).
  * Tap or swipe down anywhere on the status bar to open the rounded **Quick Settings** overlay: **MTP Storage**, **Terminal**, **Mount**, **Flashlight**, **Logcat**, **Screenshot**, **Reboot**, **Settings**, full-width **Brightness** slider, and a bottom close pill.
* **Unified `ruan` / `dizi` Hardware & Kernel Compatibility:**
  * Works on both **stock Android 14/15/16 (5.10)** and **custom 6.6 kernels** (`vendor/lib/modules/<major.minor>`).
  * Boot-time `set-device-codename.sh` sets `ro.product.device` / `ro.build.product` / `ro.twrp.device` to `ruan` or `dizi` so AnyKernel3 and ROM OTA asserts pass cleanly.
* **Decryption, Charging, Thermal, Storage & USB:**
  * **FBE v2 + Metadata decryption** (`KeyMint / Keymaster 4.1`, `gatekeeper`, `qseecomd`).
  * **USB-PD Charging & Battery Status:** ADSP charger helper + `health-hal-2-1` restart.
  * **CPU Temperature:** Automatic thermal zone linking for live status bar readings.
  * **USB-OTG, ADB, MTP & MicroSD:** Clean `/external_sd` (`mmcblk1p1`) and `/usb_otg` (`sdg1` / `/dev/block/usb_otg`) mounting, plus `usb-rebind.sh` for reliable ADB/MTP.
* **Wipe, Fox Addons & Diagnostics:**
  * **Wipe → Partitions:** Includes `Dalvik / ART Cache`, `Metadata`, `Data`, `Internal Storage`, **Speed Up Device**, `Micro SDCard`, and `USB-Storage`.
  * **Fox Addons → Miscellaneous:** Single-page layout with **Remove FRP**, **Remove Lockscreen Password**, and **Speed Up Device** (with Swipe-to-Confirm and live console output), plus **KernelSU / KernelSU Next / SukiSU Ultra** installers.
  * **Efficient Logcat Triage (`dump-fox-logs.sh`):** Saves `summary.txt` (errors/denials overview), `logcat-all.txt`, `dmesg.txt`, `recovery.log`, `pstore/`, and `state/` (`getprop`, `mounts`, `df`, `ps`, `lsmod`) to `/sdcard/Fox/logs/fox-logs-<timestamp>/`.

---

## Installation

### From Fastboot
```bash
fastboot flash recovery OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.img
fastboot reboot recovery
```

### From Existing Recovery
1. Download `OrangeFox-R12.0-RUAN-DIZI-UNOFFICIAL-v1.0.4-20261209.zip`.
2. Flash it in your current recovery — it will flash `recovery.img` to your recovery partition(s) and **automatically reboot into OrangeFox**.

---

## Device Specifications & Notes

| Component | Details |
|---|---|
| **SoC / Platform** | Qualcomm SM7435-AB Snapdragon 7s Gen 2 (`parrot`) |
| **Display** | 12.1" 2560×1600 (WQXGA), 120 Hz, NT36532 |
| **Touch / Pen** | Finger touch works; `NVTCapacitivePen` (`input6`) registers in kernel, active pen tip scanning requires Android's `mipp`/Bluetooth service |
| **Recovery Partition** | 100 MB (`104857600` bytes) |

---

## Links & Credits

* **Maintainer:** Siddharth Sarkar (`Siddharth_Sarkar` / `@isiddharthsarkar`)
* **Source Code (Device Tree):** [Orangefox-Ruan-Dizi on GitHub](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi)
* **All Releases:** [GitHub Releases](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/releases)
* **Base Recovery:** [OrangeFox Recovery Project (`fox_12.1`)](https://gitlab.com/OrangeFox)

---
* **Devices:** Redmi Pad Pro / POCO Pad (`dizi`) · Redmi Pad Pro 5G / POCO Pad 5G (`ruan`)
* **Platform:** Qualcomm SM7435 (`parrot`)
* **Status:** Stable (Unofficial)
* **Current Version:** R12.0 (`v1.0.4`)
* **Last Updated:** 2026-12-09
