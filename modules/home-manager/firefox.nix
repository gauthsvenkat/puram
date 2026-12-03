{
  flakeCfg,

  libAgam,
  ...
}:
let
  inherit (flakeCfg) domains;
in
{
  programs.firefox = {
    enable = true;

    policies = {
      Bookmarks = [
        (libAgam.mkFirefoxBookmark "Calendar" "https://calendar.google.com/calendar/u/0/r")
        (libAgam.mkFirefoxBookmark "Claude" "https://claude.ai/new")
        (libAgam.mkFirefoxBookmark "Gmail" "https://mail.google.com/mail/u/0/#inbox")
        (libAgam.mkFirefoxBookmark "Homepage" "https://homepage.${domains.apex}/")
        (libAgam.mkFirefoxBookmark "NixOS Packages" "https://search.nixos.org/packages")
      ];

      ExtensionSettings = {
        "addon@darkreader.org" = libAgam.mkFirefoxExtension "darkreader";
        "harper@writewithharper.com" = libAgam.mkFirefoxExtension "private-grammar-checker-harper";
        "sponsorBlocker@ajay.app" = libAgam.mkFirefoxExtension "sponsorblock";
        "uBlock0@raymondhill.net" = libAgam.mkFirefoxExtension "ublock-origin";
        "{036a55b4-5e72-4d05-a06c-cba2dfcc134a}" = libAgam.mkFirefoxExtension "traduzir-paginas-web";
        "{762f9885-5a13-4abd-9c77-433dcd38b8fd}" = libAgam.mkFirefoxExtension "return-youtube-dislikes";
        "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = libAgam.mkFirefoxExtension "vimium-ff";
      };
    };

    profiles.default = {
      isDefault = true;
      settings = {
        "browser.download.useDownloadDir" = false;
        "browser.newtabpage.enabled" = false;
        "browser.startup.homepage" = "google.com";
        "browser.toolbars.bookmarks.visibility" = "always";
        "extensions.activeThemeID" = "firefox-compact-dark@mozilla.org";
        "general.autoScroll" = true;
        "media.eme.enabled" = true;
        "privacy.clearOnShutdown_v2.formdata" = false;
        "sidebar.revamp" = true;
        "sidebar.verticalTabs" = true;
        "sidebar.visibility" = "expand-on-hover";
        "ui.key.menuAccessKeyFocuses" = false;
      };
    };
  };
}
