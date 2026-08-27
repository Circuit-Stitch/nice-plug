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

## What the VST3 wrapper does

The VST3 wrapper allocates the same way, in
`crates/nice-plug/src/wrapper/vst3/wrapper.rs`:

```rust
let stream_byte_size = (eof_pos - current_pos) as i32;
let mut read_buffer: Vec<u8> = Vec::with_capacity(stream_byte_size as usize);
```

The state blob cannot reach this one. `stream_byte_size` comes from the stream
geometry, which the wrapper reads with `tell()` and `seek()`. A malformed
payload cannot inflate it, so the CLAP attack has no VST3 equivalent.

The line still narrows without checking. `tell()` and `seek()` report `int64`,
and the wrapper casts their difference to `i32`. A negative result sign-extends
through `as usize` into a request of roughly 18 exabytes. Two situations produce
one. A host can report the stream positioned past its end. A stream of 2 GiB or
more truncates.

This is static analysis. No validator drives either case. pluginval has no
malformed state test, so none of this has been run.

## Scope

`gain`, `gain_egui` and `poly_mod_synth` all abort on this test. Debug and
release builds both abort. The bug is in the CLAP wrapper, not in any example.

Observed on nice-plug 0.3.0, macOS 26.6.2, arm64, Rust 1.98.0.
