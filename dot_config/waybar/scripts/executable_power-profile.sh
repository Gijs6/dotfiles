#!/bin/bash

dest=net.hadess.PowerProfiles
path=/net/hadess/PowerProfiles

active() {
    busctl -j get-property "$dest" "$path" "$dest" ActiveProfile 2>/dev/null | jq -r '.data'
}

if [ "$1" == "next" ]; then
    case "$(active)" in
        power-saver) next=balanced ;;
        balanced) next=performance ;;
        *) next=power-saver ;;
    esac
    busctl set-property "$dest" "$path" "$dest" ActiveProfile s "$next"
    exit 0
fi

print_status() {
    local profile driver
    profile=$(active)

    if [ -z "$profile" ]; then
        echo '{"text":"<span color=\"#f07178\">󰓅</span>","class":"error","tooltip":"Power profile: error\nReason: power-profiles-daemon not running"}'
        return
    fi

    driver=$(busctl -j get-property "$dest" "$path" "$dest" Profiles 2>/dev/null | jq -r --arg p "$profile" '.data[] | select(.Profile.data == $p) | .CpuDriver.data // "unknown"')

    case "$profile" in
        performance) text="<span color='#d2a6ff'>󰓅</span> performance" ;;
        balanced) text="" ;;
        power-saver) text="<span color='#d2a6ff'>󰌪</span> saver" ;;
        *) text="<span color='#e6b450'>󰓅</span>" ;;
    esac

    jq -nc --arg text "$text" --arg class "$profile" --arg state "$(echo "$profile" | tr '-' ' ')" --arg driver "$driver" \
        '{text: $text, class: $class, tooltip: "Power profile: \($state)\nCPU driver: \($driver)"}'
}

last=""
emit() {
    local out
    out=$(print_status)
    if [ "$out" != "$last" ]; then
        echo "$out"
        last="$out"
    fi
}

emit
gdbus monitor --system --dest "$dest" --object-path "$path" 2>/dev/null | while read -r _; do
    emit
done
