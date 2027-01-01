#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build results
iverilog -g2012 -DIVERILOG_TRACE -s tb_demo -o build/demo.vvp rtl/*.v tb/tb_demo.sv
vvp build/demo.vvp | tee results/demo_simulation.log
test -s results/demo.vcd
