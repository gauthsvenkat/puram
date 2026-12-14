{
  inputs,

  flakeCfg,

  targetCfgs,

  libAgam,
}:
let
  inherit (inputs.nixpkgs) lib;

  nixosCfg = {
    k3s.paths = {
      cnpg = "/var/lib/cnpg";
      longhorn = "/var/lib/longhorn";
      rancher = "/var/lib/rancher";
    };
    stateVersion = "26.11";
  };

  mkNixos =
    name:
    let
      targetCfg = targetCfgs.nixos.${name};
    in
    lib.nixosSystem {
      inherit (targetCfg) system;
      specialArgs = {
        inherit
          inputs

          flakeCfg
          nixosCfg
          targetCfg

          targetCfgs

          libAgam
          ;
      };
      modules = [ ../targets/nixos/${name} ];
    };
in
{
  # mapAttrs :: (hostname::String -> targetCfg -> nixosSystem) -> { hostname::String -> targetCfg } -> { hostname::String -> nixosSystem }
  nixosConfigurations = lib.mapAttrs (name: _: mkNixos name) targetCfgs.nixos;
}
