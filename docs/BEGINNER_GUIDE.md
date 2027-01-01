# RTL Implementation of a Self-Correcting Memory System: beginner guide

## 1. What is the problem?
A stored binary bit can change unexpectedly. If a stored value was 1 and it
changes to 0, a normal memory may silently return the wrong byte. Error
correcting code (ECC) introduces redundant parity bits so a receiver can
often tell an error occurred and sometimes reconstruct the original value.
Large memories can use this idea; this project illustrates a tiny version.

## 2. What is parity?
XOR returns 1 when its inputs contain an odd number of ones. For example,
1 XOR 0 XOR 1 = 0. Append that XOR as a parity bit so the XOR of all bits is
zero (even parity). A parity bit alone detects an odd number of flips but
cannot locate the wrong bit. A single bit parity check can miss two flips.

## 3. What is the Hamming syndrome?
Place four parity bits at positions 1, 2, 4 and 8. Number the remaining
eight data positions 3, 5, 6, 7, 9, 10, 11 and 12. Each parity bit checks
positions that have the corresponding binary digit set.

- P1 checks 1,3,5,7,9,11.
- P2 checks 2,3,6,7,10,11.
- P4 checks 4,5,6,7,12.
- P8 checks 8,9,10,11,12.

A wrong bit at position 6 (binary 0110) violates P2 and P4, producing
syndrome 6. Flip that position to repair it if the overall parity agrees
that the error count is odd and the design assumes at most two faults.

For eight data bits the minimum number of Hamming parity bits is four:
2^4 >= 8+4+1. Add one more overall parity bit for SECDED (single-error
correction and double-error detection). That is 8+4+1 = 13 bits per word.
Here 16 words need 208 encoded storage bits for 128 useful data bits.

## 4. Learn the RTL files in this order

### ecc_encoder.v: combinational logic
- `module ...`: declares the hardware component and its interface.
- `input wire [7:0] data_in`: eight signals, one per data bit.
- `output wire [12:0] codeword`: thirteen combinational outputs, driven
  by continuous assignments.
- Each `assign codeword[n] = data_in[m]` connects a data bit to a known
  codeword position. An assign statement continuously drives a wire.
- Four more assign statements compute the parity groups from the input
  data bits. Their XOR expressions represent parallel combinational logic.
- `^codeword[11:0]` is reduction XOR: one bit from all twelve inputs.
  The resulting overall parity gives the complete thirteen-bit word even parity.
- Continuous assignments settle from the initial inputs, including a constant
  zero byte; no clock or stored encoder state is needed.

### ecc_decoder.v: combinational verification
- `wire overall_odd = ^codeword`: XOR all 13 stored bits.
- Four `assign syndrome[...] = ...` lines recompute parity groups with the
  received parity bits included, producing the four-bit syndrome.
- In `always @*`, copy the incoming word and clear both flags by default.
- If overall parity is odd and syndrome is zero, repair bit 12 (position 13).
- If overall parity is odd and syndrome is between 1 and 12, shift a
  one-bit mask left by syndrome minus one and XOR it with the word.
  Example: syndrome=3, mask=0000000000100, flips vector bit 2.
- If odd parity has a syndrome outside the shortened word, flag uncorrectable.
- If parity is even but the syndrome is nonzero, flag uncorrectable.
- The last continuous assignment extracts the data bits in their original
  order, unless uncorrectable; then it outputs 0.
- Why no clock? These operations are only XORs, comparisons, mask and mux.

### siliconshield_lite.v: clocked storage
- `reg [12:0] mem [0:15]`: sixteen codewords, each thirteen bits wide.
- `ecc_encoder encoder (...)`: instantiates the encoder and connects it to
  write_data.
- `ecc_decoder decoder (...)`: connects the read address to the decoder.
- `always @(posedge clk)`: updates state only on rising clock edges.
- `if (rst)`: synchronized active-high reset clears each word and status.
- The `for` loop resets each of the sixteen memory words; it is bounded
  and can be synthesized into reset logic.
- Nonblocking assignments (<=) model registers sampling their next values
  together at a clock edge.
