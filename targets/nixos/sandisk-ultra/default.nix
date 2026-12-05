{
  inputs,

  targetCfg,

  lib,
  pkgs,
  ...
}:
let
  inherit (targetCfg) hostname username;
  persistDir = "/nix/persist";
in
{
  imports = [
    inputs.impermanence.nixosModules.impermanence

    ../../../bases/nixos/server.nix

    ../../../modules/nixos/services/kanata.nix
    ../../../modules/nixos/system/clevis.nix
    ../../../modules/nixos/system/wifi.nix

    ./disko-config.nix
  ];

  boot = {
    initrd = {
      # The thinkstation's NIC.
      availableKernelModules = [ "e1000e" ];
      # Interpolated so the JWE lands in the closure; a bare path is copied from the local flake source, absent on a remote target.
      clevis.devices."decrypted-${hostname}".secretFile = "${./luks.jwe}";
      network.ssh.hostKeys = [ "${persistDir}/etc/secrets/initrd/ssh_host_ed25519_key" ];
    };

    loader = {
      efi.canTouchEfiVariables = false;
      systemd-boot.configurationLimit = 2;
    };
  };

  environment = {
    persistence.${persistDir} = {
      directories = [
        "/var/lib/nixos"
        "/var/log"
        {
          directory = "/etc/nixos";
          group = "users";
          user = username;
        }
      ];
      files = [ "/etc/machine-id" ];
      hideMounts = true;
      users.${username}.directories = [ ".ssh" ];
    };

    systemPackages = with pkgs; [
      e2fsprogs
      fio
      gsmartcontrol
      lshw
      memtester
      smartmontools
      stress-ng
      tmux
      usbutils
    ];
  };

  hardware.enableAllHardware = true;

  # nixos-anywhere then installs from this system instead of kexec'ing into its own installer.
  # https://github.com/nix-community/nixos-anywhere/blob/9874b58/src/get-facts.sh#L11
  system.nixos.variant_id = "installer";

  services = {
    kanata.keyboards."laptop".devices = lib.mkForce [ ];

    openssh.hostKeys = [
      {
        path = "${persistDir}/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];

    xserver = {
      enable = true;
      desktopManager.xfce.enable = true;
    };
  };
}
