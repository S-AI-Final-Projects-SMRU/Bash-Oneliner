# R01-T008: Find the inputs that break `read input; echo $input`

## Environment Tested

- **Shell:** `GNU bash, version 3.2.57(1)-release` (macOS 27.0.1) and `bats-core 1.14.0` / `shellcheck 0.12.0`

---

## 1. Original Behaviour (`read input; echo $input`)

| Input | Original Output | Exact `od -c` / Notes | Reason for Change (`help read` & Shell Expansion) |
| :--- | :--- | :--- | :--- |
| `'  two  spaces  '` | `two spaces` | `t w o   s p a c e s \n` | `read` trims leading/trailing whitespace in `$IFS`, and unquoted `$input` undergoes word splitting so `echo` collapses the internal double space to a single space. |
| `'C:\new\dir'` | `C:newdir` | `C : n e w d i r \n` | Without `-r`, `read` treats `\` as an escape character (`help read`: *"do not allow backslashes to escape any characters"*), stripping both `\` characters. |
| `'*'` | `CODE_OF_CONDUCT.md LICENSE README.md _config.yml` | Filenames in repo root | Unquoted `$input` undergoes pathname expansion (globbing), expanding `*` into matching filenames in the working directory. |
| `'-n'` | *(empty — 0 bytes)* | *(no bytes, no `\n`)* | Unquoted `echo $input` passes `-n` as an option flag to `echo` (suppressing the trailing newline and printing nothing). |
| `''` (empty line) | *(blank line)* | `\n` | `read` sets `input=""` and `echo` outputs `\n`; however, on EOF without a newline `read` exits `1`. |

---

## 2. Hardened Version (`work/R01-T008/read_exact.sh`)

```bash
IFS= read -r input
printf '%s\n' "$input"
```

- **`IFS=`**: Disables word/whitespace splitting during `read`, preserving leading and trailing spaces/tabs.
- **`-r`**: Disables backslash escaping in `read`, preserving `\` literally.
- **`printf '%s\n' "$input"`**: Double-quoting `"$input"` prevents word splitting and globbing (`*`), and `printf '%s\n'` never interprets values like `-n` or `-e` as option flags.

---

## 3. Verification

- `shellcheck work/R01-T008/read_exact.sh` → exits `0` (no warnings).
- `bats work/R01-T008/test.bats` → all **5 / 5** byte-for-byte `od -c` tests pass.
