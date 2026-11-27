set working-directory := '..'

private-tmpdir := '''
    set -euo pipefail
    umask 077
    dir=$(mktemp --directory --tmpdir="$XDG_RUNTIME_DIR")
    trap 'rm -rf "$dir"' EXIT
'''

edit name="homeserver":
    sops edit secrets/{{ name }}.yaml

view name="homeserver":
    sops decrypt secrets/{{ name }}.yaml

rekey:
    #!/usr/bin/env bash
    set -euo pipefail
    for f in secrets/*.yaml; do sops updatekeys --yes "$f"; done

copy name:
    #!/usr/bin/env bash
    set -euo pipefail
    json=$(just terranix::tf output -json {{ name }})
    keys=$(jq --raw-output 'keys[]' <<<"$json")
    for key in $keys; do
      jq ".$key" <<<"$json" |
        sops set --value-stdin secrets/{{ name }}.yaml "[\"$key\"]"
    done

rotate address name: && (copy name)
    just terranix::tf apply -replace={{ address }}

create-tracker-ca: && renew-tracker-cert
    #!/usr/bin/env bash
    {{ private-tmpdir }}

    openssl req -x509 -newkey rsa:2048 -noenc -not_after 21000101000000Z \
      -keyout "$dir/root.key" -out "$dir/root.crt" -subj "/CN=Agam Root CA" \
      -addext "basicConstraints=critical,CA:TRUE,pathlen:1" \
      -addext "keyUsage=critical,keyCertSign,cRLSign"

    jq --null-input --rawfile key "$dir/root.key" --rawfile crt "$dir/root.crt" \
      '{root_ca_key: $key, root_ca_crt: $crt}' |
      sops encrypt --filename-override secrets/tracker-ca.yaml \
        --input-type json --output-type yaml --output secrets/tracker-ca.yaml

renew-tracker-cert:
    #!/usr/bin/env bash
    {{ private-tmpdir }}

    fqdn=gps.example.com

    sops decrypt --extract '["root_ca_key"]' secrets/tracker-ca.yaml > "$dir/root.key"
    sops decrypt --extract '["root_ca_crt"]' secrets/tracker-ca.yaml > "$dir/root.crt"

    openssl req -x509 -newkey rsa:2048 -noenc -days 365 \
      -CA "$dir/root.crt" -CAkey "$dir/root.key" \
      -out "$dir/gps.crt" -keyout "$dir/gps.key" -subj "/CN=$fqdn" \
      -addext "subjectAltName=DNS:$fqdn" \
      -addext "basicConstraints=critical,CA:FALSE" \
      -addext "keyUsage=critical,digitalSignature,keyEncipherment" \
      -addext "extendedKeyUsage=serverAuth"

    jq --raw-input --slurp . "$dir/gps.key" | sops set --value-stdin secrets/traccar.yaml '["gps_tls_key"]'
    jq --raw-input --slurp . "$dir/gps.crt" | sops set --value-stdin secrets/traccar.yaml '["gps_tls_crt"]'
