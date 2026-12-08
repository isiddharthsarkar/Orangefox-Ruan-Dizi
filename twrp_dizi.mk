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

# Redmi Pad Pro / POCO Pad Wi-Fi (dizi), SM7435 (parrot).
# Lunch: twrp_dizi-eng

PRODUCT_PLATFORM := parrot

$(call inherit-product, vendor/twrp/config/common.mk)

PRODUCT_RELEASE_NAME := dizi
PRODUCT_DEVICE       := dizi
PRODUCT_NAME         := twrp_dizi
PRODUCT_BRAND        := Redmi
PRODUCT_MODEL        := Redmi Pad Pro / POCO Pad
PRODUCT_MANUFACTURER := Xiaomi

$(call inherit-product, $(LOCAL_DIR)/device.mk)
