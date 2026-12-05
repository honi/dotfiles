# review: review a repository's changes or commits in tuicr, then have Claude
# Code address the comments (see the script). tuicr and jq are on the PATH
# only inside the script, which needs cx on it too.
{ pkgs, pkgs-unstable, ... }:
{
  home.file.".local/bin/review" = {
    executable = true;
    source = pkgs.replaceVars ../files/review.sh {
      # Not in the stable nixpkgs.
      tuicr = pkgs-unstable.tuicr;
      jq = pkgs.jq;
    };
  };
}
