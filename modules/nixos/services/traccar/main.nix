{
  flakeCfg,
  targetCfg,

  config,
  libAgam,
  ...
}:
let
  inherit (flakeCfg) fqdns pocketId;
  inherit (targetCfg) ports;
  inherit (config) sops;
in
{
  sops = {
    secrets = libAgam.mkSopsSecrets {
      file = ../../../../secrets/traccar.yaml;
      keys = [ "pocket_id_traccar_client_secret" ];
    };
    templates."traccar_env" = {
      content = "OPENID_CLIENT_SECRET=${sops.placeholder."traccar/pocket_id_traccar_client_secret"}\n";
      restartUnits = [ "traccar.service" ];
    };
  };

  services.traccar = {
    enable = true;
    environmentFile = sops.templates."traccar_env".path;
    environment.TZ = "UTC";
    settings = {
      coordinates = {
        # HACK: The tracker sends 0, 0 while it has no position, e.g. after a restart. Traccar can
        # only drop such a record (`filter.zero`), AND its alarm with it. So instead, a position
        # further than `maxError` from the last one gets the last one's coordinates.
        filter = "true";
        maxError = "1000000"; # metres
      };
      openid = {
        inherit (pocketId) adminGroup;
        clientId = "traccar";
        force = "true";
        issuerUrl = "https://${fqdns.pocket-id}";
      };
      protocols.enable = "teltonika";
      teltonika = {
        address = "127.0.0.1";
        port = toString ports.traccar-teltonika;
      };
      web = {
        address = "127.0.0.1";
        port = toString ports.traccar;
        url = "https://${fqdns.traccar}";
      };
    };
  };
}
