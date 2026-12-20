# 03 - SD Payload: Services, Configuration, and Binaries

## Services overview

| Service | Port | Auth | Started by |
|---|---|---|---|
| Dropbear SSH | TCP 2222 | key-only | `start.sh` (`dropbearmulti`) |
| RTSP H.265 high (1080p) | TCP 554 | Digest | `h264grabber` + `rRTSPServer` |
| RTSP H.264 low (640x360) | TCP 8554 | Digest | `h264grabber` + `rRTSPServer` |
| ONVIF / PTZ (SOAP) | TCP 80 | **no auth** | `onvif/onvif-start.sh` + busybox httpd |
| SD recording web | TCP 8080 | Basic | `bin/rec-web.sh` (busybox httpd) |
| MQTT motion events | outbound to broker | MQTT user | `bin/mqtt-motion.sh` |

All five ports above are **LAN/VPN only** - never forward them to the internet.

## `rtsp/start.sh` sequence

1. Reads RTSP credentials from `etc/rtsp.conf` (optional, recommended).
2. Runs the **cloud warm-up** (see `docs/06`): waits for `mp4record` to stall in the futex wait, then starts `cloud` + `p2p_tnp` **fresh** until the recorder initialization completes, after which `cloud-off.sh` turns them off again.
3. Copies `etc/hosts.block` to `/etc/hosts` so YI cloud/P2P domains point to `127.0.0.1`.
4. Starts Dropbear SSH on port 2222 (key-only; ed25519 host key regenerated on each boot in `/tmp/dropbear`).
5. Waits for the stock encoder app (`oss`) to run.
6. Starts `h264grabber` in high & low modes (with `ulimit -s 8192`), then `rRTSPServer` on ports 554 and 8554 with Digest auth.
7. Starts ONVIF (`onvif/onvif-start.sh`) on port 80.
8. Sets the SD recorder to **DETECT** mode (`ipc_cmd -v DETECT`) - clips are created only on motion - and runs `record-cleanup.sh` hourly.
9. Starts `mqtt-motion.sh` if `etc/mqtt.conf` exists.
10. Starts `rec-web.sh` (SD recording web browser).
11. Runs `time-sync.sh` for the clock.

## Configuration files (`rtsp/etc/`)

| File | Contents |
|---|---|
| `rtsp.conf` | `RTSP_USER`, `RTSP_PASS` - used by rRTSPServer and basic auth on web port 8080. Copy from `.example`. |
| `mqtt.conf` | `BROKER`, `PORT`, `PREFIX`, optional `MQTT_USER`, `MQTT_PASS`. Copy from `.example`. |
| `web.conf` | `WEB_PORT=8080`. |
| `record.conf` | `KEEP_DAYS=7` - SD recording retention. |
| `hosts.block` | List of YI cloud/P2P domains mapped to `127.0.0.1`. |
| `mime.types` | Minimal MIME map for httpd. |
| `ptz_presets.conf` | PTZ presets `N=NAME,X,Y` (slot 0 = Home). |
| `authorized_keys` | Public SSH key(s) (see `authorized_keys.example`). |

## Binaries & libraries you must provide yourself

This repo contains only scripts, configuration, and documentation. The following binaries are **not** included (they belong to the firmware/third-party projects). Extract them from your own camera's firmware dump or a matching community release (e.g. `roleoroleo/yi-hack-MStar` GPL-3.0 for the h305r, `roleoroleo/onvif_simple_server` GPL-3.0):

```
rtsp/bin/
  busybox_yh            busybox from the firmware (find, httpd, ntpd, etc.)
  dropbearmulti         Dropbear SSH (server + dropbearkey)
  h264grabber           high stream grabber (from yi-hack)
  h264grabber2          backup grabber
  rRTSPServer           RTSP server (from yi-hack)
  rtsp_server_yi        alternative RTSP server
  ipc_cmd               vendor control utility (PTZ, recorder)
  mosquitto_pub         MQTT client + lib/libmosquitto.so.1
rtsp/lib/
  libcrypt.so.1, libutil.so.1   from the camera rootfs
  libmosquitto.so.1             from yi-hack
rtsp/onvif/
  onvif_simple_server   (CGI) + onvif_simple_server.conf
  www/onvif/            XML responses & service definitions (.xml.gz) from the onvif_simple_server package
```

