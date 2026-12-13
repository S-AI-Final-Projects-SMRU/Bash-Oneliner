# R01-T007: Run a README one-liner automatically in GitHub Actions

## 1. `extract.sh` Design & Verification

`work/R01-T007/extract.sh 'HEADING'` uses `awk` (no Python) with literal string equality (`h == target`) after stripping `##### ` so headings with special characters like parentheses, slashes, dots, and hyphens match safely without regex escaping issues.

Verified on 3 headings in `README.md` (and `shellcheck work/R01-T007/extract.sh` exits `0`). The saved outputs for all 3 headings are in [`work/R01-T007/extract_output.txt`](extract_output.txt):

1. `Print detail of all hard disks`
2. `Get UUID of a disk (e.g. sdb)` *(contains `(` `.` `)`)*
3. `Print/get/trim a range of line (e.g. line 500-5000)` *(contains `/` `(` `.` `-` `)`)*

---

## 2. What `ROTA=0` vs `ROTA=1` Means on Runner / VM Disks

The `ROTA` column in `lsblk` comes from the Linux kernel's `/sys/block/<dev>/queue/rotational` attribute:

- **`ROTA=0` (non-rotational):** Flash / SSD / NVMe storage (and cloud/hypervisor disks that advertise non-rotational media, such as `ubuntu-latest` GitHub Actions runner SSD disks `/dev/sda` or `/dev/nvme*`).
- **`ROTA=1` (rotational):** Traditional spinning magnetic hard disks (HDDs), or virtual block devices whose paravirtual driver leaves `rotational` at the kernel default `1`.

### Observed Output in Ubuntu 26.10 Lima VM (`bash 5.3.9`)

```text
$ lsblk -io KNAME,TYPE,MODEL,VENDOR,SIZE,ROTA
KNAME TYPE MODEL VENDOR   SIZE ROTA
vda   disk       0x1af4   100G    1
vda1  part                 99G    1
vda13 part                923M    1
vda15 part                 99M    1
vdb   disk       0x1af4 277.2M    1

$ lsblk -d -o NAME,ROTA
NAME ROTA
vda     1
vdb     1
```

In this VM, `vda` and `vdb` use VirtIO block (`VENDOR=0x1af4`), which reports `ROTA=1` even though the host storage is SSD.

### Observed Output on GitHub Actions `ubuntu-latest` Runner

From the `ubuntu-latest` runner in [Actions run #48826557666](https://github.com/gopal232/Bash-Oneliner/actions/runs/48826557666):

```text
$ lsblk -io KNAME,TYPE,MODEL,VENDOR,SIZE,ROTA
KNAME      TYPE MODEL                      VENDOR   SIZE ROTA
nvme0n1    disk MSFT NVMe Accelerator v1.0          150G    0
nvme0n1p1  part                                   148.9G    0
nvme0n1p13 part                                    1023M    0
nvme0n1p14 part                                       4M    0
nvme0n1p15 part                                     106M    0

$ lsblk -d -o NAME,ROTA
NAME    ROTA
nvme0n1    0
```

On the `ubuntu-latest` runner, the NVMe OS disk (`nvme0n1`, `MSFT NVMe Accelerator v1.0`) reports `ROTA=0` (non-rotational), and `.github/workflows/r01-t007.yml` verifies that the extracted `lsblk` header outputs `KNAME`, `TYPE`, and `ROTA` as well as printing `lsblk -d -o NAME,ROTA`.
