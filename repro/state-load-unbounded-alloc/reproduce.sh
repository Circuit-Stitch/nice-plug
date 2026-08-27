#!/usr/bin/env bash
# Reproduces the unbounded allocation in the CLAP wrapper's ext_state_load.
# Exits 0 when the bug reproduces, 1 when it does not, 127 when a tool is missing.
set -uo pipefail

cd "$(dirname "$0")/../.."

if ! command -v clap-validator >/dev/null 2>&1; then
  echo "clap-validator is not on PATH. Install it with:"
  echo "  cargo install --git https://github.com/free-audio/clap-validator.git --locked"
  exit 127
fi

echo "==> Building the gain example"
cargo xtask bundle gain --release || exit 1

echo
echo "==> Feeding random bytes to clap_plugin_state.load"
output=$(clap-validator validate -t state-invalid-random target/bundled/gain.clap 2>&1)
echo "$output"

echo
if grep -q "SIGABRT" <<<"$output"; then
  echo "REPRODUCED: ext_state_load aborted the process."
  exit 0
fi

echo "NOT REPRODUCED: the process survived."
exit 1
