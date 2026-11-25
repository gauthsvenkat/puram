{ inputs, ... }:
{
  imports = [
    ../../../bases/nixos/server.nix

    ../../../modules/nixos/services/caddy.nix
    ../../../modules/nixos/services/gatus.nix
    ../../../modules/nixos/services/healthcheck.nix
    ../../../modules/nixos/services/tailscale.nix

    ./gatus.nix

    "${inputs.nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
  ];

  boot = {
    loader.systemd-boot.enable = false;
    # The sd-card image turns on ZFS, which warns about `zfs.forceImportRoot`
    # if we don't explicitly turn it off.
    supportedFilesystems.zfs = false;
  };

  # Spare the microsd the write-per-read of atime updates.
  fileSystems."/".options = [ "noatime" ];

  # Don't resolve through headnet DNS, so the checks keep working if the DNS server is down.
  services.tailscale.extraSetFlags = [ "--accept-dns=false" ];
}
