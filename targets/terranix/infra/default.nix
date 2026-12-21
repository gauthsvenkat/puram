{
  imports = [
    ../../../bases/terranix/main.nix

    ../../../modules/terranix/cloudflare.nix
    ../../../modules/terranix/healthchecks.nix
    ../../../modules/terranix/oci.nix
    ../../../modules/terranix/pocket-id.nix
    ../../../modules/terranix/scaleway.nix
    ../../../modules/terranix/traccar.nix
  ];
}
