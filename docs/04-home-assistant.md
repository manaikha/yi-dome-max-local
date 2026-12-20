# 04 — Integrasi Home Assistant

Contoh di bawah diuji pada Home Assistant OS di VM VirtualBox, tetapi prinsipnya berlaku untuk instalasi HA apa pun.

## 1. MQTT (event gerakan, status online, klip terakhir)

1. Pasang add-on **Mosquitto broker** di HA.
2. Buat **user khusus** (bukan admin) untuk kamera, mis. username `yicam`, di **Settings → People → Add person** (matikan admin), lalu beri akses MQTT (atau gunakan fitur "Create MQTT user" di add-on Mosquitto).
3. Tambahkan integrasi **MQTT** di HA (Settings → Devices & Services) yang mengarah ke broker.
4. Di kamera, isi `rtsp/etc/mqtt.conf`:

   ```ini
   BROKER=192.168.1.10        # IP server HA, contoh
   PORT=1883
   PREFIX=yi-cam
   MQTT_USER=yicam
   MQTT_PASS=PASSWORD_MQTT_ANDA
   ```

5. Reboot kamera. `mqtt-motion.sh` mempublikasikan discovery retained sehingga HA otomatis membuat:
   - `binary_sensor.yi_dome_max_motion` (device class motion)
   - `binary_sensor.yi_dome_max_online` (device class connectivity)
   - `sensor.yi_dome_max_last_clip`

## 2. ONVIF & RTSP (live view + PTZ)

1. Pastikan payload sudah jalan (port 80 ONVIF, 554/8554 RTSP).
2. Di HA: **Settings → Devices & Services → Add Integration → ONVIF**. Isi host = IP kamera, port 80.
   - Pilih profil **Profile_0** (H.264 640×360, ringan untuk HP).
   - Untuk live view di dashboard, kartu `camera` dengan mode live kadang bermasalah di aplikasi iPhone; gunakan `picture-entity` (snapshot) dengan tap untuk membuka detail/live.
3. Integrasi ONVIF menyediakan layanan `onvif.ptz` untuk gerakan dasar/stop.
4. **ONVIF tidak punya autentikasi** di payload ini — cukup andalkan isolasi jaringan/VPN.

## 3. PTZ presisi via SSH (`shell_command`)

Perintah `onvif.ptz` bawaan kurang presisi di h305r. Karena itu tombol panah memanggil `ptz-rel.sh` di kamera lewat SSH agar koreksi closed-loop.

### a. Kunci SSH untuk HA

Di HAOS, buat kunci SSH khusus (tanpa passphrase):

```sh
mkdir -p /config/ssh
ssh-keygen -t ed25519 -N "" -f /config/ssh/yi_ha
cat /config/ssh/yi_ha.pub
```

Masukkan isi `yi_ha.pub` ke `rtsp/authorized_keys` di kamera (boleh lebih dari satu baris; satu baris per kunci).

### b. `configuration.yaml`

Lihat `homeassistant/configuration.example.yaml`. Intinya:

```yaml
shell_command:
  yi_ptz_rel: >-
    ssh -i /config/ssh/yi_ha -p 2222
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes
    root@CAMERA_IP "sh /tmp/sd/rtsp/bin/ptz-rel.sh {{ dx }} {{ dy }}"
```

`StrictHostKeyChecking=no` dipakai karena kamera membuat ulang host key Dropbear setiap boot.

### c. Script tombol (`scripts.yaml`)

Lihat `homeassistant/scripts.yaml`. Arah display pada h305r:

| Tombol | dx | dy |
|---|---|---|
| Kiri | +8 | 0 |
| Kanan | −8 | 0 |
| Atas | 0 | −8 |
| Bawah | 0 | +8 |
| Stop | `onvif.ptz` mode `Stop` | |

## 4. Dashboard

Contoh lengkap ada di `homeassistant/dashboard-kamera.yaml` (tampilan YAML mentah / edit dashboard). Isinya:

1. **Kartu kamera** — `picture-entity` dengan `camera_image` snapshot (bukan live di kartu, demi kompatibilitas iPhone).
2. **Grid tombol PTZ** 5 kolom (kiri, atas, stop, bawah, kanan) memanggil `script.ptz_*`.
3. **Kartu Status** — motion, online, last clip.
4. **Kartu galeri rekaman** — `custom:camera-gallery-card` mode media:

   ```yaml
   type: custom:camera-gallery-card
   source_mode: media
   media_sources:
     - media-source://media_source/local/yi-rekaman
   path_datetime_format: YYYYMMDD/HHmmss
   ```

   Kartu ini pihak ketiga — [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) (MIT, diuji v3.4.0); berkas JS-nya tidak disertakan di repo ini. Pasang lewat HACS atau daftarkan resource `/local/camera-gallery-card.js` sebagai module, lalu salin file JS ke `/config/www/`.

Nama dashboard di sidebar = judul dashboard (mis. **IP CCTV**); judul view = nama kamera (mis. **Kamera YI**), supaya dashboard bisa menampung beberapa kamera.

## 5. Otomasi notifikasi gerakan

Lihat `homeassistant/automations.yaml`:

- Trigger: `binary_sensor.yi_dome_max_motion` → `on`.
- Aksi: `persistent_notification.create` + `notify.notify` dengan gambar snapshot kamera.

Notifikasi ke HP keluarga membutuhkan aplikasi **Home Assistant Companion** yang login di HP mereka.

## 6. Sinkronisasi rekaman SD ke media HA

Skrip `homeassistant/sync-recordings.ps1` (Windows, Task Scheduler tiap 10 menit):

- SSH ke kamera (port 2222) untuk daftar file `/tmp/sd/record/**/*.mp4`.
- Mengubah nama path kamera menjadi kronologis:
  `2026Y12M18D00H/46M50S10.mp4` → `20261218/004650.mp4`.
- Menyalin yang belum ada ke HAOS via pipa `ssh kamera "cat ..." | ssh HAOS "cat > ..."` (byte-aman, tanpa scp).
- Lokasi media HA: `/mnt/data/supervisor/media/yi-rekaman` (di UI HA: **Media → My media → yi-rekaman**).
- Menghapus folder harian yang lebih tua dari 7 hari di media HA (di SD kamera tetap ada sampai `KEEP_DAYS`).

Sesuaikan variabel di bagian atas skrip (host, port, path kunci SSH, folder media) dengan lingkungan Anda.

Contoh entri Task Scheduler:

```powershell
$action  = New-ScheduledTaskAction -Execute "powershell.exe" `
  -Argument '-NoProfile -ExecutionPolicy Bypass -File "C:\path\to\sync-recordings.ps1"'
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).Date.AddMinutes(1) `
  -RepetitionInterval (New-TimeSpan -Minutes 10)
$set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
Register-ScheduledTask -TaskName "YI-Sync-Recordings" -Action $action -Trigger $trigger -Settings $set
```

> Jika task sering gagal dengan kode `0x800710E0` (2147946720) atau `0x41301` (berjalan terus): pastikan opsi baterai di atas tidak memblokir, dan skrip SSH memakai keep-alive (`ServerAliveInterval`, `ConnectTimeout`) agar tidak menggantung.
