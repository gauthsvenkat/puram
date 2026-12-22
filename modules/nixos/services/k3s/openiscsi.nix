{ targetCfg, ... }:
let
  inherit (targetCfg) hostname;
in
{
  services.openiscsi = {
    enable = true;
    name = "iqn.2016-04.com.open-iscsi:${hostname}";
  };

  # HACK: Longhorn runs `iscsiadm` inside iscsid's view of the files, but only looks in standard
  # paths like /bin, which NixOS leaves empty. https://github.com/longhorn/longhorn/issues/2166
  systemd.services.iscsid.serviceConfig = {
    BindPaths = "/run/current-system/sw/bin:/bin";
    PrivateMounts = true;
  };
}
