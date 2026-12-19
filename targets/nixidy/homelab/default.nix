{
  imports = [ ../../../modules/nixidy/cilium.nix ];

  nixidy.target = {
    repository = "https://not/used.git";
    branch = "main";
  };
}
