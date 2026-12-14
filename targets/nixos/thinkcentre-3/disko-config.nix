{
  inputs,

  nixosCfg,
  targetCfg,

  libAgam,
  ...
}:
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko = {
    devices = libAgam.mkK3sNodeDisk {
      inherit (targetCfg) hostname;
      device = "/dev/disk/by-id/ata-Micron_MTFDDAK256TDL_195025906F79";
      lvSizes = {
        "cnpg" = "60G";
        "longhorn" = "50G";
        "rancher" = "30G";
        "root" = "50G";
      };
      inherit (nixosCfg.k3s) paths;
    };

    tests.bootCommands = libAgam.luksTestBootCommands;
  };
}
