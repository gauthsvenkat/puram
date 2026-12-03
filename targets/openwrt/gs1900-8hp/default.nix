{
  flakeCfg,
  openwrtCfg,
  targetCfg,

  libAgam,
  ...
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

        libAgam
        ;
    };

    imports = [
      ../../../bases/openwrt/switch.nix

      ./hardware-configuration.nix
    ];
  };
}
