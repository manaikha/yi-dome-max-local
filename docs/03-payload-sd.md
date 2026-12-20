# 03 — Payload SD: Layanan, Konfigurasi, dan Biner

## Ringkasan layanan

| Layanan | Port | Auth | Dijalankan oleh |
|---|---|---|---|
| Dropbear SSH | TCP 2222 | key-only | `start.sh` (`dropbearmulti`) |
| RTSP H.265 high (1080p) | TCP 554 | Digest | `h264grabber` + `rRTSPServer` |
| RTSP H.264 low (640×360) | TCP 8554 | Digest | `h264grabber` + `rRTSPServer` |
| ONVIF / PTZ (SOAP) | TCP 80 | **tanpa auth** | `onvif/onvif-start.sh` + busybox httpd |
| Web rekaman SD | TCP 8080 | Basic | `bin/rec-web.sh` (busybox httpd) |
| Event gerakan MQTT | keluar ke broker | user MQTT | `bin/mqtt-motion.sh` |

Kelima port di atas **hanya untuk LAN/VPN** — jangan pernah diteruskan ke internet.

## Urutan kerja `rtsp/start.sh`

1. Membaca kredensial RTSP dari `etc/rtsp.conf` (opsional, dianjurkan).
2. Menjalankan **warm-up cloud** (lihat `docs/06`): menunggu `mp4record` macet di futex frame, lalu menjalankan `cloud` + `p2p_tnp` **segar** sampai inisialisasi perekam selesai, kemudian `cloud-off.sh` mematikannya kembali.
3. Menyalin `etc/hosts.block` ke `/etc/hosts` agar domain cloud/P2P YI diarahkan ke `127.0.0.1`.
4. Menyalakan Dropbear SSH port 2222 (key-only; host key ed25519 dibuat ulang tiap boot di `/tmp/dropbear`).
5. Menunggu aplikasi encoder stok (`oss`) berjalan.
6. Menyalakan `h264grabber` mode high & low (stack `ulimit -s 8192`), lalu `rRTSPServer` di port 554 dan 8554 dengan Digest auth.
7. Menyalakan ONVIF (`onvif/onvif-start.sh`) di port 80.
8. Mengatur perekam SD ke mode **DETECT** (`ipc_cmd -v DETECT`) — klip hanya dibuat saat ada gerakan — dan menjalankan `record-cleanup.sh` tiap jam.
9. Menyalakan `mqtt-motion.sh` bila `etc/mqtt.conf` ada.
10. Menyalakan `rec-web.sh` (web rekaman SD).
11. Menjalankan `time-sync.sh` untuk jam.

## Berkas konfigurasi (`rtsp/etc/`)

| File | Isi |
|---|---|
| `rtsp.conf` | `RTSP_USER`, `RTSP_PASS` — dipakai rRTSPServer dan basic auth web 8080. Salin dari `.example`. |
| `mqtt.conf` | `BROKER`, `PORT`, `PREFIX`, opsional `MQTT_USER`, `MQTT_PASS`. Salin dari `.example`. |
| `web.conf` | `WEB_PORT=8080`. |
| `record.conf` | `KEEP_DAYS=7` — retensi rekaman SD. |
| `hosts.block` | Daftar domain cloud/P2P YI yang dipetakan ke `127.0.0.1`. |
| `mime.types` | MIME minimal untuk httpd. |
| `ptz_presets.conf` | Preset PTZ `N=NAMA,X,Y` (slot 0 = Home). |
| `authorized_keys` | Kunci publik SSH (lihat `authorized_keys.example`). |

## Biner & pustaka yang perlu Anda siapkan sendiri

Repo ini hanya berisi skrip, konfigurasi, dan dokumentasi. Biner berikut **tidak** disertakan (milik firmware/proyek pihak ketiga). Ambil dari dump firmware kamera Anda sendiri atau dari rilis proyek komunitas yang sesuai (mis. `yi-hack` untuk h305r):

```
rtsp/bin/
  busybox_yh            busybox dari firmware (find, httpd, ntpd, dll.)
  dropbearmulti         Dropbear SSH (server + dropbearkey)
  h264grabber           grabber high stream (dari yi-hack)
  h264grabber2          grabber cadangan
  rRTSPServer           server RTSP (dari yi-hack)
  rtsp_server_yi        server RTSP alternatif
  ipc_cmd               utilitas kontrol vendor (PTZ, perekam)
  mosquitto_pub         klien MQTT + lib/libmosquitto.so.1
rtsp/lib/
  libcrypt.so.1, libutil.so.1   dari rootfs kamera
  libmosquitto.so.1             dari yi-hack
rtsp/onvif/
  onvif_simple_server   (CGI) + onvif_simple_server.conf
  www/onvif/            XML respons & definisi layanan (.xml.gz) dari paket onvif_simple_server
```

