{
  inputs,

  flakeCfg,

  targetCfgs,

  libAgam,
}:
let
  pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
  inherit (pkgs) lib;

  mkTerranix =
    name:
    let
      targetCfg = targetCfgs.terranix.${name};
    in
    inputs.terranix.lib.terranixConfiguration {
      inherit pkgs;
      extraArgs = {
        inherit
          flakeCfg
          targetCfg

          targetCfgs

          libAgam
          ;
      };
      modules = [ ../targets/terranix/${name} ];
    };

  infraConfig = mkTerranix "infra";

  # map :: (provider -> providerName::String) -> [ provider ] -> [ providerName::String ]
  #   where provider = { source :: String; version :: String }
  # :: [ providerName::String ], nixpkgs attribute name of each required provider, "owner_name"
  providerNames = map (provider: lib.replaceStrings [ "/" ] [ "_" ] provider.source) (
    lib.attrValues infraConfig.config.terraform.required_providers
  );
  localProviders = {
    gauthsvenkat_traccar = pkgs.terraform-providers.mkProvider {
      owner = "gauthsvenkat";
      repo = "terraform-provider-traccar";
      rev = "v0.1.0";
      hash = "sha256-gop9czr85HkPXR4ZgPdnsA1ZKIywHMHQhddlqXi35qc=";
      vendorHash = "sha256-L0ieONDk2yLJ4S48Uk3xPPaEfz1JkUgbmhueRIjGs8c=";
      homepage = "https://github.com/gauthsvenkat/terraform-provider-traccar";
      provider-source-address = "registry.terraform.io/gauthsvenkat/traccar";
      spdx = "MPL-2.0";
    };
    kristofferahl_healthchecksio = pkgs.terraform-providers.mkProvider {
      owner = "kristofferahl";
      repo = "terraform-provider-healthchecksio";
      rev = "v2.3.0";
      hash = "sha256-mR4mJiXF3YFY0DG9M9EjuR+V1cNTfvbY1gPL5A+V9T0=";
      vendorHash = "sha256-NauILuu4noOVZIBRfueFBx5Mx2sl7GGzyhL7254MndY=";
      homepage = "https://registry.terraform.io/providers/kristofferahl/healthchecksio";
      spdx = "Apache-2.0";
    };
  };
  tofu = pkgs.opentofu.withPlugins (
    providers: lib.attrVals providerNames (providers // localProviders)
  );
in
{
  packages."x86_64-linux".infra-config = infraConfig;

  devShells."x86_64-linux".terranix = pkgs.mkShell {
    packages = [
      pkgs.openssl
      pkgs.sops
      tofu
    ];
  };
}
