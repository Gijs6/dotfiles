#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/lib.sh"
tag="bundle"

name=""
src=""
remote=""
excludes=()

die() { report "bundle ${name:-?}" "$*"; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    -n) name="${2:?}"; shift 2 ;;
    -x) excludes+=("--exclude=${2:?}"); shift 2 ;;
    -r) remote="${2:?}"; shift 2 ;;
    -*) die "unknown option $1" ;;
    *)  [ -z "$src" ] || die "only one folder allowed"; src="$1"; shift ;;
  esac
done

[ -n "$src" ] || die "no folder given"
mounted || die "bismuth not mounted"

if [ -n "$remote" ]; then
  [[ "$src" == /* ]] || die "remote folder must be an absolute path"
  src="${src%/}"
else
  [ -d "$src" ] || die "$src missing"
  src="$(cd "$src" && pwd)"
fi
base="$(basename "$src")"
name="${name:-$base}"
dir="$out/$name"
arc="graphite-$name-$(date -u +%Y%m%d_%H%M).tar.gz"
part="$dir/.$arc.part"

mkdir -p "$dir" || die "couldn't create $dir"
[ ! -e "$dir/$arc" ] || die "$arc already exists"

gz=(gzip -9)
command -v pigz >/dev/null && gz=(pigz -9)
pipe=(cat)
[ -t 2 ] && command -v pv >/dev/null && pipe=(pv)

reader=(tar -c -C "$(dirname "$src")" --warning=no-file-changed "${excludes[@]}" -- "$base")
if [ -n "$remote" ]; then
  reader=($nov_ssh "$remote" "$(printf '%q ' nice -n 10 "${reader[@]}")")
else
  reader=("${run[@]}" "${reader[@]}")
fi

start=$SECONDS
trap 'rm -f "$part"' EXIT

set +e
"${reader[@]}" \
  | "${pipe[@]}" \
  | "${run[@]}" "${gz[@]}" > "$part"
status=("${PIPESTATUS[@]}")
set -e

[ "${status[0]}" -ne 255 ] || [ -z "$remote" ] || die "couldn't reach $remote"
[ "${status[0]}" -le 1 ] || die "couldn't read ${remote:+$remote:}$src"
[ "${status[1]}" -eq 0 ] || die "bundling failed"
[ "${status[2]}" -eq 0 ] || die "couldn't write bundle, bismuth full? $(free_space) free"

mv "$part" "$dir/$arc"
trap - EXIT

(cd "$dir" && sha256sum "$arc" > "$arc.sha256") || die "checksum failed"

say "$arc  $((SECONDS - start))s  $(du -h "$dir/$arc" | cut -f1)"
