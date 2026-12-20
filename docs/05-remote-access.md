# 05 - Remote Access (Tailscale)

Principle: **no ports are forwarded to the internet.** Family phones join a private network through Tailscale and then open Home Assistant as usual.

## Topology used here

```
Family phone (Tailscale)  --Tailscale-->  Laptop server (Tailscale)
                                            |- Home Assistant VM, NAT port-forward 8123 -> 80
                                            |- Mosquitto 1883 -> 1883
                                            +- (optional) HAOS SSH 22222 -> 22222
```

- Tailscale is installed on the **laptop** and on the **phones**.
- Home Assistant runs in a VM / on localhost; the laptop forwards port 8123 (VirtualBox NAT port-forward, or firewall/portproxy if HA is not in a VM).
- From the phone: `http://<laptop-tailscale-ip>:8123` or the MagicDNS name.

## Steps

1. **Laptop:** install Tailscale, sign in, enable the service. Note the Tailscale IP (starts with `100.`) and the MagicDNS name on the Tailscale admin page.
2. **Laptop:** in the VM network settings (NAT), add a port-forward `8123 -> 80` (TCP). For MQTT if needed `1883 -> 1883`. SSH ports for the add-on/HAOS only if you need debugging.
3. **Phone:** install the Tailscale app (Play Store / App Store), sign in with the same account or one invited to the tailnet.
4. Open `http://<laptop-tailscale-ip>:8123` in the phone browser, or enter that URL in the **Home Assistant Companion** app.
5. For family: invite their Tailscale accounts to the tailnet (or share the laptop node), then have them sign in to Tailscale and the Companion app. Motion notifications only reach their phones once the Companion app is logged in.

## Network security

- **Never** port-forward camera ports 554, 8554, 80, 8080, or 2222 to the internet.
- RTSP/web use credentials; ONVIF has no auth - keep both inside the LAN/VPN.
- The camera only needs to reach the HA MQTT broker (port 1883) on the LAN.
- Use a dedicated non-admin MQTT user (`yicam`) and a unique password.
- Enable screen lock / 2FA on the HA admin account.
- If your router supports it, place the camera and IoT devices on a separate VLAN/SSID from work devices.

## Server (laptop/VM) notes

- The HA VM should start automatically when the laptop boots. On Windows: a shortcut/script in the Startup folder running
  `VBoxManage.exe startvm <vm-name> --type headless` (the sample in this repo retries until the VM starts), or Task Scheduler at logon.
- Prevent the laptop from sleeping while plugged in (`powercfg /change standby-timeout-ac 0` and `hibernate-timeout-ac 0`).
- Laptop asleep/offline = phones see Tailscale "offline" and HA is unreachable from outside; the camera itself keeps recording to SD.
- The camera keeps working standalone when the laptop is off: SD recording, RTSP, ONVIF, and web 8080 remain available on the LAN.
