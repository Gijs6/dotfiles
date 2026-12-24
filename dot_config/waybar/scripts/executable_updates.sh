#!/bin/bash

repo=$(checkupdates 2>/dev/null)
aur=$(command -v yay &> /dev/null && timeout 30 yay -Qua 2>/dev/null)

all=$(printf '%s\n%s\n' "$repo" "$aur" | sed '/^$/d')
count=$(printf '%s' "$all" | grep -c .)

if [ "$count" -eq 0 ]; then
    echo '{"text":"00","class":"none","tooltip":"Pending updates: 0"}'
    exit 0
fi

class="pending"
[ "$count" -ge 50 ] && class="many"

jq -nc --arg text "$(printf '%02d' "$count")" --arg count "$count" --arg list "$(printf '%s' "$all" | head -n 30)" --arg more "$((count > 30 ? count - 30 : 0))" \
    '{text: $text, class: $class, tooltip: ("Pending updates: \($count)\n\n\($list)" + (if $more != "0" then "\n… and \($more) more" else "" end))}' \
    --arg class "$class"
