{
  targetCfg,

  lib,
  libAgam,
  ...
}:
let
  inherit (targetCfg) ports wunlock;
in
{
  uci.settings = lib.mkMerge [
    (libAgam.mkUciSegment {
      name = "wunlock";
      inherit (wunlock) ip;
      leasetime = "5m";
      output = "REJECT";
    })
    {
      firewall.rule = [
        {
          name = "Allow-Wunlock-DHCP";
          src = "wunlock";
          proto = "udp";
          dest_port = 67;
          target = "ACCEPT";
        }
        {
          name = "Allow-Wunlock-DHCP-Reply";
          dest = "wunlock";
          proto = "udp";
          dest_port = 68;
          target = "ACCEPT";
        }
        {
          name = "Allow-Wunlock-Tang";
          src = "wunlock";
          proto = "tcp";
          dest_port = ports.tang;
          target = "ACCEPT";
        }
      ];

      wireless.wifi-iface."wunlock_radio1" = {
        disabled = false;
        device = "radio1"; # The 5 GHz radio.
        mode = "ap";
        network = "wunlock";
        inherit (wunlock) ssid;
        encryption = "psk2";
        key = wunlock.psk;
        hidden = true;
        isolate = true;
      };
    }
  ];
}
