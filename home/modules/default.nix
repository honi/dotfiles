# The base user configuration. An overlay's modules are added after these.
{ ... }:
{
  imports = [
    ./bitwarden-cli.nix
    ./bluetooth.nix
    ./chromium-trust.nix
    ./claude-code.nix
    ./claude-options.nix
    ./cx.nix
    ./dev.nix
    ./direnv.nix
    ./disk-space-check.nix
    ./foot.nix
    ./fuzzel.nix
    ./gh.nix
    ./git.nix
    ./glow.nix
    ./gnumake.nix
    ./jq.nix
    ./json-merge.nix
    ./lazygit.nix
    ./microphone.nix
    ./neovim.nix
    ./nix.nix
    ./playwright-cli.nix
    ./review.nix
    ./ripgrep.nix
    ./shell.nix
    ./shellcheck.nix
    ./stylix.nix
    ./suspend-check.nix
    ./sway.nix
    ./tableplus.nix
    ./yq.nix
  ];

  home.username = "jb";
  home.homeDirectory = "/home/jb";

  # The Home Manager release this configuration was first written for. It
  # keeps defaults stable across upgrades; don't change it when updating.
  home.stateVersion = "26.05";

  # Start, stop and restart user services as their definitions change on
  # each switch.
  systemd.user.startServices = true;

  # No unread-news count after each switch: its hint is to run `home-manager
  # news`, and that command isn't on the PATH (it runs through the flake).
  news.display = "silent";
}
