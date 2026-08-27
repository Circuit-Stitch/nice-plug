# Repro: CLAP state reload restores every parameter to its default

Saving a plugin's state and loading it back loses every parameter value.

## What happens

clap-validator randomizes the parameters, saves the state, creates a fresh
plugin instance, loads the state into it, then compares. Every parameter comes
back at its default.

```
Gain (3165055)                      - 0.00 dB (0.5000) vs -30.00 dB (0.0556)
Unused Nested Parameter (110331118) - 2.00 (0.0000)    vs 2.26 (0.1821)
Nope 1 (2124940341)                 - 1 (0.0000)       vs 1.5451504 (0.5452)
Nope 2 (2124940342)                 - 1 (0.0000)       vs 1.5134702 (0.5135)
Nope 3 (2124940343)                 - 1 (0.0000)       vs 1.4011815 (0.4012)
```

The left column holds each parameter's default. The right column holds the value
the validator set.

## Impact

A session does not restore. Reopening a project gives the user a default plugin.

## What is already ruled out

A debug build reports no failure. None of the `nice_debug_assert_failure!` calls
in `ext_state_save`, `ext_state_load` or `set_state_inner` fire. Both save and
load report success.

The length framing is symmetric. `ext_state_save` writes the byte count that
`ext_state_load` reads back.

`Vec::with_capacity` returns exactly the requested capacity on this platform, so
`spare_capacity_mut()` is not reading past the end of the stream.

The validator sets parameter values through the process function rather than
through `flush`. That path is the one to check first.

## Reproducing

```
./reproduce.sh
```

Three tests fail the same way: `state-reproducibility-basic`,
`state-reproducibility-binary` and `state-reproducibility-buffered`.

## Scope

`gain`, `gain_egui` and `poly_mod_synth` all fail. Debug and release builds both
fail. The bug is in the CLAP wrapper, not in any example.

Observed on nice-plug 0.3.0, macOS 26.6.2, arm64, Rust 1.98.0.
