#!/usr/bin/env bash
set -euo pipefail

CONTRACT="${1:-WeightedGovernance.sol}"
OUT_DIR="${2:-build}"
SOLC_BIN="${SOLC_BIN:-solc}"

if ! command -v "$SOLC_BIN" >/dev/null 2>&1; then
  printf 'solc not found: %s\n' "$SOLC_BIN" >&2
  exit 127
fi

mkdir -p "$OUT_DIR"
"$SOLC_BIN" --bin --abi --optimize -o "$OUT_DIR" "$CONTRACT"
printf 'artifacts written to %s\n' "$OUT_DIR"
