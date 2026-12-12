# R01-T004: Map `getent` databases to `/etc/nsswitch.conf`

## Environment Tested

- **OS:** Ubuntu 26.10 (`aarch64`, Lima VM)
- **Shell:** `GNU bash, version 5.3.9(1)-release`
- **Note on outputs:** All command outputs below are verbatim from this Ubuntu 26.10 Lima VM. On other Ubuntu/CI/Packer systems, `/etc/hosts` or `/etc/group` entries can differ slightly (for example `::1             localhost ip6-localhost ip6-loopback` or `sudo:x:27:packer`).

---

## 1. Actual `/etc/nsswitch.conf` Lines

```text
# /etc/nsswitch.conf
#
# Example configuration of GNU Name Service Switch functionality.
# If you have the `glibc-doc-reference' and `info' packages installed, try:
# `info libc "Name Service Switch"' for information about this file.

passwd:         files systemd
group:          files systemd
shadow:         files systemd
gshadow:        files systemd

hosts:          files dns
networks:       files

protocols:      db files
services:       db files
ethers:         db files
rpc:            db files

netgroup:       nis
```

---

## 2. Targeted `getent` Lookups & Field Meanings

| Database | `/etc/nsswitch.conf` Source | Underlying File / Service | Lookup Command & Real Output | Field Meanings |
| :--- | :--- | :--- | :--- | :--- |
| `passwd` | `files systemd` | `/etc/passwd` (`root:x:0:0:root:/root:/bin/bash`) | `getent passwd root` → `root:x:0:0:root:/root:/bin/bash` | 7 colon-separated fields: `1` username (`root`), `2` password placeholder (`x`, hash in `/etc/shadow`), `3` UID (`0`), `4` primary GID (`0`), `5` GECOS/full name (`root`), `6` home directory (`/root`), `7` login shell (`/bin/bash`) |
| `group` | `files systemd` | `/etc/group` (`sudo:x:27:`) | `getent group sudo` → `sudo:x:27:` | 4 colon-separated fields: `1` group name (`sudo`), `2` group password placeholder (`x`), `3` GID (`27`), `4` secondary member list (empty in this VM) |
| `hosts` | `files dns` | `/etc/hosts` (then DNS resolvers) | `getent hosts localhost` → `::1             localhost` | `1` resolved IP address (`::1`), `2` canonical hostname (`localhost`) |
| `services` | `db files` | `/etc/services` (`ssh		22/tcp				# SSH Remote Login Protocol`) | `getent services 22` → `ssh                   22/tcp` | `1` service name (`ssh`), `2` port/transport protocol (`22/tcp`) |
| `protocols` | `db files` | `/etc/protocols` (`tcp	6	TCP		# transmission control protocol`) | `getent protocols tcp` → `tcp                   6 TCP` | `1` protocol name (`tcp`), `2` protocol number (`6`), `3` alias (`TCP`) |

---

## 3. Underlying `'files'` Database Lines

Exact lines observed in the backing files on the Ubuntu 26.10 Lima VM:

- **`/etc/passwd`:** `root:x:0:0:root:/root:/bin/bash`
- **`/etc/group`:** `sudo:x:27:`
- **`/etc/hosts`:** `127.0.0.1 localhost` and `::1 ip6-localhost ip6-loopback`
- **`/etc/services`:** `ssh		22/tcp				# SSH Remote Login Protocol`
- **`/etc/protocols`:** `tcp	6	TCP		# transmission control protocol`

Because `getent` routes every query through glibc Name Service Switch (`nsswitch.conf`), it reads both local `'files'` entries and configured non-file sources (such as `systemd`, `db`, `dns`, or `nis`) using one consistent command interface.
