{
  targetCfg,

  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (targetCfg) username;
  inherit (config.home-manager.users.${username}.home) sessionVariables;
in
{
  systemd.services."claude-remote-control" =
    let
      repo = "/etc/nixos";
    in
    {
      unitConfig.ConditionPathExists = [
        "${sessionVariables.CLAUDE_CONFIG_DIR}/.credentials.json"
        "${repo}/.git"
      ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      environment = { inherit (sessionVariables) CLAUDE_CONFIG_DIR; };
      path = [
        "/run/wrappers"
        "/etc/profiles/per-user/${username}"
        "/run/current-system/sw"
      ];
      serviceConfig = {
        Restart = "always";
        RestartSec = 30;
        User = username;
        WorkingDirectory = repo;
      };
      script = ''
        exec ${lib.getExe pkgs.claude-code} remote-control \
          --capacity 5 \
          --spawn worktree
      '';
      wantedBy = [ "multi-user.target" ];
    };
}
