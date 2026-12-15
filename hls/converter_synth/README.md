# Converter output: Vitis synthesis runner
Synthesizes the CUDA-HLS converter's output for the team's CUDA `matmul` and `conv2d`
(`cuda/cnn_blocks/` on `kian-results`) with the same part, clock and interface as `hls/baseline`,
so its numbers can be compared with the baseline from the same Vitis install. Windows steps:
`CONVERTER_STEPS.txt`. Any machine: from `hls/`,
`vitis-run --mode hls --tcl converter_synth/scripts/run_converter_win.tcl`.

## Files
| File | What it is |
|------|------------|
| `src/<k>/main.cpp` | The converter's generated HLS main (`insert_call.rb`), unchanged, for reference |
| `src/<k>/main_vitis.cpp` | The same file without the two `array_partition` pragmas inside the struct |
| `src/<k>/<k>_hls_ir_llvm7.ll` | The converter's kernel IR (`mod_ir.rb`), rewritten in LLVM 7 syntax by `hls/converter_check/cnn/tools/to_llvm7.py` |
| `src/<k>/<k>_converter_top.cpp` | Synthesis top: includes `main_vitis.cpp` and runs its unrolled kernel loop behind the baseline's m_axi interface |
| `src/<k>/<k>_converter_tb.cpp` | Runs the converter design and the baseline on the same inputs; fails unless every output is bit-exact |
| `scripts/run_converter_win.tcl`, `.bat` | Runner, modelled on `scripts/run_baseline_win.tcl` |

## Converter problems found on the way to Vitis (each worked around here, each needs a fix in the converter)
1. Vitis's synthesis front end (LLVM 7) rejects the IR syntax from current Clang (opaque `ptr`,
   `noundef`, numbered labels and arguments); its C simulation compiler (clang 16) rejects gaps in
   the value numbering.
2. `device_main.cpp` puts `#pragma HLS array_partition` inside `struct __cuda_kernel_args_axi`. Vitis
   rejects it: "'#pragma HLS' is only allowed in function scope". The top applies the same
   partitioning to `kernel_args.in_vals` / `out_vals` instead.
3. `MAX_KERNEL_ARG_SIZE` defaults to 256 bytes; matmul needs 1 KB per argument, conv2d 32 KB.
4. `args_info.cpp` field names do not match `device_main.cpp`.
5. `__cuda_kernel` is declared with C++ linkage but defined with C linkage.
6. `axi_mem_read` / `axi_mem_write` are stubs, so the top copies arguments with loops.
7. `main()` has no return statement (fine for `main`, an error once it is renamed).

## Tested (crystalcove, Vitis 2026.1, 1 December 2026)
- C simulation through this runner, all 8 runs: matmul 256/256 and conv2d 8,192/8,192 bit-exact
  at x1/x2/x4/x8. `set_part` was removed for this test only, because the server has no license
  for the part.
- Synthesis: not run. Vitis 2026.1 on crystalcove has no license for the part.
