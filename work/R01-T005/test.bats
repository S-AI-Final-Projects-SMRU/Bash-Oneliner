#!/usr/bin/env bats

@test "sed -n '/^@S/p' output matches expected.txt on fixture.txt" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local out_file="$tmp_root/sed_out_$$.txt"

  sed -n '/^@S/p' "$BATS_TEST_DIRNAME/fixture.txt" > "$out_file"

  diff -u "$BATS_TEST_DIRNAME/expected.txt" "$out_file"
  rm -f "$out_file"
}

@test "excludes mid-line @S, leading-space ' @S', lowercase @s, and empty lines" {
  run sed -n '/^@S/p' "$BATS_TEST_DIRNAME/fixture.txt"
  [ "$status" -eq 0 ]
  [[ "$output" != *"mid_line_@S"* ]]
  [[ "$output" != *" @S_leading_space"* ]]
  [[ "$output" != *"@s_lowercase"* ]]
  [ "${#lines[@]}" -eq 2 ]
}

@test "sed -n '/^@S/p' and grep '^@S' produce identical output on fixture.txt" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local sed_out="$tmp_root/sed_cmp_$$.txt"
  local grep_out="$tmp_root/grep_cmp_$$.txt"

  sed -n '/^@S/p' "$BATS_TEST_DIRNAME/fixture.txt" > "$sed_out"
  grep '^@S' "$BATS_TEST_DIRNAME/fixture.txt" > "$grep_out"

  diff -u "$sed_out" "$grep_out"
  rm -f "$sed_out" "$grep_out"
}

@test "empty file produces no output and exits 0" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local empty_file="$tmp_root/empty_$$.txt"
  : > "$empty_file"

  run sed -n '/^@S/p' "$empty_file"
  [ "$status" -eq 0 ]
  [ -z "$output" ]

  run grep '^@S' "$empty_file"
  # grep exits 1 when no lines match; verify sed produces 0 lines and exit 0, and grep prints nothing
  [ -z "$output" ]
  rm -f "$empty_file"
}

@test "file without trailing newline matches @S lines properly" {
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local no_nl_file="$tmp_root/no_nl_$$.txt"
  printf '@S_first\n@S_last_no_nl' > "$no_nl_file"

  run sed -n '/^@S/p' "$no_nl_file"
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "@S_first" ]
  [ "${lines[1]}" = "@S_last_no_nl" ]

  run grep '^@S' "$no_nl_file"
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "@S_first" ]
  [ "${lines[1]}" = "@S_last_no_nl" ]
  rm -f "$no_nl_file"
}

@test "fixture.txt has no trailing newline on its last line" {
  local last_hex
  last_hex="$(tail -c 1 "$BATS_TEST_DIRNAME/fixture.txt" | od -An -tx1 | tr -d ' \n')"
  [ "$last_hex" != "0a" ]
}
