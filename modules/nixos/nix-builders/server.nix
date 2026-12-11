{ flakeCfg, ... }:
{
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  nix.sshServe = {
    enable = true;
    keys = flakeCfg.workstationKeys;
    protocol = "ssh-ng";
    trusted = true;
  };
}
