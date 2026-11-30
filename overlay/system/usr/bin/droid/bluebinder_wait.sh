#!/bin/sh

while true
do
    /usr/bin/getprop | grep -q init.svc.*.bluetooth.audio
    if [ $? -eq 0 ] ; then
        bt_status=$(/usr/bin/getprop |grep "init.svc.*bluetooth" |grep -v audio |grep -o "\[running\]")
    else
        bt_status=$(/usr/bin/getprop |grep "init.svc.*bluetooth" |grep -o "\[running\]")
    fi
    if [ "$bt_status" = "[running]" ] ; then
        echo "Bluetooth service running"
        break
    fi
    echo "Waiting for bluetooth service"
    sleep 1
done

# vince (pronto/WCNSS): Bluetooth and Wi-Fi share the WCNSS core. If the
# Bluetooth HAL initialises before the WLAN driver has brought the radio up,
# its CheckDigPinConnectivity check fails, the HAL aborts and restarts the
# core in a loop, and WLAN start (WDA_start) fails too. Wait for wlan0 first.
# Stay under the unit's TimeoutStartSec=60.
i=0
while [ ! -e /sys/class/net/wlan0 ] && [ $i -lt 50 ]; do
    [ $i -eq 0 ] && echo "Waiting for wlan0 before starting Bluetooth"
    sleep 1
    i=$((i + 1))
done
exit 0
