{
  targetCfg,

  config,
  libAgam,
  ...
}:
let
  inherit (targetCfg) username;
  inherit (config.sops) secrets;
in
{
  sops.secrets = libAgam.mkSopsSecrets {
    file = ../../../secrets/user.yaml;
    keys = [ "user_hashed_password" ];
    options.neededForUsers = true;
  };

  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    hashedPasswordFile = secrets."user/user_hashed_password".path;
  };
}
