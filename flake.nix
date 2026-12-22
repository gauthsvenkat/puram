{
  description = "One flake to rule them all";

  inputs = {
    # NixOS
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.xz";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence = {
      url = "github:nix-community/impermanence";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nixidy
    nixidy = {
      url = "github:arnarg/nixidy/v0.23.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # OpenWrt
    dewclaw = {
      url = "github:MakiseKurisu/dewclaw";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    openwrt-imagebuilder = {
      url = "github:astro/nix-openwrt-imagebuilder";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Peripherals
    moergo-zmk = {
      url = "github:moergo-sc/zmk/v26.09";
      flake = false;
    };

    # terranix
    terranix = {
      url = "github:terranix/terranix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      inherit (nixpkgs) lib;
      libAgam = import ./lib.nix { inherit lib; };

      platforms = [
        "nixidy"
        "nixos"
        "openwrt"
        "peripherals"
        "terranix"
      ];

      # genAttrs :: [ platform::String ] -> (platform::String -> { hostname::String -> targetCfg }) -> { platform::String -> { hostname::String -> targetCfg } }
      # readDir :: Path -> { hostname::String -> fileType::String }, always "directory"
      # mapAttrs :: (hostname::String -> fileType::String -> targetCfg) -> { hostname::String -> fileType::String } -> { hostname::String -> targetCfg }
      targetCfgs = lib.genAttrs platforms (
        platform:
        lib.mapAttrs (name: _: import ./targets/${platform}/${name}/targetCfg.nix) (
          lib.readDir ./targets/${platform}
        )
      );

      flakeCfg = rec {
        router = "flint-2";
        servers = {
          cache = "thinkstation";
          control = "sentinel";
          dns = "sentinel";
          home = "elitedesk";
          tracker = "argus";
        };

        backups = rec {
          region = "nl-ams";
          endpoint = "https://s3.${region}.scw.cloud";
          buckets = {
            cnpg = "example-cnpg";
            headscale = "example-headscale";
            homeserver = "backups";
            longhorn = "example-longhorn";
            pocket-id = "example-pocket-id";
            traccar = "example-traccar";
          };
        };

        domains = rec {
          apex = "example.com";
          headnet = "headnet.${apex}";
          lan = "lan";
          oci = "oci.${apex}";
        };

        fqdns = {
          auth = "auth.${domains.apex}";

          adguard = "adguard.${domains.apex}";
          dns = "dns.${domains.apex}";

          gps = "gps.${domains.apex}";

          headplane = "headplane.${domains.apex}";
          headscale = "headscale.${domains.apex}";

          k3s = "k3s.${domains.apex}";

          pocket-id = "id.${domains.apex}";

          traccar = "traccar.${domains.apex}";
        };

        k3s = {
          clusterName = "homelab";
          cidrs = {
            pods = "10.42.0.0/16";
            services = "10.43.0.0/16";
          };
          paths = {
            cnpg = "/var/lib/cnpg";
            longhorn = "/var/lib/longhorn";
            rancher = "/var/lib/rancher";
          };
          ports = {
            api = 6443;
            apiLocal = 6444;
            ciliumHealth = 4240;
            etcd = {
              from = 2379;
              to = 2380;
            };
            kubelet = 10250;
            vxlan = 8472;
          };
        };

        pocketId = rec {
          adminGroup = "admins";
          clients = {
            headplane = {
              callbackUrls = [ "https://${fqdns.headplane}/admin/oidc/callback" ];
              allowedGroups = [ adminGroup ];
              pkce = true;
              secretsFile = ./secrets/headscale.yaml;
            };
            headscale = {
              callbackUrls = [ "https://${fqdns.headscale}/oidc/callback" ];
              allowedGroups = [ ];
              pkce = true;
              secretsFile = ./secrets/headscale.yaml;
            };
            oauth2-proxy = {
              callbackUrls = [ "https://${fqdns.auth}/oauth2/callback" ];
              allowedGroups = [ adminGroup ];
              pkce = true;
              secretsFile = ./secrets/pocket-id.yaml;
            };
            traccar = {
              callbackUrls = [
                "https://${fqdns.traccar}/api/session/openid/callback"
                # Following redirect URL is needed for the traccar manager app to work.
                "org.traccar.manager://api/session/openid/callback"
              ];
              allowedGroups = [ adminGroup ];
              pkce = false;
              secretsFile = ./secrets/traccar.yaml;
            };
          };
        };

        timezone = "Europe/Amsterdam";

        vip = {
          range = {
            from = "192.168.20.90";
            to = "192.168.20.99";
          };
          k3sApi = "192.168.20.90";
          traefik = "192.168.20.91";
        };

        # catAttrs :: attrName::String -> [ targetCfg ] -> [ sshUserKey::String ]
        # :: [ sshUserKey::String ], one per host that has one
        workstationKeys = lib.catAttrs "sshUserKey" (lib.attrValues targetCfgs.nixos);
      };

      # map :: (platform::String -> outputs) -> [ platform::String ] -> [ outputs ]
      # recursiveUpdate :: outputs -> outputs -> outputs
      #   where outputs = { nixosConfigurations, packages, devShells :: { String -> Derivation } }
      # :: outputs, one part per platform merged; parts must not share leaf names
      parts = map (
        platform:
        import ./flake/${platform}.nix {
          inherit
            inputs

            flakeCfg

            targetCfgs

            libAgam
            ;
        }
      ) platforms;
      merged = lib.foldl' lib.recursiveUpdate { } parts;
      pkgs = nixpkgs.legacyPackages."x86_64-linux";
    in
    lib.recursiveUpdate merged {
      devShells."x86_64-linux".default = pkgs.mkShell {
        inputsFrom = lib.attrValues merged.devShells."x86_64-linux";
      };
    };
}
