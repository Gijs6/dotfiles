#!/bin/bash

exec 9>"$XDG_RUNTIME_DIR/wake-outputs.lock"
flock 9

for _ in {1..10}; do
    lid_closed=false
    grep -qs closed /proc/acpi/button/lid/*/state && lid_closed=true

    swaymsg -r -t get_outputs |
        jq -r --argjson lid_closed "$lid_closed" '.[]
            | select((.active and .power) | not)
            | select(($lid_closed and .name == "eDP-1") | not)
            | "\(.name) \(.active) \(.power)"' |
        while read -r name active power; do
            logger -t wake-outputs "$name is off (active=$active power=$power), turning it on"
            [ "$active" = true ] || swaymsg "output $name enable" 9>&-
            swaymsg "output $name power on" 9>&-
        done

    sleep 1
done
