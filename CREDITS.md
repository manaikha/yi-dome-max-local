# Credits, Attribution, and File Provenance

This document explains where each component in this repository comes from, so it is clear what is original work, what is only **referenced/invoked** (not copied), and which third-party licenses apply.

## Original work of this repository

All of the following files were written specifically for this project and are licensed under **MIT** (see [LICENSE](LICENSE)):

- `README.md`, `docs/*.md`, `CREDITS.md`
- `payload/test/factory_test.sh`
- `payload/rtsp/start.sh`, `payload/rtsp/bin/*.sh`, `payload/rtsp/onvif/onvif-start.sh`
- `payload/rtsp/etc/*.example`, `payload/rtsp/etc/hosts.block`, `mime.types`, `record.conf`, `web.conf`
- `payload/rtsp/authorized_keys.example`, `payload/rtsp/onvif/onvif_simple_server.conf.example` (values rewritten for the h305r; config format follows `onvif_simple_server`, see below)
- `payload/firmware-dump/Factory/config.sh`, `payload/firmware-dump/Factory/factory_test.sh` (own implementation of the publicly documented SD hook mechanism)
- `homeassistant/*` (`configuration.example.yaml`, `scripts.yaml`, `automations.yaml`, `dashboard-camera.yaml`, `sync-recordings.ps1`)

No third-party source code was copied or forked into this repository. No third-party binaries are distributed.

## Third-party projects referenced / invoked (not bundled)

| Project | Author | License | Relationship to this repo |
|---|---|---|---|
| [roleoroleo/yi-hack-MStar](https://github.com/roleoroleo/yi-hack-MStar) | roleoroleo | GPL-3.0 | Source of the support binaries for the h305r (`rRTSPServer`, `h264grabber`, `h264grabber2`, `ipc_cmd`, `dropbearmulti`, `busybox_yh`, `rtsp_server_yi`). **Binaries are not included**; our scripts invoke them. |
| [TheCrypt0/yi-hack-v4](https://github.com/TheCrypt0/yi-hack-v4) | TheCrypt0 | GPL-3.0 | Ancestor project of the yi-hack ecosystem used as research reference. No code copied. |
| [roleoroleo/yi-hack-Allwinner-v2](https://github.com/roleoroleo/yi-hack-Allwinner-v2) | roleoroleo | GPL-3.0 | Documentation/utility pattern reference (`h264grabber`, `rRTSPServer`). No code copied. |
| [VGerris/Anyka_ak3918_hacking_journey](https://github.com/VGerris/Anyka_ak3918_hacking_journey) (originally by Gerge / gergepalfi) | Gerge, VGerris, contributors | GPL-3.0 | Public research on the Anyka SD card hook (`Factory/config.sh`, `factory_test.sh`). The dump scripts in `payload/firmware-dump/` are our own code using that documented mechanism; **none of their code was copied**. |
| [roleoroleo/onvif_simple_server](https://github.com/roleoroleo/onvif_simple_server) | roleoroleo | GPL-3.0 | ONVIF server (CGI binary + `www/onvif/*.xml.gz`) **not included**. `onvif_simple_server.conf.example` uses that project's configuration format and option names (interoperability), with values adapted for this camera. |
| [eclipse/mosquitto](https://github.com/eclipse-mosquitto/mosquitto) | Eclipse Foundation | EPL-2.0 / EDL-1.0 | `mosquitto_pub` and `libmosquitto.so.1` **not included**; used as the MQTT client. |
| [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) | TheScubaDiver | MIT | Third-party Lovelace card (tested v3.4.0), only referenced in docs/dashboard; its JS bundle is **not included**. |
| [home-assistant/core](https://github.com/home-assistant/core) | Home Assistant / Open Home Foundation | Apache-2.0 | Platform being integrated; no HA code copied. |

## Stock camera firmware & apps

The stock YI/Anyka apps (`oss`, `mp4record`, `cloud`, `p2p_tnp`, vendor `ipc_cmd`, `dispatch`, `arp_test`, etc.) and firmware `8.0.00.54B_201904221003` are the property of YI Technology / Anyka and are **not** distributed in this repo. Firmware binaries are extracted from your own device for personal use only.

## GPL compliance notes

- Because no third-party GPL binaries or code are distributed in this repo, its MIT license does not conflict with the GPL.
- If you combine these scripts with GPL binaries (e.g. `rRTSPServer`, `h264grabber`, `onvif_simple_server`, `mosquitto_pub`), that combined distribution is subject to GPL-3.0 (or each project's license): include the license, attribution, and written offer for source as required.
- `onvif_simple_server.conf.example` follows the configuration format of project `onvif_simple_server` (GPL-3.0). If you redistribute the `onvif_simple_server` binary together with that config file, comply with GPL-3.0.

## Takedown / corrections

If you are a copyright owner and believe part of this repository is too close to your work, please open an issue - it will be corrected or removed.
