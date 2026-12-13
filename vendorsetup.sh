#!/usr/bin/env bash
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

# set -o xtrace

# Products supported by this unified tree. ruan/dizi are accepted so a
# legacy lunch target or an installed ROM identity still matches.
FDEVICES="ruan_dizi ruan dizi"

# OrangeFox branch (12.1, 14.1 or 16.0). The CI exports this; locally it
# defaults to 12.1, which is what this tree is primarily tested against.
FOX_BRANCH="${FOX_BRANCH:-12.1}"
FOX_BRANCH="${FOX_BRANCH#fox_}"
COMMON_BRANCH="fox_${FOX_BRANCH}"
COMMON_PATH="device/xiaomi/sm84xx-common"

fetch_sm84xx_common_repo() {
	local URL="https://gitlab.com/OrangeFox/device/sm84xx-common.git"

	if [ "${RUAN_SKIP_COMMON_FETCH:-0}" = "1" ]; then
		echo "I: RUAN_SKIP_COMMON_FETCH=1 - not fetching sm84xx-common"
		return 0
	fi

	# sm84xx-common is ensured by ci/prepare-device.sh before lunch. Just
	# verify it's present with BoardConfigCommon.mk.
	if [ -f "$COMMON_PATH/BoardConfigCommon.mk" ]; then
		echo "I: $COMMON_PATH already present - using it"
		return 0
	fi

	# Fallback: clone if prepare-device.sh didn't run (manual lunch).
	echo "I: Cloning $URL ($COMMON_BRANCH) to $COMMON_PATH ..."
	rm -rf "$COMMON_PATH"
	if git clone "$URL" -b "$COMMON_BRANCH" "$COMMON_PATH"; then
		return 0
	fi
	echo "W: could not clone sm84xx-common"
	return 1
}

fox_get_target_device() {
	local arg
	for arg in "$@" ${BASH_ARGV[@]+"${BASH_ARGV[@]}"}; do
		case "$arg" in
			ruan_dizi|twrp_ruan_dizi*|ruan|twrp_ruan*|dizi|twrp_dizi*)
				for d in $FDEVICES; do
					case "$arg" in
						*"$d"*) FOX_BUILD_DEVICE="$d"; break ;;
					esac
				done
				;;
		esac
	done
}

if [ -z "${1:-}" ] && [ -z "${FOX_BUILD_DEVICE:-}" ]; then
	fox_get_target_device
fi

TARGET="${1:-${FOX_BUILD_DEVICE:-}}"

TARGET_DEVICE=""
for d in $FDEVICES; do
	case "$TARGET" in
		*"$d"*) TARGET_DEVICE="$d"; break ;;
	esac
done

if [ -n "$TARGET_DEVICE" ]; then
	fetch_sm84xx_common_repo || echo "W: Could not fetch sm84xx-common - build will fail until it is present."

	# Virtual A/B device with a real recovery partition.
	export FOX_VIRTUAL_AB_DEVICE=1
	export FOX_AB_DEVICE=1

	# The installed firmware uses KeyMint (Android 14/16) but still
	# exposes Keymaster 4.1. Tell OrangeFox which HAL version to expect.
	export OF_DEFAULT_KEYMASTER_VERSION=4.1

	export FOX_VANILLA_BUILD=1
	export FOX_ENABLE_APP_MANAGER=1
	export FOX_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
	export FOX_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"

	# Shell / userland tools.
	export FOX_USE_BASH_SHELL=1
	export FOX_ASH_IS_BASH=1
	export FOX_USE_TAR_BINARY=1
	export FOX_USE_LZ4_BINARY=1
	export FOX_USE_SED_BINARY=1
	export FOX_USE_XZ_UTILS=1
	export FOX_USE_ZSTD_BINARY=1
	# fox_16.0: FOX_USE_NANO_EDITOR is a hard error (nano is built from
	# sources by default there; orangefox.mk:423). Only set it pre-16.0.
	if [ "${FOX_BRANCH:-12.1}" != "16.0" ]; then
		export FOX_USE_NANO_EDITOR=1
	fi
	export FOX_USE_DATE_BINARY=1
	export FOX_USE_BUSYBOX_BINARY=1
	export FOX_DELETE_AROMAFM=1
	export FOX_USE_UPDATED_MAGISKBOOT=1
	export FOX_MOVE_MAGISK_INSTALLER_TO_RAMDISK=1

	# Keep settings and logs on /data, misc files on /sdcard.
	export FOX_SETTINGS_ROOT_DIRECTORY=/data/recovery
	export FOX_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard

	# KernelSU / SukiSU support.
	export FOX_ENABLE_KERNELSU_SUPPORT=1
	export FOX_ENABLE_KERNELSU_NEXT_SUPPORT=1
	export FOX_ENABLE_SUKISU_SUPPORT=1
else
	if [ -z "${FOX_BUILD_DEVICE:-}" ] && [ -z "${BASH_SOURCE:-}" ]; then
		echo "I: This script requires bash. Not processing $(basename "$0")"
	fi
fi

# This file is sourced by lunch. Always return success; a non-zero status
# would abort the build under set -e.
true
