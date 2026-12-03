{
  flakeCfg,
  targetCfg,

  targetCfgs,

  libAgam,
  ...
}:
let
  inherit (flakeCfg) fqdns servers;
  inherit (targetCfg) ports;
  inherit (targetCfgs.nixos.${servers.control}) headnetPrefixes;
in
{
  services.caddy = {
    # No HTTP to HTTPS redirect, to keep port 80 free for the tracker.
    # No HTTP/3, because Firefox sometimes fails a request on it over the headnet, which
    # Traccar shows as "NetworkError when attempting to fetch resource".
    globalConfig = ''
      auto_https disable_redirects
      servers {
        protocols h1 h2
      }
    '';
    virtualHosts.${fqdns.traccar}.extraConfig =
      libAgam.mkHeadnetOnly headnetPrefixes "reverse_proxy 127.0.0.1:${toString ports.traccar}";
  };
}
