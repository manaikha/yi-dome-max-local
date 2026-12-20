#!/bin/sh
# Delete old recordings to keep the SD card from filling up.
# Config: /tmp/sd/rtsp/etc/record.conf  (KEEP_DAYS)
RTSP=/tmp/sd/rtsp
CONF=$RTSP/etc/record.conf
REC=/tmp/sd/record
BB=$RTSP/bin/busybox_yh
LOG=$RTSP/record.log

KEEP_DAYS=7
[ -f $CONF ] && . $CONF

[ -d $REC ] || exit 0

$BB find $REC -type f -name '*.mp4' -mtime +$KEEP_DAYS -delete 2>/dev/null
$BB find $REC -type f -name '*.tmp' -mtime +1 -delete 2>/dev/null
$BB find $REC -type d -empty -delete 2>/dev/null

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== cleanup $(date): kept last ${KEEP_DAYS} days ===" >> $LOG
