{
  flakeCfg,
  targetCfg,

  config,
  lib,
  libAgam,
  pkgs,
  ...
}:
let
  inherit (flakeCfg) vip;
  inherit (flakeCfg.k3s) ports;
  inherit (targetCfg) addresses;
  inherit (config.sops) secrets;
  cfg = config.services.k3s;
in
{
  sops.secrets = libAgam.mkSopsSecrets {
    file = ../../../../secrets/k3s.yaml;
    keys = [ "k3s_token" ];
  };

  networking.firewall = {
    allowedTCPPorts = [
      ports.ciliumHealth
      ports.kubelet
    ];
    allowedUDPPorts = [ ports.vxlan ];
  };

  services.k3s = {
    enable = true;
    nodeIP = addresses.lan;
    package = pkgs.k3s_1_36;
    serverAddr = lib.mkIf (!cfg.clusterInit) "https://${vip.k3sApi}:${toString ports.api}";
    tokenFile = secrets."k3s/k3s_token".path;
  };
}
