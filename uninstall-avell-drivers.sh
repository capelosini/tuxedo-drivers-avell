#!/bin/bash
# Master Uninstall Script for Avell-Tuxedo Drivers
# This reverts all changes and returns the system to default
set -euo pipefail

VERSION="4.25.2"
LEGACY_VERSION="3.2.14"
PKGNAME="avell-tuxedo-drivers-dkms"
TCCD_WAS_ENABLED=0
if systemctl is-enabled --quiet tccd.service 2>/dev/null; then
    TCCD_WAS_ENABLED=1
fi

echo "==> 1. Stopping tccd and unloading modules from current session..."
sudo systemctl stop tccd.service 2>/dev/null || true
sudo modprobe -r tuxedo_nb02_nvidia_power_ctrl tuxedo_io uniwill_wmi clevo_wmi clevo_acpi ite_829x tuxedo_keyboard tuxedo_compatibility_check 2>/dev/null || true

echo "==> 2. Removing from DKMS..."
# We use || true so the script continues even if pacman already removed it
sudo dkms remove -m "${PKGNAME}" -v "${VERSION}" --all 2>/dev/null || true
sudo dkms remove -m "${PKGNAME}" -v "${LEGACY_VERSION}" --all 2>/dev/null || true

echo "==> 3. Cleaning up system files..."
sudo rm -f /etc/modules-load.d/tuxedo-drivers.conf
sudo rm -f /usr/lib/modprobe.d/tuxedo-drivers-backlist-upstream-conflicts.conf
sudo rm -f /usr/lib/udev/hwdb.d/61-*-tuxedo.hwdb
sudo rm -f /usr/lib/udev/rules.d/99-tuxedo*
sudo rm -rf "/usr/src/${PKGNAME}-${VERSION}" "/usr/src/${PKGNAME}-${LEGACY_VERSION}"

echo "==> 4. Refreshing system databases..."
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo systemd-hwdb update

if [ "${TCCD_WAS_ENABLED}" -eq 1 ]; then
    sudo systemctl start tccd.service 2>/dev/null || true
fi

echo "==> Done! System is back to default."
