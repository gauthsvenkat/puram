{
  targetCfg,

  lib,
  libAgam,
  ...
}:
let
  inherit (targetCfg) username;
in
{
  imports = [
    ../../modules/nixos/services/mullvad-vpn.nix
    ../../modules/nixos/services/syncthing.nix

    ./workstation.nix
  ];

  home-manager.users.${username} = {
    imports = [ ../../modules/home-manager/personal-apps.nix ];

    programs.firefox.policies = {
      Bookmarks = lib.mkBefore [
        (libAgam.mkFirefoxBookmark "WhatsApp" "https://web.whatsapp.com/")
      ];

      ExtensionSettings = {
        "admin@2fas.com" = libAgam.mkFirefoxExtension "2fas-two-factor-authentication";
        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = libAgam.mkFirefoxExtension "bitwarden-password-manager";
      };
    };
  };
}
