# Berkas Home Assistant

Panduan lengkap ada di [../docs/04-home-assistant.md](../docs/04-home-assistant.md). Ringkasnya:

| Berkas | Fungsi |
|---|---|
| `configuration.example.yaml` | Potongan `configuration.yaml`: `shell_command.yi_ptz_rel` untuk PTZ presisi via SSH |
| `scripts.yaml` | Script tombol PTZ kiri/kanan/atas/bawah (±8°) dan stop |
| `automations.yaml` | Notifikasi saat gerakan terdeteksi |
| `dashboard-kamera.yaml` | Contoh dashboard: snapshot kamera, tombol PTZ, status, galeri rekaman |
| `sync-recordings.ps1` | Salin rekaman SD kamera → media HA (`yi-rekaman`), retensi 7 hari (Windows Task Scheduler) |

## Hal yang perlu disesuaikan

- `camera.yi_profile_0` → entity kamera ONVIF Anda.
- `192.168.1.50` → IP kamera Anda (di `configuration.example.yaml` dan default `sync-recordings.ps1`).
- Path kunci SSH: `/config/ssh/yi_ha` di HA, dan `%USERPROFILE%\.ssh\...` di sisi Windows.
- `binary_sensor.yi_dome_max_*` dan `sensor.yi_dome_max_last_clip` dibuat otomatis oleh MQTT discovery dari kamera; jika prefix MQTT Anda ubah, sesuaikan entity-nya.

## Ketergantungan

- Integrasi **MQTT** + broker (mis. add-on Mosquitto).
- Integrasi **ONVIF** untuk kamera/PTZ dasar.
- Kartu pihak ketiga [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) (MIT) untuk timeline rekaman (resource `/local/camera-gallery-card.js`); berkas JS-nya tidak disertakan di repo ini.
- Home Assistant Companion di HP keluarga untuk notifikasi.
