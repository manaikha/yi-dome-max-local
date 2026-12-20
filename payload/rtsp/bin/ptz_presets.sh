#!/bin/sh
# ONVIF preset helper. Presets are stored on the SD card, so ONVIF tokens do
# not depend on ipc_cmd's internal slots (which only support "first free").
# File format per line: N=NAME,X,Y
CONF=/tmp/sd/rtsp/etc/ptz_presets.conf
IPC=/tmp/sd/rtsp/bin/ipc_cmd
ABS=/tmp/sd/rtsp/bin/ptz-abs.sh

mkdir -p /tmp/sd/rtsp/etc
[ -f $CONF ] || : > $CONF

ACTION=none
NUM=-1
NAME=""

while [ $# -gt 0 ]; do
    case $1 in
        -a|--action) ACTION=$2; shift 2 ;;
        -n|--number) NUM=$2; shift 2 ;;
        -m|--name)   NAME=$2; shift 2 ;;
        *) shift ;;
    esac
done

get_pos() {
    $IPC -g | grep -E '^[0-9]' | tail -1
}

get_line() {
    grep "^$1=" $CONF 2>/dev/null | tail -1
}

set_line() {
    # set_line NUM NAME X Y
    tmp=/tmp/ptz_presets.tmp
    grep -v "^$1=" $CONF > $tmp 2>/dev/null
    echo "$1=$2,$3,$4" >> $tmp
    sort -t= -k1 $tmp > $CONF
    rm -f $tmp
}

del_line() {
    tmp=/tmp/ptz_presets.tmp
    grep -v "^$1=" $CONF > $tmp 2>/dev/null
    mv $tmp $CONF
}

first_free() {
    i=1
    while [ $i -le 7 ]; do
        if ! grep -q "^$i=" $CONF; then echo $i; return; fi
        i=$((i+1))
    done
    echo ""
}

case $ACTION in
    get_presets)
        cat $CONF
        ;;
    go_preset)
        line=$(get_line $NUM)
        if [ -z "$line" ]; then echo "Preset $NUM not found" >&2; exit 1; fi
        coords=${line#*=}
        coords=${coords#*,}
        x=${coords%,*}
        y=${coords#*,}
        sh $ABS $x $y
        ;;
    add_preset)
        pos=$(get_pos)
        if [ -z "$pos" ]; then echo "Error getting PTZ position" >&2; exit 1; fi
        x=${pos%,*}
        y=${pos#*,}
        if [ "$NUM" -lt 0 ]; then
            NUM=$(first_free)
            if [ -z "$NUM" ]; then echo "No free preset available" >&2; exit 1; fi
        fi
        set_line $NUM "$NAME" $x $y
        [ "$PTZ_VERBOSE" = "1" ] && echo "Preset $NUM ($NAME) saved at $x,$y"
        ;;
    del_preset)
        del_line $NUM
        [ "$PTZ_VERBOSE" = "1" ] && echo "Preset $NUM removed"
        ;;
    set_home_position)
        pos=$(get_pos)
        if [ -z "$pos" ]; then echo "Error getting PTZ position" >&2; exit 1; fi
        x=${pos%,*}
        y=${pos#*,}
        set_line 0 "Home" $x $y
        [ "$PTZ_VERBOSE" = "1" ] && echo "Home set at $x,$y"
        ;;
    *)
        echo "Invalid action received" >&2
        exit 1
        ;;
esac
