{
  flakeCfg,

  targetCfgs,

  lib,
  libAgam,
  ...
}:
let
  inherit (flakeCfg) domains;
  serverCfgs = libAgam.targetCfgsWith "sshHostKey" targetCfgs.nixos;
in
{
  # mapAttrs :: (hostname::String -> targetCfg -> knownHost) -> { hostname::String -> targetCfg } -> { hostname::String -> knownHost }
  #   where knownHost = { extraHostNames :: [ String ]; publicKey :: String }
  programs.ssh.knownHosts = lib.mapAttrs (hostName: targetCfg: {
    extraHostNames = [
      "${hostName}.${domains.headnet}"
      "${hostName}.${domains.lan}"
    ];
    publicKey = targetCfg.sshHostKey;
  }) serverCfgs;
}
