#!/usr/bin/env bash
set -euo pipefail

checksum_file() {
  local target="$1"
  if [[ ! -e "$target" ]]; then
    echo "MISSING"
    return 0
  fi
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$target" | awk '{print $1}'
  else
    shasum -a 256 "$target" | awk '{print $1}'
  fi
}

hist_file="$HOME/.bash_history"
before_sum="$(checksum_file "$hist_file")"

tmp_hist="$(mktemp)"
tmp_out="$(mktemp)"
trap 'rm -f "$tmp_hist" "$tmp_out"' EXIT

HISTFILE="$tmp_hist" bash --norc -i <<'EOF' > "$tmp_out" 2>&1
echo alpha_cmd
echo beta_cmd
pwd
uname -s
echo omega_cmd
echo old_item
fc -l -5
fc -s old=new echo
exit
EOF

after_sum="$(checksum_file "$hist_file")"
if [[ "$before_sum" != "$after_sum" ]]; then
  echo "FAIL: ~/.bash_history checksum changed ($before_sum -> $after_sum)" >&2
  exit 1
fi

for pattern in \
  '^2[[:space:]]+echo beta_cmd$' \
  '^3[[:space:]]+pwd$' \
  '^4[[:space:]]+uname -s$' \
  '^5[[:space:]]+echo omega_cmd$' \
  '^6[[:space:]]+echo old_item$' \
  '^new_item$'; do
  if ! grep -qE "$pattern" "$tmp_out"; then
    echo "FAIL: expected pattern '$pattern' in fc output" >&2
    cat "$tmp_out" >&2
    exit 1
  fi
done

if grep -qE '^[0-9]+[[:space:]]+fc -l -5$' "$tmp_out"; then
  echo "FAIL: fc -l -5 unexpectedly listed itself" >&2
  cat "$tmp_out" >&2
  exit 1
fi

echo "PASS: fc listed expected commands using temp HISTFILE and ~/.bash_history is unchanged."
