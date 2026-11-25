{
  flakeCfg,
  targetCfg,

  config,
  lib,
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
    secrets =
      let
        sopsFile = ../../../secrets/ntfy.yaml;
      in
      {
        "ntfy/ntfy_auth_users" = {
          inherit sopsFile;
          key = "ntfy_auth_users";
        };
      }
      # genAttrs' :: [ user::String ] -> (user::String -> { name :: String; value :: secret }) -> { name::String -> secret }
      #   where secret = { sopsFile :: Path; key :: String }
      // lib.genAttrs' publisherNames (
        user:
        lib.nameValuePair "ntfy/ntfy_${user}_access_token" {
          inherit sopsFile;
          key = "ntfy_${user}_access_token";
        }
      );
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
