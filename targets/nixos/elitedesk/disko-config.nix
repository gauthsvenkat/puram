{ inputs, libAgam, ... }:
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko.devices.disk."main" = libAgam.mkSimpleBootDisk {
    device = "/dev/sda";
    espSize = "500M";
    content = {
      type = "filesystem";
      format = "ext4";
      mountpoint = "/";
    };
  };
}
