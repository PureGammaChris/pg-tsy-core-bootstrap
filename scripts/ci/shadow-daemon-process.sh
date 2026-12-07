# Sourced by the Ubuntu shadow-daemon workflow. Keep this scoped to its child
# process; a forced cleanup is a failed smoke test, not graceful shutdown.
start_shadow_daemon() {
  shadow_daemon_log=$1
  shift
  # A non-interactive shell may ignore SIGINT for background commands.
  env --default-signal=INT "$@" >"$shadow_daemon_log" 2>&1 &
  pid=$!
  trap 'cleanup_shadow_daemon "$?"' EXIT
}

wait_for_shadow_daemon_exit() {
  local remaining=$1
  while kill -0 "$pid" 2>/dev/null; do
    if (( remaining == 0 )); then
      return 1
    fi
    sleep 0.1
    remaining=$((remaining - 1))
  done
  return 0
}

stop_shadow_daemon() {
  echo "daemon-smoke: graceful shutdown"
  kill -INT "$pid" || return
  if ! wait_for_shadow_daemon_exit "${1:-100}"; then
    echo "daemon-smoke: SIGINT shutdown deadline exceeded (pid $pid)" >&2
    return 1
  fi
  wait "$pid" || return
  trap - EXIT
}

cleanup_shadow_daemon() {
  local status=$1
  trap - EXIT
  echo "daemon-smoke: cleanup"
  if kill -0 "$pid" 2>/dev/null; then
    kill -INT "$pid" 2>/dev/null || true
    if ! wait_for_shadow_daemon_exit 20; then
      echo "daemon-smoke: forcing cleanup (pid $pid)" >&2
      kill -KILL "$pid" 2>/dev/null || true
    fi
  fi
  if wait_for_shadow_daemon_exit 20; then
    wait "$pid" 2>/dev/null || true
  else
    echo "daemon-smoke: child did not exit after forced cleanup (pid $pid)" >&2
  fi
  tail -n 120 -- "$shadow_daemon_log" >&2 || true
  exit "$status"
}
