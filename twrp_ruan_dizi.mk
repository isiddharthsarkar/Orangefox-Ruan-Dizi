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

# Unified product for the Redmi Pad Pro (dizi), Redmi Pad Pro 5G (ruan),
# POCO Pad (dizi) and POCO Pad 5G (ruan). All four are the same SM7435
# hardware (platform codename "parrot") with or without a 5G modem, so one
# recovery serves them. The product itself is called RUAN-DIZI so it is not
# confused with other SM7435 devices such as the Redmi Note 13 Pro 5G
# (garnet), which also reports "parrot".
#
# Lunch: twrp_ruan_dizi-eng

PRODUCT_PLATFORM := parrot

$(call inherit-product, vendor/twrp/config/common.mk)

PRODUCT_RELEASE_NAME := ruan_dizi
PRODUCT_DEVICE       := ruan_dizi
PRODUCT_NAME         := twrp_ruan_dizi
PRODUCT_BRAND        := Redmi
PRODUCT_MODEL        := Redmi Pad Pro / POCO Pad
PRODUCT_MANUFACTURER := Xiaomi

$(call inherit-product, device/xiaomi/ruan_dizi/device.mk)
