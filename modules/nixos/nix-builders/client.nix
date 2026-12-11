{
  flakeCfg,
  targetCfg,

  targetCfgs,

  lib,
  libAgam,
  ...
}:
let
  inherit (flakeCfg) domains;
  inherit (targetCfg) homeDirectory;
  builderCfgs = libAgam.targetCfgsWith "builder" targetCfgs.nixos;
in
{
  nix = {
    # mapAttrsToList :: (hostname::String -> targetCfg -> buildMachine) -> { hostname::String -> targetCfg } -> [ buildMachine ]
    buildMachines = lib.mapAttrsToList (hostName: builderCfg: {
      hostName = "${hostName}.${domains.headnet}";
      systems = [
        builderCfg.system
        "aarch64-linux"
      ];
      inherit (builderCfg.builder) maxJobs speedFactor;
      protocol = "ssh-ng";
      sshUser = "nix-ssh";
      sshKey = "${homeDirectory}/.ssh/id_ed25519";
      supportedFeatures = [
        "benchmark"
        "big-parallel"
        "kvm"
        "nixos-test"
      ];
    }) builderCfgs;
    distributedBuilds = true;
    settings.builders-use-substitutes = true;
  };
}
