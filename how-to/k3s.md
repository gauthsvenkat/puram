# How to k3s

The thinkcentres are k3s servers with embedded etcd; the thinkstation is an agent. [`modules/nixos/services/k3s/`](../modules/nixos/services/k3s/) holds the config, [`secrets/k3s.yaml`](../secrets/k3s.yaml) the join token. Every node without `services.k3s.clusterInit` joins through `vip.k3sApi` in [`flake.nix`](../flake.nix): an address Cilium announces for the API servers. `fqdns.k3s` gives the same address by name.

## Bootstrapping the first time

1. Give the first server `services.k3s.clusterInit = true;`.
2. `just nixos::deploy <first server> switch`, and wait until `systemctl status k3s` is active.
3. Put its kubeconfig in [`secrets/kubeconfig.yaml`](../secrets/kubeconfig.yaml), with the server's LAN address, and `just nixidy apply`. The VIP answers once Cilium runs.
4. Deploy the other servers one at a time, then the agent. Remove `clusterInit`, and point the kubeconfig at `fqdns.k3s`.
