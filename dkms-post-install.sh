#!/bin/bash
# DKMS Post-Install hook for Avell-Tuxedo drivers
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cp -r "${SCRIPT_DIR}/files/usr/"* /usr/
udevadm control --reload-rules
udevadm trigger
systemd-hwdb update
udevadm trigger /dev/input/event*
