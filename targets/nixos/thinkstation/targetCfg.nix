rec {
  hostname = "thinkstation";
  system = "x86_64-linux";
  username = "ando";
  homeDirectory = "/home/${username}";
  gitEmail = "gauthsvenkat@gmail.com";
  sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHyqfz//DRqf6h9cSV9IR7mWl8QI6uVczqB9E6atRND8 root@thinkstation";

  zpool = "tank";

  addresses.lan = "192.168.20.5";
  mac = "00:00:5e:00:53:01";

  builder = {
    maxJobs = 12;
    speedFactor = 2;
  };

  ports = {
    atticd = 8080;
    nfs = 2049;
  };

  healthcheck = rec {
    interval = 60;
    timeout = 3 * interval;
    grace = interval;
  };
}
