#!/bin/sh
# Start the ONVIF server (busybox-httpd + onvif_simple_server CGI) for the YI Dome Max
RTSP=/tmp/sd/rtsp
DEST=/tmp/onvif
BB=$RTSP/bin/busybox_yh
LOG=$RTSP/onvif.log

[ -f $LOG ] && mv $LOG $LOG.old
echo "=== onvif start $(date) ===" >> $LOG

# Stop any previous instance first: an old httpd keeps port 80 and, once the
# document root is recreated, it serves stale paths (404 for everything).
for p in $(ps | grep busybox_yh | grep httpd | grep -v grep | awk '{print $1}'); do
    kill $p 2>/dev/null
done
sleep 1

mkdir -p $DEST
rm -rf $DEST/www
cp -r $RTSP/onvif/www $DEST/www

# Service entry points are symlinks to the CGI binary.
cd $DEST/www/onvif
for s in device_service ptz_service media_service media2_service events_service deviceio_service; do
    ln -sf onvif_simple_server $s
done

# Mirror the *_service_files directories at the document root as well.
cd $DEST/www
for d in device_service_files ptz_service_files media_service_files media2_service_files events_service_files generic_files; do
    [ -e "$d" ] || ln -s onvif/$d $d
done

cp $RTSP/onvif/onvif_simple_server.conf /tmp/onvif_simple_server.conf
: > $DEST/httpd.conf

$BB httpd -f -p 80 -h $DEST/www -c $DEST/httpd.conf >> $LOG 2>&1 &
echo "httpd pid $!" >> $LOG

echo "=== onvif done $(date) ===" >> $LOG
