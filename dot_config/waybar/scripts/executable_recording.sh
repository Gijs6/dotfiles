#!/bin/bash

state=$XDG_RUNTIME_DIR/recording

if [ -s "$state" ] && read -r pid start < "$state" && kill -0 "$pid" 2>/dev/null; then
    seconds=$(($(date +%s) - start))
    printf '{"text":"<span color=\\"#f07178\\">󰑊</span> %02d:%02d","class":"on","tooltip":"Recording: on\\nClick to stop"}\n' $((seconds / 60)) $((seconds % 60))
else
    echo '{"text":"","class":"off","tooltip":"Recording: off"}'
fi
