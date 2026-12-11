set working-directory := '..'

edit file:
    sops edit {{ file }}

view file:
    sops decrypt {{ file }}

rekey:
    #!/usr/bin/env bash
    set -euo pipefail
    for f in secrets/*.yaml; do sops updatekeys --yes "$f"; done

copy file:
    #!/usr/bin/env bash
    set -euo pipefail
    json=$(just terranix::tf output -json {{ file_stem(file) }})
    keys=$(jq --raw-output 'keys[]' <<<"$json")
    for key in $keys; do
      jq --arg key "$key" '.[$key]' <<<"$json" |
        sops set --value-stdin {{ file }} "[\"$key\"]"
    done

rotate address file: && (copy file)
    just terranix::tf apply -replace={{ address }}

[private]
set-file file key value-file:
    jq --raw-input --slurp . "{{ value-file }}" | sops set --value-stdin {{ file }} '["{{ key }}"]'

private-dir := '''
    set -euo pipefail
    umask 077
    dir=$XDG_RUNTIME_DIR/tracker-tls
    mkdir -p "$dir"
'''
gps-ca-secrets := 'secrets/gps-ca.yaml'
traccar-secrets := 'secrets/traccar.yaml'

create-gps-ca: && renew-gps-cert
    #!/usr/bin/env bash
    {{ private-dir }}

    openssl req -x509 -newkey rsa:2048 -noenc -not_after 21000101000000Z \
      -keyout "$dir/root.key" -out "$dir/root.crt" -subj "/CN=Agam Root CA" \
      -addext "basicConstraints=critical,CA:TRUE,pathlen:1" \
      -addext "keyUsage=critical,keyCertSign,cRLSign"

    jq --null-input --rawfile key "$dir/root.key" --rawfile crt "$dir/root.crt" \
      '{root_ca_key: $key, root_ca_crt: $crt}' |
      sops encrypt --filename-override {{ gps-ca-secrets }} \
        --input-type json --output-type yaml --output {{ gps-ca-secrets }}

renew-gps-cert:
    #!/usr/bin/env bash
    {{ private-dir }}

    fqdn=gps.example.com

    sops decrypt --extract '["root_ca_key"]' {{ gps-ca-secrets }} > "$dir/root.key"
    sops decrypt --extract '["root_ca_crt"]' {{ gps-ca-secrets }} > "$dir/root.crt"

    openssl req -x509 -newkey rsa:2048 -noenc -days 365 \
      -CA "$dir/root.crt" -CAkey "$dir/root.key" \
      -out "$dir/gps.crt" -keyout "$dir/gps.key" -subj "/CN=$fqdn" \
      -addext "subjectAltName=DNS:$fqdn" \
      -addext "basicConstraints=critical,CA:FALSE" \
      -addext "keyUsage=critical,digitalSignature,keyEncipherment" \
      -addext "extendedKeyUsage=serverAuth"

    just secrets::set-file {{ traccar-secrets }} gps_tls_key "$dir/gps.key"
    just secrets::set-file {{ traccar-secrets }} gps_tls_crt "$dir/gps.crt"

create-tracker-cert:
    #!/usr/bin/env bash
    {{ private-dir }}

    openssl req -x509 -newkey rsa:2048 -noenc -not_after 21000101000000Z \
      -out "$dir/tracker.crt" -keyout "$dir/tracker.pem.key" -subj "/CN=ftc880" \
      -addext "basicConstraints=critical,CA:FALSE" \
      -addext "keyUsage=critical,digitalSignature" \
      -addext "extendedKeyUsage=clientAuth"

    # Extract gps's root CA certificate to make it easier to copy to the tracker.
    sops decrypt --extract '["root_ca_crt"]' {{ gps-ca-secrets }} > "$dir/root.crt"

    just secrets::set-file {{ traccar-secrets }} tracker_tls_crt "$dir/tracker.crt"
