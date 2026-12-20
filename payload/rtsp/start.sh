#!/bin/sh
# RTSP autostart for YI Dome Max (h305r)
SD=/tmp/sd
RTSP=$SD/rtsp
LOG=$RTSP/log.txt
BIN=$RTSP/bin

# Optional RTSP credentials (etc/rtsp.conf: RTSP_USER, RTSP_PASS)
RTSP_USER=
RTSP_PASS=
[ -f $RTSP/etc/rtsp.conf ] && . $RTSP/etc/rtsp.conf

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== payload start $(date) ===" >> $LOG

# Backup unblock in case the wrapper-kill in test/factory_test.sh failed
( sleep 30; killall sleep 2>/dev/null ) &

export LD_LIBRARY_PATH=$RTSP/lib:/home/lib:/home/ms:/home/app/locallib:/lib:/usr/lib
cd $BIN

# ---------- YI cloud/P2P warm-up, then off ----------
# mp4record waits on the frame-share semaphores at boot; it only finishes its
# init after cloud has run for a few seconds. So let cloud run until
# mp4record leaves the futex wait, then keep cloud/p2p off as before.
cp $RTSP/etc/hosts.block /etc/hosts 2>/dev/null
(
    cd /home/app
    # 1) wait for mp4record to appear and start waiting for frames
    MP=
    i=0
    while [ $i -lt 120 ]; do
        [ -z "$MP" ] && MP=$(ps w | awk '/mp4record/ && !/awk/ {print $1; exit}')
        W=$(cat /proc/$MP/wchan 2>/dev/null)
        [ -n "$MP" ] && [ "$W" = "futex_wait_queue_me" ] && break
        sleep 2
        i=$((i+2))
    done
    # 2) start cloud/p2p FRESH after that (an old cloud instance does not help)
    killall cloud p2p_tnp 2>/dev/null
    sleep 1
    ./cloud >/dev/null 2>&1 &
    ./p2p_tnp >/dev/null 2>&1 &
    # 3) wait for mp4record to finish init
    i=0
    while [ $i -lt 120 ]; do
        W=$(cat /proc/$MP/wchan 2>/dev/null)
        [ -n "$W" ] && [ "$W" != "futex_wait_queue_me" ] && break
        sleep 2
        i=$((i+2))
    done
    echo "cloud warm-up done after ${i}s (mp4record=$MP wchan=$W)" >> $LOG
    sh $RTSP/bin/cloud-off.sh >/dev/null 2>&1 &
) &
(sh $RTSP/bin/time-sync.sh >/dev/null 2>&1 &)
echo "cloud warm-up/time-sync started" >> $LOG

# ---------- SSH debug access (port 2222, key-only, no password) ----------
mkdir -p /tmp/dropbear /root/.ssh
chmod 700 /root/.ssh
cp $RTSP/authorized_keys /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
if [ ! -f /tmp/dropbear/hk_ed25519 ]; then
    ./dropbearmulti dropbearkey -t ed25519 -f /tmp/dropbear/hk_ed25519 >> $LOG 2>&1
fi
./dropbearmulti dropbear -r /tmp/dropbear/hk_ed25519 -D /root/.ssh -s -p 2222 -F >> $LOG 2>&1 &
echo "dropbear pid $!" >> $LOG

# ---------- wait for the encoder app ----------
i=0
while [ $i -lt 240 ]; do
    if ps | grep -v grep | grep -q oss; then
        break
    fi
    sleep 1
    i=$((i+1))
done
echo "--- oss detected after ${i}s ---" >> $LOG
sleep 20

# h264grabber needs a bigger stack than the 256k default (segfault otherwise)
ulimit -s 8192

killall h264grabber h264grabber2 rRTSPServer 2>/dev/null
rm -f /tmp/h264_high_fifo /tmp/h264_low_fifo
./h264grabber -m h305r -r high -f >> $LOG 2>&1 &
echo "grabber high pid $!" >> $LOG
./h264grabber -m h305r -r low -f >> $LOG 2>&1 &
echo "grabber low pid $!" >> $LOG
sleep 3

HIGHCODEC=$(cat /tmp/highres 2>/dev/null)
LOWCODEC=$(cat /tmp/lowres 2>/dev/null)
echo "codec high: $HIGHCODEC low: $LOWCODEC" >> $LOG
AUTH=""
[ -n "$RTSP_USER" ] && AUTH="-u $RTSP_USER -w $RTSP_PASS"
if [ -n "$HIGHCODEC" ]; then
    ./rRTSPServer -r high -C $HIGHCODEC -p 554 $AUTH >> $LOG 2>&1 &
    echo "rtsp high pid $! auth=${RTSP_USER:+on}" >> $LOG
fi
if [ -n "$LOWCODEC" ]; then
    ./rRTSPServer -r low -c $LOWCODEC -p 8554 $AUTH >> $LOG 2>&1 &
    echo "rtsp low pid $!" >> $LOG
fi

# ---------- ONVIF control (PTZ etc.) on port 80 ----------
sh $RTSP/onvif/onvif-start.sh

# ---------- Motion-triggered SD recording ----------
# Record only on motion (not continuously) and clean old clips hourly.
$BIN/ipc_cmd -v DETECT >> $LOG 2>&1
( while :; do sh $RTSP/bin/record-cleanup.sh; sleep 3600; done ) &

# ---------- MQTT motion events (if configured) ----------
if [ -f $RTSP/etc/mqtt.conf ]; then
    (sh $RTSP/bin/mqtt-motion.sh >/dev/null 2>&1 &)
    echo "mqtt-motion started" >> $LOG
fi

# ---------- SD recording browser over HTTP (basic auth) ----------
[ -f /etc/mime.types ] || cp $RTSP/etc/mime.types /etc/mime.types
(sh $RTSP/bin/rec-web.sh >/dev/null 2>&1 &)
echo "rec-web started" >> $LOG

echo "=== payload done $(date) ===" >> $LOG
