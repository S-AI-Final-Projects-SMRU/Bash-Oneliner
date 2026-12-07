#!/usr/bin/env bash
set -euo pipefail

target_user="${USER:-$(id -un)}"

run_lookup() {
  local out
  out="$("$@")"
  if [[ -z "$out" ]]; then
    echo "FAIL: empty output for: $*" >&2
    return 1
  fi
  echo "OK: $* -> $out"
}

run_lookup getent passwd "$target_user"
run_lookup getent group sudo
run_lookup getent hosts localhost
run_lookup getent services 22
run_lookup getent protocols tcp

echo "PASS: all documented getent lookups returned non-empty output."
