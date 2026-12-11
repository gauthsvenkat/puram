{
  flakeCfg,

  targetCfgs,

  config,
  lib,
  libAgam,
  pkgs,
  ...
}:
let
  inherit (flakeCfg) domains servers;
  inherit (targetCfgs.nixos.${servers.cache}) ports;
  unit = "attic-watch-store";
  endpoint = "http://${servers.cache}.${domains.headnet}:${toString ports.atticd}/";
in
{
  sops.secrets = libAgam.mkSopsSecrets {
    file = ../../../secrets/attic.yaml;
    keys = [ "attic_push_token" ];
    options.restartUnits = [ "${unit}.service" ];
  };

  nix.settings = {
    substituters = [ "${endpoint}default" ];
    trusted-public-keys = [ "default:PjARruVjjCReuD6GP4udBEgNiTaHnvXNSunD8aVAfs8=" ];
  };

  systemd.services.${unit} =
    let
      inherit (config.sops) secrets;
      credentialName = "attic-push-token";
      serverName = "cache";
    in
    {
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      environment.XDG_CONFIG_HOME = pkgs.linkFarm "attic-config" {
        "attic/config.toml" = (pkgs.formats.toml { }).generate "config.toml" {
          default-server = serverName;
          servers.${serverName} = {
            inherit endpoint;
            token-file = "/run/credentials/${unit}.service/${credentialName}";
          };
        };
      };
      serviceConfig = {
        DynamicUser = true;
        ExecStart = "${lib.getExe pkgs.attic-client} watch-store default";
        LoadCredential = [ "${credentialName}:${secrets."attic/attic_push_token".path}" ];
        Restart = "on-failure";
      };
    };
}
