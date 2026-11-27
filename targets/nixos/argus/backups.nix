{
  flakeCfg,

  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (flakeCfg.backups) buckets endpoint region;
  inherit (config) sops;
  cfg_postgresql = config.services.postgresql;
  postgresqlServiceConfig = config.systemd.services.postgresql.serviceConfig;
  stanza = "default";
in
{
  sops = {
    secrets =
      let
        sopsFile = ../../../secrets/traccar.yaml;
      in
      {
        "traccar/pgbackrest_cipher_pass" = {
          inherit sopsFile;
          key = "pgbackrest_cipher_pass";
        };
        "traccar/scaleway_access_key" = {
          inherit sopsFile;
          key = "scaleway_access_key";
        };
        "traccar/scaleway_secret_key" = {
          inherit sopsFile;
          key = "scaleway_secret_key";
        };
      };

    templates."pgbackrest_conf" = {
      content = ''
        [global]
        repo1-cipher-pass=${sops.placeholder."traccar/pgbackrest_cipher_pass"}
        repo1-s3-key=${sops.placeholder."traccar/scaleway_access_key"}
        repo1-s3-key-secret=${sops.placeholder."traccar/scaleway_secret_key"}
      '';
      # Two users read this file. `pgbackrest` runs the module's backup job, which only reads the
      # database. `postgres` runs the log archiving and the restore below, which writes the
      # database's files. The module puts `postgres` in the `pgbackrest` group.
      owner = "pgbackrest";
      group = "pgbackrest";
      mode = "0440";
    };
  };

  # HACK: The secrets go in an extra config file, because the module can't take them.
  # See the TODO in https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/services/backup/pgbackrest.nix
  environment.etc."pgbackrest/conf.d/secrets.conf".source = sops.templates."pgbackrest_conf".path;

  services = {
    pgbackrest = {
      enable = true;
      repos."scaleway" = {
        type = "s3";
        bundle = true;
        cipher-type = "aes-256-cbc";
        path = "/postgresql";
        retention-full = 7;
        s3-bucket = buckets.traccar;
        s3-endpoint = lib.removePrefix "https://" endpoint;
        s3-region = region;
      };
      settings.compress-type = "zst";
      stanzas.${stanza}.jobs."daily" = {
        schedule = "daily";
        type = "full";
      };
    };

    postgresql.settings.archive_timeout = 300;
  };

  systemd.services."pgbackrest-restore" = {
    serviceConfig = {
      inherit (postgresqlServiceConfig) StateDirectory StateDirectoryMode;
      Type = "oneshot";
      User = "postgres";
    };
    after = [ "network-online.target" ];
    before = [ "postgresql.service" ];
    requiredBy = [ "postgresql.service" ];
    wants = [ "network-online.target" ];
    unitConfig.ConditionPathExists = "!${cfg_postgresql.dataDir}/PG_VERSION";
    path = [
      pkgs.jq
      pkgs.pgbackrest
    ];
    # Restore the latest backup. Status code 1 means that the bucket never had a backup of this
    # database, so there is nothing to restore and Postgres makes a new one.
    script = ''
      status=$(pgbackrest --stanza=${stanza} --output=json info | jq '.[0].status.code')
      if [[ $status != 1 ]]; then
        pgbackrest --stanza=${stanza} restore
      fi
    '';
  };
}
