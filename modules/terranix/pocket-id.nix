{
  flakeCfg,
  targetCfg,

  targetCfgs,

  lib,
  libAgam,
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
  # TODO: switch to `pocket-id/pocketid` once nixpkgs packages it.
  terraform.required_providers.pocketid = {
    source = "trozz/pocketid";
    version = "~> 2.4";
  };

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
    #   where client = { callbackUrls :: [ String ]; allowedGroups :: [ group::String ]; pkce :: Bool }
    #         resource = { name, client_id :: String; callback_urls :: [ String ]; pkce_enabled :: Bool; allowed_user_groups :: [ groupId::String ] }
    pocketid_client = lib.mapAttrs (clientId: client: {
      name = clientId;
      client_id = clientId;
      callback_urls = client.callbackUrls;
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

  # foldlAttrs :: (outputs -> clientId::String -> client -> outputs) -> outputs -> { clientId::String -> client } -> outputs
  #   where outputs = { fileStem::String -> { value :: { key::String -> clientSecret::String }; sensitive :: Bool } }
  output =
    lib.foldlAttrs (
      outputs: clientId: client:
      lib.recursiveUpdate outputs {
        ${libAgam.sopsFileStem client.secretsFile} = {
          value."pocket_id_${lib.replaceStrings [ "-" ] [ "_" ] clientId}_client_secret" =
            lib.tf.ref "pocketid_client.${clientId}.client_secret";
          sensitive = true;
        };
      }
    ) { } pocketId.clients
    // {
      "pocket_id_login_urls" = {
        # genAttrs :: [ username::String ] -> (username::String -> url::String) -> { username::String -> url::String }
        value = lib.genAttrs usernames (
          name: "https://${fqdns.pocket-id}/lc/${lib.tf.ref "pocketid_one_time_access_token.${name}.token"}"
        );
        sensitive = true;
      };
    };
}
