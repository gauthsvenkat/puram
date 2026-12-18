{
  flakeCfg,
  targetCfg,

  targetCfgs,

  lib,
  libAgam,
  ...
}:
let
  inherit (flakeCfg) domains workstationKeys;
  inherit (targetCfg) alertEmail;
  inherit (targetCfg.oci) tenancyOcid;
  stunPort = targetCfgs.nixos."sentinel".ports.headscale-stun;
  teltonikaPort = targetCfgs.nixos."argus".ports.traccar-teltonika-tls;
  wireguardPort = targetCfgs.nixos."sentinel".ports.tailscale;
  instanceCfgs = libAgam.targetCfgsWith "addresses.vcn" targetCfgs.nixos;
in
{
  terraform.required_providers = {
    oci = {
      source = "oracle/oci";
      version = "~> 9.0";
    };
    tls = {
      source = "hashicorp/tls";
      version = "~> 4.0";
    };
  };

  variable = {
    "oci_fingerprint".sensitive = true;
    "oci_private_key".sensitive = true;
    "oci_user_ocid".sensitive = true;
  };

  provider.oci = {
    inherit (targetCfg.oci) region;
    tenancy_ocid = tenancyOcid;
    fingerprint = lib.tf.ref "var.oci_fingerprint";
    private_key = lib.tf.ref "var.oci_private_key";
    user_ocid = lib.tf.ref "var.oci_user_ocid";
  };

  data = {
    # Auth
    oci_identity_domains."default" = {
      compartment_id = tenancyOcid;
      display_name = "Default";
    };

    # Compute
    oci_core_images."ubuntu" = {
      compartment_id = tenancyOcid;
      operating_system = "Canonical Ubuntu";
      operating_system_version = "24.04 Minimal aarch64";
      shape = "VM.Standard.A1.Flex";
      sort_by = "TIMECREATED";
      sort_order = "DESC";
    };
    oci_identity_availability_domains."main".compartment_id = tenancyOcid;

    # Network
    # Each VM has a reserved public IPv4 address, which stays the same when the VM is rebuilt.
    # Oracle does not attach that address to the VM, but to the private address of the VM's
    # network card (VNIC), and the VM does not tell us the id of that private address.
    # So we look it up in three steps: the VM's network cards, then the first card, then the
    # private addresses on that card. The card also gives the VM's IPv6 address for the DNS records.
    # mapAttrs :: (hostname::String -> targetCfg -> vnicAttachments) -> { hostname::String -> targetCfg } -> { hostname::String -> vnicAttachments }
    #   where vnicAttachments = { compartment_id, instance_id :: String }
    oci_core_vnic_attachments = lib.mapAttrs (hostname: _: {
      compartment_id = tenancyOcid;
      instance_id = lib.tf.ref "oci_core_instance.${hostname}.id";
    }) instanceCfgs;
    # mapAttrs :: (hostname::String -> targetCfg -> vnic) -> { hostname::String -> targetCfg } -> { hostname::String -> vnic }
    #   where vnic = { vnic_id :: String }
    oci_core_vnic = lib.mapAttrs (hostname: _: {
      vnic_id = lib.tf.ref "data.oci_core_vnic_attachments.${hostname}.vnic_attachments[0].vnic_id";
    }) instanceCfgs;
    # mapAttrs :: (hostname::String -> targetCfg -> privateIps) -> { hostname::String -> targetCfg } -> { hostname::String -> privateIps }
    #   where privateIps = { vnic_id :: String }
    oci_core_private_ips = lib.mapAttrs (hostname: _: {
      vnic_id = lib.tf.ref "data.oci_core_vnic.${hostname}.id";
    }) instanceCfgs;
  };

  resource =
    let
      idcsEndpoint = lib.tf.ref "data.oci_identity_domains.default.domains[0].url";
      serviceNsgNames = {
        "argus" = [ "traccar" ];
        "sentinel" = [ "headscale" ];
      };
    in
    {
      # Auth
      # user
      oci_identity_domains_user."opentofu" = {
        idcs_endpoint = idcsEndpoint;
        user_name = "opentofu";
        schemas = [ "urn:ietf:params:scim:schemas:core:2.0:User" ];
        emails = [
          {
            type = "work";
            value = "opentofu@${domains.apex}";
            primary = true;
          }
          {
            type = "recovery";
            value = "opentofu@${domains.apex}";
          }
        ];
        lifecycle.ignore_changes = [ "schemas" ];
        name.family_name = "opentofu";
        urnietfparamsscimschemasoracleidcsextensioncapabilities_user.can_use_api_keys = true;
      };

      # group
      oci_identity_domains_group."opentofu" = {
        idcs_endpoint = idcsEndpoint;
        display_name = "opentofu";
        schemas = [ "urn:ietf:params:scim:schemas:core:2.0:Group" ];
        attributes = "members";
        lifecycle.ignore_changes = [ "schemas" ];
        members = [
          {
            type = "User";
            value = lib.tf.ref "oci_identity_domains_user.opentofu.id";
          }
        ];
      };

      # policy
      oci_identity_policy."opentofu" = {
        compartment_id = tenancyOcid;
        name = "opentofu";
        description = "opentofu provisioning";
        # A ref, not the literal name, so tofu creates the group before the policy.
        statements = [
          "Allow group 'Default'/'${lib.tf.ref "oci_identity_domains_group.opentofu.display_name"}' to manage all-resources in tenancy"
        ];
      };

      # api-key
      tls_private_key."oci_opentofu".algorithm = "RSA";
      oci_identity_api_key."opentofu" = {
        user_id = lib.tf.ref "oci_identity_domains_user.opentofu.ocid";
        key_value = lib.tf.ref "tls_private_key.oci_opentofu.public_key_pem";
        lifecycle.create_before_destroy = true;
      };

      # Billing
      # budget
      oci_budget_budget."main" = {
        compartment_id = tenancyOcid;
        display_name = "main";
        amount = 1; # €
        reset_period = "MONTHLY";
        target_type = "COMPARTMENT"; # across the whole tenancy, the root compartment.
        targets = [ tenancyOcid ];
      };
      oci_budget_alert_rule = {
        # `"forecast"` fires when Oracle predicts the spend will reach the threshold.
        "forecast" = {
          budget_id = lib.tf.ref "oci_budget_budget.main.id";
          type = "FORECAST";
          recipients = alertEmail;
          threshold = 100;
          threshold_type = "PERCENTAGE";
        };
        # `"actual"` fires when the spend has reached the threshold.
        "actual" = {
          budget_id = lib.tf.ref "oci_budget_budget.main.id";
          type = "ACTUAL";
          recipients = alertEmail;
          threshold = 100;
          threshold_type = "PERCENTAGE";
        };
      };

      # quota
      oci_limits_quota."free_tier" = {
        compartment_id = tenancyOcid;
        name = "free-tier";
        description = "Always Free amounts";
        statements =
          let
            mkQuota =
              family: quota: count:
              "set ${family} quota ${quota} to ${toString count} in tenancy";
          in
          [
            (mkQuota "block-storage" "total-storage-gb" 200)
            (mkQuota "compute-core" "standard-a1-core-count" 2)
            (mkQuota "compute-memory" "standard-a1-memory-count" 12)
            (mkQuota "vcn" "reserved-public-ip-count" 2)
          ];
      };

      # Network
      # vcn
      oci_core_vcn."main" = {
        compartment_id = tenancyOcid;
        display_name = "main";
        dns_label = "main";
        cidr_blocks = [ "10.0.0.0/16" ];
        is_ipv6enabled = true;
      };

      # internet-gateway
      oci_core_internet_gateway."main" = {
        compartment_id = tenancyOcid;
        vcn_id = lib.tf.ref "oci_core_vcn.main.id";
      };

      # route-table
      oci_core_default_route_table."main" = {
        manage_default_resource_id = lib.tf.ref "oci_core_vcn.main.default_route_table_id";
        route_rules = [
          {
            destination = "0.0.0.0/0";
            network_entity_id = lib.tf.ref "oci_core_internet_gateway.main.id";
          }
          {
            destination = "::/0";
            network_entity_id = lib.tf.ref "oci_core_internet_gateway.main.id";
          }
        ];
      };

      # subnet
      oci_core_subnet."public" = {
        compartment_id = tenancyOcid;
        vcn_id = lib.tf.ref "oci_core_vcn.main.id";
        dns_label = "public";
        cidr_block = lib.tf.ref "cidrsubnet(oci_core_vcn.main.cidr_blocks[0], 8, 0)";
        ipv6cidr_blocks = [ (lib.tf.ref "cidrsubnet(oci_core_vcn.main.ipv6cidr_blocks[0], 8, 0)") ];
      };

      # Firewall
      # security-list
      # Intentionally set empty in favor of Network Security Groups (NSGs)
      # Recommended by Oracle; https://docs.oracle.com/en-us/iaas/Content/Network/Concepts/securitylists.htm
      oci_core_default_security_list."main" = {
        manage_default_resource_id = lib.tf.ref "oci_core_vcn.main.default_security_list_id";
        egress_security_rules = [ ];
        ingress_security_rules = [ ];
      };

      # NSGs
      # genAttrs :: [ nsgName::String ] -> (nsgName::String -> nsg) -> { nsgName::String -> nsg }
      #   where nsg = { compartment_id, vcn_id, display_name :: String }
      oci_core_network_security_group =
        lib.genAttrs
          [
            "base"
            "headscale"
            "traccar"
          ]
          (nsgName: {
            compartment_id = tenancyOcid;
            vcn_id = lib.tf.ref "oci_core_vcn.main.id";
            display_name = nsgName;
          });
      oci_core_network_security_group_security_rule =
        let
          baseNsgId = lib.tf.ref "oci_core_network_security_group.base.id";
          headscaleNsgId = lib.tf.ref "oci_core_network_security_group.headscale.id";
          traccarNsgId = lib.tf.ref "oci_core_network_security_group.traccar.id";
        in
        {
          "base_egress_ipv4" = {
            network_security_group_id = baseNsgId;
            direction = "EGRESS";
            protocol = "all";
            destination = "0.0.0.0/0";
            destination_type = "CIDR_BLOCK";
          };
          "base_egress_ipv6" = {
            network_security_group_id = baseNsgId;
            direction = "EGRESS";
            protocol = "all";
            destination = "::/0";
            destination_type = "CIDR_BLOCK";
          };
          "base_fragmentation_needed_ipv4" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "1"; # ICMP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            icmp_options = {
              type = 3;
              code = 4;
            };
          };
          "base_packet_too_big_ipv6" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "58"; # ICMPv6
            source = "::/0";
            source_type = "CIDR_BLOCK";
            icmp_options.type = 2;
          };
          "base_ping_ipv4" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "1"; # ICMP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            icmp_options.type = 8;
          };
          "base_ping_ipv6" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "58"; # ICMPv6
            source = "::/0";
            source_type = "CIDR_BLOCK";
            icmp_options.type = 128;
          };
          "base_ssh_ipv4" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "6"; # TCP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            tcp_options.destination_port_range = {
              min = 22;
              max = 22;
            };
          };
          "base_ssh_ipv6" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "6"; # TCP
            source = "::/0";
            source_type = "CIDR_BLOCK";
            tcp_options.destination_port_range = {
              min = 22;
              max = 22;
            };
          };

          # services
          "base_https_ipv4" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "6"; # TCP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            tcp_options.destination_port_range = {
              min = 443;
              max = 443;
            };
          };
          "base_https_ipv6" = {
            network_security_group_id = baseNsgId;
            direction = "INGRESS";
            protocol = "6"; # TCP
            source = "::/0";
            source_type = "CIDR_BLOCK";
            tcp_options.destination_port_range = {
              min = 443;
              max = 443;
            };
          };

          # headscale
          "headscale_stun_ipv4" = {
            network_security_group_id = headscaleNsgId;
            direction = "INGRESS";
            protocol = "17"; # UDP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            udp_options.destination_port_range = {
              min = stunPort;
              max = stunPort;
            };
          };
          "headscale_stun_ipv6" = {
            network_security_group_id = headscaleNsgId;
            direction = "INGRESS";
            protocol = "17"; # UDP
            source = "::/0";
            source_type = "CIDR_BLOCK";
            udp_options.destination_port_range = {
              min = stunPort;
              max = stunPort;
            };
          };
          "headscale_wireguard_ipv4" = {
            network_security_group_id = headscaleNsgId;
            direction = "INGRESS";
            protocol = "17"; # UDP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            udp_options.destination_port_range = {
              min = wireguardPort;
              max = wireguardPort;
            };
          };
          "headscale_wireguard_ipv6" = {
            network_security_group_id = headscaleNsgId;
            direction = "INGRESS";
            protocol = "17"; # UDP
            source = "::/0";
            source_type = "CIDR_BLOCK";
            udp_options.destination_port_range = {
              min = wireguardPort;
              max = wireguardPort;
            };
          };

          # traccar
          "traccar_teltonika_ipv4" = {
            network_security_group_id = traccarNsgId;
            direction = "INGRESS";
            protocol = "6"; # TCP
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            tcp_options.destination_port_range = {
              min = teltonikaPort;
              max = teltonikaPort;
            };
          };
          "traccar_teltonika_ipv6" = {
            network_security_group_id = traccarNsgId;
            direction = "INGRESS";
            protocol = "6"; # TCP
            source = "::/0";
            source_type = "CIDR_BLOCK";
            tcp_options.destination_port_range = {
              min = teltonikaPort;
              max = teltonikaPort;
            };
          };
        };

      # Compute
      # mapAttrs :: (hostname::String -> targetCfg -> instance) -> { hostname::String -> targetCfg } -> { hostname::String -> instance }
      #   where instance = the arguments of `oci_core_instance`
      oci_core_instance = lib.mapAttrs (hostname: targetCfg: {
        availability_domain = lib.tf.ref "data.oci_identity_availability_domains.main.availability_domains[0].name";
        compartment_id = tenancyOcid;
        display_name = hostname;
        shape = "VM.Standard.A1.Flex";
        create_vnic_details = {
          subnet_id = lib.tf.ref "oci_core_subnet.public.id";
          hostname_label = hostname;
          assign_ipv6ip = true;
          # No ephemeral IPv4; we assign a static one below.
          assign_public_ip = false;
          nsg_ids = map (nsgName: lib.tf.ref "oci_core_network_security_group.${nsgName}.id") (
            [ "base" ] ++ serviceNsgNames.${hostname}
          );
          private_ip = targetCfg.addresses.vcn;
        };
        metadata.ssh_authorized_keys = lib.concatLines workstationKeys;
        shape_config = {
          memory_in_gbs = 2;
          ocpus = 1;
        };
        source_details = {
          source_type = "image";
          source_id = lib.tf.ref "data.oci_core_images.ubuntu.images[0].id";
          boot_volume_size_in_gbs = 50;
        };
        # NOTE: Without `ignore_changes`, changes to `metadata.ssh_authorized_keys`
        # or `source_details` (e.g. a new image is released) may nuke the VM.
        # https://docs.oracle.com/en-us/iaas/api/#/en/iaas/latest/datatypes/UpdateInstanceDetails
        # https://docs.oracle.com/en-us/iaas/Content/Compute/Tasks/replacingbootvolume.htm
        lifecycle.ignore_changes = [
          "metadata"
          "source_details"
        ];
      }) instanceCfgs;
      # mapAttrs :: (hostname::String -> targetCfg -> publicIp) -> { hostname::String -> targetCfg } -> { hostname::String -> publicIp }
      #   where publicIp = { compartment_id, display_name, lifetime, private_ip_id :: String }
      oci_core_public_ip = lib.mapAttrs (hostname: _: {
        compartment_id = tenancyOcid;
        display_name = hostname;
        lifetime = "RESERVED";
        private_ip_id = lib.tf.ref "data.oci_core_private_ips.${hostname}.private_ips[0].id";
      }) instanceCfgs;
    };

  output."tofu" = {
    value = {
      "TF_VAR_oci_fingerprint" = lib.tf.ref "oci_identity_api_key.opentofu.fingerprint";
      "TF_VAR_oci_private_key" = lib.tf.ref "tls_private_key.oci_opentofu.private_key_pem";
      "TF_VAR_oci_user_ocid" = lib.tf.ref "oci_identity_domains_user.opentofu.ocid";
    };
    sensitive = true;
  };
}
