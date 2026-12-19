{
  imports = [
    ../../../modules/nixidy/cilium.nix
    ../../../modules/nixidy/kube-apiserver.nix
  ];

  nixidy.target = {
    repository = "https://not/used.git";
    branch = "main";
  };
}
