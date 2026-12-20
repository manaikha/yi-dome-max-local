# 01 — Perangkat, Firmware, dan Riset Awal

## Identitas perangkat

| Item | Nilai |
|---|---|
| Model pemasaran | YI Dome Max (varian board **h305r**) |
| Muncul di aplikasi YI IoT | seri YI IoT Max Model 01 |
| Board (string firmware) | `Cloud39EV2_AK3918E80PIN_MNBD` |
| SoC | Anyka `AK3918EN080 V200` (keluarga AK3918E, ARM) |
| Sensor gambar | GC1084 / h63 |
| WiFi | RTL8188FU (2.4 GHz) |
| Flash | 8 MB (partisi MTD) |
| Firmware diuji | `8.0.00.54B_201904221003` (April 2019) |

> Serial/DID, alamat MAC, SSID WiFi, dan IP perangkat asli sengaja tidak dicantumkan di repo.

## Kondisi stok (sebelum payload)

- Semua port TCP tertutup: tidak ada RTSP, ONVIF, HTTP, Telnet, FTP, atau SSH yang mendengarkan.
- Kamera hanya membuka koneksi **keluar** ke server cloud/P2P YI.
- Probe UDP (Anyka discovery 8192, P2P 32100, SSDP, mDNS, dll.) tidak dijawab.
- Firmware `8.0.00.54B` adalah versi terakhir untuk model ini; jalur update resmi tidak mengenali perangkat ini.
- Tidak ada kartu RTC baterai: jam kamera disetel dari cloud saat boot.

## Jalur yang ditempuh

1. **Analisis jaringan** — scan TCP 1–65535 dan probe UDP: tidak ada permukaan remote.
2. **Analisis firmware** — membandingkan firmware/model Anyka sejenis (referensi publik `yi-hack` dan `Anyka_ak3918_hacking_journey`) untuk memahami:
   - cara firmware stok memeriksa kartu SD saat boot,
   - autostart `/home/app/script/factory_test.sh`,
   - cara menghentikan cloud/P2P tanpa merusak partisi.
3. **Pemicu kartu SD (tanpa solder, reversible)** — meletakkan payload di kartu SD yang sudah ada. Ini yang dipakai di repo ini.
4. **Dump firmware via mode Factory** (opsional, untuk riset lanjutan) — lihat `payload/firmware-dump/`.

Tidak diperlukan kabel UART, solder, atau perangkat keras tambahan untuk hasil akhir di repo ini.

## Referensi komunitas

Semua proyek di bawah adalah karya pihak ketiga dengan lisensinya masing-masing; **tidak ada kode atau biner mereka yang disalin ke repo ini** (lihat [CREDITS.md](../CREDITS.md)):

- [roleoroleo/yi-hack-MStar](https://github.com/roleoroleo/yi-hack-MStar) (GPL-3.0) — alat & biner pendukung untuk kamera YI/Anyka, termasuk h305r.
- [TheCrypt0/yi-hack-v4](https://github.com/TheCrypt0/yi-hack-v4) (GPL-3.0) — proyek asal ekosistem yi-hack.
- [VGerris/Anyka_ak3918_hacking_journey](https://github.com/VGerris/Anyka_ak3918_hacking_journey) (GPL-3.0, awalnya oleh Gerge/gergepalfi) — riset mekanisme hook kartu SD (`Factory/`).
- [roleoroleo/onvif_simple_server](https://github.com/roleoroleo/onvif_simple_server) (GPL-3.0) — server ONVIF ringan berbasis CGI + busybox httpd untuk perangkat tertanam.
- `rRTSPServer`, `h264grabber`, `ipc_cmd`, `mosquitto_pub`, `dropbearmulti`, `busybox_yh` berasal dari firmware/proyek komunitas; **tidak didistribusikan** di repo ini.
