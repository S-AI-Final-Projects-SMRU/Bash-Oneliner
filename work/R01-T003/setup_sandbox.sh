#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SANDBOX_DIR="$SCRIPT_DIR/sandbox"

rm -rf "$SANDBOX_DIR"
mkdir -p "$SANDBOX_DIR"

for i in $(seq -w 1 20); do
  file="$SANDBOX_DIR/file_$i.txt"
  printf 'sample line in file_%s\n' "$i" > "$file"
  if (( 10#$i <= 5 )); then
    chmod 444 "$file"
  else
    chmod 644 "$file"
  fi
done
