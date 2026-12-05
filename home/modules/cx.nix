# cx: ask Claude Code to do one thing in the current directory, with a short
# list of approved tools (see the script). jq and glow are on the PATH only
# inside the script.
{ pkgs, ... }:
{
  home.file.".local/bin/cx" = {
    executable = true;
    source = pkgs.replaceVars ../files/cx.sh {
      jq = pkgs.jq;
      glow = pkgs.glow;
    };
  };
}
