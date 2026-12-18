{
  packages = [ "tailscale" ];

  uci.settings = {
    firewall = {
      zone = [
        {
          name = "tailscale";
          device = [ "tailscale0" ];
          input = "REJECT";
          output = "ACCEPT";
          forward = "REJECT";
        }
      ];

      forwarding = [
        {
          src = "tailscale";
          dest = "homelab";
        }
      ];

      rule = [
        {
          name = "Allow-Tailscale-DNS";
          src = "tailscale";
          proto = "tcpudp";
          dest_port = 53;
          target = "ACCEPT";
        }
      ];
    };

    tailscale.settings.settings.fw_mode = "nftables";
  };
}
