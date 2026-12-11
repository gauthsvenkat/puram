{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.claude-code;
in
{
  home = {
    sessionVariables.CLAUDE_CONFIG_DIR = cfg.configDir;

    file."${cfg.configDir}/keybindings.json".text = lib.generators.toJSON { } {
      bindings = [
        {
          context = "Chat";
          bindings.tab = "voice:pushToTalk";
        }
      ];
    };
  };

  programs = {
    claude-code = {
      enable = true;

      context = ../../assets/configs/AGENTS.md;

      mcpServers.context7 = {
        type = "http";
        url = "https://mcp.context7.com/mcp";
      };

      settings = {
        attribution = false;
        autoMemoryEnabled = false;
        editorMode = "vim";
        env.DISABLE_TELEMETRY = "1";
        theme = "dark";

        voice = {
          enabled = true;
          autoSubmit = false;
          mode = "hold";
        };
      };
    };

    git.ignores = [
      ".claude/"
      "CLAUDE.local.md"
    ];

    zsh.shellAliases =
      let
        pkg = lib.getExe pkgs.claude-code;
      in
      {
        cl = pkg;
        clm = "${pkg} --model";
        clr = "${pkg} --resume";
      };
  };
}
