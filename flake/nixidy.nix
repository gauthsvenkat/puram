{
  inputs,

  flakeCfg,

  targetCfgs,

  libAgam,
}:
let
  cluster = "homelab";
  system = "x86_64-linux";
  pkgs = inputs.nixpkgs.legacyPackages.${system};
in
{
  nixidyEnvs.${system} = inputs.nixidy.lib.mkEnvs {
    inherit pkgs;
    extraSpecialArgs = {
      inherit
        inputs

        flakeCfg

        targetCfgs

        libAgam
        ;
      targetCfg = targetCfgs.nixidy.${cluster};
    };
    envs.${cluster}.modules = [ ../targets/nixidy/${cluster} ];
  };

  devShells.${system}.nixidy = pkgs.mkShell {
    packages = [
      inputs.nixidy.packages.${system}.default
      pkgs.k9s
      pkgs.kubectl
    ];
  };
}
