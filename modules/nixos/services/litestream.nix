{ lib, ... }:
{
  services.litestream = {
    enable = true;
    # TODO: validate the replicas periodically; replication can stop silently while the app keeps running.
    # https://litestream.io/reference/config/#validation
    settings.snapshot.retention = "168h";
  };

  # Litestream runs as root, so one instance can reach every app's database.
  # Upstream's own unit runs as root too: https://github.com/benbjohnson/litestream/blob/main/etc/litestream.service
  systemd.services.litestream.serviceConfig = {
    User = lib.mkForce "root";
    Group = lib.mkForce "root";
    # Of root's powers, only
    # - `chown` (hand files back),
    # - `dac_override` (read and write the apps' files),
    # - `fowner` (set their modes).
    # Without the rest, it can't undo the restrictions below.
    # https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#CapabilityBoundingSet=
    CapabilityBoundingSet = [
      "CAP_CHOWN"
      "CAP_DAC_OVERRIDE"
      "CAP_FOWNER"
    ];
    # The whole filesystem is read-only to it, except the databases it replicates (`ReadWritePaths`).
    # https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#ProtectSystem=
    ProtectSystem = "strict";
    # Makes the host key that sops decrypts with, and the other services' secrets and credentials,
    # inaccessible. Its `EnvironmentFile` still works: systemd reads it before hiding anything.
    # https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=
    InaccessiblePaths = [
      "-/etc/ssh"
      "-/run/credentials"
      "-/run/secrets-for-users.d"
      "-/run/secrets.d"
    ];
  };
}
