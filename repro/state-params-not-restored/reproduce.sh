#!/usr/bin/env bash
# Reproduces parameter values being lost across a CLAP state save and reload.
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
echo "==> Saving and reloading randomized parameter values"
output=$(clap-validator validate -t state-reproducibility target/bundled/gain.clap 2>&1)
echo "$output"

echo
if grep -q "these parameter values changed" <<<"$output"; then
  echo "REPRODUCED: parameter values did not survive the round trip."
  exit 0
fi

echo "NOT REPRODUCED: parameter values survived."
exit 1
