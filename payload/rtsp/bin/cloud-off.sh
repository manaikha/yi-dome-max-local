#!/bin/sh
# Keep the YI cloud/P2P stack off (reversible).
# watch_process restarts every process listed in /home/app/wp_cmd, so the
# cloud and p2p_tnp entries are removed from that list. The original file is
# backed up on the SD card (rtsp/backup/wp_cmd.orig) for easy restore.
RTSP=/tmp/sd/rtsp
WP=/home/app/wp_cmd
BK=$RTSP/backup/wp_cmd.orig
LOG=$RTSP/cloud-off.log

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== cloud-off start $(date) ===" >> $LOG

filter_wp() {
    [ -f $WP ] || return 0
    grep -q 'process:\[cloud\]\|process:\[p2p_tnp\]' $WP || return 0
    mkdir -p $RTSP/backup
    [ -f $BK ] || cp $WP $BK
    awk '/^process:\[(cloud|p2p_tnp)\]$/{skip=1; next} skip{skip=0; next} {print}' $WP > $WP.new && mv $WP.new $WP
    echo "$(date) wp_cmd: cloud/p2p entries removed" >> $LOG
}

while :; do
    filter_wp
    K=0
    killall cloud 2>/dev/null && K=1
    killall p2p_tnp 2>/dev/null && K=1
    killall cloudAPI 2>/dev/null && K=1
    [ $K = 1 ] && echo "$(date) killed cloud/p2p/cloudAPI" >> $LOG
    sleep 15
done
