{ nixosCfg, ... }:
let
  inherit (nixosCfg.k3s) cidrs paths ports;
in
{
  networking.firewall = {
    allowedTCPPortRanges = [ ports.etcd ];
    allowedTCPPorts = [ ports.api ];
  };

  services.k3s = {
    role = "server";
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
    ];
  };
}
