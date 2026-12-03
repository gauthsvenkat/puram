{
  config,
  ...
}:
let
  cfg_postgresql = config.services.postgresql;
  cfg_traccar = config.services.traccar;
  databaseUser = cfg_traccar.settings.database.user;
  databaseName = databaseUser;
in
{
  services = {
    traccar = {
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
        };
      settings.database = {
        driver = "org.postgresql.Driver";
        user = "traccar";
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
}
