LOCAL_PATH := $(call my-dir)

# Installs the device kernel modules, touch firmware and optional vendor
# blobs staged by scripts/fetch-prebuilts.sh into the recovery ramdisk.
#
# Modules are stored per kernel version:
#   prebuilt/vendor/lib/modules/5.10/*.ko
#   prebuilt/vendor/lib/modules/6.6/*.ko
# TWRP looks in /vendor/lib/modules/<major.minor> for the running kernel, so
# the same recovery works with either kernel.
#
# The staged files are deliberately not committed. When the staging area is
# empty the module is skipped and the build falls back to the modules in the
# installed ROM's vendor_boot / vendor_dlkm ramdisks.

MODULE_ROOT := $(LOCAL_PATH)/vendor/lib/modules
MODULE_VERSIONS := $(notdir $(wildcard $(MODULE_ROOT)/*))
STAGED_FILES := \
    $(wildcard $(LOCAL_PATH)/vendor/firmware/*) \
    $(wildcard $(MODULE_ROOT)/*/*.ko)

# Install modules, firmware and any other staged vendor files. The condition
# covers firmware-only staging as well as modules.
ifneq ($(strip $(STAGED_FILES)),)
include $(CLEAR_VARS)
    LOCAL_MODULE := ruan_modules
    LOCAL_MODULE_TAGS := optional
    LOCAL_MODULE_CLASS := ETC
    LOCAL_MODULE_PATH := $(TARGET_RECOVERY_ROOT_OUT)
    LOCAL_HOST_REQUIRED_MODULES := depmod
    LOCAL_POST_INSTALL_CMD += \
        mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/vendor; \
        cp -rf $(LOCAL_PATH)/vendor $(TARGET_RECOVERY_ROOT_OUT)/; \
        for v in $(MODULE_VERSIONS); do \
            if [ -n "$$(find $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib/modules/$$v -name '*.ko' 2>/dev/null)" ]; then \
                echo "Running depmod on ruan_modules ($$v)"; \
                $(DEPMOD) -b $(TARGET_RECOVERY_ROOT_OUT)/vendor $$v || exit 1; \
            fi; \
        done;
include $(BUILD_PHONY_PACKAGE)
endif
