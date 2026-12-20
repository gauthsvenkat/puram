{
  inputs,

  lib,
  pkgs,
  ...
}:
let
  inherit (inputs.nixidy.packages.${pkgs.stdenv.hostPlatform.system}) generators;
  src = pkgs.fetchFromGitHub {
    owner = "kubernetes-sigs";
    repo = "gateway-api";
    rev = "v1.7.0";
    sparseCheckout = [ "config/crd/standard" ];
    hash = "sha256-9XFTXLllUYDImEtAqs5f7D8F3T5tTddV56jVxGDrqBA=";
  };
  crdFiles = map (kind: "config/crd/standard/gateway.networking.k8s.io_${kind}.yaml") [
    "backendtlspolicies"
    "gatewayclasses"
    "gateways"
    "grpcroutes"
    "httproutes"
    "listenersets"
    "referencegrants"
    "tcproutes"
    "tlsroutes"
    "udproutes"
  ];
in
{
  nixidy.applicationImports = [
    (generators.fromCRDModule {
      name = "gateway-api";
      inherit src crdFiles;
      kindFilter = [
        "Gateway"
        "HTTPRoute"
      ];
    })
  ];

  applications.gateway-api.yamls = map lib.toJSON (generators.crdObjects { inherit src crdFiles; });
}
