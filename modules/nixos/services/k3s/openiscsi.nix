{ targetCfg, ... }:
let
  inherit (targetCfg) hostname;
in
{
  services.openiscsi = {
    enable = true;
    name = "iqn.2016-04.com.open-iscsi:${hostname}";
  };

  systemd.services.iscsid.serviceConfig = {
    BindPaths = "/run/current-system/sw/bin:/bin";
    PrivateMounts = true;
  };
}
