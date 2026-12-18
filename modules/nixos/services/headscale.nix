{
  flakeCfg,
  targetCfg,

  targetCfgs,

  config,
  lib,
  libAgam,
  pkgs,
  ...
}:
let
  inherit (flakeCfg)
    domains
    fqdns
    pocketId
    router
    servers
    ;
  inherit (targetCfg) headnetPrefixes ports username;
  inherit (targetCfgs.openwrt.${router}) homelab;
  inherit (config.sops) secrets;
  cfg = config.services.headscale;
  dnsServerIp = targetCfgs.nixos.${servers.dns}.addresses.headnet;
  owner = "${username}@";
in
{
  sops.secrets = libAgam.mkSopsSecrets {
    file = ../../../secrets/headscale.yaml;
    keys = [
      "headscale_noise_private_key"
      "pocket_id_headscale_client_secret"
    ];
    options = {
      owner = cfg.user;
      restartUnits = [ "headscale.service" ];
    };
  };

  services = {
    headscale = {
      enable = true;
      port = ports.headscale;
      settings = {
        server_url = "https://${fqdns.headscale}";
        derp.server = {
          enabled = true;
          stun_listen_addr = ":${toString ports.headscale-stun}";
          verify_clients = true;
        };
        dns = {
          base_domain = domains.headnet;
          nameservers = {
            global = [ dnsServerIp ];
            split.${domains.lan} = [ homelab.ip ];
          };
        };
        node.expiry = "180d";
        noise.private_key_path = secrets."headscale/headscale_noise_private_key".path;
        oidc = {
          issuer = "https://${fqdns.pocket-id}";
          client_id = "headscale";
          client_secret_path = secrets."headscale/pocket_id_headscale_client_secret".path;
          pkce.enabled = pocketId.clients.headscale.pkce;
        };
        policy.path =
          let
            controlTag = "tag:control";
            dnsTag = "tag:dns";
            routerTag = "tag:router";
            serverTag = "tag:server";
          in
          pkgs.writeText "policy.json" (
            lib.toJSON {
              tagOwners = {
                ${controlTag} = [ owner ];
                ${dnsTag} = [ owner ];
                ${routerTag} = [ owner ];
                ${serverTag} = [ owner ];
              };
              autoApprovers.routes.${homelab.subnet} = [ routerTag ];
              grants = [
                {
                  src = [ owner ];
                  dst = [
                    "*"
                    homelab.subnet
                  ];
                  ip = [ "*" ];
                }
                {
                  src = [ "autogroup:member" ];
                  dst = [ "autogroup:self" ];
                  ip = [ "*" ];
                }
                {
                  src = [ "*" ];
                  dst = [ dnsTag ];
                  ip = [
                    "tcp:53"
                    "udp:53"
                  ];
                }
                {
                  src = [ "autogroup:member" ];
                  dst = [ serverTag ];
                  ip = [ "tcp:443" ];
                }
                {
                  src = [ serverTag ];
                  dst = [ serverTag ];
                  ip = [ "*" ];
                }
              ];
            }
          );
        prefixes = headnetPrefixes;
        trusted_proxies = [ "127.0.0.1/32" ];
      };
    };

    # Headscale needs DNS to start (for the DERP map),
    # so its host resolves on its own, not through the headnet.
    tailscale.extraSetFlags = [ "--accept-dns=false" ];
  };

  networking = {
    firewall.allowedUDPPorts = [ ports.headscale-stun ];
    # Ignore the resolver that DHCP hands out, so only `nameservers` end up in `resolv.conf`.
    networkmanager.dns = "none";
    # Resolvers that do not depend on the headnet, for the same reason.
    nameservers = [
      "1.1.1.1"
      "9.9.9.9"
      "2606:4700:4700::1111"
      "2620:fe::fe"
    ];
  };
}
