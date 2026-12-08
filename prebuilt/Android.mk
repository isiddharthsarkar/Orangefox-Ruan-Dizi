LOCAL_PATH := $(call my-dir)

# Installs the device kernel modules, touch firmware and optional vendor
# blobs staged by scripts/fetch-prebuilts.sh into the recovery ramdisk.
#
# The staged files are deliberately not committed. When the staging area is
# empty the module is skipped and the build falls back to the modules in the
# installed ROM's vendor_boot / vendor_dlkm ramdisks.

ifneq ($(wildcard $(LOCAL_PATH)/vendor/lib/modules/1.1/*.ko),)
include $(CLEAR_VARS)
    LOCAL_MODULE := ruan_modules
    LOCAL_MODULE_TAGS := optional
    LOCAL_MODULE_CLASS := ETC
    LOCAL_MODULE_PATH := $(TARGET_RECOVERY_ROOT_OUT)
    LOCAL_HOST_REQUIRED_MODULES := depmod
    LOCAL_POST_INSTALL_CMD += \
        mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/vendor; \
        cp -rf $(LOCAL_PATH)/vendor $(TARGET_RECOVERY_ROOT_OUT)/; \
        echo "Running depmod on ruan_modules"; \
        $(DEPMOD) -b $(TARGET_RECOVERY_ROOT_OUT)/vendor 1.1;
include $(BUILD_PHONY_PACKAGE)
endif
