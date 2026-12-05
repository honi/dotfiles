# Sway, the Wayland compositor, from Debian.
#
# Sway draws through the system's Mesa and takes over the screen and input
# devices through the logind session that libpam-systemd opens at login.
# Xwayland runs X11-only apps; sway starts it the first time one opens.

apt_install sway xwayland libpam-systemd

verify_installed sway xwayland libpam-systemd
verify "sway on PATH" command -v sway
verify "Xwayland on PATH" command -v Xwayland
verify "pam_systemd in common-session" grep -q pam_systemd /etc/pam.d/common-session
