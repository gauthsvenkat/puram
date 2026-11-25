{
  flakeCfg,
  targetCfg,

  targetCfgs,

  lib,
  ...
}:
let
  inherit (flakeCfg) fqdns pocketId servers;
  inherit (targetCfg.pocketId) email firstName lastName;
  inherit (targetCfgs.nixos.${servers.control}) username;
  users = {
    ${username} = {
      inherit email username;
      first_name = firstName;
      last_name = lastName;
      email_verified = true;
      is_admin = true;
      groups = [ (lib.tf.ref "pocketid_group.${pocketId.adminGroup}.id") ];
    };
  };
  # attrNames :: { username::String -> user } -> [ username::String ]
  #   where user = { username, email, first_name, last_name :: String; ... }
  usernames = lib.attrNames users;
in
{
  variable."pocket_id_static_api_key".sensitive = true;

  provider.pocketid = {
    base_url = "https://${fqdns.pocket-id}";
    api_token = lib.tf.ref "var.pocket_id_static_api_key";
  };

  resource = {
    pocketid_group.${pocketId.adminGroup} = {
      name = pocketId.adminGroup;
      friendly_name = "Admins";
    };

    pocketid_user = users;

    # mapAttrs :: (clientId::String -> client -> resource) -> { clientId::String -> client } -> { clientId::String -> resource }
    #   where client = { callbackUrl :: String; allowedGroups :: [ group::String ]; pkce :: Bool }
    #         resource = { name, client_id :: String; callback_urls :: [ String ]; pkce_enabled :: Bool; allowed_user_groups :: [ groupId::String ] }
    pocketid_client = lib.mapAttrs (clientId: client: {
      name = clientId;
      client_id = clientId;
      callback_urls = [ client.callbackUrl ];
      pkce_enabled = client.pkce;
      allowed_user_groups = map (group: lib.tf.ref "pocketid_group.${group}.id") client.allowedGroups;
    }) pocketId.clients;

    # The first sign-in, to add a passkey.
    # genAttrs :: [ username::String ] -> (username::String -> token) -> { username::String -> token }
    #   where token = { user_id, ttl :: String }
    pocketid_one_time_access_token = lib.genAttrs usernames (name: {
      user_id = lib.tf.ref "pocketid_user.${name}.id";
      ttl = "1h";
    });
  };

  output = {
    "gatus" = {
      value."pocket_id_gatus_client_secret" = lib.tf.ref "pocketid_client.gatus.client_secret";
      sensitive = true;
    };

    "pocket-id" = {
      value = {
        "pocket_id_headplane_client_secret" = lib.tf.ref "pocketid_client.headplane.client_secret";
        "pocket_id_headscale_client_secret" = lib.tf.ref "pocketid_client.headscale.client_secret";
        "pocket_id_oauth2_proxy_client_secret" = lib.tf.ref "pocketid_client.oauth2-proxy.client_secret";
      };
      sensitive = true;
    };

    "pocket_id_login_urls" = {
      # genAttrs :: [ username::String ] -> (username::String -> url::String) -> { username::String -> url::String }
      value = lib.genAttrs usernames (
        name: "https://${fqdns.pocket-id}/lc/${lib.tf.ref "pocketid_one_time_access_token.${name}.token"}"
      );
      sensitive = true;
    };
  };
}
