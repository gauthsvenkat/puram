{
  imports = [
    ../../../bases/nixos/k3s-node.nix

    ../../../modules/nixos/hardware/cpu-power-cap.nix
    ../../../modules/nixos/services/k3s/server.nix

    ./disko-config.nix
    ./hardware-configuration.nix
  ];

  services.k3s.clusterInit = true;
}
