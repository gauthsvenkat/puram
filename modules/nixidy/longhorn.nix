{
  flakeCfg,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (flakeCfg.backups) buckets region;
  inherit (flakeCfg.k3s) paths;
  chart = lib.helm.downloadHelmChart {
    repo = "https://charts.longhorn.io";
    chart = "longhorn";
    version = "1.13.1";
    chartHash = "sha256-pqsQ5YNeEhQsPn/PRO64B0eLdh5fwMfs/QoAmyxmUoE=";
  };
  secretName = "scaleway-backup";
  values = {
    defaultBackupStore = {
      backupTarget = "s3://${buckets.longhorn}@${region}/";
      backupTargetCredentialSecret = secretName;
    };
    defaultSettings = {
      defaultDataPath = paths.longhorn;
      storageReservedPercentageForDefaultDisk = 10;
    };
    persistence = {
      defaultClass = false;
      defaultClassReplicaCount = 2;
    };
  };
in
{
  nixidy.applicationImports = [
    (inputs.nixidy.packages.${pkgs.stdenv.hostPlatform.system}.generators.fromChartCRDModule {
      name = "longhorn";
      kindFilter = [ "RecurringJob" ];
      inherit chart values;
    })
  ];

  applications.longhorn = {
    namespace = "longhorn-system";
    createNamespace = true;

    resources = {
      secrets.${secretName}.metadata.annotations."sops/file" = "secrets/longhorn.yaml";

      recurringJobs."daily-backup".spec = {
        cron = "0 3 * * *";
        groups = [ "default" ];
        retain = 7;
        task = "backup";
      };
    };

    helm.releases.longhorn = { inherit chart values; };
  };
}
