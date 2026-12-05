# Sway: its config, and a login on the first virtual terminal that starts it.
# The sway and Xwayland binaries come from the system's packages; Home Manager
# writes the config and ties the session to sway-session.target. Home Manager
# also installs an Xwayland of its own, which sway never runs: it starts the
# system's by its full path.
{ config, lib, ... }:
{
  wayland.windowManager.sway = {
    enable = true;
    package = null;

    config = {
      modifier = "Mod4";
      terminal = lib.getExe config.programs.foot.package;
      menu = lib.getExe config.programs.fuzzel.package;

      # No swaybar block: Home Manager's default one runs swaybar from its own
      # sway build.
      bars = [ ];

      # us+altgr-intl: accented letters on Right Alt (AltGr+e = é, AltGr+n = ñ,
      # AltGr+/ = ¿) and no dead keys. Key repeat starts after 200 ms, at 60
      # repeats a second.
      input."type:keyboard" = {
        xkb_layout = "us";
        xkb_variant = "altgr-intl";
        repeat_delay = "200";
        repeat_rate = "60";
      };
    };
  };

  # Logging in on tty1 starts sway in place of the shell, with its output in
  # the journal (journalctl -t sway); quitting sway logs out. Other virtual
  # terminals stay plain shells.
  programs.bash.profileExtra = lib.mkAfter ''
    if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
      exec systemd-cat --identifier=sway sway
    fi
  '';
}
