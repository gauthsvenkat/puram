{
  inputs,

  flakeCfg,
  targetCfg,

  lib,
  libAgam,
  ...
}:
let
  inherit (targetCfg) zpool;
in
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko = {
    devices = lib.mkMerge [
      (libAgam.mkK3sNodeDisk {
        inherit (targetCfg) hostname;
        device = "/dev/disk/by-id/nvme-SAMSUNG_MZVLB512HBJQ-000L7_S4ENNX1R222345";
        lvSizes = {
          "cnpg" = "60G";
          "longhorn" = "50G";
          "rancher" = "30G";
          "root" = "150G";
        };
        inherit (flakeCfg.k3s) paths;
      })
      {
        disk =
          let
            mkHdd = device: {
              inherit device;
              type = "disk";
              content = {
                type = "gpt";
                partitions."zfs" = {
                  size = "100%";
                  content = {
                    type = "zfs";
                    pool = zpool;
                  };
                };
              };
            };
          in
          {
            "hdd-1" = mkHdd "/dev/disk/by-id/ata-WDC_WD80EFZX-68UW8N0_R6GXA4YY";
            "hdd-2" = mkHdd "/dev/disk/by-id/ata-WDC_WD80EFZX-68UW8N0_R6GRJWGY";
          };

        zpool.${zpool} = {
          type = "zpool";
          mode = "mirror";
          options.ashift = "12";
          rootFsOptions = {
            canmount = "off";
            encryption = "aes-256-gcm";
            keyformat = "passphrase";
            keylocation = "file:///tmp/secret.key";
          };
          postCreateHook = "zfs set keylocation=file:///var/lib/zfs/${zpool}.key ${zpool}";
          datasets = {
            "cache" = {
              type = "zfs_fs";
              mountpoint = "/${zpool}/cache";
              options.recordsize = "1M";
            };
            "docs" = {
              type = "zfs_fs";
              mountpoint = "/${zpool}/docs";
            };
            "media" = {
              type = "zfs_fs";
              mountpoint = "/${zpool}/media";
              options.recordsize = "1M";
            };
            "photos" = {
              type = "zfs_fs";
              mountpoint = "/${zpool}/photos";
              options.recordsize = "1M";
            };
            "reserved" = {
              type = "zfs_fs";
              options = {
                mountpoint = "none";
                refreservation = "730G";
              };
            };
          };
        };
      }
    ];

    tests.bootCommands = libAgam.luksTestBootCommands;
  };
}
