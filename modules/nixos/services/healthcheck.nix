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
      script =
        let
          curl = "${lib.getExe pkgs.curl} --fail --silent --show-error --max-time 10";
          ping = "${curl} --retry 2 --output /dev/null";
        in
        ''
          ping_url=$(< "$CREDENTIALS_DIRECTORY/ping_url")
          if health=$(${curl} ${healthcheck.guardUrl} 2>&1); then
            ${ping} "$ping_url"
          else
            ${ping} --data-raw "${healthcheck.guardUrl}: $health" "$ping_url/log"
          fi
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
