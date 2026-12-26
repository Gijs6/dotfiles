#!/bin/bash

if [ "$1" == "toggle" ]; then
    makoctl mode -t do-not-disturb > /dev/null
    pkill -RTMIN+8 waybar
    exit 0
fi

if makoctl mode 2>/dev/null | grep -qx do-not-disturb; then
    echo '{"text":"<span color=\"#f07178\">󰂛</span>","class":"on","tooltip":"Notifications: paused\nShown: critical only"}'
else
    echo '{"text":"","class":"off","tooltip":"Notifications: on"}'
fi
