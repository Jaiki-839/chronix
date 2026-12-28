#!/usr/bin/env bash
set -euo pipefail

# Measures actual RSS memory, virtual size, and CPU percentage of a running Chronix process.
PID="${1:-$(pgrep -x Chronix || true)}"
if [[ -z "$PID" ]]; then
  echo "Chronix is not currently running. Launch dist/Chronix.app first." >&2
  exit 1
fi

echo "PID    %CPU   %MEM      RSS(KB)     VSZ(KB)  TIME       COMMAND"
for i in 1 2 3 4 5; do
  ps -p "$PID" -o pid=,%cpu=,%mem=,rss=,vsz=,time=,comm=
  sleep 2
done
