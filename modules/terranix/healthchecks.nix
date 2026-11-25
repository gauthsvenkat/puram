{ targetCfgs, lib, ... }:
let
  # filterAttrs :: (hostname::String -> targetCfg -> Bool) -> { hostname::String -> targetCfg } -> { hostname::String -> targetCfg }
  # :: { hostname::String -> targetCfg }, hosts with a healthcheck
  monitoredCfgs = lib.filterAttrs (_: targetCfg: targetCfg ? healthcheck) targetCfgs.nixos;
  # attrNames :: { hostname::String -> targetCfg } -> [ hostname::String ]
  hostnames = lib.attrNames monitoredCfgs;
in
{
  variable."healthchecksio_api_key".sensitive = true;

  provider.healthchecksio.api_key = lib.tf.ref "var.healthchecksio_api_key";

  data.healthchecksio_channel."email" = {
    kind = "email";
    name = "default";
    lifecycle.postcondition = [
      {
        condition = "\${self.id != \"\"}";
        error_message = "No email integration named default.";
      }
    ];
  };

  # mapAttrs :: (hostname::String -> targetCfg -> check) -> { hostname::String -> targetCfg } -> { hostname::String -> check }
  #   where check = { name :: String; timeout :: Int; grace :: Int; channels :: [ String ] }
  resource.healthchecksio_check = lib.mapAttrs (hostname: targetCfg: {
    name = hostname;
    inherit (targetCfg.healthcheck) timeout grace;
    channels = [ (lib.tf.ref "data.healthchecksio_channel.email.id") ];
  }) monitoredCfgs;

  output."healthchecks" = {
    # genAttrs' :: [ hostname::String ] -> (hostname::String -> { name :: String; value :: String }) -> { key::String -> pingUrl::String }
    value = lib.genAttrs' hostnames (
      hostname:
      lib.nameValuePair "${hostname}_healthchecks_ping_url" (
        lib.tf.ref "healthchecksio_check.${hostname}.ping_url"
      )
    );
    sensitive = true;
  };
}
