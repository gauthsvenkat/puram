{ flakeCfg, lib, ... }:
let
  inherit (flakeCfg) domains vip;
  certSecret = "wildcard-tls";
in
{
  applications.traefik = {
    namespace = "traefik";
    createNamespace = true;

    helm.releases.traefik = {
      chart = lib.helm.downloadHelmChart {
        repo = "https://traefik.github.io/charts";
        chart = "traefik";
        version = "43.3.1";
        chartHash = "sha256-If5Ouy2KBUUiuzyMg7959pSSVVBNu//A7G/hP01IOlw=";
      };
      includeCRDs = false;
      values = {
        deployment.kind = "DaemonSet";
        gateway.listeners.websecure = {
          port = 8443;
          protocol = "HTTPS";
          hostname = "*.${domains.apex}";
          namespacePolicy.from = "All";
          certificateRefs = [ { name = certSecret; } ];
        };
        ingressClass.enabled = false;
        ports.web.http.redirections.entryPoint = {
          to = "websecure";
          scheme = "https";
          permanent = true;
        };
        providers = {
          kubernetesCRD.enabled = false;
          kubernetesGateway.enabled = true;
          kubernetesIngress.enabled = false;
        };
        service.annotations."lbipam.cilium.io/ips" = vip.traefik;
      };
    };

    resources.certificates.wildcard.spec = {
      secretName = certSecret;
      dnsNames = [ "*.${domains.apex}" ];
      issuerRef = {
        kind = "ClusterIssuer";
        name = "letsencrypt";
      };
    };
  };
}
