#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 'HEADING' [README_PATH]" >&2
  exit 1
fi

heading="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readme="${2:-$SCRIPT_DIR/../../README.md}"

if [[ ! -f "$readme" ]]; then
  echo "Missing README file: $readme" >&2
  exit 1
fi

awk -v target="$heading" '
  {
    line = $0
    sub(/\r$/, "", line)
  }
  !found && /^#####[[:space:]]+/ {
    h = line
    sub(/^#####[[:space:]]+/, "", h)
    sub(/[[:space:]]+$/, "", h)
    if (h == target) {
      found = 1
    }
    next
  }
  found && !in_block && /^#####[[:space:]]+/ {
    exit 1
  }
  found && !in_block && /^```bash[[:space:]]*$/ {
    in_block = 1
    next
  }
  found && in_block && /^```[[:space:]]*$/ {
    done_block = 1
    exit 0
  }
  found && in_block {
    print line
  }
  END {
    if (!done_block) {
      exit 1
    }
  }
' "$readme"
