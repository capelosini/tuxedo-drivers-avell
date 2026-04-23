#!/bin/bash
# Master Uninstall Script for Avell-Tuxedo Drivers
# This reverts all changes and returns the system to default

VERSION="3.2.14"
PKGNAME="avell-tuxedo-drivers-dkms"

echo "==> 1. Unloading modules from current session..."
sudo modprobe -r uniwill_wmi tuxedo_keyboard tuxedo_compatibility_check 2>/dev/null

echo "==> 2. Removing from DKMS..."
# We use || true so the script continues even if pacman already removed it
sudo dkms remove -m "${PKGNAME}" -v "${VERSION}" --all || true

echo "==> 3. Cleaning up system files..."
sudo rm -f /etc/modules-load.d/tuxedo-drivers.conf
sudo rm -f /usr/lib/modprobe.d/tuxedo-drivers-backlist-upstream-conflicts.conf
sudo rm -f /usr/lib/udev/hwdb.d/61-*-tuxedo.hwdb
sudo rm -f /usr/lib/udev/rules.d/99-tuxedo*
sudo rm -rf "/usr/src/${PKGNAME}-${VERSION}"

echo "==> 4. Refreshing system databases..."
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo systemd-hwdb update

echo "==> Done! System is back to default."
