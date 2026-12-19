{ flakeCfg, ... }:
let
  inherit (flakeCfg) vip;
  inherit (flakeCfg.k3s) ports;
in
{
  applications.kube-apiserver =
    let
      labels.app = "kube-apiserver";
    in
    {
      namespace = "kube-system";

      resources = {
        daemonSets.kube-apiserver.spec = {
          selector.matchLabels = labels;
          template = {
            metadata = { inherit labels; };
            spec = {
              containers.pause.image = "registry.k8s.io/pause:3.10";
              hostNetwork = true;
              nodeSelector."node-role.kubernetes.io/control-plane" = "true";
            };
          };
        };

        services.kube-apiserver = {
          metadata.annotations."lbipam.cilium.io/ips" = vip.k3sApi;
          spec = {
            type = "LoadBalancer";
            externalTrafficPolicy = "Cluster";
            selector = labels;
            ports.https = {
              port = ports.api;
              targetPort = ports.api;
            };
          };
        };
      };
    };
}
