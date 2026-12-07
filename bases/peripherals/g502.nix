{
  targetCfg,

  lib,
  pkgs,
}:
let
  inherit (targetCfg) buttonIds devicePattern;
in
pkgs.writeShellApplication {
  name = "g502-apply";
  runtimeInputs = [ pkgs.libratbag ];
  text =
    let
      dpi = 1200;
      pollRate = 125;

      profiles = [
        {
          # default
          thumbBack = "macro +KEY_LEFTCTRL +KEY_LEFTSHIFT KEY_TAB -KEY_LEFTSHIFT -KEY_LEFTCTRL";
          thumbFront = "macro +KEY_LEFTCTRL KEY_TAB -KEY_LEFTCTRL";
          thumbMid = "macro +KEY_LEFTCTRL KEY_W -KEY_LEFTCTRL";
          indexBack = "macro KEY_SYSRQ";
          indexFront = "button 3";
          profileCycle = "special profile-cycle-up";
          tiltRight = "macro +KEY_LEFTALT KEY_L -KEY_LEFTALT";
          tiltLeft = "macro +KEY_LEFTALT KEY_H -KEY_LEFTALT";
        }
        {
          # gaming
          thumbBack = "macro KEY_KP1";
          thumbFront = "macro KEY_KP2";
          thumbMid = "macro KEY_KP3";
          indexBack = "macro KEY_KP7";
          indexFront = "macro KEY_KP9";
          profileCycle = "special profile-cycle-up";
          tiltRight = "special wheel-right";
          tiltLeft = "special wheel-left";
        }
      ];

      # imap0 :: (profileId::Int -> buttons -> commands::String) -> [ buttons ] -> [ commands::String ]
      #   where buttons = { role::String -> action::String }
      # mapAttrsToList :: (role::String -> action::String -> command::String) -> { role::String -> action::String } -> [ command::String ]
      profileCommands = lib.imap0 (
        profileId: buttons:
        let
          ratbagctl = ''ratbagctl "$device" profile ${toString profileId}'';
        in
        ''
          ${ratbagctl} enable --nocommit
          ${ratbagctl} resolution 0 dpi set ${toString dpi} --nocommit
          ${ratbagctl} resolution active set 0 --nocommit
          ${ratbagctl} resolution default set 0 --nocommit
          ${ratbagctl} rate set ${toString pollRate} --nocommit
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (
              role: action: "${ratbagctl} button ${toString buttonIds.${role}} action set ${action} --nocommit"
            ) buttons
          )}
        ''
      ) profiles;
    in
    ''
      device=$(ratbagctl list | grep -E -m1 '${devicePattern}' | cut -d: -f1)

      ${lib.concatStrings profileCommands}
      ratbagctl "$device" profile active set 0
    '';
}
