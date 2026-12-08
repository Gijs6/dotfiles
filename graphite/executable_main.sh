#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
tag="graphite"

mkdir -p "$state"
export GRAPHITE_FAILS="$state/fails"
: > "$GRAPHITE_FAILS"

problems() { wc -l < "$GRAPHITE_FAILS"; }

step() {
  local label="$1"; shift
  local before rc
  before=$(problems)
  "$@"
  rc=$?
  if [ "$rc" -ne 0 ] && [ "$(problems)" -eq "$before" ]; then
    report "$label" "failed (code $rc)"
  fi
}

step "bundle passwords" ./bundle.sh -n passwords /srv/data/vault

step "bundle code" ./bundle.sh -n code /home/ggijs/git \
  -x git/ckv.gijs6.nl

step "bundle decweb" ./bundle.sh -n decweb /srv \
  -x srv/data/aleidacode/ssh \
  -x srv/data/gauge \
  -x srv/data/homeassistant \
  -x srv/data/logs \
  -x srv/data/postgres \
  -x srv/data/registry \
  -x srv/data/shelf \
  -x srv/data/vault

step "bundle shelf" ./bundle.sh -n shelf /srv/data/shelf

step "bundle atlas" ./bundle.sh -n atlas -r "$nov_host" /volume1/docker/atlas \
  -x atlas/data0.db \
  -x atlas/.config.json.swp

step "send" ./send.sh

if [ -s "$GRAPHITE_FAILS" ]; then
  [ -s "$state/since" ] || date '+%a %Y-%m-%d %H:%M %Z' > "$state/since"
  warn "FAILED, $(problems) problem(s):"
  sed 's/^/  - /' "$GRAPHITE_FAILS" >&2
  exit 1
fi

rm -f "$state/since"
say "ok"
