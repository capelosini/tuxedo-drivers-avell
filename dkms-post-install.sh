#!/bin/bash
# DKMS Post-Install hook for Avell-Tuxedo drivers
cp -r files/usr /
udevadm control --reload-rules
udevadm trigger
systemd-hwdb update
udevadm trigger /dev/input/event*
