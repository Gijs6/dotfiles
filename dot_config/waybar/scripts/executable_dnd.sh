#!/bin/bash

if [ "$1" == "toggle" ]; then
    makoctl mode -t do-not-disturb > /dev/null
    pkill -RTMIN+8 waybar
    exit 0
fi

if makoctl mode 2>/dev/null | grep -qx do-not-disturb; then
    echo '{"text":"DND","class":"on","tooltip":"Notifications: PAUSED\nShown: critical only"}'
else
    echo '{"text":"NTF","class":"off","tooltip":"Notifications: ON"}'
fi
