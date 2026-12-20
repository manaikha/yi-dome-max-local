# Payload SD

Salin isi folder ini ke **root kartu SD (FAT32)** sehingga di kamera (mount `/tmp/sd`) menjadi:

```
/tmp/sd/test/factory_test.sh     ← pemicu autostart saat boot
/tmp/sd/rtsp/start.sh            ← orkestrator layanan
/tmp/sd/rtsp/bin/                ← skrip (isinya dari repo ini)
/tmp/sd/rtsp/etc/                ← konfigurasi (salin dari *.example, isi nilai Anda)
/tmp/sd/rtsp/lib/                ← pustaka tambahan (tidak disertakan)
/tmp/sd/rtsp/onvif/              ← onvif-start.sh + konfigurasi + biner + www
/tmp/sd/rtsp/authorized_keys     ← kunci SSH publik Anda (salin dari .example)
/tmp/sd/rtsp/backup/             ← dibuat otomatis oleh cloud-off.sh
```

## Yang perlu Anda siapkan sendiri

Semua berkas di folder ini adalah tulisan sendiri (MIT). Atribusi proyek pihak ketiga yang dirujuk ada di [../CREDITS.md](../CREDITS.md). Biner dan pustaka berikut **tidak disertakan** (milik firmware/proyek pihak ketiga). Ambil dari dump firmware kamera Anda sendiri atau rilis proyek komunitas yang sesuai (mis. `roleoroleo/yi-hack-MStar` GPL-3.0 untuk h305r, `roleoroleo/onvif_simple_server` GPL-3.0):

- `rtsp/bin/`: `busybox_yh`, `dropbearmulti`, `h264grabber`, `h264grabber2`, `rRTSPServer`, `rtsp_server_yi`, `ipc_cmd`, `mosquitto_pub`
- `rtsp/lib/`: `libcrypt.so.1`, `libutil.so.1`, `libmosquitto.so.1`
- `rtsp/onvif/onvif_simple_server` + `rtsp/onvif/www/onvif/` (XML `.xml.gz` dari paket `onvif_simple_server`)

## Konfigurasi

```sh
cd rtsp/etc
cp rtsp.conf.example rtsp.conf          # ganti RTSP_USER/RTSP_PASS
cp mqtt.conf.example mqtt.conf          # isi BROKER, MQTT_USER, MQTT_PASS
cd ../onvif
cp onvif_simple_server.conf.example onvif_simple_server.conf
#   edit url=rtsp://CAMERA_IP:8554/ch0_1.h264 -> IP kamera Anda
cd ..
cp authorized_keys.example authorized_keys   # isi kunci publik SSH Anda
```

Pastikan semua file skrip memakai line ending **LF**, lalu chmod +x bila perlu (vfat umumnya otomatis executable).

## Verifikasi setelah reboot kamera

```sh
# Di kamera (SSH port 2222):
cat /tmp/sd/rtsp/log.txt | tail -n 20
ps w | grep -E 'rRTSPServer|h264grabber|dropbear|onvif|busybox_yh'

# Dari laptop:
ffplay -rtsp_transport tcp rtsp://cam:PASSWORD@192.168.1.50:8554/ch0_1.h264
```

Detail tiap layanan ada di `docs/03-payload-sd.md`; masalah rekaman ada di `docs/06-rekaman-dan-troubleshooting.md`.
