{
  targetCfg,

  lib,
  libAgam,
  pkgs,
  ...
}:
let
  inherit (targetCfg) username;
in
{
  imports = [
    ../../../bases/nixos/laptop.nix
    ../../../bases/nixos/niri.nix

    ./disko-config.nix
    ./hardware-configuration.nix
    ./monitors.nix
  ];

  programs = {
    _1password.enable = true;

    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ username ];
    };
  };

  home-manager.users.${username} = {
    home.packages = with pkgs; [
      glab
      go-task
      hurl
      k9s
      kubectx
      kubernetes-helm
      # Needed to build psycopg2 from source for work-api.
      libpq.pg_config
      nodejs
      slack
      terraform
      tflint
      thunderbird
      vault

      (google-cloud-sdk.withExtraComponents [
        google-cloud-sdk.components.gke-gcloud-auth-plugin
        google-cloud-sdk.components.kubectl
      ])
    ];

    programs = {
      firefox.policies = {
        Bookmarks = lib.mkAfter [
          (libAgam.mkFirefoxBookmark "GitLab" "https://gitlab.com/")
          (libAgam.mkFirefoxBookmark "Vault" "https://vault.work.example/ui/")
          (libAgam.mkFirefoxBookmark "Jira" "https://work.atlassian.net/jira/software/projects/WORK/boards/1")
          (libAgam.mkFirefoxBookmark "ArgoCD" "https://argocd.work.example/applications?proj=work-services")
          (libAgam.mkFirefoxBookmark "Cloud console" "https://console.cloud.google.com/welcome?project=work-project")
        ];

        ExtensionSettings."{d634138d-c276-4fc8-924b-40a0ea21d284}" =
          libAgam.mkFirefoxExtension "1password-x-password-manager";
      };

      starship.settings.gcloud.disabled = true;
    };
  };

  services = {
    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    printing.enable = true;

    tlp.settings = {
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
    };
  };

  # Resume after sleep degrades rx in wifi driver.
  # HACK: Reload wifi driver after resume to clear degraded rx.
  # remove when fixed upstream: https://bugzilla.kernel.org/show_bug.cgi?id=220438
  systemd.services."ath11k-resume" =
    let
      modprobe = lib.getExe' pkgs.kmod "modprobe";
    in
    {
      after = [ "suspend.target" ];
      description = "Reload ath11k wifi after resume";
      serviceConfig = {
        ExecStart = [
          "${modprobe} -r ath11k_pci"
          "${modprobe} ath11k_pci"
        ];
        TimeoutSec = 30;
        Type = "oneshot";
      };
      wantedBy = [ "suspend.target" ];
    };
}
