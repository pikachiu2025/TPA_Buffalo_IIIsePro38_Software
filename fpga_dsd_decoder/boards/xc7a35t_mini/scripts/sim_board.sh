#!/usr/bin/env bash
set -euo pipefail
BOARD="$(cd "$(dirname "$0")/.." && pwd)"
DEC="$(cd "$BOARD/../.." && pwd)"
OUT="$BOARD/sim_build"
mkdir -p "$OUT"
cd "$OUT"

iverilog -g2012 -DSIMULATION -o tb_xc7a35t_mini.vvp \
  "$DEC/rtl/dsd_bit_mapper.v" \
  "$DEC/rtl/cic_decimator.v" \
  "$DEC/rtl/dsd_channel.v" \
  "$DEC/rtl/i2s_transmitter.v" \
  "$DEC/rtl/dsd_decoder.v" \
  "$BOARD/rtl/demo_sdm.v" \
  "$BOARD/rtl/xc7a35t_mini_dsd_top.v" \
  "$BOARD/tb/tb_xc7a35t_mini.v"

vvp tb_xc7a35t_mini.vvp | tee sim.log

if grep -q "^PASS:" sim.log; then
  echo "Board simulation OK"
  exit 0
fi
echo "Board simulation FAILED"
exit 1
