# YI Dome Max (h305r) Local

Documentation and scripts to run the **YI Dome Max (h305r)** camera - shown in the YI IoT app as the **YI IoT Max Model 01** series - fully **locally, without the YI cloud**: RTSP live view, ONVIF control with precise PTZ, MQTT motion events, SD card recording, Home Assistant integration, and remote access through Tailscale.

> **Status:** working on firmware `8.0.00.54B_201904221003` (April 2019), board `Cloud39EV2_AK3918E80PIN_MNBD`, SoC Anyka `AK3918EN080`. Everything is reversible and needs no soldering or extra hardware.

## Features

| Feature | Status | Notes |
|---|---|---|
| RTSP live view H.265 1080p | Yes | `:554/ch0_0.h264` (Digest auth) |
| RTSP live view H.264 640x360 | Yes | `:8554/ch0_1.h264` - lightweight for phones/HA |
| ONVIF + PTZ | Yes | `:80`, absolute/relative move with closed-loop correction |
| MQTT motion events | Yes | Automatic Home Assistant MQTT discovery |
| Motion-triggered SD recording | Yes | `/tmp/sd/record/`, 7-day retention |
| SD recording browser | Yes | HTTP `:8080` with basic auth |
| YI cloud/P2P disabled | Yes | Domains blocked via `/etc/hosts` + filtered `wp_cmd` |
| Clock sync without cloud | Yes | Restores last saved time + NTP |
| Camera SSH | Yes | Dropbear `:2222`, key-only (no password) |
| Home Assistant + gallery | Yes | Dashboard, camera, Camera Gallery card, media `yi-recordings` |
| Remote access | Yes | Tailscale, no port-forwarding to the internet |

## Architecture

```
YI Dome Max (h305r) camera                     Laptop / home server
+-------------------------------------+       +----------------------------------+
| Stock firmware + payload on SD card |       | Home Assistant (VirtualBox VM)   |
|                                     |       |  |- MQTT broker                  |
|  /tmp/sd/test/factory_test.sh ------+ auto- |  |- ONVIF / RTSP integration      |
|  /tmp/sd/rtsp/start.sh              | start |  |- Dashboard + recording gallery |
|    |- Dropbear SSH :2222            |       |  +- Media /media/yi-recordings    |
|    |- RTSP :554 & :8554             |<------|                                  |
|    |- ONVIF :80                     |       | Tailscale -- family phones       |
|    |- Recording web :8080           |       |                                  |
|    +- MQTT motion events -----------+------>| Recording sync task (10 min)     |
|  SD recorder (mp4record)            |       |  +- SSH to camera & HAOS         |
|  YI cloud blocked                   |       +----------------------------------+
+-------------------------------------+
```

The camera is **self-contained**: it keeps recording to SD and serving RTSP/ONVIF even when the laptop is off. Home Assistant and remote access need the laptop/server running.

## Repository layout

```
+-- docs/
|   +-- 01-device-and-firmware.md      hardware identity, firmware, background research
|   +-- 02-sd-autostart-mechanism.md   why a payload on the SD card runs at boot
|   +-- 03-sd-payload.md               payload contents, services, config, required binaries
|   +-- 04-home-assistant.md           MQTT, ONVIF, PTZ, dashboard, gallery
|   +-- 05-remote-access.md            Tailscale, network security
|   +-- 06-recordings-and-troubleshooting.md   SD recording issues & fixes
|   +-- 07-security-and-redaction.md   security notes & redacted data list
+-- CREDITS.md                         attribution, file provenance, third-party licenses
+-- payload/
|   +-- test/factory_test.sh           SD autostart trigger
|   +-- rtsp/                          start.sh, bin/*.sh, onvif, etc/*.example
|   +-- firmware-dump/                 (optional) firmware dump via Factory mode
+-- homeassistant/
|   +-- configuration.example.yaml     PTZ shell_command + config example
|   +-- scripts.yaml                   HA PTZ scripts
|   +-- automations.yaml               motion notification
|   +-- dashboard-camera.yaml          dashboard card + gallery example
|   +-- sync-recordings.ps1            copy SD recordings to HA media (Windows)
+-- README.md
```

## Quick start

> All examples use neutral addresses (`192.168.1.50` = camera, `192.168.1.10` = HA server). Replace them with your own.

1. **Prepare the SD card** - it must be **FAT32**; put the payload at the card root so the firmware mounts it as `/tmp/sd/test/factory_test.sh` and `/tmp/sd/rtsp/...`.
2. **Fill in the configuration** from the `.example` files in `payload/rtsp/etc/` (copy them without the `.example` suffix): `rtsp.conf`, `mqtt.conf`, `authorized_keys`, `onvif_simple_server.conf`.
3. **Supporting binaries** are not included in this repo (see [docs/03-sd-payload.md](docs/03-sd-payload.md) for the list and where to get them from your own firmware dump / the `yi-hack` project).
4. **Insert the card and reboot the camera.** Verify:
   - `ffplay -rtsp_transport tcp rtsp://cam:PASSWORD@192.168.1.50:8554/ch0_1.h264`
   - `http://192.168.1.50:8080/` for the recording browser.
5. **Home Assistant** - follow [docs/04-home-assistant.md](docs/04-home-assistant.md) for MQTT, ONVIF, dashboard, and recording sync.
6. **Remote access** - follow [docs/05-remote-access.md](docs/05-remote-access.md) (Tailscale, **no** port-forwarding).

## Security & ethics

- This project is **only for cameras you own**. There is no remote exploit here; the payload needs physical access to the camera's SD card.
- Never expose camera ports (RTSP 554/8554, ONVIF 80, web 8080, SSH 2222) to the internet. Use an isolated LAN or a VPN (Tailscale/WireGuard).
- ONVIF on this camera has **no authentication**; RTSP and the recording web use Digest/Basic auth. Keep credentials secret and unique.
- All real IPs, passwords, DIDs, SSIDs, SSH keys, and personal hostnames were removed from this repo - see [docs/07-security-and-redaction.md](docs/07-security-and-redaction.md).

## Credits & license

- Original scripts and documentation in this repo: MIT license (see [LICENSE](LICENSE)).
- Details of each file's provenance, attribution, and third-party licenses are in [CREDITS.md](CREDITS.md).
- Third-party binaries (stock YI/Anyka apps, `rRTSPServer`, `h264grabber`, `ipc_cmd`, `dropbearmulti`, `busybox_yh`, `onvif_simple_server`, etc.) are **not** distributed in this repo and remain the property of their respective owners; none of their source code was copied or forked.
- Thanks to the Anyka/YI camera research community: [roleoroleo/yi-hack-MStar](https://github.com/roleoroleo/yi-hack-MStar) (GPL-3.0), [TheCrypt0/yi-hack-v4](https://github.com/TheCrypt0/yi-hack-v4) (GPL-3.0), [VGerris/Anyka_ak3918_hacking_journey](https://github.com/VGerris/Anyka_ak3918_hacking_journey) (GPL-3.0), [roleoroleo/onvif_simple_server](https://github.com/roleoroleo/onvif_simple_server) (GPL-3.0), and [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) (MIT).

## License

[MIT](LICENSE) - free to use, modify, and share with attribution.
