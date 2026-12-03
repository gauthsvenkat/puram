{
  targetCfg,

  lib,
  libAgam,
  ...
}:
let
  inherit (targetCfg) guest;
in
{
  uci.settings = lib.mkMerge [
    (libAgam.mkUciSegment {
      name = "guest";
      inherit (guest) ip;
      leasetime = "1h";
    })
    {
      firewall = {
        forwarding = [
          {
            src = "guest";
            dest = "wan";
          }
        ];

        # Guests may only ask the router for an address and for names.
        rule = [
          {
            name = "Allow-Guest-DHCP";
            src = "guest";
            proto = "udp";
            dest_port = 67;
            target = "ACCEPT";
          }
          {
            name = "Allow-Guest-DNS";
            src = "guest";
            proto = "tcpudp";
            dest_port = 53;
            target = "ACCEPT";
          }
        ];
      };

      wireless.wifi-iface."guest_radio1" = {
        disabled = false;
        device = "radio1"; # The 5 GHz radio.
        mode = "ap";
        network = "guest";
        ssid._secret = "wifi/guest_wifi_ssid";
        encryption = "sae-mixed";
        key._secret = "wifi/guest_wifi_psk";
        # Guests cannot see each other.
        isolate = true;
      };
    }
  ];
}
