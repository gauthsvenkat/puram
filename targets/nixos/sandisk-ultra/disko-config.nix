{
  inputs,
  targetCfg,

  libAgam,
  ...
}:
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko = {
    devices = {
      disk."main" = libAgam.mkSimpleBootDisk {
        device = "/dev/sda";
        espSize = "512M";
        partitionName = "nix";
        content = libAgam.mkLuks {
          inherit (targetCfg) hostname;
          content = {
            type = "filesystem";
            format = "f2fs";
            mountpoint = "/nix";
          };
        };
      };

      # from disko's tmpfs root example
      # https://github.com/nix-community/disko/blob/725ea35/example/hybrid-tmpfs-on-root.nix#L35-L41
      nodev."/" = {
        fsType = "tmpfs";
        mountOptions = [ "mode=755" ];
      };
    };

    tests.bootCommands = libAgam.luksTestBootCommands;
  };
}
