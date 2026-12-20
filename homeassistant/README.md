# Home Assistant Files

The full guide is in [../docs/04-home-assistant.md](../docs/04-home-assistant.md). Quick summary:

| File | Purpose |
|---|---|
| `configuration.example.yaml` | Snippet for `configuration.yaml`: `shell_command.yi_ptz_rel` for precise PTZ over SSH |
| `scripts.yaml` | PTZ button scripts: left / right / up / down (+/-8 degrees) and stop |
| `automations.yaml` | Motion-detected notification |
| `dashboard-camera.yaml` | Dashboard example: camera snapshot, PTZ buttons, status, recording gallery |
| `sync-recordings.ps1` | Copy camera SD recordings to HA media (`yi-recordings`), 7-day retention (Windows Task Scheduler) |

## What to adjust

- `camera.yi_profile_0` -> your ONVIF camera entity.
- `192.168.1.50` -> your camera IP (in `configuration.example.yaml` and the default in `sync-recordings.ps1`).
- SSH key paths: `/config/ssh/yi_ha` on HA, and `%USERPROFILE%\.ssh\...` on Windows.
- `binary_sensor.yi_dome_max_*` and `sensor.yi_dome_max_last_clip` are created automatically by MQTT discovery from the camera; if you change the MQTT prefix, adjust the entity IDs.

## Dependencies

- **MQTT** integration + broker (e.g. Mosquitto add-on).
- **ONVIF** integration for the camera/basic PTZ.
- Third-party [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) (MIT) for the recording timeline (resource `/local/camera-gallery-card.js`); its JS file is not included in this repo.
- Home Assistant Companion app on family phones for notifications.
