{
  inputs,

  flakeCfg,

  targetCfgs,

  libAgam,
}:
let
  inherit (flakeCfg.k3s) clusterName;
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
      targetCfg = targetCfgs.nixidy.${clusterName};
    };
    envs.${clusterName}.modules = [ ../targets/nixidy/${clusterName} ];
  };

  devShells.${system}.nixidy = pkgs.mkShell {
    packages = [
      inputs.nixidy.packages.${system}.default
      pkgs.k9s
      pkgs.kubectl
    ];
  };
}