- Status defaults to 0 each non-reset cycle, so flags describe current read only.
- `if (inject_en)`: controlled XOR of the selected stored word and mask.
- `else if (write_en)`: store the encoded input data.
- `else if (read_en)`: register decoded data, valid and error status.
- `if (sbe && !dbe)`: write back the corrected word on the read edge.
  This is read scrubbing. The first read returns corrected data with an error
  flag; the second read should return the same data without the error flag.
- The else-if chain defines priority. It is not a general dual-port memory.

## 5. What to look at in waveforms

For the quick demo, use simulation top tb_demo, and add clk, rst, addr,
write_en, read_en, inject_en, fault_mask, write_data, read_data, read_valid,
single_error, double_error, syndrome to the waveform.

Expected values from the design specification (not a captured RTL result):

| Transaction | Read data (hex) | single_error | double_error | syndrome |
|---|---|---:|---:|---:|
| Store A5, then read | A5 | 0 | 0 | 0 |
| Flip position 3, read | A5 | 1 | 0 | 3 |
| Read again after scrub | A5 | 0 | 0 | 0 |
| Flip positions 3 and 5, read | 00 | 0 | 1 | 6 |
| Rewrite A5, read | A5 | 0 | 0 | 0 |

The reference-model encoded word for A5 is 0x0A27. XOR 0x0004 flips position
3, resulting in 0x0A23. After scrubbing, two flips at positions 3 and 5
produce 0x0A33. The returned 00 for the double fault is a sentinel;
the double_error flag is essential because 00 is also a valid clean byte.

## 6. Verification versus design
Design is building the circuit. Verification is demonstrating that the
circuit works against a specification. The self-checking testbench compares
actual RTL outputs to independently computed expected outputs, and calls
$fatal if a mismatch occurs. It is stronger than manually checking one
waveform. The exhaustive testbench passed under both Icarus Verilog and AMD Vivado XSIM. See results/rtl_verification.txt and the actual Vivado screenshots.

## 7. Explain the demo to an interviewer

"I built an eight-bit SECDED memory protection subsystem with Verilog. Four
Hamming parity bits locate a single bit error, and an additional overall
parity bit distinguishes single from double faults under the fault model.
I added a controlled fault injection interface and automatic scrubbing for
correctable words. My verification plan checks every byte and every single-
and double-bit error combination, plus memory behavior."

Use the actual Icarus and Vivado XSIM verification results when discussing RTL tests. The Vivado synthesis result is 119 Slice LUTs and 223 Slice Registers, with +3.722 ns setup slack against a 10 ns target. These are synthesis-stage estimates, not hardware or post-route timing.

## 8. Questions to practice
1. Why does normal parity not identify which bit is wrong?
2. Why do we need five total parity bits for eight-bit SECDED?
3. What is the difference between position 3 and Verilog index 2?
4. How does an XOR mask flip a bit?
5. Why do we distinguish read_valid from data validity?
6. Why use nonblocking assignments for memory and blocking for a procedural combinational block?
7. How is a corrected word scrubbed? Why shouldn't uncorrectable data be scrubbed?
8. What does the testbench check? What is the reference model?
9. What is a synthesis report? What is timing slack?
10. Can SECDED correct a double-bit error or guarantee detection of 3+ faults?

### Short answers
1. One parity result contains insufficient information to locate a bit.
2. Four Hamming parity bits locate positions; one overall parity augments it.
3. Codeword positions are one-based and vector indexes are zero-based.
4. XOR with 1 inverts; XOR with 0 leaves unchanged.
5. A read can complete with an uncorrectable ECC error.
6. Clocked state samples together; combinational intermediate values settle
   in the specified procedural order.
7. The corrected codeword replaces the stored word at the read edge. With
   a double error, the intended original cannot be uniquely recovered.
8. Expected versus actual data, status, correction and integration behavior;
   the Python reference checks mathematical and transaction-level logic separately.
9. Utilization counts mapped resources, timing slack compares arrival to
   required timing. Synthesis timing is estimated; post-route timing is stronger.
10. No. Guaranteed single correction and double detection only.
