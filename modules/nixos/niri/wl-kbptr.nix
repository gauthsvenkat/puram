{
  targetCfg,

  lib,
  pkgs,
  ...
}:
let
  inherit (targetCfg) username;
in
{
  home-manager.users.${username} = {
    programs.niri.settings.binds =
      let
        wl-kbptr = lib.getExe pkgs.wl-kbptr;
      in
      {
        "Mod+S".action.spawn = [
          wl-kbptr
          "-o"
          "modes=tile,bisect"
        ];
        "Mod+Shift+S".action.spawn = [
          wl-kbptr
          "-o"
          "modes=floating,bisect"
          "-o"
          "mode_floating.source=detect"
        ];
      };

    xdg.configFile."wl-kbptr/config".text = ''
      [general]
      home_row_keys=asdfjkl;uoi
    '';
  };
}
