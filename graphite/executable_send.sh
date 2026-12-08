#!/usr/bin/env bash
set -uo pipefail
source "$(dirname "$0")/lib.sh"
tag="send"

nov="$nov_host:/volume1/homes/ggijs/graphite"
nov_tries=4
nov_wait=120

stack="stack-webdav:graphite"
rclone="/home/ggijs/.local/bin/rclone"
rclone_conf="/home/ggijs/.config/rclone/rclone.conf"

sent=()
failed=()

ok() { sent+=("$1"); say "$1 done"; }
fail() { failed+=("$1"); report "$1" "$2"; }

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

logged() {
  { "$@" 2>&1 1>&3 3>&- | tee "$log" >&2; } 3>&1
  return "${PIPESTATUS[0]}"
}

in_log() { grep -qE "$1" "$log"; }

send_nov() {
  command -v rsync >/dev/null || { fail nov "rsync not installed"; return; }
  [ -r "$nov_key" ] || { fail nov "key $nov_key missing"; return; }

  local out_flags=(-v)
  interactive && out_flags=(--info=progress2)

  local try rc

  for ((try = 1; try <= nov_tries; try++)); do
    say "$out -> nov (try $try/$nov_tries)"
    logged "${run[@]}" rsync -a --delete --partial "${out_flags[@]}" -e "$nov_ssh" "$out/" "$nov/"
    rc=$?

    [ "$rc" -eq 0 ] && { ok nov; return; }
    case "$rc" in 10|12|30|35|255) ;; *) break ;; esac
    [ "$try" -lt "$nov_tries" ] || break

    warn "nov failed, retrying in ${nov_wait}s"
    sleep "$nov_wait"
  done

  if in_log 'Permission denied'; then
    fail nov "refused login"
  elif [ "$rc" -eq 255 ] && in_log 'timed out|No route|unreachable|refused'; then
    fail nov "unreachable (tried $try times)"
  else
    case "$rc" in
      23|24)           fail nov "upload incomplete, some files not sent" ;;
      10|12|30|35|255) fail nov "connection dropped (tried $try times)" ;;
      *)               fail nov "upload failed (code $rc)" ;;
    esac
  fi
}

send_stack() {
  [ -x "$rclone" ] || { fail stack "rclone missing"; return; }
  [ -r "$rclone_conf" ] || { fail stack "rclone config missing"; return; }

  local out_flags=(-v --stats 5m --stats-one-line)
  interactive && out_flags=(-P)

  say "$out -> stack"
  logged "${run[@]}" "$rclone" --config "$rclone_conf" sync "$out/" "$stack/" \
    --size-only --transfers 2 --retries 3 --low-level-retries 10 --timeout 60s "${out_flags[@]}"
  local rc=$?

  case "$rc" in
    0) ok stack ;;
    1) fail stack "config broken" ;;
    3) fail stack "graphite folder missing on stack" ;;
    5) fail stack "unreachable (retried)" ;;
    7) fail stack "refused login or full" ;;
    *) fail stack "upload failed (code $rc)" ;;
  esac
}

mounted || { report send "bismuth not mounted, nothing sent"; exit 1; }
[ -d "$out" ] || { report send "$out missing, nothing sent"; exit 1; }

send_nov
send_stack

say "sent: ${sent[*]:-none}  failed: ${failed[*]:-none}"
[ "${#failed[@]}" -eq 0 ]
