// 3x3 convolution, 3 -> 8 channels, 32x32, stride 1, zero padding 1 (PyTorch Conv2d(3, 8, 3,
// padding=1)). Layouts match hls/baseline/conv2d/conv2d.h:
//   input   [in_ch][h][w]
//   weights [out_ch][in_ch][kh][kw]
//   bias    [out_ch]
//   output  [out_ch][h][w]
//
// Written to the CUDA-HLS converter constraints (llvm-hls-optimizer/cuda-constraints.md):
// one thread block, threadIdx.x only, every kernel argument cudaMalloc'ed, inputs before
// outputs, no calls to other functions.
//
// One thread per output pixel (1024 threads, the CUDA per-block maximum). Each thread loops over
// output channels, then input channels and taps, starting from the bias. That is the same
// accumulation order as the baseline and the CPU reference below.

#include <cmath>
#include <cstdint>
#include <cstdio>

static const int H = 32;
static const int W = 32;
static const int IN_CH = 3;
static const int OUT_CH = 8;
static const int K = 3;

static const int INPUT_SIZE = IN_CH * H * W;
static const int WEIGHT_SIZE = OUT_CH * IN_CH * K * K;
static const int OUTPUT_SIZE = OUT_CH * H * W;

__global__ void conv2d(float *input, float *weights, float *bias, float *output) {
  const int y = threadIdx.x / W;
  const int x = threadIdx.x % W;

  for (int oc = 0; oc < OUT_CH; oc++) {
    float sum = bias[oc];
    for (int ic = 0; ic < IN_CH; ic++) {
      for (int kh = 0; kh < K; kh++) {
        for (int kw = 0; kw < K; kw++) {
          const int src_y = y + kh - K / 2;
          const int src_x = x + kw - K / 2;
          if (src_y >= 0 && src_y < H && src_x >= 0 && src_x < W) {
            sum += weights[((oc * IN_CH + ic) * K + kh) * K + kw] *
                   input[(ic * H + src_y) * W + src_x];
          }
        }
      }
    }
    output[(oc * H + y) * W + x] = sum;
  }
}

// Same LCG and seed as test_random() in hls/baseline/conv2d/conv2d_tb.cpp.
static float next_value(uint32_t &state) {
  state = state * 1664525u + 1013904223u;
  return static_cast<float>((state >> 16) & 0xffff) / 32768.0f - 1.0f;
}

static void cpu_reference(const float *input, const float *weights, const float *bias,
                          float *output) {
  for (int oc = 0; oc < OUT_CH; oc++) {
    for (int y = 0; y < H; y++) {
      for (int x = 0; x < W; x++) {
        float sum = bias[oc];
        for (int ic = 0; ic < IN_CH; ic++) {
          for (int kh = 0; kh < K; kh++) {
            for (int kw = 0; kw < K; kw++) {
              const int yy = y + kh - K / 2;
              const int xx = x + kw - K / 2;
              if (yy < 0 || yy >= H || xx < 0 || xx >= W)
                continue;
              sum += weights[((oc * IN_CH + ic) * K + kh) * K + kw] *
                     input[(ic * H + yy) * W + xx];
            }
          }
        }
        output[(oc * H + y) * W + x] = sum;
      }
    }
  }
}

int main() {
  static float host_input[INPUT_SIZE], host_weights[WEIGHT_SIZE], host_bias[OUT_CH];
  static float host_output[OUTPUT_SIZE], expected[OUTPUT_SIZE];

  uint32_t state = 11;
  for (int i = 0; i < INPUT_SIZE; i++) host_input[i] = next_value(state);
  for (int i = 0; i < WEIGHT_SIZE; i++) host_weights[i] = next_value(state);
  for (int i = 0; i < OUT_CH; i++) host_bias[i] = next_value(state);

  float *device_input, *device_weights, *device_bias, *device_output;
  cudaMalloc(&device_input, INPUT_SIZE * sizeof(float));
  cudaMalloc(&device_weights, WEIGHT_SIZE * sizeof(float));
  cudaMalloc(&device_bias, OUT_CH * sizeof(float));
  cudaMalloc(&device_output, OUTPUT_SIZE * sizeof(float));
  cudaMemcpy(device_input, host_input, INPUT_SIZE * sizeof(float), cudaMemcpyHostToDevice);
  cudaMemcpy(device_weights, host_weights, WEIGHT_SIZE * sizeof(float), cudaMemcpyHostToDevice);
  cudaMemcpy(device_bias, host_bias, OUT_CH * sizeof(float), cudaMemcpyHostToDevice);

  // 1 thread block, one thread per output pixel.
  conv2d<<<1, H * W>>>(device_input, device_weights, device_bias, device_output);

  cudaDeviceSynchronize();
  cudaMemcpy(host_output, device_output, OUTPUT_SIZE * sizeof(float), cudaMemcpyDeviceToHost);

  cpu_reference(host_input, host_weights, host_bias, expected);
  int errors = 0;
  for (int i = 0; i < OUTPUT_SIZE; i++) {
    if (std::fabs(host_output[i] - expected[i]) > 1e-3f) {
      std::printf("output[%d] = %f, expected %f\n", i, host_output[i], expected[i]);
      errors++;
    }
  }
  std::printf("conv2d: %s (%d errors)\n", errors ? "FAIL" : "PASS", errors);

  cudaFree(device_input);
  cudaFree(device_weights);
  cudaFree(device_bias);
  cudaFree(device_output);
  cudaDeviceReset();
  return errors ? 1 : 0;
}
