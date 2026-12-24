#!/bin/bash

if ! command -v tailscale &> /dev/null; then
    echo '{"text":"ERR","class":"not-installed","tooltip":"Tailscale: ERROR\nReason: not installed"}'
    exit 0
fi

status=$(tailscale status --json 2>/dev/null)

if [ $? -ne 0 ]; then
    echo '{"text":"ERR","class":"error","tooltip":"Tailscale: ERROR\nReason: failed to get status"}'
    exit 0
fi

backend_state=$(echo "$status" | jq -r '.BackendState')

if [ "$backend_state" == "Running" ]; then
    self_ip=$(echo "$status" | jq -r '.Self.TailscaleIPs[0]')
    hostname=$(echo "$status" | jq -r '.Self.HostName')
    tailnet=$(echo "$status" | jq -r '.CurrentTailnet.Name // "unknown"')
    tailnet_short=$(echo "$tailnet" | head -c 3 | tr '[:lower:]' '[:upper:]')
    account=$(echo "$status" | jq -r '.User[(.Self.UserID | tostring)].LoginName // "unknown"')
    peer_count=$(echo "$status" | jq '.Peer | length')
    exit_node_name=$(echo "$status" | jq -r '.Peer | to_entries[] | select(.value.ExitNode == true) | .value.HostName // "Unknown"')

    tooltip="Tailscale: CONNECTED\nTailnet: $tailnet\nAccount: $account\nHostname: $hostname\nIP: $self_ip\nPeers: $peer_count"

    if [ -n "$exit_node_name" ]; then
        tooltip="$tooltip\nExit node: $exit_node_name"
        text="$tailnet_short"
        class="exit-node"
    else
        text="$tailnet_short"
        class="connected"
    fi

    echo "{\"text\":\"$text\",\"class\":\"$class\",\"tooltip\":\"$tooltip\"}"
elif [ "$backend_state" == "Stopped" ]; then
    echo '{"text":"OFF","class":"disconnected","tooltip":"Tailscale: OFF"}'
else
    echo "{\"text\":\"UNK\",\"class\":\"unknown\",\"tooltip\":\"Tailscale: UNKNOWN\nState: $backend_state\"}"
fi
