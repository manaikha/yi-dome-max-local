# 01 - Device, Firmware, and Background Research

## Device identity

| Item | Value |
|---|---|
| Marketing model | YI Dome Max (board variant **h305r**) |
| YI IoT app series | YI IoT Max Model 01 |
| Board (firmware string) | `Cloud39EV2_AK3918E80PIN_MNBD` |
| SoC | Anyka `AK3918EN080 V200` (AK3918E family, ARM) |
| Image sensor | GC1084 / h63 |
| WiFi | RTL8188FU (2.4 GHz) |
| Flash | 8 MB (MTD partitions) |
| Tested firmware | `8.0.00.54B_201904221003` (April 2019) |

> The device serial/DID, MAC address, WiFi SSID, and real IP addresses are intentionally omitted from this repo.

## Stock behavior (before the payload)

- All TCP ports closed: no RTSP, ONVIF, HTTP, Telnet, FTP, or SSH listening.
- The camera only opens **outbound** connections to YI cloud/P2P servers.
- UDP probes (Anyka discovery 8192, P2P 32100, SSDP, mDNS, etc.) get no reply.
- Firmware `8.0.00.54B` is the last release for this model; the official update path no longer recognizes the device.
- There is no RTC battery: the camera clock is set from the cloud at boot.

## How this was approached

1. **Network analysis** - scanned TCP 1-65535 and probed UDP: no remote attack surface.
2. **Firmware analysis** - compared similar Anyka firmwares (public references `yi-hack` and `Anyka_ak3918_hacking_journey`) to understand:
   - how stock firmware checks the SD card at boot,
   - autostart of `/home/app/script/factory_test.sh`,
   - how to stop cloud/P2P without modifying flash partitions.
3. **SD card trigger (no soldering, reversible)** - place the payload on the card the camera already uses for recording. This is what this repo uses.
4. **Firmware dump via Factory mode** (optional, for further research) - see `payload/firmware-dump/`.

No UART cable, soldering, or extra hardware is required for the final setup in this repo.

## Community references

All projects below are third-party work under their own licenses; **none of their code or binaries are copied into this repo** (see [CREDITS.md](../CREDITS.md)):

- [roleoroleo/yi-hack-MStar](https://github.com/roleoroleo/yi-hack-MStar) (GPL-3.0) - tools and support binaries for YI/Anyka cameras, including the h305r.
- [TheCrypt0/yi-hack-v4](https://github.com/TheCrypt0/yi-hack-v4) (GPL-3.0) - ancestor of the yi-hack ecosystem.
- [VGerris/Anyka_ak3918_hacking_journey](https://github.com/VGerris/Anyka_ak3918_hacking_journey) (GPL-3.0, originally by Gerge/gergepalfi) - research on the SD card hook mechanism (`Factory/`).
- [roleoroleo/onvif_simple_server](https://github.com/roleoroleo/onvif_simple_server) (GPL-3.0) - lightweight CGI-based ONVIF server for busybox httpd on embedded devices.
- `rRTSPServer`, `h264grabber`, `ipc_cmd`, `mosquitto_pub`, `dropbearmulti`, `busybox_yh` come from the firmware/community projects; **they are not distributed** in this repo.
