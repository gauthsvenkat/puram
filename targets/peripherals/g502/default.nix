{
  targetCfg,

  lib,
  pkgs,
}:
import ../../../bases/peripherals/g502.nix {
  inherit targetCfg;

  inherit lib pkgs;
}
