{
  targetCfg,

  lib,
  pkgs,
}:
let
  inherit (targetCfg) usbId;
in
pkgs.writeShellApplication {
  name = "dilemma-max-apply";
  text = "${lib.getExe pkgs.python3} ${./via.py} ${usbId} ${./layout.json}";
}
