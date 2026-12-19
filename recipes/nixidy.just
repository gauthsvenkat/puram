set working-directory := '..'

cluster := 'homelab'

build:
    nixidy build .#{{ cluster }} --no-link --print-out-paths

apply:
    sops exec-file --no-fifo secrets/kubeconfig.yaml 'KUBECONFIG={} nixidy apply .#{{ cluster }}'

k9s *args:
    @sops exec-file --no-fifo secrets/kubeconfig.yaml 'KUBECONFIG={} k9s {{ args }}'

kubectl *args:
    @sops exec-file --no-fifo secrets/kubeconfig.yaml 'KUBECONFIG={} kubectl {{ args }}'
