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

# Product choices for every supported branch. The suffix is the platform
# codename used by newer branches (ap2a for 14, bp2a for 16); 12.1 uses plain
# -eng. ci/build-device.sh picks the right one for FOX_BRANCH.
COMMON_LUNCH_CHOICES := \
    twrp_ruan-eng \
    twrp_ruan-ap2a-eng \
    twrp_ruan-bp2a-eng \
    twrp_ruan-userdebug \
    twrp_ruan-user \
    twrp_dizi-eng \
    twrp_dizi-ap2a-eng \
    twrp_dizi-bp2a-eng \
    twrp_dizi-userdebug \
    twrp_dizi-user
