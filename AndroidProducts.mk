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

# One product per hardware variant. Both share device/xiaomi/ruan.
PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_ruan.mk \
    $(LOCAL_DIR)/twrp_dizi.mk

# fox_12.1 style lunch choices. On fox_16.0 the platform codename suffix
# (e.g. -bp2a-) is required; the extra choices are only menu entries and
# do not affect a 12.1 build.
COMMON_LUNCH_CHOICES := \
    twrp_ruan-eng \
    twrp_ruan-userdebug \
    twrp_ruan-user \
    twrp_dizi-eng \
    twrp_dizi-userdebug \
    twrp_dizi-user
