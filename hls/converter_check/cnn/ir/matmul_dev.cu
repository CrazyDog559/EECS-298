#define __global__ __attribute__((global))
typedef unsigned int uint32_t;
// 16x16 single-precision matrix multiply, c = a * b, row-major.
//
// Written to the CUDA-HLS converter constraints (llvm-hls-optimizer/cuda-constraints.md):
// one thread block, threadIdx.x only, every kernel argument cudaMalloc'ed, inputs before
// outputs. Sizes and layout match hls/baseline/matmul/matmul.h so the generated design and
// the hand-tuned baseline compute the same thing.
//
// One thread per output element (256 threads). Each thread sums over k in increasing order,
// the same order as the baseline and the CPU reference below, so results should match exactly.


static const int N = 16;
static const int SIZE = N * N;

__global__ void matmul(float *a, float *b, float *c) {
  const int i = threadIdx.x / N;
  const int j = threadIdx.x % N;

  float sum = 0.0f;
  for (int k = 0; k < N; k++) {
    sum += a[i * N + k] * b[k * N + j];
  }
  c[i * N + j] = sum;
}

// Same LCG as hls/baseline/matmul/matmul_tb.cpp, so the inputs are identical.
static float next_value(uint32_t &state) {
  state = state * 1664525u + 1013904223u;
  return static_cast<float>((state >> 16) & 0xffff) / 32768.0f - 1.0f;
}

static void cpu_reference(const float *a, const float *b, float *c) {
  for (int i = 0; i < N; i++) {
    for (int j = 0; j < N; j++) {
      float sum = 0.0f;
      for (int k = 0; k < N; k++)
        sum += a[i * N + k] * b[k * N + j];
      c[i * N + j] = sum;
    }
  }
}

