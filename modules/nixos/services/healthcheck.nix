{
  targetCfg,

  config,
  lib,
  libAgam,
  pkgs,
  ...
}:
let
  inherit (targetCfg) healthcheck hostname;
  inherit (config.sops) secrets;
  pingUrlKey = "${hostname}_healthchecks_ping_url";
in
{
  sops.secrets = libAgam.mkSopsSecrets {
    file = ../../../secrets/healthchecks.yaml;
    keys = [ pingUrlKey ];
  };

  systemd = {
    services."healthcheck" = {
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        LoadCredential = [
          "ping_url:${secrets."healthchecks/${pingUrlKey}".path}"
        ];
      };
      script = ''
        ${lib.getExe pkgs.curl} --fail --silent --show-error --max-time 10 --retry 2 --output /dev/null \
          "$(< "$CREDENTIALS_DIRECTORY/ping_url")"
      '';
    };

    timers."healthcheck" = {
      timerConfig =
        let
          interval = "${toString healthcheck.interval}s";
        in
        {
          AccuracySec = "1s";
          OnBootSec = interval;
          OnUnitActiveSec = interval;
        };
      wantedBy = [ "timers.target" ];
    };
  };
}
