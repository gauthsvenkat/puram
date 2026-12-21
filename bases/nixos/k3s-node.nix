{ targetCfg, ... }:
let
  inherit (targetCfg) hostname;
in
{
  imports = [
    ../../modules/nixos/nix-builders/server.nix

    ../../modules/nixos/services/attic.nix
    ../../modules/nixos/services/healthcheck.nix
    ../../modules/nixos/services/k3s/main.nix
    ../../modules/nixos/services/k3s/openiscsi.nix
    ../../modules/nixos/system/clevis.nix

    ./server.nix
  ];

  boot = {
    initrd = {
      availableKernelModules = [ "e1000e" ];
      clevis.devices."decrypted-${hostname}".secretFile = "${../../targets/nixos/${hostname}/luks.jwe}";
      network.ssh.hostKeys = [ "/etc/secrets/initrd/ssh_host_ed25519_key" ];
    };
    supportedFilesystems = [ "nfs" ];
  };
}
