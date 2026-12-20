# 07 — Keamanan, Privasi, dan Redaksi

Repo ini disiapkan untuk dibagikan publik. Semua data spesifik perangkat/rumah pembuat aslinya sudah dihapus atau diganti placeholder.

## Data yang dihapus / disensor

| Kategori | Contoh asli (tidak disertakan) | Pengganti di repo |
|---|---|---|
| Alamat IP LAN | subnet LAN rumah (kamera, server, router) | `192.168.1.50` (kamera), `192.168.1.10` (server), `192.168.1.1` (router) — contoh netral |
| IP & hostname Tailscale | `100.x.x.x`, `*.ts.net`, akun Tailscale | `<IP-Tailscale-laptop>`, `<nama-magicdns>` |
| Password | RTSP, MQTT (`yicam`), admin HA, password layanan | `CHANGE_ME_RTSP_PASSWORD`, `CHANGE_ME_MQTT_PASSWORD`, `<PASSWORD_HA>` |
| Kunci SSH | kunci privat, `authorized_keys` publik asli | `authorized_keys.example` (template) |
| Identitas kamera | DID, serial number, MAC address | `<DID>`, `<MAC>` atau dihilangkan |
| WiFi rumah | SSID & kredensial | dihilangkan |
| Nama perangkat/pengguna | nama laptop, username Windows, path `C:\Users\...`, email | `%USERPROFILE%`, path generik, `<akun-anda>` |
| Token/sesi | token HA, tunnel chat, dsb. | tidak relevan / dihilangkan |
| Log & dump | log runtime (berisi IP/MAC/DID), dump firmware, backup SD | tidak di-commit (lihat `.gitignore`) |
| Biner pihak ketiga | aplikasi stok, biner firmware/`yi-hack` | tidak didistribusikan; dijelaskan cara memperoleh dari perangkat sendiri |

## Checklist sebelum push / fork Anda sendiri

- [ ] Tidak ada IP asli (LAN, publik, Tailscale) di file mana pun.
- [ ] Tidak ada password/kunci/token di `.example`, skrip, atau riwayat git.
- [ ] `authorized_keys` asli dan kunci privat (`yi_ha`, `yi_dome_max`, `haos`) **tidak** ikut ter-commit.
- [ ] Log kamera (`log.txt`, `web.log`, `mqtt.log`), dump firmware (`mtd*.bin`), dan backup SD tidak ikut.
- [ ] `.gitignore` sudah mencakup file rahasia (lihat file di root repo).
- [ ] Periksa riwayat git (`git log -p`), bukan hanya file akhir.
- [ ] Kredit/lisensi proyek pihak ketiga sudah dicantumkan (lihat [CREDITS.md](../CREDITS.md)); tidak ada biner/kode GPL pihak ketiga yang ikut ter-commit.

Perintah pemeriksaan cepat (PowerShell):

```powershell
Get-ChildItem -Recurse -File | Select-String -Pattern '192\.168\.|100\.\d+\.\d+\.\d+|password|passwd|secret|token'
```

## Rekomendasi keamanan operasional

1. **Jangan buka port kamera ke internet.** Gunakan hanya LAN/VPN (Tailscale, WireGuard).
2. **Password unik & panjang** untuk RTSP/web kamera, MQTT, dan admin HA. Jangan pakai ulang password rumah/lainnya.
3. **ONVIF tanpa auth** di payload ini — batasi akses jaringan kamera.
4. **SSH kamera key-only** (tanpa password). Jangan pakai passphrase kosong untuk kunci di perangkat yang tidak aman; lindungi file kunci.
5. **User MQTT non-admin** khusus kamera; batasi ACL Mosquitto bila memungkinkan.
6. **Update Home Assistant** dan Mosquitto secara berkala; jangan buka dashboard HA ke publik.
7. **Firmware kamera sudah EOL** (2019) — perlakukan sebagai perangkat tidak tepercaya di jaringan rumah; isolasi di VLAN/SSID IoT.
8. Proyek ini tidak berisi eksploit remote. Pemulihan/pemasangan payload membutuhkan akses fisik ke kartu SD kamera.
