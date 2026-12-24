#!/bin/bash

data=$(curl -sf --max-time 10 'https://wttr.in/Schiedam?format=%t|%C|%f|%w|%h|%l' 2>/dev/null)

if [ -z "$data" ] || [[ "$data" != *"|"* ]]; then
    echo '{"text":"","class":"error"}'
    exit 0
fi

IFS='|' read -r temp cond feels wind humidity location <<< "$data"

num=${temp%°C}
num=${num#+}
if [[ ! "$num" =~ ^-?[0-9]+$ ]]; then
    echo '{"text":"","class":"error"}'
    exit 0
fi
if [ "$num" -lt 0 ]; then
    temp=$(printf -- '-%02d°C' "${num#-}")
else
    temp=$(printf '%02d°C' "$num")
fi

jq -nc --arg temp "$temp" --arg cond "$cond" --arg feels "${feels#+}" --arg wind "$wind" --arg humidity "$humidity" --arg location "$location" \
    '{text: $temp, class: "ok", tooltip: "Outside temperature: \($temp)\nLocation: \($location)\nCondition: \($cond)\nFeels like: \($feels)\nWind: \($wind)\nHumidity: \($humidity)"}'
