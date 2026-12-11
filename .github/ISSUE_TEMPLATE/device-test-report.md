---
name: Device test report
about: Report hardware test results for the Redmi Pad Pro / Pad Pro 5G (ruan / dizi)
title: "[test] <ruan|dizi> - <recovery version>"
---

**Device**

- Model:
- Codename: `ruan` / `dizi`
- Recovery version (Settings -> About):
- Kernel (`uname -r`):
- ROM / firmware:

**Results**

Copy the table from
[`docs/REGRESSION.md`](https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi/blob/main/docs/REGRESSION.md)
and fill in PASS / FAIL / N/A.

| # | Test | Result |
|---|---|---|
| 1 | Boot to recovery | |
| 2 | Display orientation / size | |
| 3 | Touch | |
| 4 | Pen | |
| 5 | Hardware keys | |
| 6 | Brightness | |
| 7 | Battery / charging | |
| 8 | CPU temperature | |
| 9 | Decrypt /data | |
| 10 | MicroSD | |
| 11 | USB-OTG | |
| 12 | ADB | |
| 13 | MTP | |
| 14 | Sideload | |
| 15 | Backup / restore | |
| 16 | Flash zip / image | |
| 17 | Format / wipe data | |
| 18 | Fastbootd | |
| 19 | Boot with 5.10 kernel | |
| 20 | Boot with 6.6 kernel | |
| 21 | USB-PD charging | |
| 22 | Reboot targets | |

**Problems**

Describe each failure (row number, expected vs actual).

**Logs**

Attach `/tmp/recovery.log`, `logcat` and `dmesg` if available.