Without these binaries the scripts cannot run. Do not copy binaries from someone else's camera; extract them from your own device.

## Credentials & examples

- Copy `etc/rtsp.conf.example` -> `etc/rtsp.conf`, replace the password with a long random string.
- Copy `etc/mqtt.conf.example` -> `etc/mqtt.conf`, fill in broker & a dedicated MQTT user.
- Copy `onvif/onvif_simple_server.conf.example` -> `onvif/onvif_simple_server.conf`, **replace `CAMERA_IP`** with your camera's IP (used in the ONVIF profile URL).
- Copy `authorized_keys.example` -> `authorized_keys`, add your SSH public key(s).

## PTZ: why closed-loop correction

On the h305r the vendor command `ipc_cmd`:

- `-j/-J` (relative move) is inconsistent: the X axis direction is inverted and the Y scale differs, so moves miss the target.
- `-g` reads the absolute X,Y position (degrees).
- Display directions: `LEFT` increases X; `UP` decreases Y.

Therefore:

- `bin/ptz-rel.sh DX DY` reads the position, computes an absolute target, then calls `ptz-abs.sh`.
- `bin/ptz-abs.sh X Y` iterates: read position (`-g`), compute error, send a corrected relative step (`-J`), repeat until within +/-3 degrees (max 20 iterations), then `-m STOP`.
- `bin/ptz_presets.sh` stores presets on the SD card (`etc/ptz_presets.conf`) and is used by ONVIF (`GetPresets`, `GotoPreset`, `SetPreset`, `RemovePreset`, Home).

The +/-8 degree dashboard buttons are handled in Home Assistant (see `docs/04`).

## Cloud/P2P off

- `etc/hosts.block` points YI cloud/P2P domains to `127.0.0.1`.
- `bin/cloud-off.sh` runs every 15 seconds: removes the `process:[cloud]` and `process:[p2p_tnp]` entries from `/home/app/wp_cmd` (the list restarted by `watch_process`), then kills `cloud`, `p2p_tnp`, and `cloudAPI`. The original file is backed up to `rtsp/backup/wp_cmd.orig`.

## Clock sync without cloud

- The camera has no RTC battery. `bin/time-sync.sh`:
  - at boot restores the last timestamp from `etc/last_time` if the clock is before 2020,
  - tries NTP to the router (`NTP_ROUTER` in the script, default `192.168.1.1` - **change it to your router**) then `pool.ntp.org`,
  - saves the clock every 5 minutes and re-syncs hourly.

## MQTT events

`bin/mqtt-motion.sh` polls `/tmp/debug_alarm.txt` (the firmware rewrites that file, so `tail -f` is unreliable) and publishes:

- `$PREFIX/motion` -> `start` / `stop` (retained)
- `$PREFIX/status` -> `online` / `offline` (retained + LWT on exit)
- `$PREFIX/record/file` -> path of the newest clip
- automatic Home Assistant discovery under `homeassistant/.../config`

Events are deduplicated by log line and timestamp so a rewound log does not replay old events.

## Copying files to the camera

The camera has no `scp`/`sftp`. Two ways:

1. **SD card from the laptop** - easiest for the initial install.
2. **Over SSH** - send the file as base64 and decode on the camera:
   ```sh
   ssh -i ~/.ssh/yi_dome_max -p 2222 root@192.168.1.50 \
     "base64 -d > /tmp/sd/rtsp/start.sh" < start.sh
   ```
   (Make sure the file uses LF; `chmod +x` if needed.)

Note: the camera lacks `pkill`, `head`, `od`; use `kill PID`, `sed`, `awk`, `base64` instead.
