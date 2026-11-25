rec {
  hostname = "raspi400";
  system = "aarch64-linux";
  username = "ando";
  homeDirectory = "/home/${username}";
  gitEmail = "gauthsvenkat@gmail.com";
  sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPYeixPiKnt11b9njX3kWUZGbFI9hdJwPoMo6Zadnvuc root@raspi400";
  addresses = {
    headnet = "100.64.0.8";
    lan = "192.168.20.4";
  };
  mac = "00:00:5e:00:53:01";

  healthcheck = rec {
    interval = 60;
    timeout = 3 * interval;
    grace = interval;
    guardUrl = "http://127.0.0.1:${toString ports.gatus}/health";
  };

  ports.gatus = 8080;
}
