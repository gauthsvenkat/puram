rec {
  hostname = "thinkcentre-1";
  system = "x86_64-linux";
  username = "ando";
  homeDirectory = "/home/${username}";
  gitEmail = "gauthsvenkat@gmail.com";
  sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNroCkLZ6KaaLcCuj2loPaZuZDB/x6LFtCcmmxiyI4x root@thinkcentre-1";

  addresses.lan = "192.168.20.6";
  mac = "00:00:5e:00:53:01";

  healthcheck = rec {
    interval = 60;
    timeout = 3 * interval;
    grace = interval;
  };
}
