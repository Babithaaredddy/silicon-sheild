# Vivado 2026.2 verification and synthesis evidence

Source: genuine user-supplied screenshots captured December 29, 2026 (IST).
These values are transcribed from the visible reports; raw Vivado report files
were not supplied.

- Device: Artix-7 xc7a35tcpg236-1
- XSIM behavioral simulation: ALL TESTS PASSED; 83,106 ns completion.
- Memory helper reads: 2,979; writes: 1,488; injected faults: 1,456.
- Testbench specification checks 23,552 exhaustive word-level cases and
  asserts their exact counts before printing the pass marker.
- Demo read data/status: 45 ns A5 / clean; 65 ns A5 / single error;
  75 ns A5 / clean after scrub; 95 ns 00 / uncorrectable;
  115 ns A5 / clean after rewrite.
- Elaborated schematic: 386 cells, 45 I/O ports, 867 nets.
- Synthesis completed successfully.

| Synthesis resource | Used | Available |
|---|---:|---:|
| Slice LUTs | 119 | 20,800 |
| Slice Registers | 223 | 41,600 |
| F7 Muxes | 26 | 16,300 |
| F8 Muxes | 13 | 8,150 |
| Bonded IOB | 45 | 106 |
| BUFGCTRL | 1 | 32 |

| Synthesis-stage timing | Result |
|---|---:|
| Target clock (XDC) | 10 ns |
| WNS | +3.722 ns |
| TNS | 0.000 ns |
| WHS | +0.590 ns |
| THS | 0.000 ns |
| WPWS | +4.500 ns |
| TPWS | 0.000 ns |
| Setup failing endpoints | 0 of 430 |
| Hold failing endpoints | 0 of 430 |
| Pulse-width failing endpoints | 0 of 224 |

Timing report states "All user specified timing constraints are met." Check
Timing (44) is also visible; the scope is a simple core-clock constraint with
no board pin assignment or external I/O delay constraints. This is not
post-route timing closure, maximum frequency measurement, or physical FPGA
deployment.

[Original screenshots](../docs/screenshots/README.md).
