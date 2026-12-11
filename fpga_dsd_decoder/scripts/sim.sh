#!/usr/bin/env bash
# Run Icarus Verilog simulation for the DSD decoder
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/sim_build"
mkdir -p "$OUT"
cd "$OUT"

iverilog -g2012 -o tb_dsd_decoder.vvp \
  "$ROOT/rtl/dsd_bit_mapper.v" \
  "$ROOT/rtl/cic_decimator.v" \
  "$ROOT/rtl/dsd_channel.v" \
  "$ROOT/rtl/i2s_transmitter.v" \
  "$ROOT/rtl/dsd_decoder.v" \
  "$ROOT/tb/tb_dsd_decoder.v"

vvp tb_dsd_decoder.vvp | tee sim.log

if grep -q "^PASS:" sim.log; then
  echo "Simulation OK"
  exit 0
else
  echo "Simulation FAILED"
  exit 1
fi
