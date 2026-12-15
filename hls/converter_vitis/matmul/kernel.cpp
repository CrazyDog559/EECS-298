// The CUDA kernel from cuda/cnn_blocks/matmul/matmul.cu as the converter emits it: renamed to
// __cuda_kernel, threadIdx.x replaced by a first argument (iterx), always inlined.
// matmul_hls_ir.ll is this function in LLVM IR. Vitis HLS cannot read that IR (clang 22/23 syntax,
// see hls/converter_check on the vitis-synth-workarounds branch), so the same body is given here as C++.
#include <cstdint>
static const int N = 16;
void __cuda_kernel(uint32_t iterx, float *a, float *b, float *c) {
#pragma HLS INLINE
  const int i = iterx / N;
  const int j = iterx % N;
  float sum = 0.0f;
  for (int k = 0; k < N; k++) {
    sum += a[i * N + k] * b[k * N + j];
  }
  c[i * N + j] = sum;
}
