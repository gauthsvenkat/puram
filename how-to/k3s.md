# How to k3s

The thinkcentres are k3s servers with embedded etcd; the thinkstation is an agent. [`modules/nixos/services/k3s/`](../modules/nixos/services/k3s/) holds the config, [`secrets/k3s.yaml`](../secrets/k3s.yaml) the join token. Every node without `services.k3s.clusterInit` joins through `nixosCfg.k3s.apiHost` in [`flake/nixos.nix`](../flake/nixos.nix).

## Bootstrapping the first time

1. Give the first server `services.k3s.clusterInit = true;` and point `apiHost` at its LAN address.
2. `just nixos::deploy <first server> switch`, and wait until `systemctl status k3s` is active.
3. Deploy the other servers one at a time, then the agent.
