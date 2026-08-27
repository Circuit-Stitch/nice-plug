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

The validator sets the parameter values through `params.flush()`. clap-validator
describes this test as using the process function. The code calls `flush`.

## Reproducing

```
./reproduce.sh
```

Three tests fail the same way: `state-reproducibility-basic`,
`state-reproducibility-binary` and `state-reproducibility-buffered`.

## What the VST3 wrapper does

pluginval 1.0.4 passes `gain.vst3` at strictness 5 and 10, including both of its
state tests. That result does not clear the VST3 wrapper.

pluginval saves its reference state before it randomizes the parameters. Both
state tests run ahead of Automation, Parameters and Fuzz parameters, and nothing
before them leaves a parameter away from its default. The reference state holds
the defaults. A wrapper that returned defaults from every load would satisfy the
check and pass.

clap-validator also recreates the plugin instance before it loads. pluginval
reuses the same one.

## Scope

`gain`, `gain_egui` and `poly_mod_synth` all fail. Debug and release builds both
fail.

The layer that holds the fault is not established. Only the CLAP wrapper has
been run against a test that can detect this.

Observed on nice-plug 0.3.0, macOS 26.6.2, arm64, Rust 1.98.0.
