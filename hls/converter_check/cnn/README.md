# Converter check: matmul and conv2d
Runs the CUDA-HLS converter on the team's CUDA `matmul` and `conv2d` (branch `kian-results`,
`cuda/cnn_blocks/`) and compares its output with the HLS baseline bit for bit. Run 1 December 2026.

## Steps
1. **CUDA to device IR (crystalcove).** The server has clang 22 with NVPTX but no CUDA SDK, so each
   kernel (everything above `main()` in the `.cu`) is compiled device-only without CUDA headers:
   ```sh
   clang++ -x cuda --cuda-device-only --cuda-gpu-arch=sm_80 -Xclang -target-feature -Xclang +ptx70 \
       -nocudainc -nocudalib -O0 -S -emit-llvm -include __clang_cuda_builtin_vars.h K_dev.cu -o K_dev.ll
   ```
   `ir/K_dev.cu` adds `#define __global__` and a `uint32_t` typedef to the kernel source.
   Check: for `axpy`, `mod_ir.rb` gives output identical to the group's
   `examples/device_main_axpy/axpy_hls_ir.ll` (apart from comments and metadata).
2. **Converter, unchanged:** `bin/mod_ir.rb` gives `ir/K_hls_ir.ll`; `bin/insert_call.rb` with
   `args_info.yml` gives `main.cpp` from `lib/src/device_main.cpp`.
3. **Compare.** `harness/K_harness.cpp` fills the converter's argument buffers with the baseline
   testbench's random inputs (same seeds), runs the baseline on the same inputs, and counts bit-exact
   outputs. `harness/K_tb_wrap.cpp` instead puts the converter's kernel behind the baseline's
   function signature, so `hls/baseline/K/K_tb.cpp` (every test case) runs against it.

Build flags: `-DFEATURE_NO_PS -DTEST_NO_PS_AXPY -DMAX_KERNEL_ARG_SIZE=32768
-DKERNEL_LOOP_BOUND=256` (matmul) or `1024` (conv2d), and unroll/partition factors 1, 2, 4 and 8.
`KERNEL_SYM` is `"__cuda_kernel"` on Linux and `"___cuda_kernel"` on macOS.

## Results
| Check | matmul | conv2d |
|-------|--------|--------|
| Vitis 2026.1 C simulation, ×1/×2/×4/×8 (`vitis_csim_20261201.txt`) | 256/256 bit-exact, 4 of 4 runs | 8,192/8,192 bit-exact, 4 of 4 runs |
| Local clang, sanitizers, ×1/×2/×4/×8 | 256/256, 4 of 4 | 8,192/8,192, 4 of 4 |
| Baseline testbench (all cases) against the converter's kernel | PASS | PASS |

## Fixes the converter needed, as for axpy
- `MAX_KERNEL_ARG_SIZE` defaults to 256 bytes (64 floats). matmul needs 1 KB per argument and
  conv2d's output 32 KB, so it must be raised (here to 32768).
- `args_info.cpp` field names do not match `main.cpp`; the harness defines the argument info itself.
- `main.cpp` declares `__cuda_kernel` with C++ linkage but the IR defines it with C linkage; the
  harness forwards the call.
- Vitis's clang 16 rejects the IR's value-numbering gaps; the server's `llvm-as | llvm-dis`
  renumbers it.

## Floating-point note
Compile the baseline with `-ffp-contract=off` when comparing. Apple clang otherwise fuses one
multiply-add in the baseline into an FMA, which rounds differently: matmul then matched 124/256 and
conv2d 3,205/8,192, although the converter's kernel did not change.

Not run: Vitis synthesis of the converter output (no license on crystalcove).
