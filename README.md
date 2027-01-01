# SiliconShield

**Self-correcting memory in Verilog RTL** · Collaborative project

[Verification runs](https://github.com/Babithaaredddy/silicon-sheild/actions/workflows/verify.yml) · [Portfolio case study](https://babitha-bommareddy-portfolio.vercel.app/projects/siliconshield.html) · [RTL](rtl/) · [Testbenches](tb/) · [Vivado gallery](docs/screenshots/) · [Verification plan](docs/VERIFICATION.md)

SiliconShield protects 16 bytes of memory against bit flips. It repairs a single flipped bit as the word is read, then stores the repair so the next read is clean. When two bits flip, the circuit flags the byte as unusable and leaves the stored word unchanged.

| Word-level RTL tests | Memory read checks | Synthesized resources | Setup slack |
|---|---|---|---|
| **23,552 / 23,552** | **2,979** | **119 LUTs · 223 registers** | **+3.722 ns** at a 10 ns clock constraint |

## See the repair happen

The [demo testbench](tb/tb_demo.sv) writes `0xA5` to address 3, injects faults and reads the same address after each change. Watch the two consecutive reads at 65 and 75 ns. Both return the original byte, but only the first raises the correction flag. The second read demonstrates **read scrubbing**.

![Vivado XSIM waveform of the five reads, including the single and double error flags](docs/screenshots/04-demo-waveform.webp)

| Rising edge | Event | Data | Single error | Double error | Syndrome |
|---|---|---|---:|---:|---:|
| 45 ns | Clean read | A5 | 0 | 0 | 0 |
| 65 ns | Position 3 repaired | A5 | 1 | 0 | 3 |
| 75 ns | Scrub confirmed | A5 | 0 | 0 | 0 |
| 95 ns | Positions 3 and 5 flipped | 00 (invalid) | 0 | 1 | 6 |
| 115 ns | Original byte rewritten | A5 | 0 | 0 | 0 |

Use `read_valid && !double_error` to accept a byte. Zero is a valid data value, so the data bus alone cannot indicate failure. The [Icarus log](results/demo_read_responses.txt) samples each response 1 ns after the rising edge. Open the [VCD trace](results/demo.vcd) in GTKWave to inspect the signals.

## How the memory works

```mermaid
flowchart TD
    W["8-bit write"] --> E["Extended Hamming encoder"]
    E --> M["16 × 13-bit memory"]
    F["13-bit XOR fault mask"] --> M
    M --> D["Check syndrome and overall parity"]
    D --> C["Clean byte"]
    D --> S["Correct one bit"]
    S -->|"Scrub"| M
    S --> R["Repaired byte and single_error"]
    D --> B["Reject two-bit fault and set double_error"]
```

| Module | Function |
|---|---|
| [Encoder](rtl/ecc_encoder.v) | Adds four Hamming check bits at positions 1, 2, 4 and 8 and one overall parity bit at position 13. |
| [Decoder](rtl/ecc_decoder.v) | Combines a four-bit syndrome with overall parity to distinguish single and double errors. |
| [Memory controller](rtl/siliconshield_lite.v) | Samples commands on rising edges. Priority is synchronous reset, fault injection, write, then read. |

The extended Hamming (13, 8) code stores 128 payload bits in 208 bits. Single-error correction and double-error detection (SECDED) apply to each word. Three or more flips can cause an undetected error or an incorrect repair.

## Verification

For each of 256 byte values, the [self-checking SystemVerilog bench](tb/tb_siliconshield.sv) exercises one clean word, 13 individual bit flips and all 78 distinct pairs. It also checks reset, command priority, address isolation, read timing, scrubbing and persistent double errors.

| Input | Expected behavior | Passed |
|---|---|---:|
| Clean | Return the original byte | 256 / 256 |
| One flipped bit | Correct and flag | 3,328 / 3,328 |
| Two flipped bits | Reject and flag | 19,968 / 19,968 |

The [Icarus regression](results/rtl_verification.txt) recorded 2,979 memory reads, 1,488 writes and 1,456 injections. The independent [Python model](model/reference_model.py) also checked 208 scrub cases and 1,248 double-error persistence cases across all 16 addresses. [Model results](results/reference_results.json) · [Passing RTL regression and waveform demo](https://github.com/Babithaaredddy/silicon-sheild/actions/runs/53163715535)

![Vivado XSIM self-checking testbench reporting ALL TESTS PASSED](docs/screenshots/03-exhaustive-simulation.webp)

## Vivado synthesis

AMD Vivado 2026.2 targeted the Artix-7 `xc7a35tcpg236-1` with a [10 ns clock constraint](constraints/siliconshield.xdc). These are synthesis estimates. Validation did not include routing, external I/O timing or a physical FPGA board.

| Resource or timing check | Result |
|---|---:|
| Slice LUTs | 119 / 20,800 (0.57%) |
| Slice registers | 223 / 41,600 (0.54%) |
| Worst setup slack | +3.722 ns |
| Worst hold slack | +0.590 ns |

[Full measurement record](results/vivado_verified_results.md) · Select any image to inspect the original capture.

| Source hierarchy | Elaborated schematic |
|---|---|
| ![Vivado sources](docs/screenshots/01-project-sources.webp) | ![RTL schematic](docs/screenshots/02-rtl-schematic.webp) |

![Vivado synthesis completion](docs/screenshots/05-synthesis-completed.webp)

![Mapped resource utilization](docs/screenshots/06-synthesis-utilization.webp)

![Synthesis timing report](docs/screenshots/07-timing-summary.webp)

## Run the checks

From the repository root, use Python 3 for the reference model and Icarus Verilog with Bash for the RTL tests.

```bash
python3 model/reference_model.py
bash scripts/run_iverilog.sh
bash scripts/run_demo_iverilog.sh
```

The exhaustive simulation prints `ALL TESTS PASSED` on success. The demo writes `results/demo.vcd`. Windows users can also run the [PowerShell regression](scripts/run_iverilog.ps1).

With Vivado and Artix-7 device support installed, run the batch flow from a Vivado-enabled shell.

```bash
vivado -mode batch -source scripts/run_vivado.tcl
```

For the GUI, source [create_project.tcl](scripts/create_project.tcl) in the Tcl console. Select `tb_siliconshield` for the regression or `tb_demo` for the waveform and run the simulation to completion.

[Design walkthrough](docs/BEGINNER_GUIDE.md) · [Source revision and project history](https://github.com/Anish22-vs/siliconshield-/tree/1ff1920936f2709833398b2d9eb7d59d852a7c0c)
