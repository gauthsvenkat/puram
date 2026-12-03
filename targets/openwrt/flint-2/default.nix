{
  flakeCfg,
  openwrtCfg,
  targetCfg,

  targetCfgs,

  libAgam,
}:
let
  inherit (targetCfg) hostname;
in
{
  openwrt.${hostname} = {
    _module.args = {
      inherit
        flakeCfg
        openwrtCfg
        targetCfg

        targetCfgs

        libAgam
        ;
    };

    imports = [
      ../../../bases/openwrt/router.nix

      ./hardware-configuration.nix
    ];
  };
}
