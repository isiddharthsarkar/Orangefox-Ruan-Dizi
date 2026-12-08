#
# Copyright 2017 The Android Open Source Project
#
# Copyright (C) 2024-2026 The OrangeFox Recovery Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# Separate products for ruan (5G) and dizi (WiFi) so each build reports its
# own ro.product.device (required by AnyKernel3 / kernel / ROM zip checks).
PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_ruan.mk \
    $(LOCAL_DIR)/twrp_dizi.mk

# The menu list must only contain choices valid for the synced branch:
# fox_12.1 rejects the platform-codename variants at parse time.
# On 14.1/16.0 the build script passes twrp_<device>-ap2a-eng /
# twrp_<device>-bp2a-eng directly (a target does not have to be listed here
# to be usable).
COMMON_LUNCH_CHOICES := \
    twrp_ruan-eng \
    twrp_ruan-userdebug \
    twrp_ruan-user \
    twrp_dizi-eng \
    twrp_dizi-userdebug \
    twrp_dizi-user
