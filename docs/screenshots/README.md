# Genuine Vivado verification screenshots

These are the actual screenshots supplied from a Vivado 2026.2 session for
this self-correcting memory design using the Artix-7 xc7a35tcpg236-1 target. Images are
preserved as supplied and named by verification stage.

| Screenshot | Evidence |
|---|---|
| [01-project-sources.webp](01-project-sources.webp) | Project creation and source hierarchy |
| [02-rtl-schematic.webp](02-rtl-schematic.webp) | Elaborated RTL schematic |
| [03-exhaustive-simulation.webp](03-exhaustive-simulation.webp) | XSIM behavioral regression conclusion, including ALL TESTS PASSED |
| [04-demo-waveform.webp](04-demo-waveform.webp) | XSIM demonstration: clean, correction, scrub, detection, recovery |
| [05-synthesis-completed.webp](05-synthesis-completed.webp) | Successful Vivado synthesis |
| [06-synthesis-utilization.webp](06-synthesis-utilization.webp) | Mapped resource utilization |
| [07-timing-summary.webp](07-timing-summary.webp) | Timing summary for synthesized design |

[Measured values transcribed from captures](../../results/vivado_verified_results.md).

For reproduction use the project creation scripts in scripts/. The short demo
has clock, commands, fault mask, read data/valid, single_error, double_error
and syndrome signals. Timing is estimated at the synthesis stage and refers
to the supplied clock constraint only. Physical hardware tests, full I/O
constraints and implementation/post-route timing are not part of this evidence.
