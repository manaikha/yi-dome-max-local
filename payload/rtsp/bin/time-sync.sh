#!/bin/sh
# Keep the camera clock sane without the YI cloud (the camera has no RTC battery
# and the stock firmware sets time from the cloud).
# At boot: restore the last time saved on SD, then try NTP.
# While running: save the clock every 5 min and re-sync over NTP every hour.
RTSP=/tmp/sd/rtsp
BB=$RTSP/bin/busybox_yh
STAMP=$RTSP/etc/last_time
LOG=$RTSP/time.log

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== time-sync start $(date) ===" >> $LOG

Y=$(date +%Y)
if [ "$Y" -lt 2020 ] 2>/dev/null && [ -s $STAMP ]; then
    T=$(cat $STAMP)
    case $T in
        ''|*[!0-9]*) ;;
        *) date -s @$T >> $LOG 2>&1; echo "$(date) restored $T from SD" >> $LOG ;;
    esac
fi

ntp_once() {
    $BB ntpd -n -q -p "$1" >> $LOG 2>&1 &
    P=$!
    sleep "$2"
    kill $P 2>/dev/null
}

# Replace 192.168.1.1 with your LAN router/gateway IP address.
NTP_ROUTER=192.168.1.1
try_ntp() {
    ntp_once $NTP_ROUTER 5
    ntp_once pool.ntp.org 10
    echo "$(date) ntp pass done: $(date +%s)" >> $LOG
}

try_ntp

i=0
while :; do
    date +%s > $STAMP.tmp 2>/dev/null && mv $STAMP.tmp $STAMP 2>/dev/null
    i=$((i+1))
    [ $((i % 12)) -eq 0 ] && try_ntp
    sleep 300
done
