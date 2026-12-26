#!/bin/bash

if ! command -v tailscale &> /dev/null; then
    echo '{"text":"<span color=\"#f07178\">󱗼</span>","class":"not-installed","tooltip":"Tailscale: error\nReason: not installed"}'
    exit 0
fi

status=$(tailscale status --json 2>/dev/null)

if [ $? -ne 0 ]; then
    echo '{"text":"<span color=\"#f07178\">󱗼</span>","class":"error","tooltip":"Tailscale: error\nReason: failed to get status"}'
    exit 0
fi

backend_state=$(echo "$status" | jq -r '.BackendState')

if [ "$backend_state" == "Running" ]; then
    self_ip=$(echo "$status" | jq -r '.Self.TailscaleIPs[0]')
    hostname=$(echo "$status" | jq -r '.Self.HostName')
    tailnet=$(echo "$status" | jq -r '.CurrentTailnet.Name // "unknown"')
    account=$(echo "$status" | jq -r '.User[(.Self.UserID | tostring)].LoginName // "unknown"')
    peer_count=$(echo "$status" | jq -r '[.Peer[]? | select((.Tags // []) | index("tag:mullvad-exit-node") | not)] | "\(map(select(.Online)) | length) of \(length) online"')
    exit_node_name=$(echo "$status" | jq -r '.Peer | to_entries[] | select(.value.ExitNode == true) | .value.HostName // "Unknown"')

    tooltip="Tailscale: connected\nTailnet: $tailnet\nAccount: $account\nHostname: $hostname\nIP: $self_ip\nPeers: $peer_count"

    if [ -n "$exit_node_name" ]; then
        tooltip="$tooltip\nExit node: $exit_node_name"
        text="<span color='#d2a6ff'>󱗼</span> exit"
        class="exit-node"
    else
        text="<span color='#aad94c'>󱗼</span>"
        class="connected"
    fi

    echo "{\"text\":\"$text\",\"class\":\"$class\",\"tooltip\":\"$tooltip\"}"
elif [ "$backend_state" == "Stopped" ]; then
    echo '{"text":"<span color=\"#7a808c\">󱗼</span>","class":"disconnected","tooltip":"Tailscale: off"}'
else
    echo "{\"text\":\"<span color='#e6b450'>󱗼</span>\",\"class\":\"unknown\",\"tooltip\":\"Tailscale: unknown\nState: $backend_state\"}"
fi
