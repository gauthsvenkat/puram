{
  inputs,

  targetCfgs,
  ...
}:
let
  pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
  inherit (pkgs) lib;
in
{
  packages."x86_64-linux" = {
    "dilemma-max-apply" = import ../targets/peripherals/dilemma-max {
      targetCfg = targetCfgs.peripherals."dilemma-max";

      inherit lib pkgs;
    };
    "g502-apply" = import ../targets/peripherals/g502 {
      targetCfg = targetCfgs.peripherals."g502";

      inherit lib pkgs;
    };
    "g502-x-apply" = import ../targets/peripherals/g502-x {
      targetCfg = targetCfgs.peripherals."g502-x";

      inherit lib pkgs;
    };
    "glove80-firmware" = import ../targets/peripherals/glove80 { inherit inputs; };
  };
}
