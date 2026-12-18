{ lib }:
rec {
  # Targets

  # Keeps only the targets that set the given attribute, e.g. `"addresses.lan"`.
  # splitString :: sep::String -> attrPath::String -> [ attrName::String ]
  # hasAttrByPath :: [ attrName::String ] -> targetCfg -> Bool
  # filterAttrs :: (hostname::String -> targetCfg -> Bool) -> { hostname::String -> targetCfg } -> { hostname::String -> targetCfg }
  # :: attrPath::String -> { hostname::String -> targetCfg } -> { hostname::String -> targetCfg }
  targetCfgsWith =
    attrPath: targetCfgs:
    lib.filterAttrs (
      _: targetCfg: lib.hasAttrByPath (lib.splitString "." attrPath) targetCfg
    ) targetCfgs;

  # Gives the name a server is reached by: its public name for OCI hosts, its `.lan` name otherwise.
  # :: { oci, lan :: String } -> targetCfg -> fqdn::String
  serverFqdn =
    domains: targetCfg:
    "${targetCfg.hostname}.${if targetCfg ? addresses.vcn then domains.oci else domains.lan}";

  # Secrets

  # Gives the name a sops file's secrets go under, e.g. `traccar` for `secrets/traccar.yaml`.
  # baseNameOf :: Path -> fileName::String
  # removeSuffix :: suffix::String -> fileName::String -> fileStem::String
  # :: Path -> fileStem::String
  sopsFileStem = file: lib.removeSuffix ".yaml" (lib.baseNameOf file);

  # Declares the sops secrets `<fileStem>/<key>` from the given sops file, e.g. `traccar/gps_tls_crt` from `secrets/traccar.yaml`, each with the same extra options.
  # nameValuePair :: name::String -> secret -> { name :: String; value :: secret }
  # genAttrs' :: [ key::String ] -> (key::String -> { name :: String; value :: secret }) -> { name::String -> secret }
  #   where secret = { sopsFile :: Path; key :: String; ... }
  # :: { file :: Path; keys :: [ String ]; options :: { String -> a } } -> { name::String -> secret }
  mkSopsSecrets =
    {
      file,
      keys,
      options ? { },
    }:
    lib.genAttrs' keys (
      key:
      lib.nameValuePair "${sopsFileStem file}/${key}" (
        {
          sopsFile = file;
          inherit key;
        }
        // options
      )
    );

  # Disks

  # Answers the LUKS passphrase prompt in disko's VM test, which formats the disk with the dummy passphrase `"secretsecret"`.
  # https://github.com/nix-community/disko/blob/725ea35/lib/tests.nix#L364
  # :: String
  luksTestBootCommands = ''
    machine.wait_for_console_text("passphrase for disk")
    machine.send_console("secretsecret\n")
  '';

  # Wraps a partition's content in LUKS, unlocked at `/dev/mapper/decrypted-<hostname>`.
  # https://man7.org/linux/man-pages/man8/cryptsetup-open.8.html
  # :: { hostname :: String; content :: partitionContent } -> partitionContent
  #   where partitionContent follows disko's schema
  mkLuks =
    { hostname, content }:
    {
      type = "luks";
      name = "decrypted-${hostname}";
      passwordFile = "/tmp/secret.key";
      settings.allowDiscards = true;
      inherit content;
    };

  # Lays out a GPT disk with a `/boot` ESP and one partition that fills the rest.
  # :: { device :: String; espSize :: String; partitionName :: String; content :: partitionContent } -> disk
  #   where partitionContent and disk follow disko's schema
  mkSimpleBootDisk =
    {
      device,
      espSize,
      partitionName ? "root",
      content,
    }:
    {
      inherit device;
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          "ESP" = {
            type = "EF00";
            size = espSize;
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          ${partitionName} = {
            size = "100%";
            inherit content;
          };
        };
      };
    };

  # Lays out a k3s node's disk: a `/boot` ESP, then LUKS (with a second key at `/tmp/clevis.key` for clevis) over an LVM volume group named after the host, with one ext4 LV per entry in `lvSizes`, mounted at `/` for `root` and at its entry in `paths` for the rest.
  # :: { hostname :: String; device :: String; lvSizes :: { lvName::String -> size::String }; paths :: { lvName::String -> mountpoint::String } } -> devices
  #   where devices follows disko's schema
  mkK3sNodeDisk =
    {
      hostname,
      device,
      lvSizes,
      paths,
    }:
    {
      disk."main" = mkSimpleBootDisk {
        inherit device;
        espSize = "1G";
        content =
          mkLuks {
            inherit hostname;
            content = {
              type = "lvm_pv";
              vg = hostname;
            };
          }
          // {
            additionalKeyFiles = [ "/tmp/clevis.key" ];
          };
      };

      lvm_vg.${hostname} = {
        type = "lvm_vg";
        # mapAttrs :: (lvName::String -> size::String -> lv) -> { lvName::String -> size::String } -> { lvName::String -> lv }
        #   where lv = { size :: String; content :: filesystem }, filesystem follows disko's schema
        lvs = lib.mapAttrs (lvName: size: {
          inherit size;
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = if lvName == "root" then "/" else paths.${lvName};
          };
        }) lvSizes;
      };
    };

  # Caddy

  # Serves a Caddy site only to clients on the headnet; everyone else gets a 404.
  # :: { v4, v6 :: String } -> body::String -> String
  mkHeadnetOnly = headnetPrefixes: body: ''
    @headnet remote_ip ${headnetPrefixes.v4} ${headnetPrefixes.v6}
    handle @headnet {
      ${body}
    }
    respond 404
  '';

  # Firefox

  # Adds a bookmark to Firefox's toolbar.
  # :: title::String -> url::String -> { Title, URL, Placement :: String }
  mkFirefoxBookmark = title: url: {
    Title = title;
    URL = url;
    Placement = "toolbar";
  };

  # Installs the latest version of a Firefox add-on from addons.mozilla.org, by the slug in its page's URL.
  # :: slug::String -> { install_url, installation_mode :: String }
  mkFirefoxExtension = slug: {
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
    installation_mode = "force_installed";
  };

  # OpenWrt

  # Sets up an OpenWrt network segment: a bridge, a static `/24` interface, a DHCP pool, and a firewall zone whose devices cannot reach the router unless a rule allows it.
  # :: { name :: String; ip :: String; leasetime :: String; ports :: [ String ]; output :: String } -> uciSettings
  #   where uciSettings follows dewclaw's `uci.settings` schema
  mkUciSegment =
    {
      name,
      ip,
      leasetime,
      ports ? null,
      output ? "ACCEPT",
    }:
    {
      network = {
        device = [
          (
            {
              name = "br-${name}";
              type = "bridge";
            }
            // lib.optionalAttrs (ports != null) { inherit ports; }
          )
        ];

        interface.${name} = {
          device = "br-${name}";
          proto = "static";
          ipaddr = [ "${ip}/24" ];
        };
      };

      dhcp.dhcp.${name} = {
        interface = name;
        inherit leasetime;
        start = 100;
        limit = 150;
      };

      firewall.zone = [
        {
          inherit name output;
          network = [ name ];
          input = "REJECT";
          forward = "REJECT";
        }
      ];
    };
}
