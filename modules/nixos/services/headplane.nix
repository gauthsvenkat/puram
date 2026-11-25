{
  flakeCfg,
  targetCfg,

  config,
  ...
}:
let
  inherit (flakeCfg) fqdns pocketId;
  inherit (targetCfg) ports;
  inherit (config.sops) secrets;
  inherit (config.services.headscale) user;
in
{
  sops.secrets =
    let
      owner = user;
      restartUnits = [ "headplane.service" ];
    in
    {
      "headscale/headplane_cookie_secret" = {
        sopsFile = ../../../secrets/headscale.yaml;
        key = "headplane_cookie_secret";
        inherit owner restartUnits;
      };
      "headscale/headscale_headplane_api_key" = {
        sopsFile = ../../../secrets/headscale.yaml;
        key = "headscale_headplane_api_key";
        inherit owner restartUnits;
      };
      "headscale/pocket_id_headplane_client_secret" = {
        sopsFile = ../../../secrets/headscale.yaml;
        key = "pocket_id_headplane_client_secret";
        inherit owner restartUnits;
      };
    };

  services.headplane = {
    enable = true;
    settings = {
      server = {
        base_url = "https://${fqdns.headplane}";
        cookie_secret_path = secrets."headscale/headplane_cookie_secret".path;
        port = ports.headplane;
      };
      headscale = {
        api_key_path = secrets."headscale/headscale_headplane_api_key".path;
        # HACK: The upstream module's settings filter recurses into the default derivation and evaluates deprecated `stdenv` attributes.
        config_path = "${config.services.headscale.configFile}";
      };
      oidc = {
        issuer = "https://${fqdns.pocket-id}";
        client_id = "headplane";
        client_secret_path = secrets."headscale/pocket_id_headplane_client_secret".path;
        use_pkce = pocketId.clients.headplane.pkce;
        disable_api_key_login = true;
      };
    };
  };

  systemd.services.headplane.wantedBy = [ "headscale.service" ];
}
