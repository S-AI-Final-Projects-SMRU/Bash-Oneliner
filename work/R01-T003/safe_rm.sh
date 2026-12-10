#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <path-inside-sandbox> [...]" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_REAL="$(realpath "$SCRIPT_DIR")"
SANDBOX_ROOT="$SCRIPT_REAL/sandbox"

resolved_targets=()
for raw_path in "$@"; do
  if [[ -z "$raw_path" || "$raw_path" == -* ]]; then
    echo "Refusing invalid or option-like path: $raw_path" >&2
    exit 1
  fi

  if ! target_real="$(realpath "$raw_path" 2>/dev/null)"; then
    echo "Refusing nonexistent or unresolvable path: $raw_path" >&2
    exit 1
  fi

  case "$target_real" in
    "$SANDBOX_ROOT"|"$SANDBOX_ROOT"/*)
      resolved_targets+=("$target_real")
      ;;
    *)
      echo "Refusing path outside sandbox ($SANDBOX_ROOT): $raw_path -> $target_real" >&2
      exit 1
      ;;
  esac
done

# Disable pipefail around `yes | rm -r` so SIGPIPE on `yes` after `rm` exits does not fail,
# while still failing if `rm -r` itself exits non-zero.
set +o pipefail
# Disable SC2216: task R01-T003 explicitly wraps `yes | rm -r` inside the sandbox guard.
# shellcheck disable=SC2216
yes | rm -r -- "${resolved_targets[@]}"
set -o pipefail
