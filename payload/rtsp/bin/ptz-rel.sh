#!/bin/sh
# Relative PTZ move with closed-loop correction.
# usage: ptz-rel.sh DX DY      (degrees, display space as reported by -g)
# Converts the relative ONVIF request into an absolute target and lets
# ptz-abs.sh handle the h305r quirks.
IPC=/tmp/sd/rtsp/bin/ipc_cmd
DX=$1
DY=$2
pos=$($IPC -g | grep -E '^[0-9]' | tail -1)
if [ -z "$pos" ]; then
    echo "Error getting PTZ position"
    exit 1
fi
cx=${pos%,*}
cy=${pos#*,}
tx=$(awk -v c="$cx" -v d="$DX" 'BEGIN{printf "%.1f", c+d}')
ty=$(awk -v c="$cy" -v d="$DY" 'BEGIN{printf "%.1f", c+d}')
sh /tmp/sd/rtsp/bin/ptz-abs.sh $tx $ty
