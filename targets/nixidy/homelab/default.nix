{
  imports = [
    ../../../bases/nixidy/main.nix

    ../../../modules/nixidy/cert-manager.nix
    ../../../modules/nixidy/cilium.nix
    ../../../modules/nixidy/cnpg.nix
    ../../../modules/nixidy/gateway-api.nix
    ../../../modules/nixidy/kube-apiserver.nix
    ../../../modules/nixidy/longhorn.nix
    ../../../modules/nixidy/sops.nix
    ../../../modules/nixidy/traefik.nix
  ];
}
