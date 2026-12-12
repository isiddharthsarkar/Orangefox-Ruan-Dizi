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

# Device-specific paths. BoardConfig.mk sets these too; repeating them keeps
# this file usable when included directly (and by tooling that does not parse
# BoardConfig first).
DEVICE_PATH := device/xiaomi/ruan_dizi
COMMON_PATH ?= device/xiaomi/sm84xx-common

# include (not inherit-product) the common settings - works better with device-specific files
-include $(COMMON_PATH)/device-common.mk

TW_DEFAULT_LANGUAGE     := en
TW_USE_TOOLBOX          := true
TW_INCLUDE_NTFS_3G      := true
TW_INCLUDE_REPACKTOOLS  := true
TW_INCLUDE_LIBRESETPROP := true
TW_EXTRA_LANGUAGES      := true
TW_EXCLUDE_APEX         := true
TW_INCLUDE_FASTBOOTD    := true

# API level used for the recovery userspace. Only the PRODUCT_ var is
# set manually: Android 14's build system hard-errors on manually set
# BOARD_API_LEVEL / BOARD_SHIPPING_API_LEVEL ("must not set manully")
# and derives them from PRODUCT_SHIPPING_API_LEVEL itself (fox_12.1
# tolerated the BOARD_ vars, fox_14.1 does not - run 48947146844).
PRODUCT_SHIPPING_API_LEVEL  := 31
PRODUCT_TARGET_VNDK_VERSION := 33

# Enable updating of APEXes
$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)

# Enable virtual A/B OTA
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/launch_with_vendor_ramdisk.mk)

# clear this, so that the device-specific recovery/root/ folder is included
# automatically by the build system; requires including, rather than
# inheriting, the common settings
TARGET_RECOVERY_DEVICE_DIRS :=

# copy recovery/root/ from the common directory first ...
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(COMMON_PATH)/twrp/recovery/root/,$(TARGET_COPY_OUT_RECOVERY)/root/)

# ... then from the device directory, so device files win on conflicts
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(DEVICE_PATH)/recovery/root/,$(TARGET_COPY_OUT_RECOVERY)/root/)

# Device kernel modules, touch firmware and other blobs staged by
# scripts/fetch-prebuilts.sh. Modules are kept per kernel version
# (vendor/lib/modules/<major.minor>) so a 5.10 and a 6.6 set can coexist.
# The module is only added when the staging area has been populated, so
# lunch still works on a fresh clone.
RUAN_STAGED_FILES := \
    $(wildcard $(DEVICE_PATH)/prebuilt/vendor/firmware/*) \
    $(wildcard $(DEVICE_PATH)/prebuilt/vendor/lib/modules/*/*.ko)
ifneq ($(strip $(RUAN_STAGED_FILES)),)
PRODUCT_PACKAGES += ruan_modules
endif

# OrangeFox settings shared by dizi and ruan
$(call inherit-product, $(DEVICE_PATH)/fox_ruan_dizi.mk)
