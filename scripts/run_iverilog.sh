#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build results
iverilog -g2012 -s tb_siliconshield -o build/siliconshield.vvp rtl/*.v tb/tb_siliconshield.sv
vvp build/siliconshield.vvp | tee results/rtl_simulation.log
grep -q '^ALL TESTS PASSED' results/rtl_simulation.log
