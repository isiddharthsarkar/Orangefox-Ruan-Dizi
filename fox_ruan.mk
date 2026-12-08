#
#	This file is part of the OrangeFox Recovery Project
#	Copyright (C) 2024-2026 The OrangeFox Recovery Project
#
#	OrangeFox is free software: you can redistribute it and/or modify
#	it under the terms of the GNU General Public License as published by
#	the Free Software Foundation, either version 3 of the License, or
#	any later version.
#
#	OrangeFox is distributed in the hope that it will be useful,
#	but WITHOUT ANY WARRANTY; without even the implied warranty of
#	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#	GNU General Public License for more details.
#
#	You should have received a copy of the GNU General Public License
#	along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

# OrangeFox settings shared by ruan (5G) and dizi (WiFi).

# ---------------------------------------------------------------------------
# Screen
# ---------------------------------------------------------------------------
# OrangeFox lays out its theme in a 1080-wide coordinate space (the theme's
# screen_w is a fixed 1080 in twres/resources/vars.xml), and TWRP scales the
# whole theme up to the framebuffer. 1080 is therefore a design width, not the
# output resolution: the rendered image is the full 1600x2560 panel.
#
# For a uniform scale the logical height must be:
#   native_height * 1080 / native_width
#
# The NT36532 panel is natively 1600x2560 (portrait):
#   2560 * 1080 / 1600 = 1728   -> scale 1600/1080 = 1.4815 on both axes
#
# With RUAN_LANDSCAPE=true the UI is rotated 90 degrees (framebuffer
# 2560x1600):
#   1600 * 1080 / 2560 = 675    -> scale 2560/1080 = 2.3704 on both axes
#
# Do NOT set the theme resolution to the panel size: the theme's layouts are
# authored for 1080 and would no longer fill the screen (or, with a
# 2560x1600 resolution, would be scaled non-uniformly and distorted).
RUAN_LANDSCAPE ?= false
ifeq ($(RUAN_LANDSCAPE),true)
OF_SCREEN_H := 675
else
OF_SCREEN_H := 1728
endif

OF_STATUS_H := 90
OF_HIDE_NOTCH := 0
OF_STATUS_INDENT_LEFT := 24
OF_STATUS_INDENT_RIGHT := 24
OF_ALLOW_DISABLE_NAVBAR := 0
OF_USE_GREEN_LED := 0

# ---------------------------------------------------------------------------
# General
# ---------------------------------------------------------------------------
OF_QUICK_BACKUP_LIST := /boot;/data;
OF_ENABLE_LPTOOLS := 1
OF_NO_TREBLE_COMPATIBILITY_CHECK := 1
OF_OPTIONS_LIST_NUM := 9

# A/B device that still has a real recovery partition.
OF_AB_DEVICE_WITH_RECOVERY_PARTITION := 1

# ---------------------------------------------------------------------------
# Data / storage
# ---------------------------------------------------------------------------
# Bind-unmount /sdcard before repairing or formatting f2fs data.
OF_UNBIND_SDCARD_F2FS := 1
# Wipe metadata after formatting data (metadata encryption).
OF_WIPE_METADATA_AFTER_DATAFORMAT := 1
# Keep loop device errors out of the main log.
OF_LOOP_DEVICE_ERRORS_TO_LOG := 1
# Force casefolding on /data (the ROM uses it for emulated storage).
OF_FORCE_CASEFOLDING := 1

# ---------------------------------------------------------------------------
# Image / tools
# ---------------------------------------------------------------------------
OF_USE_LZ4_COMPRESSION := 1
OF_ENABLE_ALL_PARTITION_TOOLS := 1
OF_ENABLE_LPTOOLS := 1
OF_ENABLE_USB_STORAGE := 1
OF_ENABLE_FRP_ADDON := 1
OF_USE_DMCTL := 1
OF_BLOCK_OPERATIONS_AFTER_ROM_FLASH := 1

# ---------------------------------------------------------------------------
# Maintainer / about page
# ---------------------------------------------------------------------------
OF_MAINTAINER := Ruan-Dizi community
