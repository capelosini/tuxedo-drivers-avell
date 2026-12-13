#!/bin/bash
# Master Installation Script for Avell-Tuxedo Drivers
# This script handles the correct order of installation and boot loading
set -euo pipefail

VERSION="4.25.2"
LEGACY_VERSION="3.2.14"
PKGNAME="avell-tuxedo-drivers-dkms"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
DKMS_SRC="/usr/src/${PKGNAME}-${VERSION}"
RUNNING_KERNEL="$(uname -r)"

if [ -d "/lib/modules/${RUNNING_KERNEL}/build" ]; then
    TARGET_KERNEL="${RUNNING_KERNEL}"
else
    LATEST_BUILD_DIR="$(ls -d /lib/modules/*/build 2>/dev/null | sort -V | tail -n 1 || true)"
    if [ -z "${LATEST_BUILD_DIR}" ]; then
        echo "ERROR: No kernel headers/build directory found under /lib/modules/*/build." >&2
        exit 1
    fi
    TARGET_KERNEL="$(basename "$(dirname "${LATEST_BUILD_DIR}")")"
    echo "==> Note: Running kernel (${RUNNING_KERNEL}) has no headers; targeting installed kernel ${TARGET_KERNEL}."
fi

echo "==> 1. Cleaning previous DKMS versions and preparing source directory..."
sudo dkms remove -m "${PKGNAME}" -v "${LEGACY_VERSION}" --all 2>/dev/null || true
sudo dkms remove -m "${PKGNAME}" -v "${VERSION}" --all 2>/dev/null || true
sudo rm -rf "/usr/src/${PKGNAME}-${LEGACY_VERSION}" "${DKMS_SRC}"
sudo mkdir -p "${DKMS_SRC}"
tar --exclude='.git' \
    --exclude='*.o' \
    --exclude='*.ko' \
    --exclude='*.mod' \
    --exclude='*.mod.c' \
    --exclude='.*.cmd' \
    --exclude='Module.symvers' \
    --exclude='modules.order' \
    -C "${SRC_DIR}" -cf - . | sudo tar -C "${DKMS_SRC}" -xf -
sudo chmod +x "${DKMS_SRC}/dkms-post-install.sh"

echo "==> 2. Registering, building, and installing modules with DKMS for ${TARGET_KERNEL}..."
sudo dkms add -m "${PKGNAME}" -v "${VERSION}"
sudo dkms build -m "${PKGNAME}" -v "${VERSION}" -k "${TARGET_KERNEL}"
sudo dkms install -m "${PKGNAME}" -v "${VERSION}" -k "${TARGET_KERNEL}"

echo "==> 3. Configuring boot-time module loading order..."
# tuxedo_compatibility_check must be first, then tuxedo_keyboard, then uniwill_wmi
printf '%s\n' \
    "tuxedo_compatibility_check" \
    "tuxedo_keyboard" \
    "uniwill_wmi" \
    "tuxedo_io" \
    "tuxedo_nb02_nvidia_power_ctrl" | sudo tee /etc/modules-load.d/tuxedo-drivers.conf >/dev/null

echo "==> 4. Installing system configuration (udev rules, modprobe blacklist, and hwdb)..."
sudo cp -r "${SRC_DIR}/files/usr/"* /usr/
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo systemd-hwdb update
sudo udevadm trigger /dev/input/event*

if [ "${TARGET_KERNEL}" = "${RUNNING_KERNEL}" ]; then
    echo "==> 5. Unloading old modules and reloading new drivers into current session..."
    sudo systemctl stop tccd.service 2>/dev/null || true
    sudo modprobe -r tuxedo_nb02_nvidia_power_ctrl tuxedo_io uniwill_wmi clevo_wmi clevo_acpi ite_829x tuxedo_keyboard tuxedo_compatibility_check 2>/dev/null || true
    sudo modprobe led-class-multicolor
    sudo modprobe tuxedo_compatibility_check
    sudo modprobe tuxedo_keyboard
    sudo modprobe uniwill_wmi
    sudo modprobe tuxedo_io
    sudo modprobe tuxedo_nb02_nvidia_power_ctrl
    sudo systemctl start tccd.service 2>/dev/null || true
    echo "==> Done! Drivers are installed, configured for boot, and loaded."
else
    echo "==> 5. Skipping live modprobe (built for ${TARGET_KERNEL}, currently running ${RUNNING_KERNEL})."
    echo "==> Done! Reboot into ${TARGET_KERNEL} to load the new drivers."
fi

dkms status | grep "${PKGNAME}" || true
