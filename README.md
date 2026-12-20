# YI Dome Max (h305r) Lokal

Dokumentasi dan skrip untuk menjalankan kamera **YI Dome Max (h305r)** — di aplikasi YI IoT sering muncul sebagai seri **YI IoT Max Model 01** — sepenuhnya **lokal tanpa cloud YI**: live view RTSP, kontrol ONVIF/PTZ presisi, event gerakan via MQTT, rekaman SD, integrasi Home Assistant, dan akses jarak jauh lewat Tailscale.

> **Status:** berfungsi pada kamera dengan firmware `8.0.00.54B_201904221003` (April 2019), board `Cloud39EV2_AK3918E80PIN_MNBD`, SoC Anyka `AK3918EN080`. Semua langkah reversibel dan tidak perlu solder atau beli perangkat keras tambahan.

## Fitur

| Fitur | Status | Keterangan |
|---|---|---|
| Live view RTSP H.265 1080p | ✅ | `:554/ch0_0.h264` (Digest auth) |
| Live view RTSP H.264 640×360 | ✅ | `:8554/ch0_1.h264` — ringan untuk HP/HA |
| ONVIF + PTZ | ✅ | `:80`, absolute/relative move dengan koreksi closed-loop |
| Event gerakan MQTT | ✅ | Home Assistant MQTT discovery otomatis |
| Rekaman SD saat gerakan | ✅ | `/tmp/sd/record/`, retensi 7 hari |
| Browser rekaman SD | ✅ | HTTP `:8080` dengan basic auth |
| Cloud/P2P YI mati | ✅ | Domain diblokir via `/etc/hosts` + `wp_cmd` difilter |
| Sinkron jam tanpa cloud | ✅ | restore jam terakhir + NTP |
| SSH kamera | ✅ | Dropbear `:2222`, key-only (tanpa password) |
| Home Assistant + galeri kronologis | ✅ | Dashboard, kamera, kartu Camera Gallery, media `yi-rekaman` |
| Akses luar rumah | ✅ | Tailscale, tanpa port-forwarding ke internet |

## Arsitektur

```
Kamera YI Dome Max (h305r)                       Laptop / server rumah
┌─────────────────────────────────────┐          ┌──────────────────────────────────┐
│ Firmware stok + payload di kartu SD │          │ Home Assistant (VM VirtualBox)   │
│                                     │          │  ├─ MQTT broker                  │
│  /tmp/sd/test/factory_test.sh ──────┼─ autostart│  ├─ ONVIF / RTSP integration    │
│  /tmp/sd/rtsp/start.sh              │          │  ├─ Dashboard + galeri rekaman   │
│    ├─ Dropbear SSH :2222            │          │  └─ Media /media/yi-rekaman     │
│    ├─ RTSP :554 & :8554             │◄─────────┤                                  │
│    ├─ ONVIF :80                     │          │ Tailscale ── HP keluarga          │
│    ├─ Web rekaman :8080             │          │                                  │
│    └─ MQTT event gerakan ───────────┼─────────►│ Task sinkron rekaman (10 menit)  │
│  Perekam SD (mp4record)             │          │  └─ SSH ke kamera & HAOS         │
│  Cloud YI diblokir                  │          └──────────────────────────────────┘
└─────────────────────────────────────┘
```

Kamera **mandiri**: tetap merekam ke SD dan melayani RTSP/ONVIF walaupun laptop mati. Home Assistant dan akses jarak jauh membutuhkan server/laptop menyala.

## Struktur repo

```
├─ docs/
│  ├─ 01-perangkat-dan-firmware.md      identitas hardware, firmware, riset awal
│  ├─ 02-mekanisme-autostart-sd.md      kenapa payload di SD bisa jalan saat boot
│  ├─ 03-payload-sd.md                  isi payload, layanan, konfigurasi, biner yang dibutuhkan
│  ├─ 04-home-assistant.md              MQTT, ONVIF, PTZ, dashboard, galeri
│  ├─ 05-akses-jarak-jauh.md            Tailscale, keamanan jaringan
│  ├─ 06-rekaman-dan-troubleshooting.md masalah rekaman SD & solusinya
│  └─ 07-keamanan-dan-redaksi.md        catatan keamanan & daftar data yang disensor
├─ CREDITS.md                           atribusi, asal-usul berkas, lisensi pihak ketiga
├─ payload/
│  ├─ test/factory_test.sh              pemicu autostart dari kartu SD
│  ├─ rtsp/                             start.sh, bin/*.sh, onvif, etc/*.example
│  └─ firmware-dump/                    (opsional) dump firmware via mode Factory
├─ homeassistant/
│  ├─ configuration.example.yaml        shell_command PTZ + contoh konfigurasi
│  ├─ scripts.yaml                      script PTZ HA
│  ├─ automations.yaml                  notifikasi gerakan
│  ├─ dashboard-kamera.yaml             kartu dashboard + galeri
│  └─ sync-recordings.ps1               salin rekaman SD ke media HA (Windows)
└─ README.md
```

