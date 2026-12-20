# 02 — Mekanisme Autostart dari Kartu SD

Payload dijalankan otomatis saat kamera boot **tanpa mengubah firmware**. Semua file berada di kartu SD yang sudah dipakai kamera untuk merekam.

## Syarat kartu SD

1. **Sistem file harus FAT32 / vfat.** Jika kartu exFAT/NTFS, skrip boot tidak bisa me-mount dan payload tidak akan jalan. Backup rekaman lalu format kartu ke FAT32.
2. **Line ending Unix (LF).** Jangan edit skrip di Windows Notepad yang menyisipkan CRLF. Gunakan editor yang mendukung LF atau `dos2unix`.
3. File skrip bisa dieksekusi (`chmod 755`); vfat umumnya sudah menganggap semua file executable.

## Bagaimana firmware memanggil payload

Di firmware stok, saat boot `/home/app/script/factory_test.sh` dijalankan sebagai root. Isinya:

```sh
if [ -f "/tmp/sd/test/factory_test.sh" ]; then
    /tmp/sd/test/factory_test.sh
    sleep 1000
fi
```

`/tmp/sd` adalah titik mount kartu SD. Jadi bila di kartu ada file `test/factory_test.sh`, file itulah yang dieksekusi.

Karena setelah memanggil skrip itu firmware menjalankan `sleep 1000` (memblokir boot), payload kita (`payload/test/factory_test.sh`) melakukan:

```sh
if [ -f /tmp/sd/rtsp/start.sh ]; then
    sh /tmp/sd/rtsp/start.sh &
fi
kill -9 $PPID 2>/dev/null
exit 0
```

- `start.sh` dijalankan di latar belakang.
- `kill -9 $PPID` menghentikan shell induk (skrip stok) sehingga `sleep 1000` tidak pernah jalan dan boot berlanjut normal.
- Aplikasi kamera stok (`oss`, `mp4record`, dll.) tetap berjalan seperti biasa.

## Struktur folder di kartu SD

```
X:\
├─ test\
│  └─ factory_test.sh        ← pemicu otomatis saat boot
├─ rtsp\
│  ├─ start.sh               ← orkestrator payload
│  ├─ bin\                   ← skrip & biner
│  ├─ etc\                   ← konfigurasi (rtsp.conf, mqtt.conf, ...)
│  ├─ lib\                   ← pustaka tambahan
│  ├─ onvif\                 ← server ONVIF
│  └─ authorized_keys        ← kunci SSH publik untuk Dropbear
└─ record\                   ← rekaman kamera (dibuat firmware)
```

Di kamera, kartu tersebut terlihat sebagai `/tmp/sd`.

## Mode Factory (khusus dump firmware — opsional)

Selain hook `factory_test.sh`, firmware Anyka umumnya punya mode Factory: bila di root kartu ada folder `Factory/` berisi `config.sh`, firmware menjalankan `config.sh` alih-alih aplikasi kamera. Skrip ini dipakai untuk dump `/dev/mtd*` + informasi sistem sebelum instalasi payload.

**Perhatian:** di mode Factory aplikasi kamera tidak start (kamera tidak merekam/menampilkan gambar). Ini normal. Salinan skrip ada di `payload/firmware-dump/`.

## Reversibilitas

- **Mematikan payload:** cabut kartu SD atau hapus `test/factory_test.sh` (dan folder `rtsp/`). Boot berikutnya kembali ke perilaku stok (cloud YI aktif lagi).
- **Mengembalikan cloud dari dalam payload:** `start.sh` memanggil `bin/cloud-off.sh` yang memfilter `/home/app/wp_cmd` dan menyimpannya ke `rtsp/backup/wp_cmd.orig`. Salin balik file backup ke `/home/app/wp_cmd`, hapus `cloud-off.sh` dan `etc/hosts.block` dari `start.sh`, lalu reboot.
- Tidak ada partisi flash yang ditulis oleh payload ini.
