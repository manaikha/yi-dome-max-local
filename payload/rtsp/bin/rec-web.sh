#!/bin/sh
# Browse SD recordings over HTTP with basic auth.
# Config: etc/rtsp.conf (RTSP_USER, RTSP_PASS), etc/web.conf (WEB_PORT)
RTSP=/tmp/sd/rtsp
BIN=$RTSP/bin
REC=/tmp/sd/record
LOG=$RTSP/web.log
BB=$BIN/busybox_yh

WEB_PORT=8080
[ -f $RTSP/etc/web.conf ] && . $RTSP/etc/web.conf

RTSP_USER=
RTSP_PASS=
[ -f $RTSP/etc/rtsp.conf ] && . $RTSP/etc/rtsp.conf
[ -n "$RTSP_USER" ] || exit 0

mkdir -p $REC
printf '/:%s:%s\n' "$RTSP_USER" "$RTSP_PASS" > /tmp/httpd.conf

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== rec-web start $(date) ===" >> $LOG

gen_index() {
    {
        echo '<!doctype html><html><head><meta charset="utf-8">'
        echo '<meta name="viewport" content="width=device-width,initial-scale=1">'
        echo '<title>YI recordings</title>'
        echo '<style>body{font-family:sans-serif;margin:16px;max-width:720px}'
        echo 'a{display:block;padding:10px 0;border-bottom:1px solid #ddd;color:#036;text-decoration:none}'
        echo '.d{font-weight:bold;margin-top:18px;color:#555}</style></head><body>'
        echo '<h3>YI Dome Max recordings</h3>'
        echo "<p>$(date) &middot; clips are kept for 7 days</p>"
        echo '<p>If a video does not play in the browser, tap its link and open it with VLC / MX Player.</p>'
        for d in $($BB find $REC -type d | sort -r); do
            [ "$d" = "$REC" ] && continue
            echo "<div class=\"d\">$(basename $d)</div>"
            for f in $($BB find $d -type f -name '*.mp4' | sort -r); do
                echo "<a href=\"${f#$REC/}\">$(basename $f)</a>"
            done
        done
        for f in $REC/*.mp4; do
            [ -f "$f" ] || continue
            echo "<a href=\"$(basename $f)\">$(basename $f)</a>"
        done
        echo '</body></html>'
    } > $REC/index.html.new
    mv $REC/index.html.new $REC/index.html
}

gen_index
( while :; do sleep 60; gen_index; done ) &

while :; do
    echo "httpd start $(date) port $WEB_PORT" >> $LOG
    $BB httpd -f -p $WEB_PORT -c /tmp/httpd.conf -h $REC >> $LOG 2>&1
    echo "httpd exited, restart in 5s" >> $LOG
    sleep 5
done
