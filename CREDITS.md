# Kredit, Atribusi, dan Asal-Usul Berkas

Dokumen ini menjelaskan asal-usul setiap komponen di repo ini supaya jelas apa yang karya asli repo ini, apa yang hanya **dirujuk/dipanggil** (tanpa disalin), dan lisensi pihak ketiga mana yang berlaku.

## Karya asli repo ini

Semua berkas berikut ditulis khusus untuk proyek ini dan dilisensikan **MIT** (lihat [LICENSE](LICENSE)):

- `README.md`, `docs/*.md`, `CREDITS.md`
- `payload/test/factory_test.sh`
- `payload/rtsp/start.sh`, `payload/rtsp/bin/*.sh`, `payload/rtsp/onvif/onvif-start.sh`
- `payload/rtsp/etc/*.example`, `payload/rtsp/etc/hosts.block`, `mime.types`, `record.conf`, `web.conf`
- `payload/rtsp/authorized_keys.example`, `payload/rtsp/onvif/onvif_simple_server.conf.example` (nilai ditulis ulang untuk h305r; format konfigurasi mengikuti `onvif_simple_server`, lihat di bawah)
- `payload/firmware-dump/Factory/config.sh`, `payload/firmware-dump/Factory/factory_test.sh` (implementasi sendiri atas mekanisme hook SD yang terdokumentasi publik)
- `homeassistant/*` (`configuration.example.yaml`, `scripts.yaml`, `automations.yaml`, `dashboard-kamera.yaml`, `sync-recordings.ps1`)

Tidak ada kode program (source code) pihak ketiga yang disalin atau di-fork ke dalam repo ini. Tidak ada biner pihak ketiga yang didistribusikan.

## Proyek pihak ketiga yang dirujuk / dipanggil (tidak dibundel)

| Proyek | Pembuat | Lisensi | Hubungan dengan repo ini |
|---|---|---|---|
| [roleoroleo/yi-hack-MStar](https://github.com/roleoroleo/yi-hack-MStar) | roleoroleo | GPL-3.0 | Sumber biner pendukung untuk h305r (`rRTSPServer`, `h264grabber`, `h264grabber2`, `ipc_cmd`, `dropbearmulti`, `busybox_yh`, `rtsp_server_yi`). **Biner tidak disertakan**; skrip kita memanggilnya. |
| [TheCrypt0/yi-hack-v4](https://github.com/TheCrypt0/yi-hack-v4) | TheCrypt0 | GPL-3.0 | Proyek asal ekosistem yi-hack yang menjadi acuan riset. Tidak ada kode yang disalin. |
| [roleoroleo/yi-hack-Allwinner-v2](https://github.com/roleoroleo/yi-hack-Allwinner-v2) | roleoroleo | GPL-3.0 | Rujukan dokumentasi/pola utilitas (`h264grabber`, `rRTSPServer`). Tidak ada kode yang disalin. |
| [VGerris/Anyka_ak3918_hacking_journey](https://github.com/VGerris/Anyka_ak3918_hacking_journey) (awalnya oleh Gerge / gergepalfi) | Gerge, VGerris, kontributor | GPL-3.0 | Riset publik mengenai hook kartu SD Anyka (`Factory/config.sh`, `factory_test.sh`). Skrip dump di `payload/firmware-dump/` adalah tulisan sendiri yang memakai mekanisme terdokumentasi tersebut; **tidak ada kode mereka yang disalin**. |
| [roleoroleo/onvif_simple_server](https://github.com/roleoroleo/onvif_simple_server) | roleoroleo | GPL-3.0 | Server ONVIF (biner CGI + `www/onvif/*.xml.gz`) **tidak disertakan**. `onvif_simple_server.conf.example` memakai format konfigurasi dan nama opsi milik proyek tersebut (kompatibilitas antaroperasi), dengan nilai disesuaikan untuk kamera ini. |
| [eclipse/mosquitto](https://github.com/eclipse/mosquitto) | Eclipse Foundation | EPL-2.0 / EDL-1.0 | `mosquitto_pub` dan `libmosquitto.so.1` **tidak disertakan**; dipakai sebagai klien MQTT. |
| [TheScubaDiver/camera-gallery-card](https://github.com/TheScubaDiver/camera-gallery-card) | TheScubaDiver | MIT | Kartu Lovelace pihak ketiga (diuji v3.4.0), hanya dirujuk di dokumentasi/dashboard; berkas JS-nya **tidak disertakan**. |
| [home-assistant/core](https://github.com/home-assistant/core) | Home Assistant / Open Home Foundation | Apache-2.0 | Platform yang diintegrasikan; tidak ada kode HA yang disalin. |

## Firmware & aplikasi stok kamera

Aplikasi stok YI/Anyka (`oss`, `mp4record`, `cloud`, `p2p_tnp`, `ipc_cmd` versi vendor, `dispatch`, `arp_test`, dll.) dan firmware `8.0.00.54B_201904221003` adalah milik YI Technology / Anyka dan **tidak** didistribusikan di repo ini. Biner firmware hanya diambil dari perangkat sendiri untuk keperluan pribadi.

## Catatan kepatuhan GPL

- Karena tidak ada biner atau kode GPL pihak ketiga yang didistribusikan di repo ini, lisensi MIT repo ini tidak melanggar GPL.
- Bila Anda menggabungkan skrip di sini dengan biner GPL (mis. `rRTSPServer`, `h264grabber`, `onvif_simple_server`, `mosquitto_pub`), gabungan tersebut tunduk pada GPL-3.0 (atau lisensi masing-masing): sertakan lisensi, kredit, dan tawaran source code sesuai ketentuannya.
- `onvif_simple_server.conf.example` mengikuti format konfigurasi proyek `onvif_simple_server` (GPL-3.0). Jika Anda mendistribusikan ulang biner `onvif_simple_server` bersama file konfigurasi tersebut, patuhi GPL-3.0.

## Jika ada keberatan

Jika Anda pemilik hak cipta dan merasa ada bagian yang terlalu mirip dengan karya Anda, buka issue — bagian tersebut akan diperbaiki atau dihapus.
