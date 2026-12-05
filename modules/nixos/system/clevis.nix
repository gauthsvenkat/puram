{
  flakeCfg,
  targetCfg,
  ...
}:
let
  inherit (flakeCfg) workstationKeys;
  inherit (targetCfg) hostname;
in
{
  boot.initrd = {
    clevis.enable = true;

    network = {
      enable = true;
      flushBeforeStage2 = true;
      ssh = {
        enable = true;
        authorizedKeys = workstationKeys;
        port = 2222;
      };
    };

    systemd = {
      # DHCP on every wired interface; NetworkManager hosts get none in initrd otherwise.
      network.networks."10-ethernet" = {
        matchConfig.Type = "ether";
        networkConfig.DHCP = "yes";
      };

      # `clevis.useTang` would do this for us, but it also orders every ZFS pool import
      # after `network-online.target`. That loops with systemd's default of starting
      # NetworkManager after the filesystems are done.
      # https://github.com/NixOS/nixpkgs/blob/2786a2a/nixos/modules/tasks/filesystems/zfs.nix#L161-L166
      services."cryptsetup-clevis-decrypted-${hostname}" = {
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
      };
    };
  };
}
