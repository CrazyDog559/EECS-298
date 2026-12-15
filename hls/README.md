# Vitis HLS Baseline
Hand-written Vitis HLS versions of the CUDA test programs. They are the reference point for the
project: a block produced by the CUDA-to-HLS flow is judged against the same block written directly
for HLS, on the same part and clock.

| Block | Function | Interface |
|-------|----------|-----------|
| `axpy` | `y[i] = a * x[i]`, up to 1024 elements | `a`, `x`, `y`, `n` |
| `matmul` | 16x16 matrix multiply | `a`, `b`, `c` (row-major) |
| `conv2d` | 3x3 convolution, 3 to 8 channels, 32x32, stride 1, padding 1 | `input`, `weights`, `bias`, `output` |

`axpy` matches `cuda/examples/toolchain-test/axpy.cu`, including its use of `=` rather than `+=`.
`matmul` and `conv2d` are written ahead of their CUDA versions, which do not exist in
`cuda/cnn_blocks` yet; those versions need to use the same sizes and memory layouts (see the block
headers) for the comparison to be valid.

## Design Choices
- **Target:** `xck26-sfvc784-2LV-c` (KR260) at 200 MHz, set at the top of `scripts/run_hls.tcl`.
- **Interface:** arrays over `m_axi` and control over `s_axilite`, so the PS can drive a block by
  memory-mapped AXI as the `axi` branch intends.
- **Data type:** `float`, to match the CUDA code. Fixed point would be cheaper but would compare a
  different computation.
- **Source:** pragmas only, with no HLS libraries, so it also compiles with Xilinx LLVM/Clang and
  plain `clang++`. Pragma output from Xilinx LLVM/Clang can be used as a reference for the optimizer.
- **Optimization:** loops are pipelined and accumulations reordered to allow II=1, but nothing is
  partitioned or unrolled. Each block has about one multiplier's worth of parallelism, which leaves
  room to add a tuned variant later.

## Usage
Test the C++ behaviour on any machine, without Vitis:
```sh
make test
make test-asan   # with address and undefined-behaviour checks
```

Run the HLS flow on a machine with Vitis HLS and the Kria device files installed:
```sh
make csim
make csynth
make cosim
make report      # writes results/baseline.csv
```
The Makefile uses `vitis_hls -f` (Vitis HLS 2023.1 and earlier) or, if that is not on your `PATH`,
`vitis-run --mode hls --tcl` (2024.2 and later). Use `BLOCK=<name>` to run one block, and
`VITIS_HLS=<path>` to pick a specific install of either command. Set `HLS_PERIOD=<ns>` to synthesize at another clock. Reports are written to
`build/<block>/baseline/syn/report`.

The results were produced on `crystalcove.eecs.uci.edu` with Vitis HLS 2023.1, loaded with
`source /ecelib/eceware/xilinx_2023.1/Vitis_HLS/2023.1/settings64.sh`. That install was removed in
November 2026. Its replacement, `/ecelib/eceware/xilinx_2026.1`, has no license set up for the K26
part yet (load it with `source /ecelib/eceware/xilinx_2026.1/2026.1/Vitis/settings64.sh`). Results
from 2026.1 will differ somewhat from the saved 2023.1 ones, so compare designs built with the same
version.

## Sweeps
```sh
make sweep          # about 25 Vitis jobs at once, so use a many-core server
make sweep-report   # after make cosim and make sweep
```
- **Clock sweep:** every block synthesized at 10, 5, 3.33 and 2.5 ns (100 to 400 MHz).
- **Unroll sweep:** each block's innermost pipelined loop unrolled ×1, ×2, ×4 and ×8 by
  `scripts/make_unroll.py`, with the arrays it uses partitioned cyclically by the same factor
  (`axpy`: the element loop, `matmul`: the column loop, `conv2d`: the pixel loop). Every variant
  runs C simulation, synthesis and co-simulation. ×1 is the baseline unchanged.
- **Converter-shaped `axpy`:** `experiments/axpy_unroll` is `axpy` written the way the CUDA-HLS
  converter emits it (fixed `a = 2`, 32 elements, local buffers), at the same unroll factors, with
  C simulation and synthesis. It is an experiment for comparing against the converter, not a
  baseline block.

## Results
All from Vitis HLS 2023.1 on `crystalcove.eecs.uci.edu`, `xck26-sfvc784-2LV-c`, 200 MHz unless the
file says otherwise.

| File | Contents |
|------|----------|
| `results/baseline.csv` | Synthesis latency, clock estimate and resources for each block |
| `results/cosim.csv` | Co-simulation result and latency for each block |
| `results/clock_sweep.csv` | Synthesis of each block at each clock target |
| `results/unroll_sweep.csv` | Each block at each unroll factor: achieved II, synthesis, co-simulation |
| `results/converter_axpy_unroll.csv` | The converter-shaped `axpy` at each unroll factor, with per-loop cycles |

| Step | State |
|------|-------|
| C++ testbenches, sanitizers | Passing |
| Vitis C simulation, synthesis, co-simulation | Passing for all blocks and all unroll variants |
| Vivado implementation | Not run |

What the sweeps show:
- `matmul` and `conv2d` keep II=1 at every unroll factor. At ×8, `matmul` takes 0.64× and `conv2d`
  0.48× the ×1 latency, using 40 DSP slices instead of 5.
- `axpy` does not speed up when unrolled: it reads `x` straight from one 32-bit AXI port, so the
  loop's II rises with the factor and latency stays about 1,050 cycles. A wider port would be needed.
- A faster clock adds cycles but still lowers runtime. Every build fits its timing budget (the target
  minus Vitis' default 27% clock uncertainty, so 3.65 ns at 200 MHz) except `matmul` at 400 MHz,
  whose 2.419 ns estimate is over its 1.825 ns budget.

Timing and resource figures are synthesis estimates, not post-route values. Co-simulation uses the
testbench as memory, so latency excludes real DDR delays.
