# 04 - Home Assistant Integration

The examples below were tested with Home Assistant OS in a VirtualBox VM, but the principles apply to any Home Assistant installation.

## 1. MQTT (motion events, online status, last clip)

1. Install the **Mosquitto broker** add-on in HA.
2. Create a **dedicated user** (not an admin) for the camera, e.g. `yicam`, under **Settings -> People -> Add person** (turn off admin), then grant MQTT access (or use the "Create MQTT user" option in the Mosquitto add-on).
3. Add the **MQTT** integration in HA (Settings -> Devices & Services) pointing at the broker.
4. On the camera, fill in `rtsp/etc/mqtt.conf`:

   ```ini
   BROKER=192.168.1.10        # HA server IP, example
   PORT=1883
   PREFIX=yi-cam
   MQTT_USER=yicam
   MQTT_PASS=YOUR_MQTT_PASSWORD
   ```

5. Reboot the camera. `mqtt-motion.sh` publishes retained discovery so HA automatically creates:
   - `binary_sensor.yi_dome_max_motion` (device class motion)
   - `binary_sensor.yi_dome_max_online` (device class connectivity)
   - `sensor.yi_dome_max_last_clip`

## 2. ONVIF & RTSP (live view + PTZ)

1. Make sure the payload is running (ONVIF port 80, RTSP 554/8554).
2. In HA: **Settings -> Devices & Services -> Add Integration -> ONVIF**. Host = camera IP, port 80.
   - Pick profile **Profile_0** (H.264 640x360, light for phones).
   - For a live view card, the `camera` card in live mode is sometimes unreliable in the iPhone app; use `picture-entity` (snapshot) with tap-to-open detail/live instead.
3. The ONVIF integration provides the `onvif.ptz` service for basic movement/stop.
4. **ONVIF has no authentication** in this payload - rely on network isolation/VPN.

## 3. Precise PTZ via SSH (`shell_command`)

The built-in `onvif.ptz` action is not accurate enough on the h305r. The arrow buttons therefore call `ptz-rel.sh` on the camera over SSH to get closed-loop correction.

### a. SSH key for HA

In HAOS, create a dedicated SSH key (no passphrase):

```sh
mkdir -p /config/ssh
ssh-keygen -t ed25519 -N "" -f /config/ssh/yi_ha
cat /config/ssh/yi_ha.pub
```

Add the contents of `yi_ha.pub` to `rtsp/authorized_keys` on the camera (one key per line).

### b. `configuration.yaml`

See `homeassistant/configuration.example.yaml`. The essential part:

```yaml
shell_command:
  yi_ptz_rel: >-
    ssh -i /config/ssh/yi_ha -p 2222
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes
    root@CAMERA_IP "sh /tmp/sd/rtsp/bin/ptz-rel.sh {{ dx }} {{ dy }}"
```

`StrictHostKeyChecking=no` is used because the camera regenerates its Dropbear host key on every boot.

### c. Button scripts (`scripts.yaml`)

See `homeassistant/scripts.yaml`. Display directions on the h305r:

| Button | Script | dx | dy |
|---|---|---|---|
| Left | `ptz_left` | +8 | 0 |
| Right | `ptz_right` | -8 | 0 |
| Up | `ptz_up` | 0 | -8 |
| Down | `ptz_down` | 0 | +8 |
| Stop | `ptz_stop` (uses `onvif.ptz` mode `Stop`) | | |

## 4. Dashboard

A complete example is in `homeassistant/dashboard-camera.yaml` (paste into the raw YAML configuration editor). It contains:

1. **Camera card** - `picture-entity` with a `camera_image` snapshot (not live in the card, for iPhone compatibility).
2. **PTZ button grid** 5 columns (left, up, stop, down, right) calling `script.ptz_*`.
3. **Status card** - motion, online, last clip.
4. **Recording gallery card** - `custom:camera-gallery-card` in media mode:

   ```yaml
   type: custom:camera-gallery-card
   source_mode: media
   media_sources:
     - media-source://media_source/local/yi-recordings
   path_datetime_format: YYYYMMDD/HHmmss
   ```

   This card is third-party - [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) (MIT, tested v3.4.0); its JS file is not included in this repo. Install it via HACS, or register `/local/camera-gallery-card.js` as a module resource and copy the JS into `/config/www/`.

The dashboard title in the sidebar = the view title (e.g. **IP CCTV**); the view title is the camera name (e.g. **YI Camera**), so one dashboard can hold multiple cameras.

## 5. Motion notification automation

See `homeassistant/automations.yaml`:

- Trigger: `binary_sensor.yi_dome_max_motion` -> `on`.
- Actions: `persistent_notification.create` + `notify.notify` with a camera snapshot image.

Notifications to family phones require the **Home Assistant Companion** app logged in on those phones.

## 6. Syncing SD recordings to HA media

Script `homeassistant/sync-recordings.ps1` (Windows, Task Scheduler every 10 minutes):

- SSH to the camera (port 2222) to list `/tmp/sd/record/**/*.mp4`.
- Converts camera paths into chronological names:
  `2026Y12M18D00H/46M50S10.mp4` -> `20261218/004650.mp4`.
- Copies new files to HAOS through a pipe `ssh camera "cat ..." | ssh HAOS "cat > ..."` (byte-safe, no scp).
- Copies at most 10 files per run (newest first, override with `YI_SYNC_MAX_FILES`) so the load on a small laptop/VM stays low.
- Every SSH call has a timeout and automatic retry (`Invoke-SshCapture` / `Invoke-CopyPipe`), so one wedged connection cannot hang the task until its time limit.
- Media location in HA: `/mnt/data/supervisor/media/yi-recordings` (in the HA UI: **Media -> My media -> yi-recordings**). The folder name and location are configurable in the script.
- Removes daily folders older than 7 days from HA media (on the camera SD they stay until `KEEP_DAYS`).

Adjust the variables at the top of the script (host, port, SSH key paths, media folder) for your environment, or set `YI_CAMERA_HOST`, `YI_CAMERA_KEY`, `YI_HA_KEY` environment variables.

Example Task Scheduler registration (PowerShell):

```powershell
$action  = New-ScheduledTaskAction -Execute "powershell.exe" `
  -Argument '-NoProfile -ExecutionPolicy Bypass -File "C:\path\to\sync-recordings.ps1"'
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).Date.AddMinutes(1) `
  -RepetitionInterval (New-TimeSpan -Minutes 10)
$set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 20)
Register-ScheduledTask -TaskName "YI-Sync-Recordings" -Action $action -Trigger $trigger -Settings $set
```

> If the task fails with `0x800710E0` (2147946720) or stays in `0x41301` (running): make sure the battery options above are not blocking, and that the SSH commands use keep-alives (`ServerAliveInterval`, `ConnectTimeout`) so they do not hang.
