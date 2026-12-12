# Hardware regression checklist

Run this on **both** `ruan` (5G) and `dizi` (WiFi) after every release
candidate. Copy the table into a "Device test report" issue (or the XDA
thread) and fill in PASS / FAIL / N/A.

Baseline: `v1.0.4` is the current working release. Remaining known issues are
cosmetic UI glitches.

## Automated evidence

Most rows below can be evidenced without eyeballing: in recovery, open the
Terminal (or use `adb shell`) and run

```sh
/system/bin/dump-fox-logs.sh
```

then attach the generated `summary.txt` (under `/sdcard/Fox/logs/`, falling
back to `/tmp/`) to the test report. It records battery capacity/status, USB
gadget state, KeyMint properties, loaded vs staged kernel modules, CPU
thermal zones and storage mounts, and ends with auto-detected
PASS/FAIL/MANUAL verdicts for rows 7, 8, 9, 10, 11, 12, 13, 19 and 20.
The remaining rows (display, touch, pen, brightness, flashing, USB-PD
wattage) still need a human at the device; attach a photo/screenshot for UI
failures.

| # | Test | Expected | ruan | dizi |
|---|---|---|---|---|
| 1 | Boot to recovery from power off | OrangeFox UI appears | | |
| 2 | Display orientation and size | Correct proportions, no stretching | | |
| 3 | Touch (finger) | Navigation and coordinates correct | | |
| 4 | Pen contact / hover | Stylus navigates; no phantom taps | | |
| 5 | Hardware keys | Power / volume work | | |
| 6 | Brightness slider | Backlight changes | | |
| 7 | Battery percentage and charging icon | Real values, updates while charging | | |
| 8 | CPU temperature | Real value, not 0 | | |
| 9 | Decrypt `/data` (PIN / pattern / password) | Data mounts, files readable | | |
| 10 | MicroSD | Mounts, read + write, backup to it | | |
| 11 | USB-OTG storage | Stick mounts, files listed | | |
| 12 | ADB | `adb devices` lists the tablet | | |
| 13 | MTP | Internal storage visible on PC | | |
| 14 | ADB sideload | Starts and receives a zip | | |
| 15 | Backup / restore (boot + data) | Completes and restores | | |
| 16 | Flash a zip / an image | Completes without error | | |
| 17 | Format / wipe data | Completes, recovery still usable | | |
| 18 | Fastbootd | `fastboot devices` in fastbootd | | |
| 19 | Boot with stock 5.10 kernel | Recovery starts | | |
| 20 | Boot with 6.6 kernel (Clyra-Flip) | Recovery starts | | |
| 21 | USB-PD charging | Wattage / status reported | | |
| 22 | Reboot targets | System / recovery / bootloader / EDL | | |
| 23 | Logs | `/tmp/recovery.log` can be saved | | |

## Reporting a failure

Include:

- device (`ruan` / `dizi`), recovery version and kernel (`uname -r`)
- the failing row number and what happened instead
- `/tmp/recovery.log`, plus `logcat` and `dmesg` if available
- a photo or screenshot for UI issues

Use the "Device test report" issue template in `.github/ISSUE_TEMPLATE/`.
