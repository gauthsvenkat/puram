{
  flakeCfg,
  targetCfg,

  targetCfgs,

  lib,
  ...
}:
let
  inherit (flakeCfg)
    domains
    fqdns
    k3s
    servers
    vip
    ;
  inherit (targetCfg.cloudflare) accountId;
  controlServerIp = targetCfgs.nixos.${servers.control}.addresses.headnet;
  dnsServerIp = targetCfgs.nixos.${servers.dns}.addresses.headnet;
  homeserverIp = targetCfgs.nixos.${servers.home}.addresses.lan;
  trackerServerIp = targetCfgs.nixos.${servers.tracker}.addresses.headnet;
in
{
  terraform.required_providers.cloudflare = {
    source = "cloudflare/cloudflare";
    version = "~> 5.0";
  };

  variable."cloudflare_api_token".sensitive = true;

  provider.cloudflare.api_token = lib.tf.ref "var.cloudflare_api_token";

  resource =
    let
      zoneId = lib.tf.ref "cloudflare_zone.example_com.id";
    in
    {
      cloudflare_zone."example_com" = {
        account.id = accountId;
        name = domains.apex;
        type = "full";
      };

      # The resource `cloudflare_api_token` only manages user-owned ones.
      # So, we use resource `cloudflare_account_token`.
      cloudflare_account_token =
        let
          permissionGroups = {
            accountApiTokensWrite.id = "5bc3f8b21c554832afc660159ab75fa4";
            dnsWrite.id = "4755a26eedb94da69e1066d98aa820be";
            zoneRead.id = "c8fed203ed3043cba015a93ad1616f1f";
          };
          # The provider wants `resources` as a JSON string. The zone id is a
          # tofu reference, so it stays an expression inside that string and
          # is resolved at plan time.
          scopes = {
            account = lib.toJSON { "com.cloudflare.api.account.${accountId}" = "*"; };
            zone = lib.toJSON { "com.cloudflare.api.account.zone.${zoneId}" = "*"; };
          };
          zoneDnsPolicy = {
            effect = "allow";
            permission_groups = [
              permissionGroups.dnsWrite
              permissionGroups.zoneRead
            ];
            resources = scopes.zone;
          };
          mkDnsToken = name: {
            account_id = accountId;
            inherit name;
            policies = [ zoneDnsPolicy ];
          };
        in
        {
          "opentofu" = {
            account_id = accountId;
            name = "opentofu-infra";
            policies = [
              {
                effect = "allow";
                permission_groups = [ permissionGroups.accountApiTokensWrite ];
                resources = scopes.account;
              }
              zoneDnsPolicy
            ];
          };

          "caddy_dns_${servers.dns}" = mkDnsToken "caddy-acme-${servers.dns}";
          "cert_manager_dns_${k3s.clusterName}" = mkDnsToken "cert-manager-acme-${k3s.clusterName}";
        };

      cloudflare_dns_record =
        let
          mkRecord = name: type: content: {
            zone_id = zoneId;
            inherit content name type;
            # DNS only (grey cloud): clients connect to the host directly, and Cloudflare can't reach headnet or LAN IPs.
            proxied = false;
            # Automatic, Usually 300s for DNS-only records.
            # https://developers.cloudflare.com/dns/manage-dns-records/reference/ttl/
            ttl = 1;
          };
        in
        {
          "${servers.dns}_ipv4" = mkRecord "${servers.dns}.${domains.oci}" "A" (
            lib.tf.ref "oci_core_public_ip.${servers.dns}.ip_address"
          );
          "${servers.dns}_ipv6" = mkRecord "${servers.dns}.${domains.oci}" "AAAA" (
            lib.tf.ref "data.oci_core_vnic.${servers.dns}.ipv6addresses[0]"
          );

          "${servers.tracker}_ipv4" = mkRecord "${servers.tracker}.${domains.oci}" "A" (
            lib.tf.ref "oci_core_public_ip.${servers.tracker}.ip_address"
          );
          "${servers.tracker}_ipv6" = mkRecord "${servers.tracker}.${domains.oci}" "AAAA" (
            lib.tf.ref "data.oci_core_vnic.${servers.tracker}.ipv6addresses[0]"
          );

          "dns" = mkRecord fqdns.dns "CNAME" "${servers.dns}.${domains.oci}";
          "gps" = mkRecord fqdns.gps "CNAME" "${servers.tracker}.${domains.oci}";
          "headscale" = mkRecord fqdns.headscale "CNAME" "${servers.control}.${domains.oci}";
          "pocket-id" = mkRecord fqdns.pocket-id "CNAME" "${servers.control}.${domains.oci}";

          "adguard" = mkRecord fqdns.adguard "A" dnsServerIp;
          "auth" = mkRecord fqdns.auth "A" controlServerIp;
          "headplane" = mkRecord fqdns.headplane "A" controlServerIp;
          "k3s" = mkRecord fqdns.k3s "A" vip.k3sApi;
          "traccar" = mkRecord fqdns.traccar "A" trackerServerIp;
          "wildcard" = mkRecord "*.${domains.apex}" "A" homeserverIp;
        };
    };

  output."dns" = {
    value."cloudflare_dns_token" = lib.tf.ref "cloudflare_account_token.caddy_dns_${servers.dns}.value";
    sensitive = true;
  };

  output."cert-manager" = {
    value."cloudflare_dns_token" =
      lib.tf.ref "cloudflare_account_token.cert_manager_dns_${k3s.clusterName}.value";
    sensitive = true;
  };
}
