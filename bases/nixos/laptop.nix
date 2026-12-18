{
  imports = [
    ../../modules/nixos/system/lid-switch.nix
    ../../modules/nixos/system/wifi.nix

    ../../modules/nixos/services/kanata.nix
    ../../modules/nixos/services/tlp.nix

    ./workstation.nix
  ];

  services.tailscale = {
    enable = true;
    extraSetFlags = [ "--accept-routes" ];
  };
}
