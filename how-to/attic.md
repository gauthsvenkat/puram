# How to [Attic](https://docs.attic.rs)

The binary cache runs on the host named by `servers.cache` in [`flake.nix`](../flake.nix), with SQLite and local storage (the module defaults). It answers only on the headnet, over plain HTTP; tagged servers reach it through the server-to-server grant in [`headscale.nix`](../modules/nixos/services/headscale.nix). The cache `default` is public, so pulling needs no token; paths not fetched for a month are garbage-collected.

```sh
host=<servers.cache>
url=http://$host.<headnet domain>:8080
```

## Bootstrapping

1. The server signs its tokens with an RSA key, as `atticd_token_rs256_secret_base64` in [`secrets/atticd.yaml`](../secrets/atticd.yaml). Anyone with it can make any token, so only the cache host and the workstations can decrypt it.

   ```sh
   openssl genrsa -traditional 4096 | base64 -w0 |
     jq --raw-input '{atticd_token_rs256_secret_base64: .}' |
     sops encrypt --filename-override secrets/atticd.yaml \
       --input-type json --output-type yaml --output secrets/atticd.yaml
   ```

2. Deploy the host: `just nixos deploy $host switch`.

3. Create the cache with a short-lived admin token, in a throwaway client config. Put the public key it prints in `trusted-public-keys` in [`attic.nix`](../modules/nixos/services/attic.nix).

   ```sh
   export XDG_CONFIG_HOME=$(mktemp -d)
   token=$(ssh $host-root 'atticd-atticadm make-token --sub bootstrap --validity 1h --create-cache default --configure-cache default --pull default --push default')
   nix shell nixpkgs#attic-client -c sh -c "
     attic login $host $url $token &&
     attic cache create --public $host:default &&
     attic cache info $host:default"
   rm -rf "$XDG_CONFIG_HOME"
   ```

4. Make the push token that every building host's `attic watch-store` uses, as `attic_push_token` in [`secrets/attic.yaml`](../secrets/attic.yaml). Attic keeps no list of tokens, so one can't be revoked on its own; rotating the signing key revokes them all.

   ```sh
   ssh $host-root 'atticd-atticadm make-token --sub hosts --validity 99y --pull default --push default' |
     jq --raw-input '{attic_push_token: .}' |
     sops encrypt --filename-override secrets/attic.yaml \
       --input-type json --output-type yaml --output secrets/attic.yaml
   ```
