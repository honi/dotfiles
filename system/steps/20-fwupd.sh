# fwupd: BIOS and embedded controller updates.
#
# fwupd downloads firmware for the mainboard and peripherals from LVFS (the
# Linux Vendor Firmware Service), when the vendor publishes it there.
# `fwupdmgr refresh` downloads the current metadata. Installing an update
# reboots into the firmware updater, so it isn't done here.
#
# UEFI updates need udisks2, through which fwupd finds the EFI system
# partition, and fwupd-amd64-signed, the updater signed for Secure Boot.

apt_install fwupd udisks2 fwupd-amd64-signed
fwupdmgr refresh --force >/dev/null 2>&1 || warn "fwupdmgr refresh failed (no network?); run it later"

verify_installed fwupd udisks2 fwupd-amd64-signed
