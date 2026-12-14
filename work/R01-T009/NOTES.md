# R01-T009: Explore bash history with `fc`

## Environment Tested

- **Ubuntu VM:** Ubuntu 26.10 (`aarch64`), `GNU bash, version 5.3.9(1)-release`
- **Session log:** `work/R01-T009/session.log` (recorded via `script -q` inside the Ubuntu Lima VM using a temporary `HISTFILE`; `pwd` shows `/Users/pradeep/Bash-Oneliner` next to `uname -s` = `Linux` because Lima mounts the macOS host `/Users/pradeep` directory at `/Users/pradeep` inside the Linux VM)

---

## 1. Interactive `fc` Commands Observed (`work/R01-T009/session.log`)

After running 6 commands (`echo cmd_one`, `echo cmd_two`, `pwd`, `uname -s`, `echo cmd_five`, `echo old_value`):

- **`fc -l -5`**: listed entries `2` through `6` (`echo cmd_two` .. `echo old_value`) — **did not list `fc -l -5` itself**.
- **`fc -l -5 -1`**: listed entries `3` through `7` (`pwd` .. `fc -l -5`).
- **`fc -s`** (after `echo old_value`): echoed `echo old_value` and re-ran it, printing `old_value`.
- **`fc -s old=new`**: substituted `old` → `new`, echoed `echo new_value`, and ran it, printing `new_value`.
- **`history | tail -n 5`**: listed `8` through `12`, **including `12  history | tail -n 5` itself**.

---

## 2. Why `fc -l -5` Does Not List Itself While `history | tail -n 5` Does

Quoting `man bash` (`fc`):

> *"If last is not specified, it is set to the current command for listing (so that “fc -l -10” prints the last 10 commands) and to first otherwise."*

In `man bash` (`fc`), negative numbers are offsets from the current command number, and when listing without `last`, `last` is set to the current command. When `fc -l -5` runs as command `7`, Bash lists the 5 preceding history entries (`2` through `6`) and does not include `7  fc -l -5` itself. By contrast, `history | tail -n 5` prints the history list after `history | tail -n 5` has already been added, so it includes itself as entry `12`. On the next command (`fc -l -5 -1`), entry `7  fc -l -5` falls within `-5` to `-1` (`3` through `7`), so it appears.

---

## 3. Why `fc -l -5` Produces Nothing in Non-Interactive Scripts (`set -o history`)

Quoting `man bash` (`set`):

> *"history: Enable command history, as described above under HISTORY. This option is on by default in interactive shells."*

Quoting `man bash` (`HISTORY`):

> *"When the -o history option to the set builtin is enabled, the shell provides access to the command history, the list of commands previously typed."*

- Because `-o history` is only on by default in interactive shells, **non-interactive shells (scripts and `bash -c ...`) start with command history disabled (`set +o history`)**, so running `bash -c 'fc -l -5'` produces **no output** (exit `0` with an empty history list).
- Inside a script, history recording only starts after `set -o history` is enabled on an earlier line (in `bash --norc -i`, interactive mode enables `-o history` automatically).

---

## 4. Automated Check (`work/R01-T009/check.sh`)

`check.sh` checksums `~/.bash_history` before and after running `HISTFILE="$tmp_hist" bash --norc -i` with commands on stdin, asserts all expected `fc -l -5` and `fc -s old=new` outputs appear, and verifies `~/.bash_history` is completely unchanged.
