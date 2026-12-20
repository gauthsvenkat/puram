{
  flakeCfg,
  targetCfg,

  targetCfgs,

  config,
  lib,
  ...
}:
let
  inherit (flakeCfg) router;
  inherit (targetCfg) ports zpool;
  inherit (targetCfgs.openwrt.${router}) homelab;
  # filterAttrs :: (name::String -> dataset -> Bool) -> { name::String -> dataset } -> { name::String -> dataset }
  #   where dataset = { mountpoint :: String; ... }
  # :: { name::String -> dataset }, datasets with a mount point
  datasets = lib.filterAttrs (
    _: dataset: dataset.mountpoint != null
  ) config.disko.devices.zpool.${zpool}.datasets;
  # mapAttrsToList :: (name::String -> dataset -> mountpoint::String) -> { name::String -> dataset } -> [ mountpoint::String ]
  #   where dataset = { mountpoint :: String; ... }
  mountpoints = lib.mapAttrsToList (_: dataset: dataset.mountpoint) datasets;
in
{
  services.nfs.server = {
    enable = true;
    # genAttrs :: [ mountpoint::String ] -> (mountpoint::String -> clients) -> { mountpoint::String -> clients }
    #   where clients = { subnet::String -> [ option::String ] }
    exports = lib.genAttrs mountpoints (_: {
      ${homelab.subnet} = [ "rw" ];
    });
  };

  networking.firewall.allowedTCPPorts = [ ports.nfs ];
}
