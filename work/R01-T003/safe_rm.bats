#!/usr/bin/env bats

teardown() {
  rm -rf "$BATS_TEST_DIRNAME/sandbox_other" "$BATS_TEST_DIRNAME/sandbox"
  rm -f "$BATS_TEST_DIRNAME/outside_sentinel.txt"
}

@test "removes sandbox created by setup_sandbox.sh (20 files, 5 read-only)" {
  run bash "$BATS_TEST_DIRNAME/setup_sandbox.sh"
  [ "$status" -eq 0 ]

  file_count="$(find "$BATS_TEST_DIRNAME/sandbox" -maxdepth 1 -type f | wc -l | tr -d ' ')"
  [ "$file_count" -eq 20 ]

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" "$BATS_TEST_DIRNAME/sandbox"
  [ "$status" -eq 0 ]
  [ ! -e "$BATS_TEST_DIRNAME/sandbox" ]
}

@test "safe_rm.sh / exits non-zero without deleting anything" {
  mkdir -p "$BATS_TEST_DIRNAME/sandbox"
  touch "$BATS_TEST_DIRNAME/sandbox/keep.txt"
  touch "$BATS_TEST_DIRNAME/outside_sentinel.txt"

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" /
  [ "$status" -ne 0 ]
  [[ "$output" == *"Refusing path outside sandbox"* ]]
  [ -f "$BATS_TEST_DIRNAME/outside_sentinel.txt" ]
  [ -f "$BATS_TEST_DIRNAME/sandbox/keep.txt" ]

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" / "$BATS_TEST_DIRNAME/sandbox"
  [ "$status" -ne 0 ]
  [ -f "$BATS_TEST_DIRNAME/sandbox/keep.txt" ]
}

@test "safe_rm.sh ~ exits non-zero without deleting anything" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local fake_home="$tmp_root/fake_home_$$"
  mkdir -p "$fake_home"
  touch "$fake_home/sentinel.txt"

  run env HOME="$fake_home" bash -c '"$1" ~' _ "$BATS_TEST_DIRNAME/safe_rm.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Refusing path outside sandbox"* ]]
  [ -f "$fake_home/sentinel.txt" ]
  rm -rf "$fake_home"
}

@test "safe_rm.sh ../.. exits non-zero without deleting anything" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local parent_root="$tmp_root/parent_root_$$"
  mkdir -p "$parent_root/sub/nested"
  touch "$parent_root/sentinel.txt"

  run bash -c 'cd "$1" && "$2" ../..' _ "$parent_root/sub/nested" "$BATS_TEST_DIRNAME/safe_rm.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Refusing path outside sandbox"* ]]
  [ -f "$parent_root/sentinel.txt" ]

  touch "$BATS_TEST_DIRNAME/outside_sentinel.txt"
  run bash -c 'cd "$1" && ./safe_rm.sh ../..' _ "$BATS_TEST_DIRNAME"
  [ "$status" -ne 0 ]
  [ -f "$BATS_TEST_DIRNAME/outside_sentinel.txt" ]
  rm -rf "$parent_root"
}

@test "refuses sibling directory matching sandbox prefix" {
  mkdir -p "$BATS_TEST_DIRNAME/sandbox_other"
  touch "$BATS_TEST_DIRNAME/sandbox_other/keep.txt"

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" "$BATS_TEST_DIRNAME/sandbox_other"
  [ "$status" -ne 0 ]
  [ -f "$BATS_TEST_DIRNAME/sandbox_other/keep.txt" ]
}

@test "refuses symlink inside sandbox that escapes outside" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local outside_target="$tmp_root/outside_target_$$"
  mkdir -p "$outside_target" "$BATS_TEST_DIRNAME/sandbox"
  touch "$outside_target/sentinel.txt"
  ln -s "$outside_target" "$BATS_TEST_DIRNAME/sandbox/escape_link"

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" "$BATS_TEST_DIRNAME/sandbox/escape_link"
  [ "$status" -ne 0 ]
  [ -f "$outside_target/sentinel.txt" ]
  rm -rf "$outside_target"
}
