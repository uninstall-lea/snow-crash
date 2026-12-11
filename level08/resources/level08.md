# Level08 - blacksun :

## 🔍 1. Looking for clues

Following the same methodology as the previous levels, we find the daemon's source
code directly readable in `/opt/snowcrash/level08/`:

    level08@snowcrash:~$ find / -name "*blacksun*" 2>/dev/null
    /home/flag08
    /etc/blacksun
    /opt/snowcrash/level08/blacksun.c
    /run/blacksun/blacksun.sock

    level08@snowcrash:~$ ls -la /run/blacksun/
    drwxrwx---  2 flag08 blacksun   60 Dec 10 2026 .
    srw-rw----  1 flag08 blacksun    0 Dec 10 2026 blacksun.sock

`blacksun.c` is the full source of a daemon listening on a Unix domain socket,
owned by `flag08`, reachable by anyone in the `blacksun` group (which `level08`
belongs to). It implements a small binary protocol with three states
(`INIT` → `AUTH` → `ADMIN`) and reads `/home/flag08/.flag` on a successful
`CMD_ADMIN` request.

## 🔬 2. Analysis

Reading through the state-check logic used to gate the admin command:

```c
#define CHECK_STATE(ctx, required)                                      \
	( ((required) == STATE_ADMIN)                                       \
		? ((ctx)->state >= STATE_AUTH)                                  \
		: ((ctx)->state == (required)) )

else if (cmd == CMD_ADMIN) {
	if (UNLIKELY(!CHECK_STATE(&ctx, STATE_ADMIN))) {
		handle_error(&ctx, "CMD_ADMIN: access denied");
		continue;
	}
	...
}
```

Two details stand out here:

- The macro is supposed to require the session to be fully authenticated
  (`STATE_ADMIN`) before granting access to `CMD_ADMIN`. Instead, when
  `required == STATE_ADMIN`, it only checks `ctx->state >= STATE_AUTH`.
- `STATE_AUTH` (1) is reached simply by sending a valid `CMD_HELLO` (magic
  `0xDEAD`) — **before** any password check. `CMD_AUTH` (which validates the
  32-byte key against `/etc/blacksun/auth.key`) is never actually required to
  reach the admin branch, since `STATE_AUTH >= STATE_AUTH` is already true.

This is a classic off-by-one-state logic bug: the `>=` comparison meant for
"admin implies authenticated" ends up also matching "authenticated" alone.

## 🛠️ 3. Resolution

We write a small C client speaking the binary protocol directly: an 8-byte
header (bitfield byte for version/state/cmd, little-endian length, little-endian
XOR-16 checksum) followed by an optional payload.

The exploit only needs to:
1. send `CMD_HELLO` with the correct magic (`0xDEAD`) to move to `STATE_AUTH`
2. send `CMD_ADMIN` directly, **skipping `CMD_AUTH` entirely**

    level08@snowcrash:/tmp$ gcc -o exploit exploit.c
    level08@snowcrash:/tmp$ ./exploit
    HELLO resp: HELLO OK
    ADMIN resp: ACCESS GRANTED
    FLAG=s5cAhoAfNT9GrgqykhZavyBg9

No password, no checksum trickery needed beyond computing it correctly for an
empty/short payload — the vulnerability is purely in the state machine.

## 🔑 4. Validation

    $ ssh -p 4242 level09@127.0.0.1
    Password: s5cAhoAfNT9GrgqykhZavyBg9
    level09@snowcrash:~$

**Flag / Password :** `s5cAhoAfNT9GrgqykhZavyBg9`

### 💡 Key Takeaway:

- A privilege/state check that uses `>=` instead of `==` can silently collapse
  distinct security levels into one. Here, "authenticated" and "admin" were
  meant to be different tiers, but the macro's shortcut for the admin case
  accidentally accepted the lower tier too — reachable without ever knowing
  the real password.