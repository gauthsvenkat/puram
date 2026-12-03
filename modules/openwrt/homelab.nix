{
  targetCfg,

  lib,
  libAgam,
  ...
}:
let
  inherit (targetCfg) homelab ports;
in
{
  uci.settings = lib.mkMerge [
    (libAgam.mkUciSegment {
      name = "homelab";
      inherit (homelab) ip ports;
      leasetime = "12h";
    })
    {
      firewall = {
        forwarding = [
          {
            src = "lan";
            dest = "homelab";
          }
          {
            src = "homelab";
            dest = "wan";
          }
        ];

        # Servers may only ask the router for an address, for names, and for the tang key that unlocks their disks.
        rule = [
          {
            name = "Allow-Homelab-DHCP";
            src = "homelab";
            proto = "udp";
            dest_port = 67;
            target = "ACCEPT";
          }
          {
            name = "Allow-Homelab-DNS";
            src = "homelab";
            proto = "tcpudp";
            dest_port = 53;
            target = "ACCEPT";
          }
          {
            name = "Allow-Homelab-Tang";
            src = "homelab";
            proto = "tcp";
            dest_port = ports.tang;
            target = "ACCEPT";
          }
        ];
      };
    }
  ];
}
