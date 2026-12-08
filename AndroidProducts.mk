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

# One unified product: ruan (5G), dizi (WiFi) and their POCO rebrands are
# the same SM7435 "parrot" hardware.
PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_ruan_dizi.mk

# The platform codename suffix is required by newer branches:
#   12.1 -> twrp_ruan_dizi-eng
#   14.1 -> twrp_ruan_dizi-ap2a-eng
#   16.0 -> twrp_ruan_dizi-bp2a-eng
COMMON_LUNCH_CHOICES := \
    twrp_ruan_dizi-eng \
    twrp_ruan_dizi-ap2a-eng \
    twrp_ruan_dizi-bp2a-eng \
    twrp_ruan_dizi-userdebug \
    twrp_ruan_dizi-user
