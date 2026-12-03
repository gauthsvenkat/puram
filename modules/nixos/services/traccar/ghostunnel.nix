{
  targetCfg,

  config,
  libAgam,
  ...
}:
let
  inherit (targetCfg) ports;
  inherit (config.sops) secrets;
in
{
  sops.secrets = libAgam.mkSopsSecrets {
    file = ../../../../secrets/traccar.yaml;
    keys = [
      "gps_tls_crt"
      "gps_tls_key"
      "tracker_tls_crt"
    ];
    options.restartUnits = [ "ghostunnel-server-traccar-teltonika.service" ];
  };

  services.ghostunnel = {
    enable = true;
    servers."traccar-teltonika" = {
      listen = "0.0.0.0:${toString ports.traccar-teltonika-tls}";
      target = "127.0.0.1:${toString ports.traccar-teltonika}";
      cert = secrets."traccar/gps_tls_crt".path;
      key = secrets."traccar/gps_tls_key".path;
      cacert = secrets."traccar/tracker_tls_crt".path;
      allowCN = [ "ftc880" ];
    };
  };

  networking.firewall.allowedTCPPorts = [ ports.traccar-teltonika-tls ];
}
