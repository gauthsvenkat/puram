{
  flakeCfg,
  targetCfg,

  config,
  libAgam,
  ...
}:
let
  inherit (flakeCfg) domains;
  inherit (targetCfg) hostname ports;
  inherit (config.sops) placeholder templates;
in
{
  sops = {
    secrets = libAgam.mkSopsSecrets {
      file = ../../../secrets/atticd.yaml;
      keys = [ "atticd_token_rs256_secret_base64" ];
    };

    templates."atticd_env" = {
      content = ''
        ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64=${placeholder."atticd/atticd_token_rs256_secret_base64"}
      '';
      restartUnits = [ "atticd.service" ];
    };
  };

  services.atticd = {
    enable = true;
    environmentFile = templates."atticd_env".path;
    settings = {
      listen = "[::]:${toString ports.atticd}";
      api-endpoint = "http://${hostname}.${domains.headnet}:${toString ports.atticd}/";
      garbage-collection.default-retention-period = "1 month";
    };
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ ports.atticd ];
}