Tanpa biner tersebut skrip tidak bisa jalan. Jangan menyalin biner dari kamera orang lain; ekstrak dari perangkat Anda sendiri.

## Kredensial & contoh

- Salin `etc/rtsp.conf.example` → `etc/rtsp.conf`, ganti password dengan string acak panjang.
- Salin `etc/mqtt.conf.example` → `etc/mqtt.conf`, isi broker & user MQTT khusus.
- Salin `onvif/onvif_simple_server.conf.example` → `onvif/onvif_simple_server.conf`, **ganti `CAMERA_IP`** dengan IP kamera Anda (dipakai di URL profil ONVIF).
- Salin `authorized_keys.example` → `authorized_keys`, isi dengan kunci publik SSH Anda.

## PTZ: kenapa pakai koreksi closed-loop

Pada h305r perintah vendor `ipc_cmd`:

- `-j/-J` (gerak relatif) tidak konsisten: arah sumbu X terbalik dan skala Y berbeda, sehingga gerakan meleset.
- `-g` membaca posisi absolut X,Y (derajat).
- Arah display: `LEFT` menaikkan X; `UP` menurunkan Y.

Karena itu:

- `bin/ptz-rel.sh DX DY` membaca posisi, menghitung target absolut, lalu memanggil `ptz-abs.sh`.
- `bin/ptz-abs.sh X Y` berulang: baca posisi (`-g`), hitung selisih, kirim langkah relatif terkoreksi (`-J`), ulangi sampai toleransi ±3° (maks 20 iterasi), lalu `-m STOP`.
- `bin/ptz_presets.sh` menyimpan preset di SD (`etc/ptz_presets.conf`) dan dipakai oleh ONVIF (`GetPresets`, `GotoPreset`, `SetPreset`, `RemovePreset`, Home).

Langkah tombol dashboard ±8° ditangani di Home Assistant (lihat `docs/04`).

## Cloud/P2P mati

- `etc/hosts.block` menunjuk domain cloud/P2P YI ke `127.0.0.1`.
- `bin/cloud-off.sh` berjalan tiap 15 detik: menghapus entri `process:[cloud]` dan `process:[p2p_tnp]` dari `/home/app/wp_cmd` (daftar yang di-restart oleh `watch_process`), lalu `killall cloud p2p_tnp cloudAPI`. File asli dicadangkan ke `rtsp/backup/wp_cmd.orig`.

## Sinkron jam tanpa cloud

- Kamera tidak punya baterai RTC. `bin/time-sync.sh`:
  - saat boot memulihkan timestamp terakhir dari `etc/last_time` bila jam < tahun 2020,
  - mencoba NTP ke router (`NTP_ROUTER` di skrip, default `192.168.1.1` — **ganti sesuai router Anda**) lalu `pool.ntp.org`,
  - menyimpan jam tiap 5 menit dan sinkron ulang tiap jam.

## Sinkronisasi MQTT

`bin/mqtt-motion.sh` mem-poll `/tmp/debug_alarm.txt` (firmware menulis ulang file itu, jadi `tail -f` tidak dapat diandalkan) dan mempublikasikan:

- `$PREFIX/motion` → `start` / `stop` (retained)
- `$PREFIX/status` → `online` / `offline` (retained + LWT saat keluar)
- `$PREFIX/record/file` → path klip baru
- discovery Home Assistant otomatis di `homeassistant/.../config`

Event dideduplikasi berdasarkan baris log dan timestamp sehingga log yang "mundur" tidak memutar ulang event lama.

## Cara menaruh file ke kamera

Kamera tidak menyediakan `scp`/`sftp`. Dua cara:

1. **Kartu SD dari laptop** — cara termudah untuk pemasangan awal.
2. **Lewat SSH** — kirim file sebagai base64 lalu decode di kamera:
   ```sh
   ssh -i ~/.ssh/yi_dome_max -p 2222 root@192.168.1.50 \
     "base64 -d > /tmp/sd/rtsp/start.sh" < start.sh
   ```
   (Pastikan file memakai LF dan `chmod +x` bila perlu.)

Catatan: kamera tidak punya `pkill`, `head`, `od`; gunakan `kill PID`, `sed`, `awk`, `base64`.
