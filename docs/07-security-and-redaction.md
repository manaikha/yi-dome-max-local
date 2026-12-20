# 07 - Security, Privacy, and Redaction

This repo is prepared for public sharing. All data specific to the author's devices/home was removed or replaced with placeholders.

## Data removed / redacted

| Category | Original example (not included) | Replacement in repo |
|---|---|---|
| LAN IP addresses | author's home LAN subnet (camera, server, router) | `192.168.1.50` (camera), `192.168.1.10` (server), `192.168.1.1` (router) - neutral examples |
| Tailscale IPs & hostnames | `100.x.x.x`, `*.ts.net`, Tailscale account | `<LAPTOP_TAILSCALE_IP>`, `<magicdns-name>` |
| Passwords | RTSP, MQTT, HA admin, service passwords | `CHANGE_ME_RTSP_PASSWORD`, `CHANGE_ME_MQTT_PASSWORD`, `<HA_PASSWORD>` |
| SSH keys | private keys, real public `authorized_keys` | `authorized_keys.example` (template) |
| Camera identity | DID, serial number, MAC address | `<DID>`, `<MAC>` or omitted |
| Home WiFi | SSID & credentials | omitted |
| Device/user names | laptop name, Windows username, `C:\Users\...` paths, email | `%USERPROFILE%`, generic paths, `<your-account>` |
| Tokens/sessions | HA tokens, chat tunnel, etc. | irrelevant / omitted |
| Logs & dumps | runtime logs (contain IP/MAC/DID), firmware dumps, SD backups | not committed (see `.gitignore`) |
| Third-party binaries | stock apps, firmware/`yi-hack` binaries | not distributed; docs explain how to obtain them from your own device |

## Checklist before pushing / forking your own copy

- [ ] No real IP address (LAN, public, Tailscale) in any file.
- [ ] No password/key/token in `.example` files, scripts, or git history.
- [ ] Real `authorized_keys` and private keys (`yi_ha`, `yi_dome_max`, `haos`) are **not** committed.
- [ ] Camera logs (`log.txt`, `web.log`, `mqtt.log`), firmware dumps (`mtd*.bin`), and SD backups are not included.
- [ ] `.gitignore` covers secret files (see the root file).
- [ ] Check git history (`git log -p`), not just the final files.
- [ ] Third-party credits/licenses are present (see [CREDITS.md](../CREDITS.md)); no third-party GPL code or binaries are committed.

Quick check command (PowerShell):

```powershell
Get-ChildItem -Recurse -File | Select-String -Pattern '192\.168\.|100\.\d+\.\d+\.\d+|password|passwd|secret|token'
```

## Operational security recommendations

1. **Never expose camera ports to the internet.** Use LAN/VPN only (Tailscale, WireGuard).
2. **Unique, long passwords** for camera RTSP/web, MQTT, and the HA admin. Never reuse home/other passwords.
3. **ONVIF has no auth** in this payload - restrict network access to the camera.
4. **Camera SSH is key-only** (no password). Protect the private keys; avoid empty passphrases on untrusted devices.
5. **Dedicated non-admin MQTT user** for the camera; restrict Mosquitto ACLs where possible.
6. **Keep Home Assistant** and Mosquitto updated; never expose the HA dashboard publicly.
7. **The camera firmware is EOL** (2019) - treat it as an untrusted device and isolate it in an IoT VLAN/SSID.
8. This project contains no remote exploit. Installing the payload requires physical access to the camera's SD card.
