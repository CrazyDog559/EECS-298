#!/usr/bin/env python3
"""Make an unrolled copy of one block's source: make_unroll.py <block.cpp> <block> <factor>

For the baseline blocks, unrolls the innermost pipelined loop by <factor> and partitions the arrays
that loop reads and writes cyclically by the same factor, so each copy of the loop body has its own
memory bank. Factor 1 leaves a baseline block unchanged.

For the axpy_unroll experiment, fills in the @U@ placeholders (and drops the partitioning at 1).
"""
import sys
from pathlib import Path

path, block, factor = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3])
UNROLL = f"#pragma HLS UNROLL factor={factor}"


def part(var, dim=None):
    return f"#pragma HLS ARRAY_PARTITION variable={var} type=cyclic factor={factor}" + (f" dim={dim}" if dim else "")


# (line to find, line to insert after it); each anchor must appear exactly once.
EDITS = {
    "axpy": [("#pragma HLS PIPELINE II=1", UNROLL)],
    "matmul": [
        ("    float b_buf[MATMUL_N][MATMUL_N];", "    " + part("b_buf", 2)),
        ("        float acc[MATMUL_N];", "        " + part("acc")),
        ("#pragma HLS DEPENDENCE variable=acc type=inter false", UNROLL),
    ],
    "conv2d": [
        ("    float in_buf[CONV_INPUT_SIZE];", "    " + part("in_buf")),
        ("        float acc[CONV_H * CONV_W];", "        " + part("acc")),
        ("#pragma HLS DEPENDENCE variable=acc type=inter false", UNROLL),
    ],
}

text = path.read_text()
if block == "axpy_unroll":
    if factor == 1:
        text = "\n".join(line for line in text.split("\n") if "ARRAY_PARTITION" not in line)
    path.write_text(text.replace("@U@", str(factor)))
    sys.exit(0)
if factor == 1:
    sys.exit(0)
lines = text.split("\n")
for anchor, new in EDITS[block]:
    hits = [i for i, line in enumerate(lines) if line == anchor]
    if len(hits) != 1:
        sys.exit(f"{path}: expected one line {anchor!r}, found {len(hits)}")
    lines.insert(hits[0] + 1, new)
path.write_text("\n".join(lines))
