#!/bin/bash
# Master Installation Script for Avell-Tuxedo Drivers
# This script handles the correct order of installation and boot loading

VERSION="3.2.14"
PKGNAME="avell-tuxedo-drivers-dkms"
SRC_DIR="$(pwd)"
DKMS_SRC="/usr/src/${PKGNAME}-${VERSION}"

echo "==> 1. Preparing DKMS source directory..."
sudo mkdir -p "${DKMS_SRC}"
sudo cp -r "${SRC_DIR}/"* "${DKMS_SRC}/"
sudo chmod +x "${DKMS_SRC}/dkms-post-install.sh"

echo "==> 2. Registering and building modules with DKMS..."
sudo dkms remove -m "${PKGNAME}" -v "${VERSION}" --all 2>/dev/null || true
sudo dkms add -m "${PKGNAME}" -v "${VERSION}"
sudo dkms build -m "${PKGNAME}" -v "${VERSION}"
sudo dkms install -m "${PKGNAME}" -v "${VERSION}"

echo "==> 3. Configuring boot-time module loading order..."
# tuxedo_compatibility_check must be first, then tuxedo_keyboard, then uniwill_wmi
echo -e "tuxedo_compatibility_check\ntuxedo_keyboard\nuniwill_wmi" | sudo tee /etc/modules-load.d/tuxedo-drivers.conf

echo "==> 4. Installing system configuration (udev rules and hwdb)..."
sudo cp -r "${SRC_DIR}/files/usr/"* /usr/
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo systemd-hwdb update
sudo udevadm trigger /dev/input/event*

echo "==> 5. Unloading old modules and reloading new drivers into current session..."
sudo systemctl stop tccd.service 2>/dev/null || true
sudo modprobe -r tuxedo_io uniwill_wmi clevo_wmi tuxedo_keyboard tuxedo_compatibility_check 2>/dev/null || true
sudo modprobe led-class-multicolor
sudo modprobe tuxedo_compatibility_check
sudo modprobe tuxedo_keyboard
sudo modprobe uniwill_wmi
sudo modprobe tuxedo_io
sudo systemctl start tccd.service 2>/dev/null || true

echo "==> Done! Drivers are installed, configured for boot, and loaded."
dkms status | grep "${PKGNAME}"
