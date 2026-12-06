#!/usr/bin/env bats

teardown() {
  rm -rf "$BATS_TEST_DIRNAME/sandbox_other" "$BATS_TEST_DIRNAME/sandbox"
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
  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" /
  [ "$status" -ne 0 ]
  [ -d / ]
}

@test "safe_rm.sh ~ exits non-zero without deleting anything" {
  run bash -c '"$1" ~' _ "$BATS_TEST_DIRNAME/safe_rm.sh"
  [ "$status" -ne 0 ]
  [ -d "$HOME" ]
}

@test "safe_rm.sh ../.. exits non-zero without deleting anything" {
  run bash -c 'cd "$1" && ./safe_rm.sh ../..' _ "$BATS_TEST_DIRNAME"
  [ "$status" -ne 0 ]
  [ -d "$BATS_TEST_DIRNAME/../.." ]
}

@test "refuses sibling directory matching sandbox prefix" {
  mkdir -p "$BATS_TEST_DIRNAME/sandbox_other"
  touch "$BATS_TEST_DIRNAME/sandbox_other/keep.txt"

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" "$BATS_TEST_DIRNAME/sandbox_other"
  [ "$status" -ne 0 ]
  [ -f "$BATS_TEST_DIRNAME/sandbox_other/keep.txt" ]
}

@test "refuses symlink inside sandbox that escapes outside" {
  mkdir -p "$BATS_TEST_DIRNAME/sandbox"
  ln -s "$BATS_TEST_DIRNAME/.." "$BATS_TEST_DIRNAME/sandbox/escape_link"

  run bash "$BATS_TEST_DIRNAME/safe_rm.sh" "$BATS_TEST_DIRNAME/sandbox/escape_link"
  [ "$status" -ne 0 ]
  [ -d "$BATS_TEST_DIRNAME/.." ]
}
