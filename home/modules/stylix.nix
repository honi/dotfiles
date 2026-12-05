# Stylix: one color scheme and set of fonts for every program it knows how to
# theme, Dracula with Fira Sans for the interface and Fira Code for terminals
# and code. The Nerd Font build of Fira Code adds the icon glyphs status bars
# and prompts use.
{ pkgs, ... }:
{
  stylix = {
    enable = true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/dracula.yaml";
    polarity = "dark";

    fonts = {
      sansSerif = {
        package = pkgs.fira-sans;
        name = "Fira Sans";
      };
      monospace = {
        package = pkgs.nerd-fonts.fira-code;
        name = "FiraCode Nerd Font";
      };
      sizes = {
        desktop = 11;
        applications = 11;
        terminal = 11;
      };
    };
  };

  # Point fontconfig at the fonts installed in the Home Manager profile and make
  # them the default families; without it, programs never see them.
  fonts.fontconfig.enable = true;
}
