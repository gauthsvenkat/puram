{
  targetCfg,

  lib,
  pkgs,
}:
let
  inherit (targetCfg)
    deviceName
    dpi
    pollRate
    profiles
    ;
in
pkgs.writeShellApplication {
  name = "g502-apply";
  runtimeInputs = [ pkgs.libratbag ];
  text =
    let
      buttonIds = {
        thumbBack = 3;
        thumbFront = 4;
        thumbMid = 5;
        indexBack = 6;
        indexFront = 7;
        profileCycle = 8;
        tiltRight = 9;
        tiltLeft = 10;
      };

      # imap0 :: (profileId::Int -> profile -> commands::String) -> [ profile ] -> [ commands::String ]
      #   where profile = { logoColor :: String; buttons :: { role::String -> action::String } }
      # mapAttrsToList :: (role::String -> action::String -> command::String) -> { role::String -> action::String } -> [ command::String ]
      profileCommands = lib.imap0 (
        profileId: profile:
        let
          ratbagctl = "ratbagctl '${deviceName}' profile ${toString profileId}";
        in
        ''
          ${ratbagctl} dpi set ${toString dpi} --nocommit
          ${ratbagctl} rate set ${toString pollRate} --nocommit
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (
              role: action: "${ratbagctl} button ${toString buttonIds.${role}} action set ${action} --nocommit"
            ) profile.buttons
          )}
          ${ratbagctl} led 0 set mode on color ${profile.logoColor} --nocommit
        ''
      ) profiles;
    in
    ''
      ${lib.concatStrings profileCommands}
      ratbagctl '${deviceName}' profile active set 0
    '';
}
