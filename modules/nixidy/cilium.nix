{
  inputs,

  flakeCfg,

  lib,
  pkgs,
  ...
}:
let
  inherit (flakeCfg) vip;
  inherit (flakeCfg.k3s) cidrs ports;
in
{
  applications.cilium =
    let
      version = "1.20.6";
    in
    {
      namespace = "kube-system";

      helm.releases.cilium = {
        chart = lib.helm.downloadHelmChart {
          repo = "https://helm.cilium.io";
          chart = "cilium";
          inherit version;
          chartHash = "sha256-ZWLY1U7HEFKuehY6Gv8pfehaN0ZPhBX8Rqe+kCwfxKo=";
        };
        values = {
          envoy.enabled = false;
          hubble.enabled = false;
          ipam.operator.clusterPoolIPv4PodCIDRList = [ cidrs.pods ];
          k8sServiceHost = "127.0.0.1";
          k8sServicePort = ports.apiLocal;
          kubeProxyReplacement = true;
          l2announcements.enabled = true;
          l7Proxy = false;
          operator.rollOutPods = true;
          rollOutCiliumPods = true;
        };
      };

      yamls = map lib.toJSON (
        [
          {
            apiVersion = "cilium.io/v2";
            kind = "CiliumLoadBalancerIPPool";
            metadata.name = "vips";
            spec.blocks = [
              {
                start = vip.range.from;
                stop = vip.range.to;
              }
            ];
          }
          {
            apiVersion = "cilium.io/v2alpha1";
            kind = "CiliumL2AnnouncementPolicy";
            metadata.name = "vips";
            spec.loadBalancerIPs = true;
          }
        ]
        ++ inputs.nixidy.packages.${pkgs.stdenv.hostPlatform.system}.generators.crdObjects {
          src = pkgs.fetchFromGitHub {
            owner = "cilium";
            repo = "cilium";
            rev = "v${version}";
            sparseCheckout = [ "pkg/k8s/apis/cilium.io/client/crds" ];
            hash = "sha256-GwkHzj5zBUi0JdDUJnLvo1SJ1mxF3n3gJoF2mc8mQcc=";
          };
          crdFiles = [
            "pkg/k8s/apis/cilium.io/client/crds/v2/ciliumloadbalancerippools.yaml"
            "pkg/k8s/apis/cilium.io/client/crds/v2alpha1/ciliuml2announcementpolicies.yaml"
          ];
        }
      );
    };
}
