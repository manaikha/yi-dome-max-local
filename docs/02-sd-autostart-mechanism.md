# 02 - Autostart Mechanism from the SD Card

The payload runs automatically when the camera boots **without modifying the firmware**. All files live on the SD card the camera already uses for recording.

## SD card requirements

1. **File system must be FAT32 / vfat.** If the card is exFAT/NTFS, the boot script cannot mount it and the payload will not run. Back up recordings and reformat the card to FAT32.
2. **Unix line endings (LF).** Do not edit the scripts with Windows Notepad, which inserts CRLF. Use an editor that supports LF or run `dos2unix`.
3. Script files should be executable (`chmod 755`); vfat usually treats all files as executable anyway.

## How the firmware invokes the payload

On stock firmware, boot runs `/home/app/script/factory_test.sh` as root. Its content is:

```sh
if [ -f "/tmp/sd/test/factory_test.sh" ]; then
    /tmp/sd/test/factory_test.sh
    sleep 1000
fi
```

`/tmp/sd` is the SD card mount point. So if the card contains `test/factory_test.sh`, that file is what gets executed.

Because the firmware then runs `sleep 1000` (blocking boot), our payload (`payload/test/factory_test.sh`) does:

```sh
if [ -f /tmp/sd/rtsp/start.sh ]; then
    sh /tmp/sd/rtsp/start.sh &
fi
kill -9 $PPID 2>/dev/null
exit 0
```

- `start.sh` is launched in the background.
- `kill -9 $PPID` kills the parent shell (the stock script) so `sleep 1000` never runs and boot continues normally.
- The stock camera apps (`oss`, `mp4record`, etc.) keep running as usual.

## Folder layout on the SD card

```
X:\
+-- test\
|   +-- factory_test.sh        <- automatic boot trigger
+-- rtsp\
|   +-- start.sh               <- payload orchestrator
|   +-- bin\                   <- scripts & binaries
|   +-- etc\                   <- configuration (rtsp.conf, mqtt.conf, ...)
|   +-- lib\                   <- extra libraries
|   +-- onvif\                 <- ONVIF server
|   +-- authorized_keys        <- public SSH key(s) for Dropbear
+-- record\                    <- camera recordings (created by firmware)
```

Inside the camera, the card is mounted at `/tmp/sd`.

## Factory mode (firmware dump only - optional)

Besides the `factory_test.sh` hook, Anyka firmware generally has a Factory mode: if the card root has a `Factory/` folder containing `config.sh`, the firmware runs `config.sh` instead of the camera app. That script dumps `/dev/mtd*` + system info before setting up the payload.

**Note:** in Factory mode the camera app does not start (no recording / no picture). This is expected. A copy of the scripts is in `payload/firmware-dump/`.

## Reversibility

- **Disable the payload:** remove the SD card or delete `test/factory_test.sh` (and the `rtsp/` folder). The next boot returns to stock behavior (YI cloud active again).
- **Restore cloud from inside the payload:** `start.sh` calls `bin/cloud-off.sh`, which filters `/home/app/wp_cmd` and backs up the original to `rtsp/backup/wp_cmd.orig`. Copy that backup back over `/home/app/wp_cmd`, remove the `cloud-off.sh` call and `etc/hosts.block` copy from `start.sh`, then reboot.
- The payload writes to no flash partition.
