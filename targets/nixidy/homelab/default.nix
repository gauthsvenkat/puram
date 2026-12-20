{
  imports = [
    ../../../modules/nixidy/cert-manager.nix
    ../../../modules/nixidy/cilium.nix
    ../../../modules/nixidy/gateway-api.nix
    ../../../modules/nixidy/kube-apiserver.nix
    ../../../modules/nixidy/sops.nix
    ../../../modules/nixidy/traefik.nix
  ];

  nixidy.target = {
    repository = "https://not/used.git";
    branch = "main";
  };
}
