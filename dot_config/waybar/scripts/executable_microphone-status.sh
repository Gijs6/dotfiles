#!/bin/bash

if ! command -v pactl &> /dev/null; then
    echo '{"text":"ERR","class":"unavailable","tooltip":"Microphone: ERROR\nReason: PulseAudio not available"}'
    exit 0
fi

print_status() {
    local source mute_status source_desc
    source=$(pactl get-default-source 2>/dev/null)

    if ! mute_status=$(pactl get-source-mute @DEFAULT_SOURCE@ 2>/dev/null) || [ -z "$source" ]; then
        echo '{"text":"ERR","class":"error","tooltip":"Microphone: ERROR\nReason: failed to get status"}'
        return
    fi

    source_desc=$(pactl --format=json list sources 2>/dev/null | jq -r --arg name "$source" '.[] | select(.name == $name) | .description')

    if [ "${mute_status#Mute: }" == "yes" ]; then
        jq -nc --arg desc "$source_desc" '{text: "MUT", class: "muted", tooltip: "Microphone: MUTED\nDevice: \($desc)"}'
    else
        jq -nc --arg desc "$source_desc" '{text: "ACT", class: "active", tooltip: "Microphone: ACTIVE\nDevice: \($desc)"}'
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
