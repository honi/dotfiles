# review: review a repository's uncommitted changes in tuicr, then have Claude
# Code address the comments (see the script). tuicr, jq and glow are on the
# PATH only inside the script.
{ pkgs, pkgs-unstable, ... }:
{
  home.file.".local/bin/review" = {
    executable = true;
    source = pkgs.replaceVars ../files/review.sh {
      # Not in the stable nixpkgs.
      tuicr = pkgs-unstable.tuicr;
      jq = pkgs.jq;
      glow = pkgs.glow;
    };
  };
}
