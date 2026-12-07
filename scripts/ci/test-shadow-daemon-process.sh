#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/ci/shadow-daemon-process.sh
source "$script_dir/shadow-daemon-process.sh"

if [[ $# -eq 2 ]]; then
  mode=$1
  log=$2/daemon.log
  case "$mode" in
    hung)
      start_shadow_daemon "$log" bash -c 'trap "" INT; echo fake-ready; exec sleep 60'
      ;;
    graceful|nonzero|assertion)
      child_exit=0
      if [[ $mode == nonzero ]]; then child_exit=17; fi
      start_shadow_daemon "$log" bash -c '
        trap '\''echo fake-stopped; exit "$1"'\'' INT
        echo fake-ready
        while true; do sleep 0.05; done
      ' _ "$child_exit"
      ;;
    *) exit 2 ;;
  esac
  echo "$pid" >"$2/pid"
  for _ in $(seq 1 100); do
    if grep -q fake-ready "$log" 2>/dev/null; then break; fi
    sleep 0.05
  done
  grep -q fake-ready "$log"
  if [[ $mode == assertion ]]; then exit 42; fi
  if [[ $mode == hung ]]; then
    stop_shadow_daemon 2
  else
    stop_shadow_daemon
  fi
  exit 0
fi

fixture_root=$(mktemp -d)
trap 'rm -f -- "$fixture_root/daemon.log" "$fixture_root/pid" "$fixture_root/output.log"; rmdir -- "$fixture_root"' EXIT

check_case() {
  local mode=$1 expected=$2 actual=0 child_pid
  timeout --kill-after=2s 14s bash "$0" "$mode" "$fixture_root" >"$fixture_root/output.log" 2>&1 || actual=$?
  if [[ $actual != "$expected" ]]; then
    cat "$fixture_root/output.log" >&2
    echo "$mode: expected status $expected, got $actual" >&2
    return 1
  fi
  child_pid=$(<"$fixture_root/pid")
  if kill -0 "$child_pid" 2>/dev/null; then
    echo "$mode: child $child_pid is still running" >&2
    return 1
  fi
}

check_case graceful 0
grep -q fake-stopped "$fixture_root/daemon.log"
check_case hung 1
grep -q 'SIGINT shutdown deadline exceeded' "$fixture_root/output.log"
grep -q 'forcing cleanup' "$fixture_root/output.log"
grep -q fake-ready "$fixture_root/output.log"
check_case nonzero 17
grep -q fake-stopped "$fixture_root/output.log"
check_case assertion 42
grep -q fake-stopped "$fixture_root/output.log"
echo 'shadow-daemon process tests passed (4 cases)'
