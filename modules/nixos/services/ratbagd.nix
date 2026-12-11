{ pkgs, ... }:
{
  services.ratbagd = {
    enable = true;
    # HACK: 0.18 reports the wrong active profile on the G502 X. Fixed after
    # the release in https://github.com/libratbag/libratbag/commit/03afbe4.
    package = pkgs.libratbag.overrideAttrs {
      version = "0.18-unstable-2026-12-07";
      src = pkgs.fetchFromGitHub {
        owner = "libratbag";
        repo = "libratbag";
        rev = "f77322f9c8fa3d6ef27685628a5bed8080954ac9";
        hash = "sha256-hRfUHWevIlcVgy9md1hjmdZ8lMXFSZmIaY10iLeV2vc=";
      };
      patches = [ ];
    };
  };
}
