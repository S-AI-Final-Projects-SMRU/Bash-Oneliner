# R01-T006: Probe a web server with `nc`

## Environment Tested

- **OS:** Ubuntu 26.10 (`aarch64`), `GNU bash 5.3.9(1)-release` (Lima VM)
- **`nc` binary:** `/usr/bin/nc` → `/usr/bin/nc.openbsd`
- **`nc -h` header:** `OpenBSD netcat (Debian patchlevel 1.238-1)` (flavour: **OpenBSD `nc`**)

---

## 1. Port 80 vs Port 22 (`-v` and `-w5`)

- **`-v` (verbose):** Prints connection status (`succeeded!`) or failure reason (`timed out` / `Network is unreachable`) to stderr.
- **`-w5` (5-second timeout):** Sets a 5-second timeout for both TCP connection attempts and final idle reads after stdin EOF.
  - **`nc -zvw5 example.net 80`**: connects and exits immediately in **`0.008s`** (`Connection to example.net (104.20.21.8) 80 port [tcp/http] succeeded!`, exit `0`).
  - **`nc -vw5 example.net 80 </dev/null`**: prints `succeeded!` immediately, then waits **`5.060s`** for final read timeout unless `-z` or `-N` is passed (`0.016s` with `-N`).
  - **`nc -vw5 example.net 22 </dev/null`**: times out after `5s` per reachable IPv4 address (`2 × 5s = 10.017s` across `104.20.21.8` and `172.66.175.59`, while the two IPv6 addresses fail immediately with `Network is unreachable`), exiting `1`.

---

## 2. Raw HTTP `HEAD` Request & Response Headers

Command run:

```bash
printf 'HEAD / HTTP/1.1\r\nHost: example.net\r\nConnection: close\r\n\r\n' | nc -w5 example.net 80
```

- Uses **CRLF (`\r\n`)** line endings, a required HTTP/1.1 **`Host: example.net`** header, **`Connection: close`**, and a blank line (`\r\n\r\n`) ending the request headers.
- Saved headers in `work/R01-T006/response_headers.txt` start with:
  `HTTP/1.1 403 Forbidden`
  *(Note: On this network, a FortiGuard HTTP filter intercepted plain-HTTP `http://example.net/` on port 80 and returned `403 Forbidden`; on unfiltered networks, `example.net` returns `HTTP/1.1 200 OK` or a redirect status.)*

---

## 3. OpenBSD `nc` vs Traditional `nc` (`netcat-openbsd` vs `netcat-traditional`)

- **Flavour observed:** **OpenBSD netcat** (`/usr/bin/nc.openbsd`).
- **Key option differences:**
  - **OpenBSD `nc` supports `-C`** (send `\r\n` CRLF line endings) and **`-N`** (shutdown socket on stdin EOF), which **traditional `nc` lacks**.
  - **Traditional `nc` supports `-e prog` / `-c command`** (execute a program/shell upon connect), which **OpenBSD `nc` intentionally omits** for security.

---

## 4. `work/R01-T006/probe.sh`

`probe.sh HOST PORT` uses `nc -zw5` (wrapped in `timeout 5` when available so multi-IP hosts cannot exceed ~5s), prints `OPEN` and exits `0` on success, or prints `CLOSED` and exits `1` on failure/timeout.
