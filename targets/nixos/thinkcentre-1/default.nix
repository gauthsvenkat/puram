{
  imports = [
    ../../../bases/nixos/k3s-node.nix

    ../../../modules/nixos/hardware/cpu-power-cap.nix

    ./disko-config.nix
    ./hardware-configuration.nix
  ];
}
