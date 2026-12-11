rec {
  hostname = "thinkcentre-2";
  system = "x86_64-linux";
  username = "ando";
  homeDirectory = "/home/${username}";
  gitEmail = "gauthsvenkat@gmail.com";
  sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHjkEJwgQKJlcn4NHWDperkSUnF67S//3w4qMGJ0bXx4 root@thinkcentre-2";

  addresses.lan = "192.168.20.7";
  mac = "00:00:5e:00:53:01";

  builder = {
    maxJobs = 6;
    speedFactor = 1;
  };

  healthcheck = rec {
    interval = 60;
    timeout = 3 * interval;
    grace = interval;
  };
}
