# 06 - SD Recordings and Troubleshooting

## How the camera records

- Stock firmware writes clips to the SD card at `/tmp/sd/record/<YYYY>Y<MM>M<DD>D<HH>H/<MM>M<SS>S<ms>.mp4`, e.g. `2026Y12M18D00H/46M50S10.mp4`.
- Clips are produced by `mp4record`; triggered in motion mode (`ipc_cmd -v DETECT`), so clips are short segments.
- `bin/record-cleanup.sh` deletes clips older than `KEEP_DAYS` (default 7) so the card does not fill up.
- In Home Assistant media, `sync-recordings.ps1` renames them to `YYYYMMDD/HHmmss.mp4` (chronological) so the gallery timeline and Media Browser are time-ordered.
- `bin/rec-web.sh` serves `/tmp/sd/record` on HTTP `:8080` with basic auth (credentials from `etc/rtsp.conf`) and regenerates `index.html` every 60 seconds.

## Main problem: SD recording stops after boot (`mp4record` stuck)

**Symptoms**

- The camera boots normally and live view works, but no new `.mp4` clips appear after a reboot.
- `ps w` shows `mp4record` (e.g. PID 281/284) with `wchan = futex_wait_queue_me`; utime/stime barely increase.
- The encoders (`VMFE0/1/2`, `VeChn*`) still produce frames, but `mp4record` waits on the frame-share semaphores `sem.fshare_read_notify_*` which stay at 0 (no frames shared with it).

**Root cause**

An `mp4record` started at boot does not finish `record_init` unless frames are streamed through the path set up by `cloud`/`p2p_tnp`. During research:

- An old `cloud` already running for a long time does **not** help.
- Running `p2p_tnp` alone does **not** help either.
- What helps: **kill `cloud`+`p2p_tnp`, then start them fresh** after `mp4record` is seen waiting in `futex_wait_queue_me`. At that point `mp4record` leaves the futex, `record_init` finishes, and new clips start being written.
- The first `start.sh` attempt that only waited a fixed time (e.g. 150 seconds) failed on boot: cloud was already running before `mp4record` was ready, leaving `mp4record` stuck.

**Fix in `start.sh` (v2)**

`start.sh` now runs a background warm-up sequence:

1. Wait for the `mp4record` process to appear with `wchan = futex_wait_queue_me` (max 120 s).
2. `killall cloud p2p_tnp`, wait 1 s, then start `./cloud` and `./p2p_tnp` **fresh**.
3. Wait until `mp4record` leaves `futex_wait_queue_me` (max 120 s).
4. `cloud-off.sh` turns cloud/P2P off again and keeps them off every 15 s.

The success line is written to `/tmp/sd/rtsp/log.txt`:

```
cloud warm-up done after 8s (mp4record=281 wchan=poll_schedule_timeout)
```

Because `start.sh` is launched from the SD card on every boot, the fix is permanent and survives power-cycling.

**Debug tips**

- Watch: `ps w | grep mp4record`, `cat /proc/<PID>/wchan`, `cat /proc/<PID>/stat` (fields 14/15 = utime/stime).
- Test recording quickly by injecting a motion event with `ipc_cmd`: `ipc_cmd -S 10` then `ipc_cmd -S 15` (motion start), and `ipc_cmd -S 8` (motion stop). Then count new files under `/tmp/sd/record`.
- Reboot the camera: plain `reboot` does not work on this firmware; use `sync; busybox reboot -f`.

## Other issues & fixes

| Symptom | Cause | Fix |
|---|---|---|
| Payload does not run after inserting the card | Card is exFAT/NTFS, files have CRLF, or wrong folder | Format as FAT32, ensure LF line endings, put `test/factory_test.sh` and `rtsp/` at the card root |
| HA gallery shows old dates / "No media found" although files exist | Media/app cache | Reload the dashboard, tap **Today**; if it persists: Companion App -> Troubleshooting -> **Reset frontend cache**. The card caches its day list in `localStorage` (`cgc_mscal1_*`, `cgc_msday1_*`) and the card JS is served with a 31-day `Cache-Control`, so bump the resource URL (`/local/camera-gallery-card.js?v=2`) to force the app to fetch fresh JS |
| Empty thumbnail boxes | H.265/HEVC clips cannot be decoded by the browser for previews | The files are valid; play them in Safari/iPhone or VLC/MX Player (check in Media Browser) |
| Sync task fails with `2147946720` (`0x800710E0`) | Task blocked by battery settings | Set `DisallowStartIfOnBatteries=false`, `StopIfGoingOnBatteries=false`, `StartWhenAvailable=true` |
| Sync task stuck at "Running" | SSH connection hangs (camera host key changes each boot; HAOS busy) | Use `BatchMode=yes ConnectTimeout=8 ConnectionAttempts=1 ServerAliveInterval=10 ServerAliveCountMax=2 StrictHostKeyChecking=no UserKnownHostsFile=NUL` plus the per-SSH timeout/retry helper in `sync-recordings.ps1`; set `ExecutionTimeLimit=PT20M` |
| Clips copied to media but not in the gallery | Sync has not run yet (every 10 min) | Run `Start-ScheduledTask -TaskName "YI-Sync-Recordings"` or wait; check `sync-recordings.log` |
| Camera clock wrong after reboot | No RTC battery | Let `time-sync.sh` sync via NTP; make sure `NTP_ROUTER` is your router IP |
| Camera unreachable from a phone outside the house, while SD recording continues | Laptop asleep/offline, HA VM not started, or phone Tailscale not Connected | Plug in / wake the laptop, wait for the HA VM, open Tailscale on the phone; see `docs/05` |
| Live view card errors on iPhone | The `camera` card in live mode is not compatible with the iPhone app | Use the `picture-entity` snapshot; tap to open live view |
| PTZ misses the target | Using vendor relative commands `-j/-J` directly | Use `ptz-rel.sh`/`ptz-abs.sh` with closed-loop correction |
| No new recordings on motion | `mp4record` stuck on futex (see above) | Make sure `start.sh` v2 is installed; check the warm-up log line |
| Camera "phones home" to the YI cloud | `cloud-off.sh` not running / `hosts.block` not copied | Check `/home/app/wp_cmd` has no `cloud`/`p2p_tnp` entries and `/etc/hosts` lists the blocked domains; restart `start.sh` |
