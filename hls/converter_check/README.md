# Converter check
Runs the CUDA-HLS converter's `axpy` output against the HLS baseline `axpy` and compares the outputs bit for bit,
and re-runs the baseline C simulations with Vitis 2026.1. Results from 27 November 2026 are in
`hls/results/run_outputs_20261127.txt` (every log) and `hls/docs/Run_Results_20261127.pdf` (summary).

```sh
bash hls/converter_check/run_converter_check.sh local   # clang with address/UB sanitizers, any machine
bash hls/converter_check/run_converter_check.sh vitis   # Vitis 2026.1 C simulation, on crystalcove
bash hls/converter_check/vitis_csim_baseline.sh         # 19 baseline C simulations, on crystalcove
```

The converter's files in `llvm-hls-optimizer/` are used as they are. The files here work around what stops
them from building, and each points to a fix the converter needs:

| File | Why it is needed |
|------|------------------|
| `axpy_hls_ir_llvm7.ll` | The generated IR uses clang 23 syntax (`noundef`, untyped `ptr`, `inbounds nuw`) and has gaps in its value numbering. Vitis's synthesis front end (LLVM 7) and C-simulation compiler (clang 16) both reject it. This is the same kernel rewritten in LLVM 7 form; both accept it. |
| `args_info_fixed.cpp` | The generated `args_info.cpp` uses `num_in_args`/`num_out_args` where `main.cpp` has `num_in`/`num_out`, does not define the struct, and records 4 floats where the loop runs 32. |
| `link_shim.cpp` | `main.cpp` declares `__cuda_kernel` with C++ linkage; the IR defines it with C linkage. The real fix is `extern "C"` in `device_main.cpp`. |
| `test/kernel_data/axpy.inc`, `test/result_formatters/axpy.inc` | The converter's versions are empty. These load the test inputs and call `cmp_harness.cpp`. |
| `cmp_harness.cpp` | Runs the baseline `axpy` on the same inputs (a = 2) and counts bit-exact outputs. |

Vitis C simulation does not compile `.ll` design files, so `run_converter_check.sh vitis` compiles the IR with
Vitis's own clang 16 and links it in with `csim_design -ldflags`. Synthesis does not run: Vitis 2026.1 on
crystalcove has no license for any part (checked 27 November 2026).

## Open-source HLS comparison (Bambu)
Because Vitis cannot synthesize without a license (`synth_attempts_20261127.txt`), `bambu/run_bambu.sh`
synthesizes the baseline `axpy` and the converter's own IR with Bambu HLS 2024.10 and simulates the generated
Verilog with Verilator 5.028, on the same 32 inputs. Results are in `bambu/bambu_results_20261127.txt` and
`hls/docs/Bambu_Results_20261127.pdf`. They come from a different tool than the Vitis results, so compare them
only with each other.
