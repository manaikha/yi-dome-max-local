# SD Payload

Copy the contents of this folder to the **root of a FAT32 SD card** so that, inside the camera (mounted at `/tmp/sd`), it becomes:

```
/tmp/sd/test/factory_test.sh     <- boot autostart trigger
/tmp/sd/rtsp/start.sh            <- service orchestrator
/tmp/sd/rtsp/bin/                <- scripts (from this repo)
/tmp/sd/rtsp/etc/                <- configuration (copy from *.example, fill in your values)
/tmp/sd/rtsp/lib/                <- extra libraries (not included)
/tmp/sd/rtsp/onvif/              <- onvif-start.sh + config + binary + www
/tmp/sd/rtsp/authorized_keys     <- your public SSH key(s) (copy from .example)
/tmp/sd/rtsp/backup/             <- created automatically by cloud-off.sh
```

## What you must provide yourself

All files in this folder are original work (MIT). Attribution for referenced third-party projects is in [../CREDITS.md](../CREDITS.md). The following binaries and libraries are **not included** (they belong to the firmware/third-party projects). Extract them from your own camera's firmware dump or a matching community release (`roleoroleo/yi-hack-MStar` GPL-3.0 for the h305r, `roleoroleo/onvif_simple_server` GPL-3.0):

- `rtsp/bin/`: `busybox_yh`, `dropbearmulti`, `h264grabber`, `h264grabber2`, `rRTSPServer`, `rtsp_server_yi`, `ipc_cmd`, `mosquitto_pub`
- `rtsp/lib/`: `libcrypt.so.1`, `libutil.so.1`, `libmosquitto.so.1`
- `rtsp/onvif/onvif_simple_server` + `rtsp/onvif/www/onvif/` (XML `.xml.gz` from the `onvif_simple_server` package)

## Configuration

```sh
cd rtsp/etc
cp rtsp.conf.example rtsp.conf          # set RTSP_USER/RTSP_PASS
cp mqtt.conf.example mqtt.conf          # set BROKER, MQTT_USER, MQTT_PASS
cd ../onvif
cp onvif_simple_server.conf.example onvif_simple_server.conf
#   edit url=rtsp://CAMERA_IP:8554/ch0_1.h264 -> your camera IP
cd ..
cp authorized_keys.example authorized_keys   # add your public SSH key(s)
```

Make sure all script files use **LF** line endings, then `chmod +x` if needed (vfat usually treats them as executable).

## Verify after rebooting the camera

```sh
# On the camera (SSH port 2222):
tail -n 20 /tmp/sd/rtsp/log.txt
ps w | grep -E 'rRTSPServer|h264grabber|dropbear|onvif|busybox_yh'

# From the laptop:
ffplay -rtsp_transport tcp rtsp://cam:PASSWORD@192.168.1.50:8554/ch0_1.h264
```

Service details are in `docs/03-sd-payload.md`; recording issues in `docs/06-recordings-and-troubleshooting.md`.
