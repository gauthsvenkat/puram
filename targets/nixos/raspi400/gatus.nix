{
  flakeCfg,
  targetCfg,

  targetCfgs,
  ...
}:
let
  inherit (flakeCfg) fqdns servers;
  inherit (targetCfg) ports;
  inherit (targetCfgs.nixos.${servers.control}) headnetPrefixes;
  dnsServerIp = targetCfgs.nixos.${servers.dns}.addresses.headnet;
in
{
  services = {
    caddy.virtualHosts.${fqdns.gatus}.extraConfig = ''
      @headnet remote_ip ${headnetPrefixes.v4} ${headnetPrefixes.v6}
      handle @headnet {
        reverse_proxy 127.0.0.1:${toString ports.gatus}
      }
      respond 404
    '';

    gatus.settings.endpoints =
      let
        mkHttps = name: url: {
          inherit name url;
          group = "sentinel";
          alerts = [ { type = "ntfy"; } ];
          conditions = [
            "[STATUS] < 300"
            "[CERTIFICATE_EXPIRATION] > 240h"
          ];
        };
      in
      [
        (mkHttps "headscale" "https://${fqdns.headscale}/health")
        (mkHttps "ntfy" "https://${fqdns.ntfy}/v1/health")
        (mkHttps "pocket-id" "https://${fqdns.pocket-id}/healthz")
        # `dns=` is a base64url DNS query for `www.example.com` A: https://www.rfc-editor.org/rfc/rfc8484#section-4.1
        (mkHttps "doh" "https://${fqdns.dns}/dns-query?dns=AAABAAABAAAAAAAAA3d3dwdleGFtcGxlA2NvbQAAAQAB")
        {
          name = "adguard";
          group = "sentinel";
          alerts = [ { type = "ntfy"; } ];
          url = dnsServerIp;
          dns = {
            query-name = "example.com";
            query-type = "A";
          };
          conditions = [ "[DNS_RCODE] == NOERROR" ];
        }
      ];
  };
}
