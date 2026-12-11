# Level09 - da5id :

## 🔍 1. Looking for clues

Following the same methodology as the previous levels, we check the setuid
binary and its directory:

    level09@snowcrash:~$ ls -la /opt/snowcrash/level09/
    drwxr-xr-x  2 root   root  4096 Jun  9 2026 .
    drwxr-xr-x 18 root   root  4096 Jun  9 2026 ..
    -r-sr-x---  1 flag09 da5id 16896 Jun  9 2026 da5id

No readable source file this time, only the setuid binary itself, owned by
`flag09`. Running it without arguments shows:

    level09@snowcrash:~$ /opt/snowcrash/level09/da5id
    Usage: /opt/snowcrash/level09/da5id <token>

## 🔬 2. Analysis

Testing with a few throwaway tokens:

    level09@snowcrash:~$ /opt/snowcrash/level09/da5id test
    Token does not meet policy requirements.

`strings` on the binary reveals several interesting literals:

    checking byte %d...
    accepted fp=%08x
    rejected at byte %u fp=%08x
    Invalid token.
    TOKEN ACCEPTED.
    Flag: %s
    Iheartpwnage

The `checking byte %d...` / `rejected at byte %u` pair strongly suggests the
token is validated **byte by byte**, which is a classic pattern for a weak
comparison that can leak information about where validation fails. But before
digging into a byte-oracle attack, the plain-text string `Iheartpwnage` sitting
right next to the validation messages stands out as a likely hardcoded token —
rather than a coincidental debug string, it reads like the password itself.

## 🛠️ 3. Resolution

We simply try that string as the token argument:

    level09@snowcrash:~$ /opt/snowcrash/level09/da5id Iheartpwnage
    checking byte 0...
    checking byte 1...
    checking byte 2...
    ...
    checking byte 11...
    TOKEN ACCEPTED.
    Flag: s19q3m3u4toaequegh8ahpicel

It is indeed the hardcoded token: the binary runs setuid as `flag09`, validates
each of the 12 bytes of `Iheartpwnage` against a fixed reference, and on full
acceptance reads and prints `/home/flag09/.flag` directly.

## 🔑 4. Validation

    $ ssh -p 4242 level10@127.0.0.1
    Password: s19q3m3u4toaequegh8ahpicel
    level10@snowcrash:~$

**Flag / Password :** `s19q3m3u4toaequegh8ahpicel`

### 💡 Key Takeaway:

- Hardcoded secrets left in a compiled binary are not actually secret — a quick
  `strings` pass often surfaces them in plain text, no disassembly or
  byte-by-byte oracle attack required, even when the code *looks* like it is
  set up for a more elaborate timing/oracle-based brute force.