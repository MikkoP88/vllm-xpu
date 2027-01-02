#!/bin/bash
set -u
P_LMCACHE_SERVER=(lmcache server --host localhost --port 5555 --l1-size-gb 5 )
server_pid=
cleanup() {
  trap - EXIT INT TERM
  if [ -n "$server_pid" ]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
"${P_LMCACHE_SERVER[@]}" &
server_pid=$!
vllm serve "$@"
rc=$?
exit "$rc"
