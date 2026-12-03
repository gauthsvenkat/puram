{
  flakeCfg,
  targetCfg,

  libAgam,
  ...
}:
let
  inherit (flakeCfg) fqdns;
  inherit (targetCfg) headnetPrefixes ports;
in
{
  # headscale won't start while it can't reach its OIDC provider.
  systemd.services.headscale = {
    after = [
      "caddy.service"
      "pocket-id.service"
    ];
    wants = [ "pocket-id.service" ];
  };

  services.caddy.virtualHosts = {
    ${fqdns.headscale}.extraConfig = ''
      @headscale {
        # Control
        path /ts2021 /key /machine/ping-response
        # Login
        path /register/* /auth/* /oidc/callback
        # Relay
        path /derp /derp/probe /derp/latency-check /bootstrap-dns
        # Monitoring
        path /health
        # Setup guides
        path /apple /apple/* /windows
        # Static
        path / /favicon.ico /robots.txt
      }
      handle @headscale {
        reverse_proxy 127.0.0.1:${toString ports.headscale}
      }
      respond 404
    '';
    ${fqdns.headplane}.extraConfig = libAgam.mkHeadnetOnly headnetPrefixes ''
      redir / /admin/
      reverse_proxy 127.0.0.1:${toString ports.headplane}
    '';
  };
}
