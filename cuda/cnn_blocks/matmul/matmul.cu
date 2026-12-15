// 16x16 single-precision matrix multiply, c = a * b, row-major.
//
// Written to the CUDA-HLS converter constraints (llvm-hls-optimizer/cuda-constraints.md):
// one thread block, threadIdx.x only, every kernel argument cudaMalloc'ed, inputs before
// outputs. Sizes and layout match hls/baseline/matmul/matmul.h so the generated design and
// the hand-tuned baseline compute the same thing.
//
// One thread per output element (256 threads). Each thread sums over k in increasing order,
// the same order as the baseline and the CPU reference below, so results should match exactly.

#include <cmath>
#include <cstdint>
#include <cstdio>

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

int main() {
  static float host_a[SIZE], host_b[SIZE], host_c[SIZE], expected[SIZE];
  uint32_t state = 1;
  for (int i = 0; i < SIZE; i++) {
    host_a[i] = next_value(state);
    host_b[i] = next_value(state);
  }

  float *device_a, *device_b, *device_c;
  cudaMalloc(&device_a, SIZE * sizeof(float));
  cudaMalloc(&device_b, SIZE * sizeof(float));
  cudaMalloc(&device_c, SIZE * sizeof(float));
  cudaMemcpy(device_a, host_a, SIZE * sizeof(float), cudaMemcpyHostToDevice);
  cudaMemcpy(device_b, host_b, SIZE * sizeof(float), cudaMemcpyHostToDevice);

  // 1 thread block, one thread per output element.
  matmul<<<1, SIZE>>>(device_a, device_b, device_c);

  cudaDeviceSynchronize();
  cudaMemcpy(host_c, device_c, SIZE * sizeof(float), cudaMemcpyDeviceToHost);

  cpu_reference(host_a, host_b, expected);
  int errors = 0;
  for (int i = 0; i < SIZE; i++) {
    if (std::fabs(host_c[i] - expected[i]) > 1e-4f) {
      std::printf("c[%d] = %f, expected %f\n", i, host_c[i], expected[i]);
      errors++;
    }
  }
  std::printf("matmul: %s (%d errors)\n", errors ? "FAIL" : "PASS", errors);

  cudaFree(device_a);
  cudaFree(device_b);
  cudaFree(device_c);
  cudaDeviceReset();
  return errors ? 1 : 0;
}
