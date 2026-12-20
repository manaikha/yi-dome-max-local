#!/bin/sh
# Publish camera motion events to MQTT, read from the firmware alarm log.
# The firmware rewrites /tmp/debug_alarm.txt, so poll it instead of tail -f.
# Config: /tmp/sd/rtsp/etc/mqtt.conf  (BROKER, PORT, PREFIX)
RTSP=/tmp/sd/rtsp
BIN=$RTSP/bin
LOG=$RTSP/mqtt.log
CONF=$RTSP/etc/mqtt.conf
ALARM=/tmp/debug_alarm.txt

BROKER=127.0.0.1
PORT=1883
PREFIX=yi-cam
MQTT_USER=
MQTT_PASS=
[ -f $CONF ] && . $CONF
AUTH=""
[ -n "$MQTT_USER" ] && AUTH="-u $MQTT_USER -P $MQTT_PASS"

export LD_LIBRARY_PATH=$RTSP/lib:/home/lib:/home/ms:/home/app/locallib:/lib:/usr/lib

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== mqtt start $(date) ===" >> $LOG

pub() {
    # pub TOPIC PAYLOAD [RETAIN]
    R=""
    [ "$3" = "retain" ] && R="-r"
    $BIN/mosquitto_pub -h $BROKER -p $PORT $AUTH -t "$PREFIX/$1" -m "$2" $R >> $LOG 2>&1
}

pub status online retain
trap 'pub status offline retain; exit 0' INT TERM HUP

# Home Assistant MQTT discovery (retained): motion, online status, last clip.
pub_disc() {
    # pub_disc TOPIC_SUFFIX JSON
    $BIN/mosquitto_pub -h $BROKER -p $PORT $AUTH -r -t "homeassistant/$1/config" -m "$2" >> $LOG 2>&1
}
DEVICE='"device":{"identifiers":["yi_dome_max"],"name":"YI Dome Max","manufacturer":"YI","model":"h305r"}'
pub_disc binary_sensor/yi_cam_motion "{\"name\":\"Motion\",\"state_topic\":\"$PREFIX/motion\",\"payload_on\":\"start\",\"payload_off\":\"stop\",\"device_class\":\"motion\",\"unique_id\":\"yi_cam_motion\",$DEVICE}"
pub_disc binary_sensor/yi_cam_status "{\"name\":\"Online\",\"state_topic\":\"$PREFIX/status\",\"payload_on\":\"online\",\"payload_off\":\"offline\",\"device_class\":\"connectivity\",\"unique_id\":\"yi_cam_status\",$DEVICE}"
pub_disc sensor/yi_cam_record "{\"name\":\"Last clip\",\"state_topic\":\"$PREFIX/record/file\",\"unique_id\":\"yi_cam_record\",$DEVICE}"
echo "discovery published" >> $LOG

# Last motion event line currently in the log.
last_event() {
    grep -E 'motion_(start|stop)=1' $ALARM 2>/dev/null | tail -1
}

# Event time of a log line (mark=alarmtrack,time=NNNN,...).
event_time() {
    echo "$1" | sed -n 's/^[^,]*,time=\([0-9]*\).*/\1/p'
}

# Current motion state, restored from the last event in the log.
LAST=$(last_event)
case "$LAST" in
    *motion_start=1*) CUR=start ;;
    *)                CUR=stop ;;
esac
LAST_TIME=$(event_time "$LAST")
KEY=$LAST
pub motion $CUR retain
echo "initial motion state: $CUR (time $LAST_TIME)" >> $LOG

# Newest recorded clip, to announce new files after an event.
newest_clip() {
    ls -t /tmp/sd/record/*/*.mp4 2>/dev/null | sed -n '1p'
}
LAST_CLIP=$(newest_clip)

# mp4record finalizes a clip a while after the event, so check on every event.
check_clip() {
    CLIP=$(newest_clip)
    if [ -n "$CLIP" ] && [ "$CLIP" != "$LAST_CLIP" ]; then
        LAST_CLIP=$CLIP
        pub record/file "${CLIP#/tmp/sd/record/}"
        echo "$(date) clip $(basename $CLIP)" >> $LOG
    fi
}

while :; do
    sleep 1
    K=$(last_event)
    [ "$K" = "$KEY" ] && continue
    T=$(event_time "$K")
    # The firmware log can rewind to older content; ignore stale events.
    if [ -z "$T" ] || [ "$T" -lt "${LAST_TIME:-0}" ] 2>/dev/null; then
        continue
    fi
    KEY=$K
    LAST_TIME=$T
    case "$K" in
        *motion_start=1*)
            if [ "$CUR" != "start" ]; then
                CUR=start
                pub motion start retain
                echo "$(date) motion start (time $T)" >> $LOG
            fi
            ;;
        *motion_stop=1*)
            if [ "$CUR" != "stop" ]; then
                CUR=stop
                pub motion stop retain
                echo "$(date) motion stop (time $T)" >> $LOG
            fi
            ;;
    esac
    check_clip
done
