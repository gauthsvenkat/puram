{ targetCfg, ... }:
let
  inherit (targetCfg) hostname;
in
{
  imports = [
    ../../../bases/nixos/server.nix

    ../../../modules/nixos/services/healthcheck.nix
    ../../../modules/nixos/services/zfs.nix
    ../../../modules/nixos/system/clevis.nix

    ./disko-config.nix
    ./hardware-configuration.nix
  ];

  boot.initrd = {
    availableKernelModules = [ "e1000e" ];
    clevis.devices."decrypted-${hostname}".secretFile = "${./luks.jwe}";
    network.ssh.hostKeys = [ "/etc/secrets/initrd/ssh_host_ed25519_key" ];
  };
}
