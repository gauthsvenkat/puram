{
  flakeCfg,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (flakeCfg.backups) buckets endpoint;
  inherit (inputs.nixidy.packages.${pkgs.stdenv.hostPlatform.system}.generators) fromChartCRDModule;
  charts = {
    cloudnative-pg = lib.helm.downloadHelmChart {
      repo = "https://cloudnative-pg.github.io/charts";
      chart = "cloudnative-pg";
      version = "0.30.0";
      chartHash = "sha256-D9yTQtX2760EGI2pER91AaVtvy6GyUL1O1tF0fjoVsA=";
    };
    plugin-barman-cloud = lib.helm.downloadHelmChart {
      repo = "https://cloudnative-pg.github.io/charts";
      chart = "plugin-barman-cloud";
      version = "0.9.0";
      chartHash = "sha256-GXcy2CI4iRhzVVy3vcv2ktYaXchYJCF2zODMx5/oPKk=";
    };
  };
  clusterName = "postgres";
  plugin = "barman-cloud.cloudnative-pg.io";
  secretName = "scaleway-backup";
in
{
  nixidy.applicationImports = [
    (fromChartCRDModule {
      name = "cloudnative-pg";
      chart = charts.cloudnative-pg;
      kindFilter = [
        "Cluster"
        "ScheduledBackup"
      ];
    })
    (fromChartCRDModule {
      name = "plugin-barman-cloud";
      chart = charts.plugin-barman-cloud;
      kindFilter = [ "ObjectStore" ];
    })
  ];

  applications = {
    cnpg = {
      namespace = "cnpg-system";
      createNamespace = true;

      helm.releases = {
        cloudnative-pg.chart = charts.cloudnative-pg;
        plugin-barman-cloud.chart = charts.plugin-barman-cloud;
      };
    };

    postgres = {
      namespace = "postgres";
      createNamespace = true;

      resources = {
        secrets.${secretName}.metadata.annotations."sops/file" = "secrets/cnpg.yaml";

        objectStores.${clusterName}.spec = {
          configuration = {
            data.compression = "zstd";
            destinationPath = "s3://${buckets.cnpg}/";
            endpointURL = endpoint;
            s3Credentials = {
              accessKeyId = {
                name = secretName;
                key = "scaleway_access_key";
              };
              secretAccessKey = {
                name = secretName;
                key = "scaleway_secret_key";
              };
              sseCustomerKey = {
                name = secretName;
                key = "sse_customer_key";
              };
            };
            wal.compression = "zstd";
          };
          retentionPolicy = "30d";
        };

        clusters.${clusterName}.spec = {
          affinity.podAntiAffinityType = "required";
          imageName = "ghcr.io/cloudnative-pg/postgresql:18.7-202612210809-minimal-trixie";
          instances = 2;
          plugins = [
            {
              name = plugin;
              isWALArchiver = true;
              parameters.barmanObjectName = clusterName;
            }
          ];
          storage.size = "50Gi";
        };

        scheduledBackups."daily".spec = {
          backupOwnerReference = "self";
          cluster.name = clusterName;
          method = "plugin";
          pluginConfiguration.name = plugin;
          schedule = "0 0 3 * * *";
        };
      };
    };
  };
}
