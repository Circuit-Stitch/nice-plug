# Repro: CLAP state load allocates an unvalidated length

`ext_state_load` aborts the host process when it is handed malformed state.

## What happens

A CLAP stream does not report how much data it holds. To work around that,
`ext_state_save` writes an 8-byte little-endian length in front of the state
blob. `ext_state_load` reads that length back.

The length then goes straight into an allocation, in
`crates/nice-plug/src/wrapper/clap/wrapper.rs`:

```rust
let length = u64::from_le_bytes(length_bytes);

let mut read_buffer: Vec<u8> = Vec::with_capacity(length as usize);
```

Nothing bounds `length`. Whatever eight bytes the host supplies become an
allocation size. Eight random bytes average about 9.2 exabytes. The allocation
fails, Rust aborts, and the host process dies on SIGABRT.

## Impact

The plugin takes the host down with it. A truncated session file reaches this
line. So does a state chunk written by a different plugin, and so does any
corrupt project file.

## Reproducing

```
./reproduce.sh
```

The abort is deterministic. clap-validator seeds its random state, so every run
asks for the same size:

```
memory allocation of 1025222176999353387 bytes failed
Test state-invalid-random crashed: signal: 6 (SIGABRT)
```

That number is the eight bytes `2b 2c e6 5b 23 52 3a 0e` read little-endian.

## Scope

`gain`, `gain_egui` and `poly_mod_synth` all abort on this test. Debug and
release builds both abort. The bug is in the CLAP wrapper, not in any example.

Observed on nice-plug 0.3.0, macOS 26.6.2, arm64, Rust 1.98.0.
