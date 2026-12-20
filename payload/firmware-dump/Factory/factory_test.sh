#!/bin/sh
# Presence of this file makes YI stock init.sh run Factory/config.sh.
# Also run the payload here in case this file is executed directly.
if [ -f /tmp/sd/Factory/config.sh ]; then
  sh /tmp/sd/Factory/config.sh
elif [ -f /mnt/Factory/config.sh ]; then
  sh /mnt/Factory/config.sh
fi
exit 0
