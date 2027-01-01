# Verification and evidence checklist

## Design decisions
- Fixed shortened extended Hamming (13,8), even parity.
- Register-based 16 x 13-bit memory with one clock.
- Synchronous reset; read response registered; debug XOR mask.
- Automatic correction write-back upon a correctable read.
- Double-error response flags invalid payload, leaves memory unchanged.

## Coverage plan
| Test | Expected checks | Verified status |
|---|---:|---|
| Encoder mapping vs independent reference | 256 payloads | Icarus RTL pass; Vivado XSIM pass |
| No fault | 256 | Python pass; Icarus RTL pass; Vivado XSIM pass |
| One flipped codeword bit | 3,328 | Python pass; Icarus RTL pass; Vivado XSIM pass |
| Two distinct flipped codeword bits | 19,968 | Python pass; Icarus RTL pass; Vivado XSIM pass |
| Single error / second read scrub across every address | 208 injected cases | Python pass; Icarus RTL pass; Vivado XSIM pass |
| Double error persists across every address | 1,248 injected cases | Python pass; Icarus RTL pass; Vivado XSIM pass |
| Reset initializes all words | 16 locations (twice) | Icarus RTL pass; Vivado XSIM pass |
| Unique payloads / address isolation | 16 locations | Python pass; Icarus RTL pass; Vivado XSIM pass |
| Command collision priority and idle status | Directed | Icarus RTL pass; Vivado XSIM pass |
| Minimum Hamming distance | 4 | Python pass |
| Behavioral RTL compile and run | ALL TESTS PASSED log | Icarus RTL and Vivado XSIM pass |
| Vivado synthesis and estimated timing | Actual screenshot evidence | Pass for specified clock constraint |

[Actual Icarus simulation evidence](../results/rtl_verification.txt) confirms all 23,552 core cases and 2,979 memory read checks. Vivado XSIM also reported ALL TESTS PASSED; see the original [Vivado screenshots](screenshots/README.md).

Python memory coverage is a separate transaction-level model, not clocked
RTL verification. Exhaustive one-/two-bit coverage assumes precisely those
fault weights; it does not imply branch, toggle, functional or code coverage
for every possible input/control sequence.

## What to capture for your portfolio

1. Vivado source tree showing the three design files and two benches.
2. RTL analysis schematic.
3. Exhaustive simulation console showing the actual pass marker and counts.
4. Waveform of tb_demo showing clean read, corrected single error, scrub,
   detected double error and rewrite recovery.
5. Synthesis utilization report (LUTs, registers, other inferred resources).
6. Synthesis/post-route timing report with the actual part, clock, WNS and
   timing stage clearly identified.
7. In GitHub README keep measured results separate from model expectations.

Do not report "100% coverage" without a formal definition and coverage measurement. The Icarus testbench passed all 23,552 specified word-level cases. No hardware tested claims.

## Completion sign-off (observed from actual Vivado run)

- [x] Vivado version: 2026.2
- [x] Device: xc7a35tcpg236-1
- [x] Simulation pass screenshot saved (raw Vivado log not supplied)
- [x] Demo waveform screenshot saved
- [x] Synthesis status: successfully completed
- [x] LUT / register counts: 119 / 223
- [x] Timing stage: synthesis (not implementation)
- [x] Target clock: 100 MHz (10 ns)
- [x] WNS: +3.722 ns (synthesis-stage estimate)
- [x] Document limitations; no physical FPGA claimed.
- [ ] Able to explain all three modules without assistance.

The screenshot-based Vivado evidence does not establish complete I/O timing constraint coverage or post-route timing closure.