## Mulai cepat

> Semua contoh memakai alamat netral (`192.168.1.50` = kamera, `192.168.1.10` = server HA). Ganti dengan alamat Anda sendiri.

1. **Siapkan kartu SD** — harus **FAT32**, letakkan payload di root kartu sehingga menjadi `/tmp/sd/test/factory_test.sh` dan `/tmp/sd/rtsp/...` menurut mount firmware.
2. **Lengkapi konfigurasi** dari file `.example` di `payload/rtsp/etc/` (salin menjadi tanpa `.example`): `rtsp.conf`, `mqtt.conf`, `authorized_keys`, `onvif_simple_server.conf`.
3. **Biner pendukung** tidak disertakan di repo ini (lihat [docs/03-payload-sd.md](docs/03-payload-sd.md) daftar dan asalnya dari dump firmware Anda sendiri / proyek `yi-hack`).
4. **Pasang dan reboot kamera.** Verifikasi:
   - `ffplay -rtsp_transport tcp rtsp://cam:PASSWORD@192.168.1.50:8554/ch0_1.h264`
   - `http://192.168.1.50:8080/` untuk browser rekaman.
5. **Home Assistant** — ikuti [docs/04-home-assistant.md](docs/04-home-assistant.md) untuk MQTT, ONVIF, dashboard, dan sinkronisasi rekaman.
6. **Akses luar rumah** — ikuti [docs/05-akses-jarak-jauh.md](docs/05-akses-jarak-jauh.md) (Tailscale, **tanpa** port-forwarding).

## Keamanan & etika

- Proyek ini **hanya untuk kamera milik sendiri**. Tidak ada eksploit remote di sini; payload membutuhkan akses fisik ke kartu SD kamera.
- Jangan pernah membuka port kamera (RTSP 554/8554, ONVIF 80, web 8080, SSH 2222) ke internet. Gunakan LAN terisolasi atau VPN (Tailscale/WireGuard).
- ONVIF di kamera ini **tanpa autentikasi**; RTSP dan web memakai Digest/Basic auth. Jaga kredensial tetap rahasia dan unik.
- Semua IP, password, DID, SSID, kunci SSH, dan nama perangkat pribadi telah dihapus dari repo ini — lihat [docs/07-keamanan-dan-redaksi.md](docs/07-keamanan-dan-redaksi.md).

## Kredit & lisensi

- Skrip dan dokumentasi asli di repo ini: lisensi MIT (lihat [LICENSE](LICENSE)).
- Rincian asal-usul tiap berkas, atribusi, dan lisensi proyek pihak ketiga ada di [CREDITS.md](CREDITS.md).
- Biner pihak ketiga (aplikasi stok YI/Anyka, `rRTSPServer`, `h264grabber`, `ipc_cmd`, `dropbearmulti`, `busybox_yh`, `onvif_simple_server`, dll.) **tidak** didistribusikan di repo ini dan hak ciptanya milik masing-masing pemilik; tidak ada kode sumber mereka yang disalin/di-fork.
- Terima kasih kepada komunitas riset kamera Anyka/YI: [roleoroleo/yi-hack-MStar](https://github.com/roleoroleo/yi-hack-MStar) (GPL-3.0), [TheCrypt0/yi-hack-v4](https://github.com/TheCrypt0/yi-hack-v4) (GPL-3.0), [VGerris/Anyka_ak3918_hacking_journey](https://github.com/VGerris/Anyka_ak3918_hacking_journey) (GPL-3.0), [roleoroleo/onvif_simple_server](https://github.com/roleoroleo/onvif_simple_server) (GPL-3.0), dan [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) (MIT).

## Lisensi

[MIT](LICENSE) — bebas dipakai, dimodifikasi, dan dibagikan dengan tetap mencantumkan atribusi.
