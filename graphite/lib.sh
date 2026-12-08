disk="/mnt/bismuth"
out="$disk/graphite"
state="$HOME/.local/state/graphite"

nov_host="ggijs@100.113.201.50"
nov_key="/home/ggijs/.ssh/graphite"
nov_ssh="ssh -i $nov_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o ConnectTimeout=30 -o ServerAliveInterval=30"

run=(nice -n 10)
command -v ionice >/dev/null && run+=(ionice -c 2 -n 7)

say() { echo "$tag: $*"; }
warn() { echo "$tag: $*" >&2; }

report() {
  warn "FAIL $1: $2"
  if [ -n "${GRAPHITE_FAILS:-}" ]; then
    echo "$1: $2" >> "$GRAPHITE_FAILS"
  fi
}

mounted() { mountpoint -q "$disk"; }
free_space() { df -h --output=avail "$disk" | tail -n 1 | tr -d ' '; }
interactive() { [ -t 1 ]; }
