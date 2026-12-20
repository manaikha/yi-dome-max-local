# Dump Firmware via Mode Factory (Opsional)

 Berkas di folder ini adalah salinan payload riset yang dipakai untuk mem-dump firmware lewat hook mode Factory Anyka. **Tidak diperlukan untuk pemakaian normal** jika payload RTSP sudah berjalan.

## Asal-usul

Semua berkas di `payload/` adalah tulisan sendiri (MIT) untuk proyek ini; biner/pustaka pihak ketiga tidak disertakan. Lihat [../CREDITS.md](../CREDITS.md) untuk atribusi lengkap.

## Cara kerja singkat

- Firmware Anyka memeriksa folder `Factory/` di root kartu SD saat boot. Jika ada `Factory/config.sh`, firmware menjalankannya (sebagai root) alih-alih menjalankan aplikasi kamera.
- `config.sh` di sini menulis `diag.txt`, menyalin beberapa file sistem, dan menjalankan `dd` atas `/dev/mtd*` (total flash ±8 MB) ke `mtdN.bin`, lalu me-rename `Factory` menjadi `Factory.done` dan reboot.
- `factory_test.sh` adalah varian yang dipanggil lewat skrip stok; lihat `docs/02-mekanisme-autostart-sd.md`.

## Langkah

1. Kartu SD **FAT32**, line ending LF pada semua skrip.
2. Salin folder `Factory` ke root kartu sehingga menjadi `X:\Factory\config.sh`.
3. Pastikan tidak ada folder `debug` atau `update` di root kartu (bentrok dengan mode lain).
4. Masukkan kartu sebelum kamera dinyalakan, lalu nyalakan kamera.
5. Tunggu 2–3 menit. Aplikasi kamera tidak akan start di mode ini — normal bila trigger bekerja.
6. Matikan kamera, ambil kartu, baca `Factory/diag.txt`, `Factory/progress.txt`, dan file `Factory/mtd*.bin`.

Bila `diag.txt` tidak muncul: kartu tidak ter-mount saat boot, format bukan FAT32, atau firmware tidak memakai hook ini.

## Peringatan

- Mode Factory menghentikan aplikasi kamera sementara; kamera tidak merekam selama mode ini.
- Hanya jalankan pada kamera milik sendiri. File dump firmware bisa memuat kunci/identitas perangkat — jangan diunggah ke repo/publik tanpa dibersihkan.
