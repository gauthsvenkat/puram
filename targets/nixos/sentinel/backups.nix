{
  flakeCfg,

  config,
  lib,
  libAgam,
  ...
}:
let
  inherit (flakeCfg.backups) buckets endpoint region;
  inherit (config) sops;
  cfg_headscale = config.services.headscale;
  cfg_litestream = config.services.litestream;
  cfg_pocket_id = config.services.pocket-id;
  headscaleDb = cfg_headscale.settings.database.sqlite.path;
  pocketIdDb = cfg_pocket_id.settings.DB_CONNECTION_STRING;
in
{
  sops = {
    secrets =
      let
        keys = [
          "scaleway_access_key"
          "scaleway_secret_key"
        ];
      in
      libAgam.mkSopsSecrets {
        file = ../../../secrets/headscale.yaml;
        inherit keys;
      }
      // libAgam.mkSopsSecrets {
        file = ../../../secrets/pocket-id.yaml;
        inherit keys;
      };

    templates = {
      "litestream_headscale_env" = {
        content = ''
          HEADSCALE_ACCESS_KEY=${sops.placeholder."headscale/scaleway_access_key"}
          HEADSCALE_SECRET_KEY=${sops.placeholder."headscale/scaleway_secret_key"}
        '';
        restartUnits = [ "litestream.service" ];
      };
      "litestream_pocket_id_env" = {
        content = ''
          POCKET_ID_ACCESS_KEY=${sops.placeholder."pocket-id/scaleway_access_key"}
          POCKET_ID_SECRET_KEY=${sops.placeholder."pocket-id/scaleway_secret_key"}
        '';
        restartUnits = [ "litestream.service" ];
      };
    };
  };

  services.litestream.settings.dbs =
    let
      mkDb = path: bucket: envPrefix: {
        inherit path;
        replica = {
          type = "s3";
          inherit bucket endpoint region;
          storage-class = "ONEZONE_IA";
          # Enable automatic recovery from replication errors.
          # See https://litestream.io/reference/config/#auto-recover.
          auto-recover = true;
          access-key-id = "\${${envPrefix}_ACCESS_KEY}";
          secret-access-key = "\${${envPrefix}_SECRET_KEY}";
        };
      };
    in
    [
      (mkDb headscaleDb buckets.headscale "HEADSCALE")
      (mkDb pocketIdDb buckets.pocket-id "POCKET_ID")
    ];

  systemd.services =
    let
      restore = path: ''
        set -a; source "$CREDENTIALS_DIRECTORY/litestream_env"; set +a
        ${lib.escapeShellArgs [
          (lib.getExe cfg_litestream.package)
          "restore"
          "-if-db-not-exists"
          "-if-replica-exists"
          path
        ]}
      '';
    in
    {
      headscale = {
        serviceConfig.LoadCredential = [
          "litestream_env:${sops.templates."litestream_headscale_env".path}"
        ];
        preStart = restore headscaleDb;
      };
      pocket-id = {
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        serviceConfig.LoadCredential = [
          "litestream_env:${sops.templates."litestream_pocket_id_env".path}"
        ];
        preStart = restore pocketIdDb;
      };
      litestream = {
        after = [
          "headscale.service"
          "pocket-id.service"
        ];
        serviceConfig = {
          ReadWritePaths = [
            (dirOf headscaleDb)
            cfg_pocket_id.dataDir
          ];
          EnvironmentFile = [
            sops.templates."litestream_headscale_env".path
            sops.templates."litestream_pocket_id_env".path
          ];
        };
      };
    };
}
