#!/usr/bin/env bats

assert_exact_roundtrip() {
  local expected="$1"
  local tmp_root="${BATS_TEST_TMPDIR:-$BATS_TMPDIR}"
  local in_od="$tmp_root/in_$$.od"
  local out_od="$tmp_root/out_$$.od"

  printf '%s\n' "$expected" | od -c > "$in_od"
  printf '%s\n' "$expected" | bash "$BATS_TEST_DIRNAME/read_exact.sh" | od -c > "$out_od"

  diff -u "$in_od" "$out_od"
  rm -f "$in_od" "$out_od"
}

@test "preserves leading, trailing, and double spaces ('  two  spaces  ')" {
  assert_exact_roundtrip '  two  spaces  '
}

@test "preserves backslashes ('C:\\new\\dir')" {
  assert_exact_roundtrip 'C:\new\dir'
}

@test "preserves glob character ('*') without filename expansion" {
  assert_exact_roundtrip '*'
}

@test "preserves '-n' literally instead of treating it as echo flag" {
  assert_exact_roundtrip '-n'
}

@test "preserves empty line byte-for-byte" {
  assert_exact_roundtrip ''
}
