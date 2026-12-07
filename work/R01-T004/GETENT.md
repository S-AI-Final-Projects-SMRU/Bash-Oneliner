# R01-T004: Map `getent` databases to `/etc/nsswitch.conf`

## Environment Tested

- **OS:** Ubuntu 26.10 (`aarch64`) (Lima VM)
- **Shell:** `GNU bash, version 5.3.9(1)-release`

---

## 1. `/etc/nsswitch.conf` Databases and Sources

| Database | Sources in `/etc/nsswitch.conf` |
| :--- | :--- |
| `passwd` | `files systemd` |
| `group` | `files systemd` |
| `shadow` | `files systemd` |
| `gshadow` | `files systemd` |
| `hosts` | `files dns` |
| `networks` | `files` |
| `protocols` | `db files` |
| `services` | `db files` |
| `ethers` | `db files` |
| `rpc` | `db files` |
| `netgroup` | `nis` |

---

## 2. Targeted `getent` Lookups & Field Meanings

| Database | `/etc/nsswitch.conf` Source | Underlying File / Service | Lookup Command & Real Output | Field Meanings |
| :--- | :--- | :--- | :--- | :--- |
| `passwd` | `files systemd` | `/etc/passwd` (plus `systemd-userdb`) | `getent passwd pradeep` → `pradeep:x:501:1000:Pradeep:/home/pradeep.guest:/bin/bash` | 7 colon-separated fields: `1` username (`pradeep`), `2` password placeholder (`x`, hash in `/etc/shadow`), `3` UID (`501`), `4` primary GID (`1000`), `5` GECOS/full name (`Pradeep`), `6` home directory (`/home/pradeep.guest`), `7` login shell (`/bin/bash`) |
| `group` | `files systemd` | `/etc/group` (`sudo:x:27:`) | `getent group sudo` → `sudo:x:27:` | 4 colon-separated fields: `1` group name (`sudo`), `2` group password placeholder (`x`), `3` GID (`27`), `4` secondary member list (empty) |
| `hosts` | `files dns` | `/etc/hosts` (then DNS resolvers) | `getent hosts localhost` → `::1             localhost` | `1` resolved IP address (`::1`), `2` canonical hostname (`localhost`) |
| `services` | `db files` | `/etc/services` (`ssh		22/tcp				# SSH Remote Login Protocol`) | `getent services 22` → `ssh                   22/tcp` | `1` service name (`ssh`), `2` port/transport protocol (`22/tcp`) |
| `protocols` | `db files` | `/etc/protocols` (`tcp	6	TCP		# transmission control protocol`) | `getent protocols tcp` → `tcp                   6 TCP` | `1` protocol name (`tcp`), `2` protocol number (`6`), `3` alias (`TCP`) |

---

## 3. Underlying `'files'` Database Lines

Exact lines observed in the backing files for the lookups above:

- **`/etc/passwd`:** `pradeep:x:501:1000:Pradeep:/home/pradeep.guest:/bin/bash`
- **`/etc/group`:** `sudo:x:27:`
- **`/etc/hosts`:** `127.0.0.1 localhost` and `::1 ip6-localhost ip6-loopback`
- **`/etc/services`:** `ssh		22/tcp				# SSH Remote Login Protocol`
- **`/etc/protocols`:** `tcp	6	TCP		# transmission control protocol`

Because `getent` routes every query through glibc Name Service Switch (`nsswitch.conf`), it reads both local `'files'` entries and configured non-file sources (such as `systemd`, `db`, `dns`, or `nis`) using one consistent command interface.
