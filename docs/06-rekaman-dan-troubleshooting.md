# 06 — Rekaman SD dan Troubleshooting

## Cara kamera merekam

- Firmware stok menulis klip ke kartu SD di `/tmp/sd/record/<YYYY>Y<MM>M<DD>D<HH>H/<MM>M<SS>S<ms>.mp4`, mis. `2026Y12M18D00H/46M50S10.mp4`.
- Klip diproduksi oleh `mp4record`; dipicu mode gerakan (`ipc_cmd -v DETECT`), jadi klip pendek-pendek.
- `bin/record-cleanup.sh` menghapus klip lebih tua dari `KEEP_DAYS` (default 7) agar kartu tidak penuh.
- Di media Home Assistant, `sync-recordings.ps1` menamai ulang menjadi `YYYYMMDD/HHmmss.mp4` (kronologis) supaya timeline galeri dan Media Browser urut waktu.
- `bin/rec-web.sh` menyajikan `/tmp/sd/record` di HTTP `:8080` dengan basic auth (kredensial dari `etc/rtsp.conf`) dan membuat ulang `index.html` tiap 60 detik.

## Masalah utama: rekaman SD berhenti setelah boot (`mp4record` macet)

**Gejala**

- Kamera belajar normal, live view jalan, tetapi tidak ada klip `.mp4` baru setelah reboot.
- `ps w` menunjukkan `mp4record` (mis. PID 281/284) dengan `wchan = futex_wait_queue_me`; utime/stime hampir tidak naik.
- Encoder (`VMFE0/1/2`, `VeChn*`) tetap menghasilkan frame, tetapi `mp4record` menunggu semaphore `sem.fshare_read_notify_*` yang nilainya 0 (tidak ada frame yang dibagikan kepadanya).

**Akar masalah**

`mp4record` yang lahir saat boot tidak menyelesaikan `record_init` sebelum ada frame yang dialirkan lewat jalur yang disiapkan oleh `cloud`/`p2p_tnp`. Dalam riset:

- Cloud lama yang sudah lama berjalan **tidak menolong**.
- Hanya menjalankan `p2p_tnp` saja juga tidak menolong.
- Yang menolong: **mematikan `cloud`+`p2p_tnp`, lalu menjalankannya segar** setelah `mp4record` terlihat menunggu di `futex_wait_queue_me`. Saat itu `mp4record` keluar dari futex, `record_init finish`, dan klip baru mulai ditulis normal.
- Percobaan pertama `start.sh` yang hanya menunggu waktu tetap (mis. 150 detik) gagal pada boot: cloud sudah keburu jalan sebelum `mp4record` siap, sehingga `mp4record` tetap macet.

**Perbaikan di `start.sh` (v2)**

`start.sh` sekarang menjalankan warm-up berurutan di latar belakang:

1. Tunggu proses `mp4record` muncul dan `wchan`-nya `futex_wait_queue_me` (maks 120 dtk).
2. `killall cloud p2p_tnp`, jeda 1 dtk, lalu jalankan `./cloud` dan `./p2p_tnp` **baru**.
3. Tunggu sampai `mp4record` keluar dari `futex_wait_queue_me` (maks 120 dtk).
4. `cloud-off.sh` mematikan cloud/P2P kembali dan terus menjaganya mati tiap 15 dtk.

Log keberhasilan ditulis ke `/tmp/sd/rtsp/log.txt`:

```
cloud warm-up done after 8s (mp4record=281 wchan=poll_schedule_timeout)
```

Karena `start.sh` juga dijalankan ulang saat boot dari SD, perbaikan ini permanen dan bekerja pada boot setelah dayanya dicabut-pasang.

**Tips debugging**

- Pantau: `ps w | grep mp4record`, `cat /proc/<PID>/wchan`, `cat /proc/<PID>/stat` (kolom 14/15 = utime/stime).
- Uji cepat pemicu rekaman dengan menulis event alarm di `/tmp/debug_alarm.txt` lewat `ipc_cmd`:
  `ipc_cmd -S 10` lalu `ipc_cmd -S 15` (setara motion start), dan `ipc_cmd -S 8` (motion stop). Lalu hitung file baru di `/tmp/sd/record`.
- Reboot kamera: `reboot` biasa tidak bekerja di firmware ini; pakai `sync; busybox reboot -f`.

## Masalah lain & solusinya

| Gejala | Penyebab | Solusi |
|---|---|---|
| Payload tidak jalan setelah kartu dipasang | Kartu exFAT/NTFS, file CRLF, atau folder salah | Format FAT32, pastikan line ending LF, letakkan `test/factory_test.sh` dan `rtsp/` di root kartu |
| Galeri HA menampilkan tanggal lama / "No media found" padahal file ada | Cache media di aplikasi/kartu | Muat ulang dashboard, tekan tombol **Today**; bila tetap: Companion App → Troubleshooting → **Reset frontend cache** |
| Thumbnail kotak-kotak kosong | Klip H.265/HEVC tidak bisa di-decode browser untuk pratinjau | File tetap valid; putar di Safari/iPhone atau VLC/MX Player (cek di Media Browser) |
| Task sinkron gagal `2147946720` (`0x800710E0`) | Task ditolak karena pengaturan baterai | Set `DisallowStartIfOnBatteries=false`, `StopIfGoingOnBatteries=false`, `StartWhenAvailable=true` |
| Task sinkron berhenti di "Running" | Koneksi SSH menggantung (host key kamera berubah tiap boot) | Tambah opsi `BatchMode=yes ConnectTimeout=8 ConnectionAttempts=1 ServerAliveInterval=10 ServerAliveCountMax=2 StrictHostKeyChecking=no UserKnownHostsFile=NUL`; set `ExecutionTimeLimit=PT10M` |
| Klip tidak muncul di galeri walau sudah di media | Sinkron belum jalan (tiap 10 menit) | Jalankan `Start-ScheduledTask -TaskName "YI-Sync-Recordings"` atau tunggu; cek `sync-recordings.log` |
| Jam kamera salah setelah reboot | Tidak ada baterai RTC | Biarkan `time-sync.sh` sinkron NTP; pastikan `NTP_ROUTER` sesuai IP router |
| Kamera tidak bisa diakses dari HP di luar rumah, padahal kamera SD tetap merekam | Laptop tidur/offline, VM HA belum menyala, atau Tailscale HP belum Connected | Nyalakan/colok laptop, tunggu VM HA siap, buka Tailscale di HP; lihat `docs/05` |
| Live view di kartu dashboard error di iPhone | Kartu `camera` mode live tidak kompatibel di aplikasi iPhone | Pakai `picture-entity` snapshot; tap untuk live |
| PTZ meleset | Memakai perintah vendor relatif `-j/-J` langsung | Pakai `ptz-rel.sh`/`ptz-abs.sh` dengan koreksi closed-loop |
| Rekaman tidak bertambah saat ada gerakan | `mp4record` macet futex (lihat atas) | Pastikan `start.sh` v2 terpasang; cek log warm-up |
| Kamera "telepon" cloud YI | `cloud-off.sh` belum jalan / `hosts.block` belum tersalin | Cek `/home/app/wp_cmd` tidak berisi `cloud`/`p2p_tnp`, `/etc/hosts` memuat domain blokir; restart `start.sh` |
