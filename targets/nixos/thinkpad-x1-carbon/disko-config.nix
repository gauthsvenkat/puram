{
  inputs,
  targetCfg,

  libAgam,
  ...
}:
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko = {
    devices.disk."main" = libAgam.mkSimpleBootDisk {
      device = "/dev/nvme0n1";
      espSize = "1G";
      content = libAgam.mkLuks {
        inherit (targetCfg) hostname;
        content = {
          type = "filesystem";
          format = "ext4";
          mountpoint = "/";
        };
      };
    };

    tests.bootCommands = libAgam.luksTestBootCommands;
  };
}
