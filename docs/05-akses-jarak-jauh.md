# 05 — Akses dari Luar Rumah (Tailscale)

Prinsip: **tidak ada port yang diteruskan ke internet.** HP keluarga masuk ke jaringan privat lewat Tailscale, lalu mengakses Home Assistant seperti biasa.

## Topologi yang dipakai

```
HP keluarga (Tailscale)  ──Tailscale──►  Laptop server (Tailscale)
                                           ├─ VM Home Assistant NAT port-forward 8123→80
                                           ├─ Mosquitto 1883→1883
                                           └─ (opsional) SSH HAOS 22222→22222
```

- Tailscale terpasang di **laptop** dan di **HP**.
- Home Assistant tetap berjalan di VM/localhost; laptop meneruskan port 8123 (VirtualBox NAT port-forward, atau firewall/portproxy jika HA bukan di VM).
- Akses dari HP: `http://<IP-Tailscale-laptop>:8123` atau nama MagicDNS.

## Langkah

1. **Laptop:** pasang Tailscale, login, aktifkan service. Catat IP Tailscale (mulai `100.`) dan nama MagicDNS di halaman admin Tailscale.
2. **Laptop:** di pengaturan jaringan VM (NAT), tambahkan port-forward `8123 → 80` (TCP). Untuk MQTT jika diperlukan `1883 → 1883`. Port SSH add-on/HAOS hanya jika perlu debugging.
3. **HP:** pasang aplikasi Tailscale (Play Store/App Store), login dengan akun yang sama atau akun yang diundang ke tailnet.
4. Buka `http://<IP-Tailscale-laptop>:8123` di browser HP, atau isi URL itu di aplikasi **Home Assistant Companion**.
5. Untuk keluarga: undang akun Tailscale mereka ke tailnet (atau berbagi perangkat laptop), lalu mereka login di Tailscale dan Companion App. Notifikasi gerakan baru masuk ke HP setelah Companion App login.

## Keamanan jaringan

- **Jangan** port-forward 554, 8554, 80, 8080, atau 2222 kamera ke internet.
- RTSP/web memakai kredensial; ONVIF tanpa auth — jaga keduanya tetap di LAN/VPN.
- Kamera hanya perlu bisa menjangkau broker MQTT HA (port 1883) di LAN.
- Gunakan user MQTT non-admin khusus (`yicam`) dan password unik.
- Aktifkan penguncian layar/2FA di akun HA untuk admin.
- Bila router mendukung, taruh kamera dan perangkat IoT di VLAN/SSID terpisah dari perangkat kerja.

## Catatan server (laptop/VM)

- VM HA harus otomatis menyala saat laptop menyala. Di Windows: shortcut di folder Startup yang menjalankan
  `VBoxManage.exe startvm <nama-vm> --type headless`, atau Task Scheduler saat logon.
- Cegah laptop tidur saat dicolok listrik (`powercfg /change standby-timeout-ac 0` dan `hibernate-timeout-ac 0`).
- Laptop yang tidur/offline = HP akan melihat Tailscale "offline" dan HA tidak bisa dibuka dari luar; kamera sendiri tetap merekam ke SD.
- Kamera tetap berfungsi mandiri jika laptop mati: rekaman SD, RTSP, ONVIF, dan web 8080 tetap tersedia di LAN.
