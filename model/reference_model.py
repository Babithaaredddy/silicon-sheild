#!/usr/bin/env python3
"""Independent mathematical reference and transaction-level checks.

No HDL simulator is invoked. A passing run validates the reference model
and its SECDED properties; it does not validate the Verilog implementation.
"""
from dataclasses import dataclass
from itertools import combinations
from pathlib import Path
import json

DATA_POSITIONS = (3, 5, 6, 7, 9, 10, 11, 12)


def encode(value: int) -> int:
    """Construct a shortened extended Hamming word by XORing positions."""
    if not 0 <= value < 256:
        raise ValueError("Expected an eight-bit byte")
    word = 0
    parity_index = 0
    for i, position in enumerate(DATA_POSITIONS):
        if (value >> i) & 1:
            word |= 1 << (position - 1)
            parity_index ^= position
    for parity_position in (1, 2, 4, 8):
        if parity_index & parity_position:
            word |= 1 << (parity_position - 1)
    word |= (word.bit_count() % 2) << 12
    return word


@dataclass(frozen=True)
class Response:
    data: int
    corrected_word: int
    single_error: bool
    double_error: bool
    syndrome: int


def decode(word: int) -> Response:
    if not 0 <= word < (1 << 13):
        raise ValueError("Expected a 13-bit codeword")
    syn = 0
    for position in range(1, 13):
        if word & (1 << (position - 1)):
            syn ^= position
    overall_odd = word.bit_count() % 2
    single = bool(overall_odd and syn <= 12)
    uncorrectable = bool((not overall_odd and syn) or (overall_odd and syn > 12))
    corrected = word
    if single:
        corrected ^= 1 << ((syn if syn else 13) - 1)
    payload = sum(((corrected >> (pos - 1)) & 1) << i
                  for i, pos in enumerate(DATA_POSITIONS))
    return Response(0 if uncorrectable else payload, corrected, single,
                    uncorrectable, syn)


class ProtectedMemory:
    """Transaction-level model of the intended 16-byte protected storage."""
    def __init__(self):
        self.words = [encode(0)] * 16

    def write(self, address, data):
        self.words[address] = encode(data)

    def inject(self, address, mask):
        if not 0 <= mask < (1 << 13):
            raise ValueError("Expected a 13-bit fault mask")
        self.words[address] ^= mask

    def read(self, address):
        result = decode(self.words[address])
        if result.single_error:
            self.words[address] = result.corrected_word
        return result


def main():
    clean = single = double = 0
    masks1 = [1 << i for i in range(13)]
    masks2 = [(1 << a) | (1 << b) for a, b in combinations(range(13), 2)]
    codewords = [encode(i) for i in range(256)]
    min_distance = min((a ^ b).bit_count() for a, b in combinations(codewords, 2))
    assert len(set(codewords)) == 256 and min_distance == 4
    for data, word in enumerate(codewords):
        r = decode(word)
        assert r == Response(data, word, False, False, 0)
        clean += 1
        for mask in masks1:
            r = decode(word ^ mask)
            assert r.data == data and r.corrected_word == word
            assert r.single_error and not r.double_error
            single += 1
        for mask in masks2:
            r = decode(word ^ mask)
            assert r.data == 0 and r.corrected_word == word ^ mask
            assert not r.single_error and r.double_error
            double += 1

    mem = ProtectedMemory()
    patterns = [0xA5 ^ (i * 17) for i in range(16)]
    for a, data in enumerate(patterns):
        mem.write(a, data)
    assert [mem.read(a).data for a in range(16)] == patterns
    scrub_cases = persistent_cases = 0
    for a, data in enumerate(patterns):
        for mask in masks1:
            mem.write(a, data)
            mem.inject(a, mask)
            assert mem.read(a).single_error
            reread = mem.read(a)
            assert reread.data == data and not reread.single_error and not reread.double_error
            scrub_cases += 1
        for mask in masks2:
            mem.write(a, data)
            mem.inject(a, mask)
            assert mem.read(a).double_error
            assert mem.read(a).double_error
            persistent_cases += 1
        mem.write(a, data)
    assert [mem.read(a).data for a in range(16)] == patterns

    report = {
        "scope": "Python mathematical and transaction-level reference model only",
        "data_width_bits": 8,
        "codeword_width_bits": 13,
        "minimum_hamming_distance": min_distance,
        "clean_cases": clean,
        "single_bit_fault_cases_corrected": single,
        "double_bit_fault_cases_detected": double,
        "total_exhaustive_codeword_cases": clean + single + double,
        "memory_single_fault_scrub_cases": scrub_cases,
        "memory_double_fault_persistence_cases": persistent_cases,
        "status": "PASS",
        "rtl_simulation": "NOT EXECUTED BY THIS MODEL; see separate RTL evidence",
        "synthesis": "NOT EXECUTED BY THIS MODEL; see separate tool evidence"
    }
    print(json.dumps(report, indent=2))
    output = Path(__file__).resolve().parent.parent / "results" / "reference_results.json"
    output.write_text(json.dumps(report, indent=2) + "\n")
    word = encode(0xA5)
    print(f"Example 0xA5: encoded=0x{word:04X}, single fault=0x{word ^ 4:04X}, "
          f"double fault=0x{word ^ 4 ^ 16:04X}")


if __name__ == "__main__":
    main()
