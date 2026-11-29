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
  cfg_postgresql = config.services.postgresql;
  cfg_traccar = config.services.traccar;
  databaseUser = cfg_traccar.settings.database.user;
  databaseName = databaseUser;
in
{
  sops = {
    secrets = {
      "traccar/gps_tls_crt" = {
        sopsFile = ../../../secrets/traccar.yaml;
        key = "gps_tls_crt";
        restartUnits = [ "ghostunnel-server-traccar-teltonika.service" ];
      };
      "traccar/gps_tls_key" = {
        sopsFile = ../../../secrets/traccar.yaml;
        key = "gps_tls_key";
        restartUnits = [ "ghostunnel-server-traccar-teltonika.service" ];
      };
      "traccar/pocket_id_traccar_client_secret" = {
        sopsFile = ../../../secrets/traccar.yaml;
        key = "pocket_id_traccar_client_secret";
      };
      "traccar/tracker_tls_crt" = {
        sopsFile = ../../../secrets/traccar.yaml;
        key = "tracker_tls_crt";
        restartUnits = [ "ghostunnel-server-traccar-teltonika.service" ];
      };
    };
    templates."traccar_env" = {
      content = "OPENID_CLIENT_SECRET=${sops.placeholder."traccar/pocket_id_traccar_client_secret"}\n";
      restartUnits = [ "traccar.service" ];
    };
  };

  services = {
    traccar = {
      enable = true;
      environmentFile = sops.templates."traccar_env".path;
      # HACK: The database URL is set as an env var instead of `settings.database.url`,
      # because `settings` values are not XML-escaped properly.
      # see https://github.com/NixOS/nixpkgs/issues/477548.
      environment =
        let
          # Postgres's Java driver can't open a unix socket itself, so it hands the connection to
          # junixsocket, with the socket's path.
          # See https://kohlschutter.github.io/junixsocket/dependency.html#PostgreSQL
          socketFactory = "org.newsclub.net.unix.AFUNIXSocketFactory$FactoryArg";
          socketPath = "/run/postgresql/.s.PGSQL.${toString cfg_postgresql.settings.port}";
        in
        {
          CONFIG_USE_ENVIRONMENT_VARIABLES = "true";
          DATABASE_URL = "jdbc:postgresql://localhost/${databaseName}?socketFactory=${socketFactory}&socketFactoryArg=${socketPath}";
          TZ = "UTC";
        };
      settings = {
        coordinates = {
          # HACK: The tracker sends 0, 0 while it has no position, e.g. after a restart. Traccar can
          # only drop such a record (`filter.zero`), AND its alarm with it. So instead, a position
          # further than `maxError` from the last one gets the last one's coordinates.
          filter = "true";
          maxError = "1000000"; # metres
        };
        database = {
          driver = "org.postgresql.Driver";
          user = "traccar";
        };
        openid = {
          inherit (pocketId) adminGroup;
          clientId = "traccar";
          force = "true";
          issuerUrl = "https://${fqdns.pocket-id}";
        };
        protocols.enable = "teltonika";
        teltonika = {
          address = "127.0.0.1";
          port = toString ports.traccar-teltonika;
        };
        web = {
          address = "127.0.0.1";
          port = toString ports.traccar;
          url = "https://${fqdns.traccar}";
        };
      };
    };

    ghostunnel = {
      enable = true;
      servers."traccar-teltonika" = {
        listen = "0.0.0.0:${toString ports.traccar-teltonika-tls}";
        target = "127.0.0.1:${toString ports.traccar-teltonika}";
        cert = sops.secrets."traccar/gps_tls_crt".path;
        key = sops.secrets."traccar/gps_tls_key".path;
        cacert = sops.secrets."traccar/tracker_tls_crt".path;
        allowCN = [ "ftc880" ];
      };
    };

    postgresql = {
      enable = true;
      ensureDatabases = [ databaseName ];
      ensureUsers = [
        {
          name = databaseUser;
          ensureDBOwnership = true;
        }
      ];
    };
  };

  systemd.services.traccar = {
    after = [ "postgresql.target" ];
    requires = [ "postgresql.target" ];
  };

  networking.firewall.allowedTCPPorts = [ ports.traccar-teltonika-tls ];
}
