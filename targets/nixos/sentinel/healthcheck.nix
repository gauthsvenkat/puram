{
  targetCfg,

  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (targetCfg) healthcheck ports;
  inherit (config.sops) secrets;
in
{
  sops.secrets."healthchecks/sentinel_healthchecks_ping_url" = {
    sopsFile = ../../../secrets/healthchecks.yaml;
    key = "sentinel_healthchecks_ping_url";
  };

  systemd = {
    services."healthcheck" = {
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        LoadCredential = [
          "ping_url:${secrets."healthchecks/sentinel_healthchecks_ping_url".path}"
        ];
      };
      script =
        let
          curl = "${lib.getExe pkgs.curl} --fail --silent --show-error --max-time 10";
          ping = "${curl} --retry 2 --output /dev/null";
        in
        ''
          ping_url=$(< "$CREDENTIALS_DIRECTORY/ping_url")
          if health=$(${curl} http://127.0.0.1:${toString ports.ntfy}/v1/health 2>&1); then
            ${ping} "$ping_url"
          else
            ${ping} --data-raw "ntfy: $health" "$ping_url/log"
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
