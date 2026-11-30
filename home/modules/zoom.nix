# Zoom's screen-share annotation toolbar opens as its own window when the
# pointer hovers over a shared screen. It is closed as soon as it appears so
# Sway never gives it a container.
{ ... }:
{
  xdg.configFile."regolith3/sway/config.d/60_zoom".text = ''
    for_window [class="zoom" title="annotate_toolbar"] kill
  '';
}
