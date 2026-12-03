{
  imports = [
    ../../../bases/nixos/oci.nix

    ../../../modules/nixos/services/caddy.nix
    ../../../modules/nixos/services/healthcheck.nix
    ../../../modules/nixos/services/tailscale.nix
    ../../../modules/nixos/services/traccar/ghostunnel.nix
    ../../../modules/nixos/services/traccar/main.nix
    ../../../modules/nixos/services/traccar/postgresql.nix

    ./backups.nix
    ./disko-config.nix
    ./hardware-configuration.nix
    ./traccar.nix
  ];
}
