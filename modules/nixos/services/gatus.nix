{
  flakeCfg,
  targetCfg,

  config,
  ...
}:
let
  inherit (flakeCfg) fqdns pocketId;
  inherit (targetCfg) ports;
  inherit (config) sops;
in
{
  sops = {
    secrets."gatus/pocket_id_gatus_client_secret" = {
      sopsFile = ../../../secrets/gatus.yaml;
      key = "pocket_id_gatus_client_secret";
    };
    templates."gatus_env" = {
      content = "GATUS_OIDC_CLIENT_SECRET=${sops.placeholder."gatus/pocket_id_gatus_client_secret"}\n";
      restartUnits = [ "gatus.service" ];
    };
  };

  services.gatus = {
    enable = true;
    environmentFile = sops.templates."gatus_env".path;
    settings = {
      security.oidc = {
        issuer-url = "https://${fqdns.pocket-id}";
        redirect-url = "https://${fqdns.gatus}/authorization-code/callback";
        client-id = pocketId.clientIds.gatus;
        client-secret = "\${GATUS_OIDC_CLIENT_SECRET}";
        scopes = [ "openid" ];
      };
      storage.type = "memory";
      web = {
        address = "127.0.0.1";
        port = ports.gatus;
      };
    };
  };

  systemd.services.gatus.environment.GATUS_LOG_LEVEL = "WARN";
}
