{
  flakeCfg,
  targetCfg,

  config,
  ...
}:
let
  inherit (flakeCfg) fqdns ntfy pocketId;
  inherit (targetCfg) ports;
  inherit (config) sops;
in
{
  sops = {
    secrets = {
      "gatus/pocket_id_gatus_client_secret" = {
        sopsFile = ../../../secrets/gatus.yaml;
        key = "pocket_id_gatus_client_secret";
      };
      "ntfy/ntfy_gatus_access_token" = {
        sopsFile = ../../../secrets/ntfy.yaml;
        key = "ntfy_gatus_access_token";
      };
    };
    templates."gatus_env" = {
      content = ''
        GATUS_OIDC_CLIENT_SECRET=${sops.placeholder."gatus/pocket_id_gatus_client_secret"}
        NTFY_TOKEN=${sops.placeholder."ntfy/ntfy_gatus_access_token"}
      '';
      restartUnits = [ "gatus.service" ];
    };
  };

  services.gatus = {
    enable = true;
    environmentFile = sops.templates."gatus_env".path;
    settings = {
      alerting.ntfy = {
        url = "https://${fqdns.ntfy}";
        inherit (ntfy.publishers.gatus) topic;
        token = "\${NTFY_TOKEN}";
        default-alert.send-on-resolved = true;
      };
      security.oidc = {
        issuer-url = "https://${fqdns.pocket-id}";
        redirect-url = pocketId.clients.gatus.callbackUrl;
        client-id = "gatus";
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
