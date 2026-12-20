{
  inputs,

  lib,
  pkgs,
  ...
}:
let
  chart = lib.helm.downloadHelmChart {
    repo = "oci://quay.io/jetstack/charts";
    chart = "cert-manager";
    version = "v1.22.0";
    chartHash = "sha256-wYVQXFLx1hxiNo70Q5FojZ4TEjRYM54swDegXXjJ0f0=";
  };
  values = {
    crds.enabled = true;
    startupapicheck.enabled = false;
  };
  secretName = "cloudflare-token";
in
{
  nixidy.applicationImports = [
    (inputs.nixidy.packages.${pkgs.stdenv.hostPlatform.system}.generators.fromChartCRDModule {
      name = "cert-manager";
      kindFilter = [
        "Certificate"
        "ClusterIssuer"
      ];
      inherit chart values;
    })
  ];

  applications.cert-manager = {
    namespace = "cert-manager";
    createNamespace = true;

    helm.releases.cert-manager = { inherit chart values; };

    resources = {
      secrets.${secretName}.metadata.annotations."sops/file" = "secrets/cert-manager.yaml";

      clusterIssuers.letsencrypt.spec.acme = {
        server = "https://acme-v02.api.letsencrypt.org/directory";
        privateKeySecretRef.name = "letsencrypt-account-key";
        solvers = [
          {
            dns01.cloudflare.apiTokenSecretRef = {
              name = secretName;
              key = "cloudflare_dns_token";
            };
          }
        ];
      };
    };
  };
}
