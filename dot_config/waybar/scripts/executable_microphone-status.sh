#!/bin/bash

if ! command -v pactl &> /dev/null; then
    echo '{"text":"<span color=\"#f07178\">󰍭</span>","class":"unavailable","tooltip":"Microphone: error\nReason: PulseAudio not available"}'
    exit 0
fi

print_status() {
    local source mute_status source_desc
    source=$(pactl get-default-source 2>/dev/null)

    if ! mute_status=$(pactl get-source-mute @DEFAULT_SOURCE@ 2>/dev/null) || [ -z "$source" ]; then
        echo '{"text":"<span color=\"#f07178\">󰍭</span>","class":"error","tooltip":"Microphone: error\nReason: failed to get status"}'
        return
    fi

    source_desc=$(pactl --format=json list sources 2>/dev/null | jq -r --arg name "$source" '.[] | select(.name == $name) | .description')

    if [ "${mute_status#Mute: }" == "yes" ]; then
        jq -nc --arg desc "$source_desc" '{text: "<span color=\"#f07178\">󰍭</span>", class: "muted", tooltip: "Microphone: muted\nDevice: \($desc)"}'
    else
        jq -nc --arg desc "$source_desc" '{text: "<span color=\"#aad94c\">󰍬</span>", class: "active", tooltip: "Microphone: active\nDevice: \($desc)"}'
    fi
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
pactl subscribe 2>/dev/null | grep --line-buffered -E "on (source|server) " | while read -r _; do
    emit
done
