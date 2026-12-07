{
  targetCfg,
  pkgs,
  ...
}:
let
  inherit (targetCfg) username;
in
{
  imports = [
    ../../../bases/nixos/niri.nix
    ../../../bases/nixos/personal.nix

    ../../../modules/nixos/gaming.nix

    ../../../modules/nixos/hardware/nvidia.nix

    ../../../modules/nixos/services/ratbagd.nix
    ../../../modules/nixos/services/tailscale.nix

    ./hardware-configuration.nix
    ./monitors.nix
  ];

  # Load nvidia early in initrd to prevent race with `simpledrm`. Without this,
  # SDDM sometimes starts before `nvidia-drm` is ready, resulting in 720p fallback.
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_drm"
    "nvidia_modeset"
    "nvidia_uvm"
  ];

  home-manager.users.${username}.home.packages = [ pkgs.discord ];

  services = {
    displayManager = {
      defaultSession = "niri";
      autoLogin = {
        enable = true;
        user = username;
      };
    };
  };
}
