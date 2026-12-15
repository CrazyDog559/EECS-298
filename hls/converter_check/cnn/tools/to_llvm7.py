#!/usr/bin/env python3
"""Rewrite converter IR (renumbered by llvm-as | llvm-dis) into LLVM 7 syntax for Vitis's
synthesis front end: typed pointers, no noundef, no loop metadata. The kernels only use float
buffers, so every opaque pointer is float* (or float** for the allocas holding them)."""
import re, sys
src, dst, name = sys.argv[1], sys.argv[2], sys.argv[3]
out = [f"; Converter output for {name}, rewritten for LLVM 7 syntax by tools/to_llvm7.py\n"]
for line in open(src):
    if line.startswith(("!", "; ModuleID", "target ")):
        continue
    line = line.replace(" noundef", "")
    line = re.sub(r", !llvm\.loop !\d+", "", line)
    if line.startswith("define"):
        line = re.sub(r"ptr %\d+", "float*", line)  # LLVM 7: numbered arguments are unnamed
    line = line.replace("alloca ptr,", "alloca float*,")
    line = re.sub(r"load ptr, ptr ", "load float*, float** ", line)
    line = re.sub(r"store ptr (%\w+), ptr ", r"store float* \1, float** ", line)
    line = re.sub(r"load (\w+), ptr ", r"load \1, \1* ", line)
    line = re.sub(r"store (\w+) ([^,]+), ptr ", r"store \1 \2, \1* ", line)
    line = re.sub(r"getelementptr inbounds (\w+), ptr ", r"getelementptr inbounds \1, \1* ", line)
    m = re.match(r"^(\d+):(.*)$", line)  # LLVM 7: numbered blocks have no explicit label
    if m:
        line = f"; <label>:{m.group(1)}:{m.group(2)}\n"
    if re.search(r"\bptr\b", line):
        sys.exit(f"unhandled ptr: {line}")
    out.append(line)
open(dst, "w").write("".join(out))
