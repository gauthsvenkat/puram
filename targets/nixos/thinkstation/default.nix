{
  imports = [
    ../../../bases/nixos/k3s-node.nix

    ../../../modules/nixos/services/atticd.nix
    ../../../modules/nixos/services/nfs.nix
    ../../../modules/nixos/services/zfs.nix

    ./disko-config.nix
    ./hardware-configuration.nix
  ];

  services.k3s.role = "agent";
}
