{
  targetCfg,

  lib,
  libAgam,
  pkgs,
  ...
}:
let
  inherit (targetCfg) lan;
in
{
  deploy = {
    host = lan.ip;
    rebootAllowance = 120;
    rollbackTimeout = 120;
    # To detect the reboot; a rebooting router never closes the connection.
    sshConfig = {
      ServerAliveCountMax = 3;
      ServerAliveInterval = 5;
    };
  };

  # dewclaw requires the secrets as one JSON object of secret name -> secret value.
  # `sopsSecrets` only takes one file, but we need several,
  # so we use `secretsCommand` and merge them into one object ourselves.
  # Each key is renamed to `<file>/<key>`, e.g. `wifi/home_wifi_psk` from `secrets/wifi.yaml`,
  # the same name that `_secret` refers to and sops-nix uses.
  secretsCommand = lib.getExe (
    pkgs.writeShellApplication {
      name = "router-secrets";
      runtimeInputs = with pkgs; [
        jq
        sops
      ];
      text =
        let
          decrypted = file: "<(decrypt ${libAgam.sopsFileStem file} ${file})";
        in
        ''
          decrypt() {
            local filename=$1 path=$2
            # https://jqlang.org/manual/#to_entries-from_entries-with_entries
            sops decrypt --output-type json "$path" \
              | jq --arg filename "$filename" 'with_entries(.key = "\($filename)/\(.key)")'
          }
          jq --slurp add \
            ${decrypted ../../secrets/user.yaml} \
            ${decrypted ../../secrets/wifi.yaml}
        '';
    }
  );
}
