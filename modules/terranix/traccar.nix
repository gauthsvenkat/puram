{
  flakeCfg,
  targetCfg,

  lib,
  ...
}:
let
  inherit (flakeCfg) fqdns;
  inherit (targetCfg.traccar) tracker;
in
{
  terraform.required_providers.traccar = {
    source = "gauthsvenkat/traccar";
    version = "~> 0.1";
  };

  variable."traccar_token".sensitive = true;

  provider.traccar = {
    url = "https://${fqdns.traccar}";
    token = lib.tf.ref "var.traccar_token";
  };

  resource.traccar_device."tracker" = {
    inherit (tracker) name model;
    unique_id = tracker.uniqueId;
  };

  resource.traccar_server."this" = {
    registration = false;
    attributes = builtins.toJSON { timezone = "Europe/Amsterdam"; };
  };
}
