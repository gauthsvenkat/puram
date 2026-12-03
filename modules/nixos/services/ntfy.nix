{
  flakeCfg,
  targetCfg,

  config,
  lib,
  libAgam,
  ...
}:
let
  inherit (flakeCfg) fqdns ntfy;
  inherit (targetCfg) ports;
  inherit (config) sops;
  # attrNames :: { user::String -> publisher } -> [ user::String ]
  #   where publisher = { topic :: String }
  publisherNames = lib.attrNames ntfy.publishers;
in
{
  sops = {
    secrets = libAgam.mkSopsSecrets {
      file = ../../../secrets/ntfy.yaml;
      keys = [
        "ntfy_auth_users"
      ]
      # map :: (user::String -> key::String) -> [ user::String ] -> [ key::String ]
      ++ map (user: "ntfy_${user}_access_token") publisherNames;
    };
    templates."ntfy_env" = {
      content =
        let
          # concatMapStringsSep :: String -> (user::String -> entry::String) -> [ user::String ] -> String
          # :: String, `<user>:<token>` per publisher, comma-separated
          authTokens = lib.concatMapStringsSep "," (
            user: "${user}:${sops.placeholder."ntfy/ntfy_${user}_access_token"}"
          ) publisherNames;
        in
        ''
          NTFY_AUTH_USERS='${sops.placeholder."ntfy/ntfy_auth_users"}'
          NTFY_AUTH_TOKENS='${authTokens}'
        '';
      restartUnits = [ "ntfy-sh.service" ];
    };
  };

  services.ntfy-sh = {
    enable = true;
    environmentFile = sops.templates."ntfy_env".path;
    settings = {
      # mapAttrsToList :: (user::String -> publisher -> rule::String) -> { user::String -> publisher } -> [ rule::String ]
      #   where publisher = { topic :: String }
      auth-access = lib.mapAttrsToList (user: publisher: "${user}:${publisher.topic}:wo") ntfy.publishers;
      auth-default-access = "deny-all";
      base-url = "https://${fqdns.ntfy}";
      behind-proxy = true;
      listen-http = "127.0.0.1:${toString ports.ntfy}";
      upstream-base-url = "https://ntfy.sh";
    };
  };
}
