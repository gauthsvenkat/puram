{ config, libAgam, ... }:
let
  inherit (config) sops;
in
{
  sops = {
    secrets = libAgam.mkSopsSecrets {
      file = ../../../secrets/wifi.yaml;
      keys = [
        "home_wifi_psk"
        "home_wifi_ssid"
      ];
    };
    templates."wifi_env" = {
      content = ''
        WIFI_SSID=${sops.placeholder."wifi/home_wifi_ssid"}
        WIFI_PASSWORD=${sops.placeholder."wifi/home_wifi_psk"}
      '';
      restartUnits = [ "NetworkManager-ensure-profiles.service" ];
    };
  };

  networking.networkmanager.ensureProfiles = {
    environmentFiles = [ sops.templates."wifi_env".path ];
    profiles."home-wifi" = {
      connection = {
        id = "home";
        type = "wifi";
      };
      wifi.ssid = "$WIFI_SSID";
      wifi-security = {
        key-mgmt = "wpa-psk";
        psk = "$WIFI_PASSWORD";
      };
    };
  };
}
