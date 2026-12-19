{ flakeCfg, ... }:
let
  inherit (flakeCfg) fqdns vip;
  inherit (flakeCfg.k3s) cidrs paths ports;
in
{
  networking.firewall = {
    allowedTCPPortRanges = [ ports.etcd ];
    allowedTCPPorts = [ ports.api ];
  };

  services.k3s = {
    disable = [
      "servicelb"
      "traefik"
    ];
    extraFlags = [
      "--cluster-cidr=${cidrs.pods}"
      "--default-local-storage-path=${paths.cnpg}"
      "--disable-kube-proxy"
      "--disable-network-policy"
      "--flannel-backend=none"
      "--service-cidr=${cidrs.services}"
      "--tls-san=${fqdns.k3s}"
      "--tls-san=${vip.k3sApi}"
    ];
  };
}
