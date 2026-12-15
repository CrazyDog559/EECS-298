# Converter output for matmul and conv2d

`device_main_matmul/` and `device_main_conv2d/` hold the CUDA-HLS converter's output for the two CNN
blocks in `cuda/cnn_blocks/`. They were made with the axpy example's Makefile (`make cuda-ir hls-ir
hls-ir-check cuda-args-info hls-main-cpp`). The scripts in `bin/` and `lib/` were used unchanged.

Per kernel:
- `<kernel>-cuda-nvptx64-nvidia-cuda-sm_80.tmp.ll`: device LLVM IR straight from clang
- `<kernel>_hls_ir.ll`: that IR after `mod_ir.rb` (the HLS kernel)
- `main.cpp`, `args_info.cpp`: from `insert_call.rb` and `insert_args_info.rb`

## Toolchain
Built with clang 22.1.8 (conda-forge) and the CUDA 12.9 headers, not Austin's clang 23.0.0git build.
On the axpy example, this setup gives the same kernel IR as the checked-in
`device_main_axpy/axpy-cuda-nvptx64-nvidia-cuda-sm_80.tmp.ll`. The only differences are the clang
version string, `"uniform-work-group-size"` being spelled `="true"`, and an extra `wchar_size` module
flag. `mod_ir.rb` drops all three.

## Check
`check_against_baseline.cpp` calls each converted kernel once per CUDA thread and compares the
outputs, bit for bit, with the hand-tuned baseline in `hls/baseline/` on the same inputs as the
baseline testbenches. Both match exactly: matmul 0/256 outputs differ, conv2d 0/8192.

    clang++ -O0 -ffp-contract=off -I hls/baseline/matmul -I hls/baseline/conv2d \
      check_against_baseline.cpp hls/baseline/matmul/matmul.cpp hls/baseline/conv2d/conv2d.cpp \
      mm.ll cv.ll    # the two *_hls_ir.ll files with @__cuda_kernel renamed to @mm_kernel / @cv_kernel

## Notes for the converter
- `mod_ir.rb` swaps thread-ID registers with a plain substring replace (`%18` -> `%iterx`). Any
  kernel that also has a register like `%180` gets corrupted. These two kernels are below that
  (max `%118`), but a regex with a word boundary would make it safe.
- The same Vitis-ingestion issues found for axpy apply here (see `hls/converter_check/` on the
  `vitis-synth-workarounds` branch): LLVM 7/clang 16 syntax, value-number gaps, `args_info.cpp`
  field names and C vs C++ linkage of `__cuda_kernel`.
