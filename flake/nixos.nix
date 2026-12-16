{
  inputs,

  flakeCfg,

  targetCfgs,

  libAgam,
}:
let
  inherit (inputs.nixpkgs) lib;

  nixosCfg = {
    k3s = {
      cidrs = {
        pods = "10.42.0.0/16";
        services = "10.43.0.0/16";
      };
      apiHost = "192.168.20.6";
      paths = {
        cnpg = "/var/lib/cnpg";
        longhorn = "/var/lib/longhorn";
        rancher = "/var/lib/rancher";
      };
      ports = {
        api = 6443;
        etcd = {
          from = 2379;
          to = 2380;
        };
        kubelet = 10250;
      };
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
