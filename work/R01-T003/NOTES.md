# R01-T003: Use `yes | rm -r` safely in a sandbox

## Environment Tested

- **Linux (`rm -r` / `yes` / `man` checks):** Ubuntu 26.10 (`aarch64`), `uutils coreutils 0.12.0`, `GNU bash 5.3.9` (Lima VM)
- **macOS (`bats` / `shellcheck` / `safe_rm.sh`):** macOS `27.0.1` (`Apple M5`), `bats-core 1.14.0`, `shellcheck 0.12.0`

---

## 1. Creating the 20-File Sandbox (`work/R01-T003/setup_sandbox.sh`)

`work/R01-T003/setup_sandbox.sh` creates `work/R01-T003/sandbox/` with **20** files (`file_01.txt`–`file_20.txt`), setting the first **5** to mode `444` (`-r--r--r--`, read-only / write-protected) and the remaining **15** to mode `644` (`-rw-r--r--`).

Observed `ls -l sandbox` output (Ubuntu 26.10 VM):

```text
total 80
-r--r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_01.txt
-r--r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_02.txt
-r--r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_03.txt
-r--r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_04.txt
-r--r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_05.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_06.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_07.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_08.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_09.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_10.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_11.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_12.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_13.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_14.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_15.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_16.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_17.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_18.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_19.txt
-rw-r--r-- 1 pradeep pradeep 23 Dec  6 08:10 file_20.txt
```

---

## 2. Interactive `rm -r sandbox` (answering `n`) vs `yes | rm -r sandbox`

### Plain `rm -r sandbox` on a terminal (answering `n`)

```text
rm: remove write-protected regular file 'sandbox/file_05.txt'? n
rm: remove write-protected regular file 'sandbox/file_04.txt'? n
rm: remove write-protected regular file 'sandbox/file_03.txt'? n
rm: remove write-protected regular file 'sandbox/file_02.txt'? n
rm: remove write-protected regular file 'sandbox/file_01.txt'? n
rm: cannot remove 'sandbox': Directory not empty
```

- Exit code: `1`.
- The **15** writable (`644`) files were removed without prompting; `rm` prompted only on the **5** write-protected (`444`) files, and answering `n` left those 5 files inside `sandbox/`.

### `yes | rm -r sandbox`

- Removed **all 20 files** and the `sandbox/` directory (`exit 0`).
- **Why (`man yes`, `man rm`):**
  - `yes` repeatedly outputs `y` followed by a newline until closed (`SIGPIPE`).
  - `rm -r` prompts for write-protected files only when standard input is a terminal (unless `-i` is given). When piped from `yes`, stdin is not a terminal so `rm -r` skips prompts altogether (and even with `-i`, `yes` answers `y` to every prompt).

---

## 3. Why `yes n` Differs and Why `rm -rf` Is Not the Same

### How `yes n` behaves (`yes n | rm -r` vs `yes n | rm -ri`)

- **`yes n | rm -r sandbox`** actually **deletes all 20 files** (exit `0`, 0 files left) on both Linux and macOS! Because `rm -r` without `-i` only prompts for write-protected files when `stdin` is a terminal (`isatty`), piping `yes n` makes `stdin` a non-TTY pipe, so `rm -r` never reads `n` at all.
- **`yes n | rm -ri sandbox`** keeps **all 20 files** (`rm: descend into directory 'sandbox'?` receives `n`), because `-i` (`--interactive=always`) forces `rm` to prompt before every removal even when `stdin` is a pipe.

### Why `rm -rf` is not the same as `yes | rm -r` / `yes | rm -ri`

- **`rm -rf dir`**: `-f` (`--force`) ignores nonexistent paths/arguments, suppresses all prompts unconditionally (even in an interactive terminal, and overrides `-i`), and removes everything silently.
- **`yes | rm -ri dir`**: `-i` still prompts for every entry (`descend into directory`, every file, `remove directory`), `yes` supplies `y\n` for every prompt, and unlike `-f`, missing paths still fail with an error.

---

## 4. Guarded `work/R01-T003/safe_rm.sh` and `bats` / `shellcheck` Verification

`work/R01-T003/safe_rm.sh` resolves both the sandbox root (`work/R01-T003/sandbox`) and every target argument via `realpath`, refusing any option-like, nonexistent, out-of-sandbox, prefix-spoofed (`sandbox_other`), or symlink-escaping path before running `yes | rm -r`.

- `shellcheck work/R01-T003/safe_rm.sh work/R01-T003/setup_sandbox.sh` → exits `0`.
- `bats work/R01-T003/safe_rm.bats` → **6 / 6** tests pass:
  1. Removes `sandbox/` created by `setup_sandbox.sh` (20 files, 5 read-only)
  2. `safe_rm.sh /` exits non-zero without deleting `/`
  3. `safe_rm.sh ~` exits non-zero without deleting `$HOME`
  4. `safe_rm.sh ../..` exits non-zero without deleting `../..`
  5. Refuses sibling directory matching sandbox prefix (`sandbox_other`)
  6. Refuses symlink inside sandbox pointing outside
