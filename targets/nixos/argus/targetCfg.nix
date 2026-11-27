rec {
  hostname = "argus";
  system = "aarch64-linux";
  username = "ando";
  homeDirectory = "/home/${username}";
  gitEmail = "gauthsvenkat@gmail.com";
  sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINjjjiysjpHkHqmnDI682F9E5UHhpFTsafikmk6wxwAK root@argus";
  addresses = {
    headnet = "100.64.0.9";
    vcn = "10.0.0.11";
  };

  healthcheck = rec {
    interval = 60;
    timeout = 3 * interval;
    grace = interval;
    guardUrl = "http://127.0.0.1:${toString ports.traccar}/api/health";
  };

  ports = {
    traccar = 8082;
    traccar-teltonika = 5027;
    traccar-teltonika-tls = 80;
  };
}
