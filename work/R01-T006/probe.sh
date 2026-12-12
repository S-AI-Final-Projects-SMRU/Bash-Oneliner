#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 HOST PORT" >&2
  exit 1
fi

host="$1"
port="$2"

if command -v timeout >/dev/null 2>&1; then
  if timeout 5 nc -zw5 "$host" "$port" >/dev/null 2>&1; then
    echo "OPEN"
    exit 0
  fi
else
  if nc -zw5 "$host" "$port" >/dev/null 2>&1; then
    echo "OPEN"
    exit 0
  fi
fi

echo "CLOSED"
exit 1
