# How to Traccar

[Traccar](https://www.traccar.org) runs on the host named by `servers.tracker` in [`flake.nix`](../flake.nix). The web UI is `traccar.<domain>`, on the headnet only. The motorcycle's Teltonika FTC880 tracker sends to `gps.<domain>:80`, over TLS.

## Traccar

### First login

Login is through Pocket ID; the `admins` group gets administrator rights. An empty database shows a registration form: skip it and open `https://traccar.<domain>/api/session/openid/auth`.

### Tracker and server settings

OpenTofu manages the tracker and the server settings, in [`modules/terranix/traccar.nix`](../modules/terranix/traccar.nix), with the [traccar provider](https://github.com/gauthsvenkat/terraform-provider-traccar). The tracker's IMEI and model are in [`targetCfg.nix`](../targets/terranix/infra/targetCfg.nix). Apply with `just tf apply`.

The provider uses an API token in `TF_VAR_traccar_token` in `secrets/tofu.yaml`. To replace it, make a token under Settings > Preferences > Token, copy it, and run:

```sh
wl-paste --no-newline | jq -Rs . | sops set --value-stdin secrets/tofu.yaml '["TF_VAR_traccar_token"]'
```

### Tracker connection

[ghostunnel](https://github.com/ghostunnel/ghostunnel) ends the tracker's TLS on port 80 and passes the data to Traccar on `127.0.0.1:5027`. It accepts only a client with the tracker's certificate.

Port 80, because the current SIM's network drops the server's replies on 5027; other ports are untested. Caddy has no HTTP redirect on this host, to keep the port free.

### Certificates

The tracker trusts one private root, valid until year 2100. The root signs the server certificate for `gps.<domain>`.

The server trusts one certificate: the tracker's own, self-signed, valid until year 2100. Its key is on the tracker only.

#### Bootstrap (or to replace the root CA or the tracker's certificate)

1. Run `just secrets create-gps-ca`. It makes a new root and a server certificate from it. Skip this to replace only the tracker's certificate.
2. Run `just secrets create-tracker-cert`. It makes the tracker's certificate and key, and puts them with the root certificate in `$XDG_RUNTIME_DIR/tracker-tls`.
3. Upload all three in TCT under Device status > TLS certificate file management > Primary server certificate. An upload replaces all certificates on the tracker.

   | Slot | File |
   |---|---|
   | Records server certificate | `root.crt` |
   | Device certificate | `tracker.crt` |
   | Device private key | `tracker.pem.key` |

4. Deploy.
5. [Optional] Delete `$XDG_RUNTIME_DIR/tracker-tls` and the copies of the files.

#### Renew the server certificate

Run `just secrets renew-gps-cert` and deploy tracker VM.

## Tracker

The tracker is configured over USB with Teltonika's Windows-only Telematics Configuration Tool (TCT), run in a Windows 11 VM.

### Windows 11 VM

[quickemu](https://github.com/quickemu-project/quickemu) creates and runs the VM:

```
mkdir -p ~/Downloads/VMs && cd ~/Downloads/VMs
nix shell nixpkgs#quickemu -c quickget windows 11
```

If Microsoft or fedorapeople.org blocks the download, get the files with a browser and save them under the names in `windows-11.conf`:

- `windows-11/windows-11.iso` from [microsoft.com](https://www.microsoft.com/en-us/software-download/windows11)
- `windows-11/virtio-win.iso` from [fedorapeople.org](https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/stable-virtio/virtio-win.iso)

Start it with `nix shell nixpkgs#quickemu -c quickemu --vm windows-11.conf`. The install is unattended and logs in as `Quickemu` / `quickemu`.

For SSH from the host (`ssh -p 22220 Quickemu@localhost`), run in an admin PowerShell in the VM:

```
Add-WindowsCapability -Online -Name (Get-WindowsCapability -Online -Name OpenSSH.Server*).Name
Set-Service sshd -StartupType Automatic; Start-Service sshd
New-NetFirewallRule -Name sshd-vm -DisplayName sshd-vm -Direction Inbound -Protocol TCP -LocalPort 22 -Action Allow -Profile Any
```

### Drivers and TCT

Install in the VM:

1. [Teltonika COM port driver](https://wiki.teltonika-gps.com/view/Special:Redirect/file/TeltonikaCOMDriver.zip): run `TeltonikaCOMDriver.exe`.
2. [TCT](https://github.com/teltonika-telematics/tct/releases), as admin. The publisher must be TELTONIKA TELEMATICS.

### Connect the tracker

Plug the tracker's USB-C port into the host. USB power is enough for configuration; the modem also needs a charged battery or a 10-30 V supply. Give QEMU access to the device and attach it to the running VM:

```
sudo setfacl -m u:$(whoami):rw /dev/bus/usb/<bus>/<device>
echo "device_add usb-host,hostbus=<bus>,hostaddr=<device>,id=tracker,bus=spicepass.0" \
  | socat - UNIX-CONNECT:windows-11/windows-11-monitor.socket
```

> [!NOTE]
> On Linux the tracker shows as `/dev/ttyACM0` and `/dev/ttyACM1`, but it does not answer text commands there.

`lsusb -d 0e8d:0023` gives the bus and device numbers. Both steps are lost when the tracker is unplugged. Windows then shows a USB Modem Port and a USB Debug Port.

### Configuration

> [!NOTE]
> Save the device's configuration to a file before a change.

The `.cfg` file is gzip-compressed text: one line of `id:value` pairs, separated by `;`. To read it: `zcat <file>.cfg | tr ';' '\n'`.

Changes from the factory configuration (firmware 3.7.3), IDs from the [parameter list](https://wiki.teltonika-gps.com/view/FTC880_Parameter_List):

| ID | Setting | Factory | Set |
|---|---|---|---|
| `102` | Power saving mode | 0 (off) | 3 (online sleep) |
| `105` | Ignition on above | 13.2 V | 13.8 V |
| `108` | LEDs | 1 (on) | 0 (off) |
| `2004` | Server domain | empty | `gps.<domain>` |
| `2005` | Server port | 0 | 80 |
| `2020` | Server encryption | none | TLS/DTLS |
| `3004` | SMS password | empty | set |
| `4000`-`4002` | Authorised numbers | empty | owner, partner, backup |
| `10050`, `10150` | Moving: record every, home and roaming | 300 s | 30 s |
| `10055`, `10155` | Moving: send every, home and roaming | 120 s | 30 s |
| `13003` | FOTA WEB | 1 (on) | 0 (off) |
| `1011300` | Backup battery level priority | 0 (off) | 1 (low) |
| `1024600` | Towing priority | 0 (off) | 2 (high) |
| `1024900` | Jamming priority | 0 (off) | 2 (high) |
| `1025200` | Unplug priority | 0 (off) | 2 (high) |

Parameters can also be changed with [commands](https://wiki.teltonika-gps.com/view/FTC880_SMS/GPRS_Command_List), from Traccar or by SMS.

TODO:

- Shorter sleep timeout (`103`, now 120 min).
- Jamming off (`1024900`): lot of false alarms.
- Deep sleep (`102` = 4) for winter?
- Alerts for power cut and towing.

### Firmware

Decision (2026-11): keep main firmware 3.7.3 and DTB firmware `FTC880_23_78_16.7.5`; don't press Update in TCT.

- 3.7.3 is the newest recommended main firmware for the FTC880 ([firmware versions](https://wiki.teltonika-gps.com/view/Firmware_versions)).
- Teltonika doesn't seem to document what DTB update changes are.
- It is not clear whether a firmware update can be undone; see the [downgrade policy](https://wiki.teltonika-gps.com/view/Device_Firmware_Update).

Revisit when the [changelog](https://wiki.teltonika-gps.com/view/FTC880_Firmware_Changelog) has something interesting for us.
