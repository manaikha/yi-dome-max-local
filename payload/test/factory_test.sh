#!/bin/sh
# Trigger for stock /home/app/script/factory_test.sh (runs as root at boot).
# Launch the RTSP deploy in background, then kill the stock wrapper shell so
# its trailing 'sleep 1000' never runs and boot continues normally.
if [ -f /tmp/sd/rtsp/start.sh ]; then
    sh /tmp/sd/rtsp/start.sh &
fi
kill -9 $PPID 2>/dev/null
exit 0
