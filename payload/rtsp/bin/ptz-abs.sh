#!/bin/sh
# Absolute PTZ move with closed-loop correction.
# usage: ptz-abs.sh X Y      (degrees, as reported by 'ipc_cmd -g')
# Works around h305r quirks: 'ipc_cmd -j' moves AWAY from the target and
# 'ipc_cmd -J dx' is inverted on X with a different scale on Y, so we
# iterate: read position, send a corrected relative step, repeat.
IPC=/tmp/sd/rtsp/bin/ipc_cmd
TX=$1
TY=$2
TOL=3
MAXITER=20

clamp() {
    v=$1
    lim=$2
    if [ "$v" -gt "$lim" ]; then v=$lim; fi
    nv=$((0 - lim))
    if [ "$v" -lt "$nv" ]; then v=$nv; fi
    echo $v
}

i=0
while [ $i -lt $MAXITER ]; do
    pos=$($IPC -g | grep -E '^[0-9]' | tail -1)
    [ -z "$pos" ] && break
    cx=${pos%,*}
    cy=${pos#*,}
    cx=${cx%.*}; cy=${cy%.*}
    dx=$(awk -v c="$cx" -v t="$TX" 'BEGIN{d=c-t; printf "%d", d}')
    dy=$(awk -v c="$cy" -v t="$TY" 'BEGIN{d=(t-c)*2; printf "%d", d}')
    adx=${dx#-}; ady=${dy#-}
    if [ "$adx" -le "$TOL" ] && [ "$ady" -le "$TOL" ]; then
        break
    fi
    # step limit keeps the move smooth and avoids overshoot
    dx=$(clamp "$dx" 15)
    dy=$(clamp "$dy" 20)
    $IPC -J $dx,$dy >/dev/null 2>&1
    sleep 1
    i=$((i+1))
done
$IPC -m STOP >/dev/null 2>&1
sleep 1
if [ "$PTZ_VERBOSE" = "1" ]; then
    $IPC -g | grep -E '^[0-9]' | tail -1
fi
