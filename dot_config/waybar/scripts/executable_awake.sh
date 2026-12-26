#!/bin/bash

state=$XDG_RUNTIME_DIR/awake

if [ "$1" == "toggle" ]; then
    rm "$state" 2>/dev/null || touch "$state"
    pkill -RTMIN+10 -x waybar
    exit 0
fi

if [ -e "$state" ]; then
    echo '{"text":"<span color=\"#d2a6ff\">󰅶</span>","class":"on","tooltip":"Stay awake: on\nClick to turn off"}'
else
    echo '{"text":"","class":"off","tooltip":"Stay awake: off"}'
fi
