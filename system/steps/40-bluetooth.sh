# Bluetooth daemon.
#
# bluez provides bluetoothd, which talks to the controller and serves
# pairing and connections over D-Bus to bluetoothctl and desktop tools.

apt_install bluez
systemctl enable --now bluetooth >/dev/null
log "bluetooth service enabled"

verify_installed bluez
verify "bluetooth service enabled" systemctl is-enabled bluetooth
verify "bluetooth service running" systemctl is-active bluetooth
