#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
tag="status"

rclone="/home/ggijs/.local/bin/rclone"
rclone_conf="/home/ggijs/.config/rclone/rclone.conf"
nov_dir="/volume1/homes/ggijs/graphite"
stack="stack-webdav:graphite"

if [ -t 1 ]; then
  B=$'\e[1m' D=$'\e[2m' R=$'\e[31m' G=$'\e[32m' Y=$'\e[33m' N=$'\e[0m'
else
  B="" D="" R="" G="" Y="" N=""
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

timeout 30 $nov_ssh "$nov_host" "df -B1 -P /volume1 | tail -n 1; echo ---; cd $nov_dir && find . -type f ! -name '.*'" > "$tmp/nov" 2>/dev/null &
timeout 60 "$rclone" --config "$rclone_conf" about "${stack%%:*}:" --json > "$tmp/stack_about" 2>/dev/null &
timeout 60 "$rclone" --config "$rclone_conf" lsf -R --files-only "$stack" > "$tmp/stack_files" 2>/dev/null &
wait

human() { numfmt --to=iec --format='%.1f' "$1"; }

bar() {
  local pct=$1 width=20 fill color
  fill=$(( (pct * width + 50) / 100 ))
  if [ "$pct" -ge 90 ]; then color=$R; elif [ "$pct" -ge 75 ]; then color=$Y; else color=$G; fi
  printf '%s' "$color"
  printf '█%.0s' $(seq 1 "$fill") 2>/dev/null
  printf '%s%s' "$N" "$D"
  printf '░%.0s' $(seq 1 $((width - fill))) 2>/dev/null
  printf '%s' "$N"
}

disk_line() {
  local name=$1 used=$2 total=$3 free=$4 pct
  if [ -z "$total" ] || [ "$total" -eq 0 ]; then
    printf '  %-8s %sunreachable%s\n' "$name" "$R" "$N"
    return
  fi
  pct=$(( (used * 100 + used + free - 1) / (used + free) ))
  printf '  %-8s %s %3d%%  %8s / %-8s %8s free\n' "$name" "$(bar "$pct")" "$pct" \
    "$(human "$used")" "$(human "$total")" "$(human "$free")"
}

ago() {
  local s=$1
  if [ "$s" -lt 3600 ]; then echo "$((s / 60))m"
  elif [ "$s" -lt 172800 ]; then echo "$((s / 3600))h"
  else echo "$((s / 86400))d"
  fi
}

echo "${B}graphite${N}"

last=$(systemctl show graphite-backup.service -p ExecMainExitTimestamp --value)
code=$(systemctl show graphite-backup.service -p ExecMainStatus --value)
next=$(systemctl show graphite-backup.timer -p NextElapseUSecRealtime --value)
active=$(systemctl is-active graphite-backup.service)
if [ "$active" = "activating" ]; then
  result="${Y}running now${N}"
elif [ "$code" = "0" ]; then
  result="${G}ok${N}"
else
  result="${R}failed (code $code)${N}"
fi
printf '  last run  %s  %s\n' "${last:-never}" "$result"
printf '  next run  %s\n' "${next:-not scheduled}"
if [ -s "$state/fails" ]; then
  [ -s "$state/since" ] && printf '  %sfailing since %s%s\n' "$R" "$(cat "$state/since")" "$N"
  sed "s/^/    ${R}-${N} /" "$state/fails"
fi

echo
echo "${B}storage${N}"
if mounted; then
  read -r total used free < <(df -B1 --output=size,used,avail "$disk" | tail -n 1)
  disk_line bismuth "$used" "$total" "$free"
else
  printf '  %-8s %snot mounted%s\n' bismuth "$R" "$N"
fi
read -r _ total used free _ < <(head -n 1 "$tmp/nov")
disk_line nov "${used:-0}" "${total:-}" "${free:-0}"
total=$(jq -r '.total // empty' "$tmp/stack_about" 2>/dev/null)
used=$(jq -r '.used // empty' "$tmp/stack_about" 2>/dev/null)
free=$(jq -r '.free // empty' "$tmp/stack_about" 2>/dev/null)
disk_line stack "${used:-0}" "${total:-}" "${free:-0}"

echo
echo "${B}latest backups${N}"
mounted || { echo "  ${R}bismuth not mounted${N}"; exit 1; }

daily=$(grep -oP 'bundle\.sh -n \K\S+' main.sh)
sed -n '/^---$/,$p' "$tmp/nov" | tail -n +2 | sed 's|^\./||' > "$tmp/nov_files"
nov_ok=$([ -s "$tmp/nov" ] && echo 1)
stack_ok=$([ -s "$tmp/stack_about" ] && echo 1)

where() {
  local list=$1 ok=$2 path=$3
  if [ -z "$ok" ]; then printf '%s?%s' "$D" "$N"
  elif grep -qxF "$path" "$list"; then printf '%s✓%s' "$G" "$N"
  else printf '%s✗%s' "$R" "$N"
  fi
}

now=$(date +%s)
printf '  %s%-10s %-17s %6s %8s %6s  %-5s %s%s\n' "$D" category latest age size count nov stack "$N"
for dir in "$out"/*/; do
  cat=$(basename "$dir")
  latest=$(find "$dir" -maxdepth 1 -type f ! -name '.*' ! -name '*.sha256' -printf '%T@ %f\n' | sort -n | tail -n 1)
  count=$(find "$dir" -maxdepth 1 -type f ! -name '.*' ! -name '*.sha256' | wc -l)
  if [ -z "$latest" ]; then
    printf '  %-10s %sempty%s\n' "$cat" "$R" "$N"
    continue
  fi
  mtime=${latest%%.*}
  file=${latest#* }
  age=$((now - mtime))
  color=""
  if grep -qxF "$cat" <<< "$daily"; then
    [ "$age" -gt 129600 ] && color=$R || color=$G
  fi
  printf '  %-10s %-17s %s%6s%s %8s %6s  %-5s %s\n' "$cat" \
    "$(date -d "@$mtime" '+%Y-%m-%d %H:%M')" "$color" "$(ago "$age")" "$N" \
    "$(human "$(stat -c %s "$dir/$file")")" "$count" \
    "$(where "$tmp/nov_files" "$nov_ok" "$cat/$file")" \
    "$(where "$tmp/stack_files" "$stack_ok" "$cat/$file")"
done
