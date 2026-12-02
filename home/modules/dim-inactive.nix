# Translucent inactive windows: every window but the focused one is drawn at
# 60% opacity, so the focused one stands out.
#
# A user service follows Sway's focus and sets the opacities. It starts with
# the graphical session, so the effect is on after each login.
#   Super+O  turn the effect off, or back on (stops or starts the service)
{ config, ... }:
let
  script = ".local/bin/dim-inactive";
  opacity = "0.6";
  service = "dim-inactive.service";
in
{
  home.file.${script} = {
    executable = true;
    source = ../files/dim-inactive.sh;
  };

  systemd.user.services.dim-inactive = {
    Unit = {
      Description = "Translucent inactive windows";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${config.home.homeDirectory}/${script} ${opacity}";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  xdg.configFile."regolith3/sway/config.d/60_dim_inactive".text = ''
    bindsym $mod+o exec systemctl --user is-active -q ${service} && systemctl --user stop ${service} || systemctl --user start ${service}
  '';
}
