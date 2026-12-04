#!/usr/bin/env bash
set -euo pipefail

target_user="${USER:-$(id -un)}"

check_user() {
  local user="$1"
  local groups_out
  local id_out

  # Strip optional GNU coreutils "username : " prefix so comparison works on both BSD and GNU.
  groups_out="$(groups "$user" | sed "s/^${user} : //")"
  id_out="$(id -Gn "$user")"

  echo "[$user] groups: $groups_out"
  echo "[$user] id -Gn: $id_out"

  diff -u <(printf '%s\n' "$groups_out") <(printf '%s\n' "$id_out")
}

check_user "$target_user"
check_user "root"

echo "PASS: groups and id -Gn print identical group lists for $target_user and root."
