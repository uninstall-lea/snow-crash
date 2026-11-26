# Level05 - metaverse :

## 🔍 1. Looking for clues

Following the same methodology as the previous two levels, we start in `/opt/snowcrash/level05/` and check what files and `systemd` units belong to `metaverse`:

```bash
level05@snowcrash:~$ ls -la /opt/snowcrash/level05/
total 16
drwxrwxr-x  2 root metaverse 4096 Jun  9 19:03 .
drwxr-xr-x 18 root root      4096 Jun  9 19:04 ..
-rw-rw-r--  1 root metaverse  286 Jun  9 19:03 metaverse.wasm
-rw-r--r--  1 root root       855 Jun  9 19:03 metaverse.wat

level05@snowcrash:~$ find / -name "*metaverse*" 2>/dev/null
/etc/systemd/system/timers.target.wants/metaverse.timer
/etc/systemd/system/metaverse.timer
/etc/systemd/system/metaverse.service
/opt/snowcrash/level05/metaverse.wasm
/opt/snowcrash/level05/metaverse.wat
```

The directory `/opt/snowcrash/level05/` and `metaverse.wasm` are group-writable by **metaverse**, while `metaverse.wat` is **read-only** for us.

## 🔬 2. Analysis

Inspecting `metaverse.service` and `metaverse.timer` shows that a periodic timer runs `wasmtime` as **flag05** every 30 seconds :

```bash
level05@snowcrash:~$ cat /etc/systemd/system/metaverse.service && cat /etc/systemd/system/metaverse.timer
[Unit]
Description=Metaverse WASM runtime (one-shot)
After=network.target

[Service]
Type=oneshot
User=flag05
ExecStart=/usr/local/bin/wasmtime --dir=/ /opt/snowcrash/level05/metaverse.wasm
StandardOutput=journal
StandardError=journal
[Unit]
Description=Metaverse WASM runtime — runs every 30 seconds
Requires=metaverse.service

[Timer]
OnBootSec=15s
OnUnitActiveSec=30s
AccuracySec=1s

[Install]
WantedBy=timers.target
```

Two details stand out here :

- `metaverse.service` executes `metaverse.wasm` under **flag05**'s privileges *every 30 seconds*.

- `wasmtime` is launched with `--dir=/`, which grants the WASI module filesystem access starting from the root directory `/`.

## 🛠️ 3. Resolution

Since we have write access to `metaverse.wasm` and `flag05` executes it periodically, we can replace it with our own malicious `.wasm` binary compiled from C (`exploit.c`). Once triggered, it reads `/home/flag05/.flag` and writes the output to a file we can read :

```bash
/opt/wasi-sdk/bin/clang --target=wasm32-wasi -O2 exploit.c -o metaverse.wasm
```

Once we replace `metaverse.wasm` in `/opt/snowcrash/level05/`, we wait up to 30 seconds for `metaverse.timer` to trigger `metaverse.service` and read the resulting file to get the flag.

## 🔑 4. Validation

```bash
$ su level06
Password: viuaaale9huek52boumoomioc
level06@snowcrash:~$
```

**Flag / Password :** `viuaaale9huek52boumoomioc`

### 💡 Key Takeaway:
- The same pattern holds across recent levels:
tracing a periodic privileged `systemd` runner to a modifiable input leads straight to privilege escalation even inside a sandboxed runtime.
Being able to overwrite a privileged `.wasm` binary with broad filesystem access (`--dir=/`) and writable output paths allows running custom WASI code as `flag05` and accessing sensitive data.