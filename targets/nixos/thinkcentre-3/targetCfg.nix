rec {
  hostname = "thinkcentre-3";
  system = "x86_64-linux";
  username = "ando";
  homeDirectory = "/home/${username}";
  gitEmail = "gauthsvenkat@gmail.com";
  sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIWcyFIiWf+FupZbDa+jrMUptosAwegLgo3uerp3Fv/F root@thinkcentre-3";

  addresses.lan = "192.168.20.8";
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
